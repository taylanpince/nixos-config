{ pkgs, ... }:

# The Pennyworth host's user units: the runner, the hourly backup and the transcript watcher.
# The laptop's copy, until Pennyworth moves to its server; there the same units come from
# scripts/server/provision-ubuntu.sh in the Pennyworth repo. Never on both at once: two
# runners on one Paperclip race, and two installs break each other's rotating sign-ins.
{
  imports = [ ./pennyworth-transcripts.nix ];

  # Pennyworth: wake the Meeting Librarian when local transcripts change.
  # Sends a signed, content-free webhook to Paperclip (127.0.0.1:3100).
  services.pennyworth-transcripts = {
    enable = true;
    repoPath = "/home/taylan/development/pennyworth";
    transcriptsDir = "/home/taylan/Documents/transcripts";
    extraDirs = [ "/home/taylan/Documents/transcripts/1-1s" ];
  };

  # Pennyworth runner: coding jobs (Codex / OpenRouter) for Paperclip tasks labelled
  # "engineer". Runs as you in its own clones under ~/pennyworth; never pushes on its own.
  systemd.user.services.pennyworth-runner = {
    Unit = {
      Description = "Pennyworth runner (coding jobs for Paperclip tasks)";
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = "${pkgs.nodejs_24}/bin/node --disable-warning=ExperimentalWarning /home/taylan/development/pennyworth/services/runner/src/main.mjs";
      # git, gh, ssh and nix come from the system profile; codex/opencode/go/... from devshells.
      Environment = [ "PATH=/run/wrappers/bin:/etc/profiles/per-user/taylan/bin:/run/current-system/sw/bin" ];
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Pennyworth backups (D-58): an encrypted restic snapshot off the machine every hour
  # (tasks, board, agents' state). Repository and keys in ~/.config/pennyworth/backup/.
  systemd.user.services.pennyworth-backup = {
    Unit = {
      Description = "Pennyworth off-machine backup";
      After = [ "network-online.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "/home/taylan/development/pennyworth/scripts/backup.sh --offsite";
      # docker comes from the system profile.
      Environment = [ "PATH=${pkgs.lib.makeBinPath [ pkgs.restic pkgs.nodejs_24 pkgs.coreutils pkgs.gnutar pkgs.gzip pkgs.gnused pkgs.gnugrep pkgs.findutils pkgs.util-linux pkgs.git ]}:/run/current-system/sw/bin" ];
      Nice = 10;
      IOSchedulingClass = "idle";
    };
  };
  systemd.user.timers.pennyworth-backup = {
    Unit.Description = "Pennyworth off-machine backup, hourly";
    Timer = {
      OnCalendar = "hourly";
      RandomizedDelaySec = "5m";
      # Runs once on wake when the laptop slept through its hour.
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
