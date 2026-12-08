{ pkgs, ... }:

# The laptop once Pennyworth runs on its server (Ubuntu, D-84): a client like the phone. The
# board is https://pennyworth.taila10490.ts.net (its name is in modules/networking.nix).
let
  penny = pkgs.callPackage ../pkgs/penny { };
in
{
  # penny, the board from the command line (D-91), for local agents: on the login PATH like
  # the agent factory (agents.nix), so hc panes have it. Sign in once per machine with
  # `penny login https://pennyworth.taila10490.ts.net` and approve the code on the board.
  home.packages = [ penny ];

  # The skill that tells Claude Code (~/.claude) and Codex (~/.agents) sessions how to use it.
  home.file.".claude/skills/penny/SKILL.md".source = ../pkgs/penny/SKILL.md;
  home.file.".agents/skills/penny/SKILL.md".source = ../pkgs/penny/SKILL.md;

  # Transcripts recorded here go to the server; its renames and deleted audio come back.
  # Tailnet only: no relays, no global discovery. The server shares the folder back once it
  # knows this laptop's device ID (docs/deployment/server.md in the Pennyworth repo).
  services.syncthing = {
    enable = true;
    guiAddress = "127.0.0.1:8384";
    settings.options = {
      globalAnnounceEnabled = false;
      localAnnounceEnabled = false;
      relaysEnabled = false;
      natEnabled = false;
      urAccepted = -1;
    };
    settings.devices.pennyworth = {
      id = "ZS4LZUV-7B2KCKM-ZGPS5SY-W5S52DJ-2JYYUHP-R3PNKHW-M2UQKOP-LSURWAG";
      # Its tailnet address: WARP's DNS doesn't resolve tailnet names here.
      addresses = [ "tcp://100.87.71.107:22000" ];
    };
    settings.folders.pennyworth-transcripts = {
      path = "/home/taylan/Documents/transcripts";
      devices = [ "pennyworth" ];
    };
  };
}
