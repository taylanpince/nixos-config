{ ... }:

# Elgato Stream Deck (vendor 0fd9): let the logged-in user open it, so deckd
# (home/streamdeck.nix) runs without root. hidraw is what hidapi opens; the
# usb rule covers firmware tools.
{
  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="0fd9", TAG+="uaccess"
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0fd9", TAG+="uaccess"
  '';
}
