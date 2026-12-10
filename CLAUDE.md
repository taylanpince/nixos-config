# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a NixOS dotfiles configuration repository for a development workstation running Hyprland (Wayland compositor). The system uses NixOS flakes for declarative, reproducible configuration.

**Hostname:** bloomware
**System:** NixOS 26.05 (nixos-unstable channel; `stateVersion` stays 25.11)
**Desktop:** Hyprland + Waybar + Kitty terminal

## Common Commands

### System Rebuild
```bash
sudo nixos-rebuild switch              # Apply configuration changes
sudo nixos-rebuild switch --flake .    # Apply using flake (from nixos/ dir)
```

### Development Shells
```bash
nix develop .#go        # Go development environment
nix develop .#python    # Python development environment
nix develop .#node      # Node.js development environment
nix develop .#pulumi    # Pulumi development environment
```

### Package Management
```bash
nix search nixpkgs <package>    # Search for packages
sudo nix-collect-garbage -d     # Clean old generations
```

## Architecture

### NixOS Configuration (nixos/)
- `flake.nix` - Flake definition with nixosConfigurations.bloomware and devShells
- `configuration.nix` - Main system config (imports hardware, falcon, kolide modules)
- `falcon.nix` - CrowdStrike Falcon sensor with FHS wrapper
- `kolide.nix` - Kolide compliance agent with dpkg status shim
- `shells/*.nix` - Development shell definitions (go, python, node, pulumi)
- `modules/ssh.nix`, `home/agents.nix`, `pkgs/rodeo`, `pkgs/herdr-select` - Agent factory (see below)
- `home/streamdeck.nix`, `pkgs/deckd`, `modules/streamdeck.nix` - Stream Deck Mini daemon (office Shelly light, Key Light, mic mute, meeting recording, voxtype dictation, Factory agents); key layout and actions are in `pkgs/deckd/deckd.py`, device hosts in `home/streamdeck.nix`, logs via `journalctl --user -u deckd`

### Desktop Environment
- `hypr/hyprland.conf` - Window manager keybindings, layouts, rules
- `hypr/mocha.conf` - Catppuccin Mocha color scheme
- `waybar/` - Status bar with config variants for single/dual display
- `waybar/scripts/` - Custom modules (volume, brightness, bluetooth, theme, etc.)

### User Services (systemd/user/)
- `waybar.service` - Status bar daemon
- `polkit-gnome-agent.service` - Authentication agent for GUI dialogs

### Helper Scripts (scripts/)
Key scripts for desktop functionality:
- `window-switcher.sh` - Advanced window switcher with MRU tracking
- `osd-volume.sh`, `osd-brightness.sh` - Visual feedback via wob

## Key Patterns

### Dotfile Management
Dotfiles reach `~/.config` two different ways. Know which, because it
determines how an edit goes live. (The repo lives at `~/config`; `/etc/nixos`
→ `~/config/nixos`.)

**Declarative via home-manager (needs a rebuild).** `nixos/home/taylan.nix`
copies these into the Nix store with `xdg.configFile.<name>.source = ../../<name>`:
`hypr`, `wlogout`, `mpv`, `nvim`, `scripts`, `pnpm`, `starship`. The resulting
`~/.config/<name>` is a **read-only Nix-store symlink, not the repo file** —
editing the repo does nothing until you rebuild:
```bash
sudo nixos-rebuild switch --flake ./nixos#bloomware   # from repo root
```
For Hyprland changes, follow with `hyprctl reload`. (`hyprctl reload` on its
own re-reads the *old* Nix-store copy, so it can't pick up an unbuilt edit.)

**Directly symlinked (live immediately).** These are excluded from home-manager
and symlinked straight to the repo, so edits apply on the next app restart with
no rebuild: `waybar`, `kitty`, `ghostty`, `wofi`, `rofi`, `wob`, `swaync`. One-time setup:
```bash
for a in waybar kitty ghostty wofi rofi wob swaync; do ln -sfn ~/config/$a ~/.config/$a; done
```

### Adding System Packages
Edit `nixos/configuration.nix`, add to `environment.systemPackages`:
```nix
environment.systemPackages = with pkgs; [
  # add packages here
];
```

### Modifying Keybindings
Edit `hypr/hyprland.conf` - uses SUPER as mod key, vim-style navigation (H/J/K/L).
`hypr` is declaratively managed, so apply changes with a rebuild + `hyprctl reload`
(see Dotfile Management) — editing the file alone won't take effect.

### Enterprise Security
CrowdStrike and Kolide require manual setup steps documented in `KOLIDE.md`. The dpkg status shim in `kolide.nix` satisfies Kolide's package-based compliance checks on NixOS.

## Agent factory

A local coding-agent "software factory", driven from a TUI and reachable from
the phone.

**What's installed** (`nixos/home/agents.nix`, on the login PATH):
- `hc` (herdr-core), `claude` (claude-code) and `codex`, from the
  `nixpkgs-llm` pin;
- `rodeo`, the TUI for `hc`: Peter Kieltyka's fork (the one Factory's docs
  link to), built from a pinned commit in `nixos/pkgs/rodeo`;
