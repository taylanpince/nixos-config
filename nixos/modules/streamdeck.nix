{ pkgs, ... }:

# Elgato Stream Deck (vendor 0fd9): let the logged-in user open it, so deckd
# (home/streamdeck.nix) runs without root. hidapi-libusb opens the usb node;
# hidraw is covered too for other tools.
#
# Not services.udev.extraRules: that lands in 99-local.rules, and a uaccess
# tag only takes effect when set before 73-seat-late.rules applies the ACLs.
{
  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "streamdeck-udev-rules";
      destination = "/etc/udev/rules.d/70-streamdeck.rules";
      text = ''
        SUBSYSTEM=="usb", ATTR{idVendor}=="0fd9", TAG+="uaccess"
        SUBSYSTEM=="hidraw", ATTRS{idVendor}=="0fd9", TAG+="uaccess"
      '';
    })
  ];
}
