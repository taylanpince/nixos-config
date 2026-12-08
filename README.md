# NixOS Configuration

A complete NixOS setup with Hyprland window manager, configured to be an easy switch from a macOS setup.

## Overview

This configuration includes:
- **NixOS 25.11** with latest kernel
- **Hyprland** Wayland compositor with custom keybindings
- **ReGreet** login manager with Cage and custom styling
- **Waybar** status bar with custom modules and theme switching
- **Kitty** terminal with Solarized Dark theme
- **Starship** prompt with Solarized palette
- Development tools and utilities

![Screenshot](images/screenshot2.1400.webp)
![Screenshot](images/screenshot.1400.webp)

## System Configuration

### Core Features
- Latest Linux kernel
- NetworkManager for networking (WiFi power saving disabled)
- PipeWire for audio with WirePlumber session management
- 1Password integration with fingerprint authentication support
- Touchpad support with natural scrolling
- US keyboard layout with Alt/Win swap
- ReGreet login manager with Cage and custom theming
- Power profiles daemon for performance management
- Fingerprint authentication support
- Thunderbolt support
- BIOS/firmware updates via fwupd
- Docker containerization support

### Installed Packages
- **Development**: git, curl, vim, wget, nodejs_22, pnpm, opencode, docker, docker-compose, postgresql, gcc, clang, cmake, ninja, go, gopls, delve, python3, yarn, lazygit, gitui, gh, mkcert, nssTools
- **Terminal**: kitty, starship, bash-completion, fzf, ripgrep, bat, eza, fd, zoxide, jq, jless, yazi
- **Desktop**: waybar, dunst, wl-clipboard, grim, slurp, rofi, wofi, wlogout, brightnessctl, wob, polkit_gnome
- **System**: pavucontrol, pulseaudio, networkmanagerapplet, wireplumber, blueman, fwupd, bolt, fprintd, power-profiles-daemon
- **Browser**: Brave
- **Security**: hyprlock, hypridle
- **Media**: mpv, ffmpeg-full, celluloid, gthumb, imagemagick
- **Screen Recording**: grim, slurp, swappy, satty, wf-recorder
- **Image Tools**: imagemagick, oxipng, pngquant, libwebp
- **Applications**: slack, obsidian, code-cursor, brave
- **Authentication**: 1Password CLI + GUI with fingerprint support

### Fonts
- Inter (UI font)
- JetBrains Mono Nerd Font (terminal)

## Directory Structure

```
config/
├── nixos/
│   ├── configuration.nix          # Main system configuration
│   ├── hardware-configuration.nix # Hardware-specific settings
│   └── greetd/                    # ReGreet login manager configs
│       ├── regreet.toml           # Login manager settings
│       ├── regreet.css            # Custom styling
│       └── background.png         # Login background
├── hypr/
│   ├── hyprland.conf              # Hyprland window manager config
│   ├── hypridle.conf              # Idle management
│   └── mocha.conf                 # Catppuccin Mocha color scheme
├── waybar/
│   ├── config                     # Waybar configuration
│   ├── style.css                  # Waybar styling
│   ├── style-light.css            # Light theme variant
│   ├── style-dark.css             # Dark theme variant
│   └── scripts/                   # Custom scripts (volume, mic, calendar, bluetooth, brightness, theme)
├── kitty/
│   └── kitty.conf                 # Terminal emulator config
├── starship/
│   └── starship.toml              # Shell prompt configuration
├── rofi/
│   ├── config.rasi                # Rofi theming
│   └── themes/                    # Custom themes
├── wofi/
│   └── style.css                  # Wofi styling
├── wlogout/
│   └── layout                     # Logout screen layout
├── wob/
│   └── wob.ini                    # On-screen display configuration
├── mpv/
│   └── mpv.conf                   # Media player config
├── scripts/
│   ├── record-screen.sh           # Screen recording
│   ├── set-random-wallpaper.sh    # Wallpaper management
│   ├── toggle-terminal.sh         # Terminal toggle script
│   ├── osd-brightness.sh          # Brightness OSD
│   ├── osd-volume.sh              # Volume OSD
│   └── convert-webp.sh            # WebP conversion utility
├── systemd/
│   └── user/                      # User services
│       ├── waybar.service         # Waybar systemd service
│       └── polkit-gnome-agent.service  # Authentication agent
├── bashrc                         # Shell configuration
└── inputrc                        # Input configuration
```

## Installation

### Prerequisites
- NixOS installation media
- Target system with UEFI boot support

### Setup Steps

1. **Clone this repository:**
   ```bash
   git clone <repository-url> /mnt/etc/nixos/config
   ```

2. **Generate hardware configuration:**
   ```bash
   nixos-generate-config --root /mnt
   ```

3. **Copy configuration:**
   ```bash
   cp /mnt/etc/nixos/config/nixos/configuration.nix /mnt/etc/nixos/
   cp /mnt/etc/nixos/config/nixos/hardware-configuration.nix /mnt/etc/nixos/
   ```

4. **Install NixOS:**
   ```bash
   nixos-install
   ```

5. **Reboot and setup user configs:**
   ```bash
   # After reboot, create symlinks to dotfiles in home directory
   ln -s /etc/nixos/config/hypr ~/.config/hypr
   ln -s /etc/nixos/config/waybar ~/.config/waybar
   ln -s /etc/nixos/config/kitty ~/.config/kitty
   ln -s /etc/nixos/config/starship ~/.config/starship
   ln -s /etc/nixos/config/rofi ~/.config/rofi
   ln -s /etc/nixos/config/wofi ~/.config/wofi
   ln -s /etc/nixos/config/wlogout ~/.config/wlogout
   ln -s /etc/nixos/config/mpv ~/.config/mpv
   ln -s /etc/nixos/config/scripts ~/scripts
   ln -s /etc/nixos/config/bashrc ~/.bashrc
   ln -s /etc/nixos/config/inputrc ~/.inputrc
   ```

