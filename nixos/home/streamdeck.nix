{ pkgs, ... }:

# Stream Deck Mini on the office desk, driven by deckd (pkgs/deckd).
#
#   [ Office light ] [ Key Light ] [ Mic     ]
#   [ Meeting rec  ] [ Dictation ] [ Factory ]
#
# Tap toggles. Hold steps brightness on the two lights. Meeting rec and
# Dictation run the same commands as SUPER+ALT+C and SUPER+C. Factory shows
# hc agents (peach = one is waiting on you) and focuses the rodeo window. Keys poll their
# state, so changes made elsewhere (wall buttons, apps, waybar) show up.
# Lights are reached directly on the LAN (no cloud, no hub) by their mDNS
# names, which survive DHCP changes. The deck works only while this laptop
# is awake: it's a USB device with no logic of its own.
let
  deckd = pkgs.callPackage ../pkgs/deckd { };
  fonts = "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono";
  config = pkgs.writeText "deckd.json" (builtins.toJSON {
    # Shelly Plus RGBW PM driving the office main lights.
    officeLight = "shellyplusrgbwpm-3076f53a74fc.local";
    # Elgato Key Light Mini on top of the display (the meeting light).
    keyLight = "elgato-key-light-mini-cea2.local";
    brightness = 60;
    fontRegular = "${fonts}/JetBrainsMonoNerdFont-Regular.ttf";
    fontBold = "${fonts}/JetBrainsMonoNerdFont-Bold.ttf";
  });
in
{
  home.packages = [ deckd ];

  systemd.user.services.deckd = {
    Unit = {
      Description = "Stream Deck daemon";
      After = [ "pipewire-pulse.service" ];
    };
    Service = {
      ExecStart = "${deckd}/bin/deckd ${config}";
      Restart = "always";
      RestartSec = 3;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
