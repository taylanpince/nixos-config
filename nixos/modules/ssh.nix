{ ... }:

# OpenSSH for the phone (Heeler / Herdr Mobile) to reach hc on this laptop:
# the tailnet address only, public keys only, and only from the phone.
#
# The tailnet policy separately limits port 22 on this laptop to the phone.
# It lives in the Tailscale admin console, not in this repo.
#
# Not Tailscale SSH: Heeler's pairing refuses it (Tailscale SSH never reads
# ~/.ssh/authorized_keys, which is where Heeler writes its key).
let
  # This laptop's tailnet IPv4: `tailscale ip -4`.
  laptop = "100.77.78.97";
  # The phone's tailnet IPv4: its node (`hodor`) in `tailscale status`.
  # Update both if either device rejoins the tailnet.
  phone = "100.88.130.81";

  refuseSsh = "PREROUTING -i tailscale0 -p tcp --dport 22 ! -s ${phone} -j DROP";
in
{
  services.openssh = {
    enable = true;
    openFirewall = false;
    listenAddresses = [ { addr = laptop; port = 22; } ];
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AuthenticationMethods = "publickey";
      PermitRootLogin = "no";
      AllowUsers = [ "taylan@${phone}" ];
      MaxAuthTries = 3;
      X11Forwarding = false;
      AllowAgentForwarding = false;
      PermitTunnel = "no";
      GatewayPorts = "no";
      # Heeler needs exactly these: local Unix-socket forwards to hc's socket
      # (under /run/user/<uid>) and local TCP forwards for Port Preview.
      AllowTcpForwarding = "local";
      AllowStreamLocalForwarding = "local";
    };
  };

  # The tailnet address only exists once tailscaled brings tailscale0 up, so
  # binding it at boot (or across a tailscaled restart) would fail. Allow
  # binding an address the host doesn't have yet, and start sshd after
  # tailscaled anyway; the socket starts receiving once the address appears.
  boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;
  systemd.services.sshd = {
    after = [ "tailscaled.service" ];
    wants = [ "tailscaled.service" ];
  };

  # Refuse port 22 on tailscale0 from anyone but the phone. This can't live in
  # nixos-fw: tailscaled hooks `-j ts-input` in at the top of filter/INPUT
  # (and re-inserts it on every restart), and ts-input accepts everything on
  # tailscale0 before nixos-fw sees it. tailscaled never touches the raw
  # table, so a drop there runs first. Delete-then-insert keeps a firewall
  # reload from stacking duplicates (NixOS doesn't flush raw).
  networking.firewall.extraCommands = ''
    iptables -t raw -D ${refuseSsh} 2>/dev/null || true
    iptables -t raw -I ${refuseSsh}
  '';
  networking.firewall.extraStopCommands = ''
    iptables -t raw -D ${refuseSsh} 2>/dev/null || true
  '';
}
