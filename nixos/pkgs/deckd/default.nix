{ lib, python3, makeWrapper, runCommand, pulseaudio }:

# deckd: the Stream Deck daemon (deckd.py). Run by nixos/home/streamdeck.nix;
# the udev rule that lets it open the deck is in nixos/modules/streamdeck.nix.
# hc, voxtype and hyprctl come from the user session's PATH, so they match
# the running core, daemon and compositor.
let
  python = python3.withPackages (ps: [ ps.streamdeck ps.pillow ]);
in
runCommand "deckd" { nativeBuildInputs = [ makeWrapper ]; meta.mainProgram = "deckd"; } ''
  install -Dm644 ${./deckd.py} $out/share/deckd/deckd.py
  makeWrapper ${python}/bin/python3 $out/bin/deckd \
    --add-flags $out/share/deckd/deckd.py \
    --prefix PATH : ${lib.makeBinPath [ pulseaudio ]}
''
