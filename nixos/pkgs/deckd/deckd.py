"""deckd: drives the Stream Deck Mini on the office desk.

Six keys (3x2). Tap runs the key's action; hold (>= HOLD_S) runs its
secondary action, if it has one. Every key polls its own state and redraws
only when that state changes, so the deck mirrors changes made elsewhere
(wall buttons, the Shelly app, waybar, keyboard shortcuts).

The deck vanishes on suspend and replugs; the main loop simply reopens it.

Config: a JSON file (path in argv[1]) written by nixos/home/streamdeck.nix.
"""

import json
import logging
import os
import re
import socket
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request

from PIL import Image, ImageDraw, ImageFont
from StreamDeck.DeviceManager import DeviceManager
from StreamDeck.ImageHelpers import PILHelper

log = logging.getLogger("deckd")

HOLD_S = 0.5
POLL_S = 2.0

# Catppuccin Mocha, to match hypr/mocha.conf.
BASE = "#1e1e2e"
SURFACE = "#313244"
TEXT = "#cdd6f4"
SUBTEXT = "#7f849c"
YELLOW = "#f9e2af"
PEACH = "#fab387"
RED = "#f38ba8"
GREEN = "#a6e3a1"
MAUVE = "#cba6f7"
BLUE = "#89b4fa"

# Nerd Font (Material Design) glyphs.
G_BULB_ON = "\U000f06e8"
G_BULB_OFF = "\U000f0336"
G_LAMP = "\U000f06b5"
G_MIC = "\U000f036c"
G_MIC_OFF = "\U000f036d"
G_MEETING = "\U000f0849"
G_DICTATE = "\U000f05cb"
G_ROBOT = "\U000f06a9"
G_OFFLINE = "\U000f05aa"

# Icons whose visual centre isn't the middle of their ink: the fraction
# across the ink box to put at the key's centre (default 0.5). Dictation
# centres the person; its sound waves hang off to the right.
OPTICAL_X = {G_DICTATE: 0.359}


AVAHI_SOCKET = "/run/avahi-daemon/socket"
_mdns_last = {}  # .local name -> last address Avahi gave us


def resolve_mdns(name, timeout=2.0):
    """Ask Avahi for a .local name's IPv4 address over its simple-protocol
    socket, bypassing NSS. nss-mdns first asks unicast DNS for a `local.`
    SOA; under WARP that goes to the router, which may never answer, and
    every lookup then stalls past its timeout. Falls back to the last
    address seen, then to the name itself."""
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(timeout)
            s.connect(AVAHI_SOCKET)
            s.sendall(f"RESOLVE-HOSTNAME-IPV4 {name}\n".encode())
            reply = s.makefile().readline().split()
        # "+ <iface> <proto> <name> <address>" on success, "-..." otherwise.
        if len(reply) == 5 and reply[0] == "+":
            _mdns_last[name] = reply[4]
        else:
            log.debug("avahi could not resolve %s: %s", name, " ".join(reply))
    except OSError as e:
        log.debug("avahi lookup of %s failed: %s", name, e)
    return _mdns_last.get(name, name)


def with_mdns(url):
    """`url` with a .local host replaced by its address from Avahi."""
    parts = urllib.parse.urlsplit(url)
    host = parts.hostname
    if not host or not host.lower().endswith(".local"):
        return url
    netloc = resolve_mdns(host)
    if parts.port:
        netloc += f":{parts.port}"
    return urllib.parse.urlunsplit(parts._replace(netloc=netloc))


def http_json(url, data=None, method="GET", timeout=2.0):
    url = with_mdns(url)
    body = json.dumps(data).encode() if data is not None else None
    req = urllib.request.Request(url, data=body, method=method)
    if body is not None:
        req.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=5).stdout.strip()


def hyprctl(*args):
    # deckd outlives logins (the user manager lingers), so the
    # HYPRLAND_INSTANCE_SIGNATURE it started with can be stale: -i 0 is
    # whichever Hyprland runs now.
    return run("hyprctl", "-i", "0", *args)


def hypr_exec(cmd):
    """Start `cmd` the way a Hyprland keybinding does: in Hyprland's own
    context, not deckd's cgroup, so it outlives a deckd restart."""
    hyprctl("dispatch", "exec", cmd)


def next_step(steps, current):
    """The first step above `current`, wrapping to the lowest."""
    higher = [s for s in steps if s > current + 1]
    return higher[0] if higher else steps[0]


class Face:
    """What a key shows. Equal faces aren't redrawn."""

    def __init__(self, glyph, label, fg=TEXT, bg=BASE, sub=None):
        self.t = (glyph, label, fg, bg, sub)

    def __eq__(self, other):
        return isinstance(other, Face) and self.t == other.t


OFFLINE = lambda label: Face(G_OFFLINE, label, fg=SUBTEXT, sub="offline")


class Key:
    label = ""

    def face(self):
        raise NotImplementedError

    def press(self):
        pass

    def hold(self):
        """Secondary action; defaults to the primary one."""
        self.press()