## Configuration Details

### Hyprland
- **Mod key**: SUPER (Windows key)
- **Keybindings**:
  - `SUPER + ENTER`: Launch Kitty
  - `SUPER + W`: Close window
  - `SUPER + F`: Fullscreen
  - `SUPER + L`: Lock screen
  - `SUPER + SHIFT + L`: Suspend
  - `SUPER + H/J/K/L`: Navigate windows
  - `SUPER + SHIFT + H/J/K/L`: Move windows
  - `SUPER + 1-9`: Switch workspaces
  - `SUPER + SHIFT + 1-9`: Move to workspace
  - `SUPER + SPACE`: Application launcher (Rofi)
  - `SUPER + TAB`: Window switcher
  - `SUPER + S`: Screenshot (area selection)
  - `SUPER + SHIFT + S`: Screen recording
  - `SUPER + ALT + S`: Screenshot annotation (Satty)
- **Multi-monitor**: LG UltraFine 5K driven as dual tiles with per-screen persistent workspaces and paired switching

### Waybar Modules
- **Workspaces**: Hyprland workspace indicators with auto-switching
- **Clock**: Date/time with calendar popup
- **Volume**: Audio control with scroll adjustment and OSD (wob)
- **Microphone**: Mic toggle
- **Network**: WiFi/Ethernet status
- **Bluetooth**: Device connection management
- **Brightness**: Display brightness control with OSD (wob)
- **Battery**: Power status and remaining time
- **Tray**: System tray icons
- **Theme Switcher**: Toggle between light/dark themes

### Terminal (Kitty)
- **Font**: JetBrains Mono Nerd Font (13pt)
- **Theme**: Solarized Dark
- **Features**: Ligatures enabled, custom padding

### Shell (Bash + Starship)
- **Enhancements**: zoxide for smart navigation, fzf for fuzzy search, yazi file manager
- **Aliases**: `ls` uses eza with git info, `dv` for development directory
- **History**: Large history with deduplication
- **Prompt**: Starship with Solarized Dark palette
- **Development**: Docker, Go, Python, Node.js tooling pre-configured
- **Git**: lazygit (TUI), gitui (TUI), GitHub CLI (gh)
- **Code Quality**: golangci-lint, delve debugger, comprehensive tooling

## Customization

### Adding Packages
Edit `nixos/configuration.nix` and add packages to the `environment.systemPackages` list:

```nix
environment.systemPackages = with pkgs; [
  # existing packages...
  new-package
];
```

### Modifying Hyprland
Edit `hypr/hyprland.conf` for keybindings, layouts, and rules.

### Theming
- **Colors**: Edit `hypr/mocha.conf` for Catppuccin colors
- **Waybar**: Modify `waybar/style.css` for bar styling; toggle light/dark with `SUPER + SHIFT + T`
- **Rofi**: Update `rofi/themes/solarized-dark.rasi`
- **Wallpapers**: Use `scripts/set-random-wallpaper.sh` for random wallpaper selection

## Maintenance

### Update System
```bash
sudo nixos-rebuild switch
```

### Clean Old Generations
```bash
sudo nix-collect-garbage -d
```

### Search Packages
```bash
nix search <package-name>
```

## Primary Features

### Media & Image Processing
- **ImageMagick**: Comprehensive image manipulation toolkit
- **OxiPNG**: Advanced PNG optimization
- **pngquant**: PNG color quantization and compression
- **libwebp**: WebP image format support
- **FFmpeg**: Complete multimedia processing suite

### Applications
- **Slack**: Workspace management (locked to workspace 3)
- **Obsidian**: Note-taking and knowledge management
- **Cursor**: AI-powered code editor
- **Brave**: Privacy-focused web browser
- **gThumb**: Image viewer and editor
- **MPV**: Hardware-accelerated video playback with Celluloid frontend
- **Yazi**: Terminal file manager with image preview support

### Screen Recording & Annotation
- **wf-recorder**: Screen recording with audio
- **Satty**: Screenshot annotation tool
- **Swappy**: Image editing for screenshots
- **OSD Support**: wob for volume/brightness visual feedback

### Security & Authentication
- **1Password**: CLI and GUI integration with biometric unlock
- **Fingerprint Authentication**: fprintd for sudo and polkit authentication
- **Polkit Agent**: GNOME polkit agent for GUI authorization dialogs
- **Secure Boot**: UEFI boot with systemd-boot

### System Enhancements
- **Multi-monitor support**: Auto workspace switching with display hotplug detection
- **Login Manager**: ReGreet with custom theming and background
- **BIOS updates**: fwupd integration for system firmware
- **Docker**: Container support with docker-compose, lazydocker TUI
- **PostgreSQL**: Database server for development
- **Bluetooth**: Full device management with Blueman
- **wlogout**: Modern logout/power menu
- **Fingerprint Auth**: fprintd integration for sudo/polkit authentication
- **Power Management**: power-profiles-daemon for performance scaling

### Scripts
- **record-screen.sh**: Screen recording with audio
- **set-random-wallpaper.sh**: Wallpaper rotation
- **toggle-terminal.sh**: Terminal visibility toggle
- **osd-brightness.sh**: Brightness on-screen display
- **osd-volume.sh**: Volume on-screen display
- **convert-webp.sh**: WebP image conversion utility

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

## License

This configuration is provided as-is. Feel free to adapt it to your needs.
