{ config, pkgs, pkgsLlm, ... }:

# Local coding-agent "software factory": herdr-core (`hc`) keeps the agent
# terminals alive, Rodeo (pkieltyka's fork) is its TUI, herdr-select picks
# the session, Factory v2 runs Claude Code + Codex teams in hc panes, and the
# phone (Heeler / Herdr Mobile) attaches over SSH (modules/ssh.nix).
# herdr-core and the AI CLIs come from the nixpkgs-llm pin.
let
  # Both need toolchains newer than the system pin (Rust 1.99, Go 1.27.3).
  rodeo = pkgsLlm.callPackage ../pkgs/rodeo { };
  herdr-select = pkgsLlm.callPackage ../pkgs/herdr-select { };
  factorySkill = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/development/factory/skill";
in
{
  # These must be on the LOGIN PATH, not only in the `llm` devshell: whatever
  # starts a stopped hc core (a reboot, or the phone connecting first) hands
  # its PATH to every pane, and only the shell that starts the core adds its
  # extra directories. Factory also needs python3 >= 3.11, git (system
  # profile) and Heeler's Host Helper needs node >= 20.
  home.packages = [
    pkgsLlm.herdr-core
    rodeo
    herdr-select
    pkgsLlm.claude-code
    pkgsLlm.codex
    pkgs.python3
    pkgs.nodejs_24
  ];

  # hc only ever reads this file (its Config is deserialize-only), so a
  # read-only store symlink is fine. Factory wants draft_wait >= 600.
  # No update setting: hc never checks for updates on its own, and we never
  # run `hc update` -- upgrades come from bumping nixpkgs-llm.
  xdg.configFile."herdr-core/config.toml".text = ''
    draft_wait = 600
  '';

  # Factory v2 skill (`/factory` in Claude Code, `$factory` in Codex), not
  # vendored: it changes daily. Both links point at the live clone, so
  # `git pull` there updates it without a rebuild. Clone once:
  #   git clone https://github.com/pkieltyka/factory ~/development/factory
  home.file.".claude/skills/factory".source = factorySkill;
  home.file.".agents/skills/factory".source = factorySkill;
}
