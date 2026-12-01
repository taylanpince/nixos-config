{ pkgs, ... }:

{
  users.users.taylan = {
    isNormalUser = true;
    description = "Taylan Pince";
    extraGroups = [ "networkmanager" "wheel" "docker" "video" "nordvpn" ];
    # Keep the user manager running without a session, so the hc core and
    # Heeler's Host Helper (a systemd user service) survive logout.
    linger = true;
    packages = with pkgs; [
      # user-specific packages can go here
    ];
  };
}
