{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  makeWrapper,
  nodejs_24,
}:
# penny: Pennyworth's board from the command line (D-91 in the Pennyworth repo).
# One plain Node file with no dependencies; it signs in per machine with
# `penny login https://pennyworth.taila10490.ts.net` (approved on the board) and
# keeps its token in ~/.config/penny. The skill next to this file tells local
# agents how to use it.
#
# Bump procedure: set `rev` to a newer Pennyworth master commit and update
# `hash` (nix run nixpkgs#nix-prefetch-github -- taylanpince pennyworth --rev <rev>).
stdenvNoCC.mkDerivation {
  pname = "penny";
  version = "0.1.0-unstable-2026-12-08";

  src = fetchFromGitHub {
    owner = "taylanpince";
    repo = "pennyworth";
    rev = "5ea0eef12d26f29021e7d6b7aa1909bf980ee112";
    hash = "sha256-FUAtLSlxXQW/y5Xzd764KuA3/QR5+PcnJQEUxwbWcwI=";
  };

  nativeBuildInputs = [ makeWrapper ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm644 services/cli/penny.mjs $out/lib/penny/penny.mjs
    makeWrapper ${nodejs_24}/bin/node $out/bin/penny --add-flags $out/lib/penny/penny.mjs
    runHook postInstall
  '';

  meta = {
    description = "Pennyworth's board from the command line, for local agents";
    homepage = "https://github.com/taylanpince/pennyworth/tree/master/services/cli";
    mainProgram = "penny";
    platforms = lib.platforms.unix;
  };
}