- `herdr-select`, a picker for `hc` sessions that opens the chosen one in
  rodeo (`nixos/pkgs/herdr-select`);
- `python3` and `node` (24) from the system pin, for Factory and Heeler's
  Host Helper.
- `penny`, Pennyworth's board from the command line, built from a pinned
  Pennyworth commit in `nixos/pkgs/penny` and installed by
  `nixos/home/pennyworth-client.nix`.

They must be on the login PATH, not only in the `llm` devshell: panes inherit
the PATH of whatever starts the `hc` core (a reboot, or the phone connecting
first). `~/.config/herdr-core/config.toml` is managed (`draft_wait = 600`).
`users.users.taylan.linger` keeps the core and Host Helper running after
logout. The Factory v2 skill is a live clone at `~/development/factory`.
`~/.claude/skills/factory` and `~/.agents/skills/factory` link to its
`skill/`, so `git pull` there updates it without a rebuild.

**Pennyworth's board from agents.** The `penny` skill
(`nixos/pkgs/penny/SKILL.md`, linked into `~/.claude/skills/penny` and
`~/.agents/skills/penny`) tells Claude Code and Codex sessions how to read the
board and keep their tasks up to date. What they write is marked as a local
agent's on the board, never as your word. Sign each machine in once with
`penny login https://pennyworth.taila10490.ts.net` and approve the code on the
board (Settings, then Command line, lists and removes sign-ins). The token is
kept in `~/.config/penny/config.json`. Agents never sign in themselves: if
`penny whoami` says it isn't signed in, they ask you.

**Using it.** SUPER+SHIFT+Return opens herdr-select in Ghostty. Pick or
create a session (Factory runs one team per session) and it opens in rodeo.
In the first pane, cd to the project, start `claude`, then run
`/factory setup` once and `/factory up`. Detach rodeo with `ctrl+b` then `q`;
the team keeps running in `hc`.

**Upgrading.** Never use `hc update`; upgrades come from the flake:
- `hc`, claude-code, codex and opencode: `nix flake update nixpkgs-llm` (in
  `nixos/`). Check that the opencode override in `nixos/shells/llm.nix`
  still builds.
- Rodeo and herdr-select: build from source with `pkgsLlm` (they need newer
  Rust and Go than the system pin). Bump the pinned commit and hashes as
  described at the top of each `default.nix`.
- Factory: `git pull` in `~/development/factory`.
- penny: set `rev` and `hash` in `nixos/pkgs/penny/default.nix` to a newer
  Pennyworth master commit (the command is in that file), then `make switch`.
  The skill is in the same folder; keep it in step with `penny --help`.

**SSH exposure** (`nixos/modules/ssh.nix`). OpenSSH listens only on this
laptop's tailnet address, accepts keys only (`~/.ssh/authorized_keys`, where
Heeler's pairing writes), and allows only `taylan` from the phone's tailnet
address. Port 22 on `tailscale0` from any other source is dropped in the
iptables `raw` table. A rule in `nixos-fw` would never fire, because
tailscaled's `ts-input` chain accepts tailnet traffic first. The tailnet
policy in the Tailscale admin console also limits port 22 to the phone. Both
IPs in `ssh.nix` need updating if either device rejoins the tailnet.