class ShellyRGBW(Key):
    """Shelly Plus RGBW PM (profile rgbw), Gen2 RPC over HTTP."""

    steps = [30, 60, 100]

    def __init__(self, host, label):
        self.base = f"http://{host}/rpc"
        self.label = label

    def _status(self):
        return http_json(f"{self.base}/RGBW.GetStatus?id=0")

    def face(self):
        try:
            s = self._status()
        except Exception:
            return OFFLINE(self.label)
        if s["output"]:
            return Face(G_BULB_ON, self.label, fg=BASE, bg=YELLOW, sub=f"{s['brightness']}%")
        return Face(G_BULB_OFF, self.label, fg=SUBTEXT)

    def press(self):
        http_json(f"{self.base}/RGBW.Toggle?id=0")

    def hold(self):
        s = self._status()
        b = next_step(self.steps, s["brightness"]) if s["output"] else self.steps[-1]
        http_json(f"{self.base}/RGBW.Set?id=0&on=true&brightness={b}")


class ElgatoLight(Key):
    """Elgato Key Light (Mini), local REST API on port 9123."""

    steps = [10, 25, 50, 75, 100]

    def __init__(self, host, label):
        self.url = f"http://{host}:9123/elgato/lights"
        self.label = label

    def _light(self):
        return http_json(self.url)["lights"][0]

    def _put(self, **kw):
        http_json(self.url, {"numberOfLights": 1, "lights": [kw]}, method="PUT")

    def face(self):
        try:
            l = self._light()
        except Exception:
            return OFFLINE(self.label)
        if l["on"]:
            return Face(G_LAMP, self.label, fg=BASE, bg=PEACH, sub=f"{l['brightness']}%")
        return Face(G_LAMP, self.label, fg=SUBTEXT)

    def press(self):
        self._put(on=0 if self._light()["on"] else 1)

    def hold(self):
        l = self._light()
        b = next_step(self.steps, l["brightness"]) if l["on"] else l["brightness"]
        self._put(on=1, brightness=b)


class MicMute(Key):
    """Default PipeWire source; same toggle as waybar/scripts/mic.sh."""

    label = "Mic"

    def face(self):
        if run("pactl", "get-source-mute", "@DEFAULT_SOURCE@").endswith("yes"):
            return Face(G_MIC_OFF, "Muted", fg=BASE, bg=RED)
        return Face(G_MIC, "Live", fg=GREEN)

    def press(self):
        run("pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle")


