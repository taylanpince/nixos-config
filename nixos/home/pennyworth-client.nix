{ pkgs, ... }:

# The laptop once Pennyworth runs on its server (Ubuntu, D-84): the board and Paperclip
# stay at 127.0.0.1:3120 and :3100 here through an SSH tunnel over the tailnet, so the
# laptop-only parts of the board (pairing, Connect) and `todo` work as before. The tunnel key
# can forward those two ports and nothing else (see the server's authorized_keys).
{
  systemd.user.services.pennyworth-tunnel = {
    Unit = {
      Description = "Pennyworth board and Paperclip from the server, on loopback";
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = builtins.concatStringsSep " " [
        "${pkgs.openssh}/bin/ssh -N -T"
        "-i %h/.ssh/pennyworth_tunnel -o IdentitiesOnly=yes"
        "-o ExitOnForwardFailure=yes -o ServerAliveInterval=15 -o ServerAliveCountMax=3"
        "-L 127.0.0.1:3120:127.0.0.1:3120 -L 127.0.0.1:3100:127.0.0.1:3100"
        "taylan@pennyworth"
      ];
      Restart = "always";
      RestartSec = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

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
      addresses = [ "tcp://pennyworth:22000" ];
    };
    settings.folders.pennyworth-transcripts = {
      path = "/home/taylan/Documents/transcripts";
      devices = [ "pennyworth" ];
    };
  };
}
