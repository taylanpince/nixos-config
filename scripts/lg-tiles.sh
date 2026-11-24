#!/usr/bin/env bash
# Work out which connector drives which half of the LG UltraFine 5K.
#
# The LG is two 2560x2880 tiles, but the DP-N connector names are handed out at
# enumeration time and can swap between plugs/boots (DP-7|DP-8 one day, DP-8|DP-7
# the next). Both tiles share one EDID description, so Hyprland and Waybar can't
# tell them apart by name. What does not change is the tile location stored in
# each EDID's DisplayID "Tiled Display Topology" block, so read that.
#
# The result goes to $STATE as Hyprland variables ($lgLeft / $lgRight), which
# hypr/hyprland.conf sources for its monitor, workspace and bind rules. Waybar
# (via `waybar`) and the other LG scripts (via `get`) read the same file.
#
# Usage:
#   lg-tiles.sh get       Print "<left> <right>" from the state file
#   lg-tiles.sh sync      Detect; if the mapping changed, rewrite the state file,
#                         reload Hyprland, re-home workspaces 1-8, restart Waybar
#   lg-tiles.sh watch     sync now, then again on every monitor hot-plug
#   lg-tiles.sh waybar    Run Waybar with the LG outputs filled in (systemd unit)
set -u

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/hypr/lg-tiles.conf"
DEFAULT_LEFT=DP-7 DEFAULT_RIGHT=DP-8

# Print the horizontal tile location (0 = left) from a connector's EDID, or
# nothing if it has no DisplayID tiled-topology block.
tile_hloc() {
  local edid b i tag len
  edid=$(ls /sys/class/drm/card*-"$1"/edid 2>/dev/null | head -n1)
  [ -n "$edid" ] || return 0
  local -a d
  read -r -a d <<<"$(od -An -v -tu1 "$edid" | tr -s ' \n' '  ')"
  # Extension blocks are 128 bytes; DisplayID ones start with tag 0x70.
  for ((b = 128; b + 128 <= ${#d[@]}; b += 128)); do
    [ "${d[b]}" = 112 ] || continue
    # Data blocks start after the 5-byte section header: tag, revision, length.
    for ((i = b + 5; i + 3 < b + 128; i += 3 + len)); do
      tag=${d[i]} len=${d[i + 2]}
      [ "$tag" = 0 ] && [ "$len" = 0 ] && break
      if [ "$tag" = 18 ] || [ "$tag" = 40 ]; then   # 0x12 (v1.3), 0x28 (v2)
        # Payload byte 2 bits 7:4 = h location low bits, byte 3 bits 3:2 = high.
        echo $(( (d[i + 5] >> 4) | ((d[i + 6] >> 2) & 3) << 4 ))
        return 0
      fi
    done
  done
}

# Print "<left> <right>" for the connected LG tiles, or nothing if both halves
# aren't present.
detect() {
  local left="" right="" name loc
  for name in $(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.width == 2560 and .height == 2880) | .name'); do
    loc=$(tile_hloc "$name")
    case "$loc" in
      0) left=$name ;;
      1) right=$name ;;
    esac
  done
  [ -n "$left" ] && [ -n "$right" ] && echo "$left $right"
}

get() {
  local left right
  left=$(awk '$1 == "$lgLeft" {print $3}' "$STATE" 2>/dev/null)
  right=$(awk '$1 == "$lgRight" {print $3}' "$STATE" 2>/dev/null)
  echo "${left:-$DEFAULT_LEFT} ${right:-$DEFAULT_RIGHT}"
}

sync() {
  local found left right ws
  found=$(detect)
  [ -n "$found" ] || return 0              # LG absent or half-connected: keep as is
  [ "$found" = "$(get)" ] && [ -f "$STATE" ] && return 0
  read -r left right <<<"$found"

  mkdir -p "$(dirname "$STATE")"
  printf '# Written by lg-tiles.sh from the LG EDID tile locations.\n$lgLeft = %s\n$lgRight = %s\n' \
    "$left" "$right" > "$STATE"

  # Reload picks up the new positions and rules (and its configreloaded event
  # makes wallpaper-hotplug.sh re-split the wallpaper). Existing workspaces stay
  # on whichever monitor they were on, so move the LG pages over explicitly.
  hyprctl reload >/dev/null
  sleep 0.5
  for ws in 1 3 5 7; do hyprctl dispatch moveworkspacetomonitor "$ws" "$left" >/dev/null; done
  for ws in 2 4 6 8; do hyprctl dispatch moveworkspacetomonitor "$ws" "$right" >/dev/null; done
  systemctl --user restart waybar.service >/dev/null 2>&1 || true
}

case "${1:-}" in
  get) get ;;
  sync) sync ;;
  watch)
    sync
    sock="${XDG_RUNTIME_DIR}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"
    socat -U - UNIX-CONNECT:"$sock" | while read -r line; do
      case "$line" in
        monitoradded*) sleep 1; sync ;;
      esac
    done ;;
  waybar)
    read -r left right <<<"$(get)"
    conf="${XDG_RUNTIME_DIR:-/tmp}/waybar-config"
    sed -e "s/@LG_LEFT@/$left/g" -e "s/@LG_RIGHT@/$right/g" \
      "${XDG_CONFIG_HOME:-$HOME/.config}/waybar/config" > "$conf"
    exec waybar -c "$conf" -s "${XDG_CONFIG_HOME:-$HOME/.config}/waybar/style.css" ;;
  *) echo "usage: $0 get|sync|watch|waybar" >&2; exit 2 ;;
esac