class MeetingRecord(Key):
    """scripts/meeting-record.sh, same as SUPER+ALT+C. Records the call,
    then transcribes it with whisper in the background."""

    label = "Record"
    state_dir = os.path.join(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"), "meeting-record")

    def face(self):
        try:
            with open(os.path.join(self.state_dir, "state.json")) as f:
                cls = json.load(f).get("class", "stopped")
        except (OSError, ValueError):
            cls = "stopped"
        if cls == "recording":
            return Face(G_MEETING, "Recording", fg=BASE, bg=RED)
        if cls == "transcribing":
            return Face(G_MEETING, "Transcribe", fg=BASE, bg=YELLOW, sub=self._progress())
        return Face(G_MEETING, "Record", fg=TEXT)

    def _progress(self):
        # The script runs whisper with --print-progress into this log.
        try:
            with open(os.path.join(self.state_dir, "whisper.log")) as f:
                found = re.findall(r"progress = *(\d+)%", f.read())
        except OSError:
            return None
        return f"{found[-1]}%" if found else None

    def press(self):
        hypr_exec(os.path.expanduser("~/.config/scripts/meeting-record.sh toggle"))


class Dictation(Key):
    """voxtype, same as SUPER+C: types what you say into the focused text box."""

    label = "Dictate"

    def face(self):
        try:
            cls = json.loads(run("voxtype", "status", "--format", "json")).get("class", "idle")
        except ValueError:
            return OFFLINE(self.label)
        if cls == "recording":
            return Face(G_DICTATE, "Listening", fg=BASE, bg=RED)
        if cls == "transcribing":
            return Face(G_DICTATE, "Typing", fg=BASE, bg=YELLOW)
        return Face(G_DICTATE, "Dictate", fg=TEXT)

    def press(self):
        run("voxtype", "record", "toggle")


class Factory(Key):
    """Agent factory: hc terminals whose program reports its status (Claude
    Code, Codex). Tap focuses the rodeo window, or opens herdr-select like
    SUPER+SHIFT+Return when there is none.

    Top-right shows working/total. The key turns peach when an agent is
    blocked on you (a permission or a question), red on an error."""

    label = "Factory"
    window_class = "dev.herdr.rodeo"

    def face(self):
        try:
            terms = json.loads(run("hc", "ls", "--json"))["terminals"]
        except (ValueError, KeyError, subprocess.TimeoutExpired):
            return OFFLINE(self.label)
        # hc reports status as a string ("working", "blocked", "done",
        # "idle", "error"); older builds wrapped it as {"state": ...}.
        states = [
            st.get("state") if isinstance(st, dict) else st
            for st in (t.get("status") for t in terms)
            if st
        ]
        if not states:
            return Face(G_ROBOT, "Factory", fg=SUBTEXT)
        n = lambda st: sum(1 for x in states if x == st)
        sub = f"{n('working')}/{len(states)}"
        if n("blocked"):
            return Face(G_ROBOT, f"{n('blocked')} waiting", fg=BASE, bg=PEACH, sub=sub)
        if n("error"):
            return Face(G_ROBOT, f"{n('error')} error", fg=BASE, bg=RED, sub=sub)
        if n("working"):
            return Face(G_ROBOT, f"{n('working')} working", fg=BASE, bg=BLUE, sub=sub)
        return Face(G_ROBOT, f"{len(states)} idle", fg=TEXT, sub=sub)

    def press(self):
        clients = json.loads(hyprctl("clients", "-j") or "[]")
        for c in clients:
            if c.get("class") == self.window_class:
                hyprctl("dispatch", "focuswindow", f"address:{c['address']}")
                return
        # Same as SUPER+SHIFT+Return in hypr/hyprland.conf.
        hypr_exec(f"ghostty --class={self.window_class} -e herdr-select --app=rodeo")


class Deck:
    def __init__(self, deck, keys, fonts, brightness):
        self.deck = deck
        self.keys = keys
        self.fonts = fonts
        self.shown = [None] * len(keys)
        self.down_at = {}
        self.stop = threading.Event()

        deck.open()
        deck.reset()
        deck.set_brightness(brightness)
        deck.set_key_callback(self.on_key)
        log.info("opened %s (%s), %d keys", deck.deck_type(), deck.get_serial_number(), deck.key_count())

    # Drawing

    def render(self, face):
        glyph, label, fg, bg, sub = face.t
        img = PILHelper.create_key_image(self.deck, background=bg)
        d = ImageDraw.Draw(img)
        w, h = img.size
        # Centre the icon on its ink, not its cell: Nerd Font icons are
        # wider than the monospace cell and overhang it on the right.
        l, t, r, b = d.textbbox((0, 0), glyph, font=self.fonts["glyph"])
        cx = l + (r - l) * OPTICAL_X.get(glyph, 0.5)
        d.text((w / 2 - cx, h * 0.40 - (t + b) / 2), glyph, font=self.fonts["glyph"], fill=fg)
        d.text((w / 2, h * 0.78), label, font=self.fonts["label"], fill=fg, anchor="mm")
        if sub:
            d.text((w - 4, 3), sub, font=self.fonts["sub"], fill=fg, anchor="ra")
        return PILHelper.to_native_key_format(self.deck, img)

    def refresh(self, i):
        face = self.keys[i].face()
        if face != self.shown[i]:
            image = self.render(face)
            with self.deck:
                self.deck.set_key_image(i, image)
            self.shown[i] = face

    # Input

    def on_key(self, deck, i, pressed):
        if i >= len(self.keys):
            return
        if pressed:
            timer = threading.Timer(HOLD_S, self.fire, (i, "hold"))
            self.down_at[i] = (time.monotonic(), timer)
            timer.start()
        elif i in self.down_at:
            _, timer = self.down_at.pop(i)
            if timer.is_alive():
                timer.cancel()
                threading.Thread(target=self.fire, args=(i, "press"), daemon=True).start()

    def fire(self, i, what):
        key = self.keys[i]
        try:
            getattr(key, what)()
        except Exception:
            log.exception("%s %s failed", key.label, what)
        # Devices take a moment to report the new state.
        time.sleep(0.15)
        try:
            self.refresh(i)
        except Exception:
            log.exception("refresh %d failed", i)

    # Polling

    def poll(self, i):
        while not self.stop.is_set():
            try:
                self.refresh(i)
            except Exception:
                log.exception("refresh %d failed", i)
            self.stop.wait(POLL_S)

    def run(self):
        for i in range(len(self.keys)):
            threading.Thread(target=self.poll, args=(i,), daemon=True).start()
        while self.deck.connected():
            time.sleep(1)
        log.warning("deck disconnected")
        self.stop.set()
        try:
            self.deck.close()
        except Exception:
            pass


def main():
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    with open(sys.argv[1]) as f:
        cfg = json.load(f)

    keys = [
        ShellyRGBW(cfg["officeLight"], "Office"),
        ElgatoLight(cfg["keyLight"], "Key Light"),
        MicMute(),
        MeetingRecord(),
        Dictation(),
        Factory(),
    ]
    fonts = {
        "glyph": ImageFont.truetype(cfg["fontRegular"], 34),
        "label": ImageFont.truetype(cfg["fontBold"], 12),
        "sub": ImageFont.truetype(cfg["fontBold"], 11),
    }

    while True:
        decks = [d for d in DeviceManager().enumerate() if d.is_visual()]
        if not decks:
            time.sleep(2)
            continue
        try:
            Deck(decks[0], keys, fonts, cfg["brightness"]).run()
        except Exception:
            log.exception("deck error; reopening")
        time.sleep(2)


if __name__ == "__main__":
    main()
