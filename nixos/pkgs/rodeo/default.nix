{
  lib,
  stdenvNoCC,
  fetchurl,
}:
# Rodeo: keyboard-first TUI for herdr-core (`hc`). Not in nixpkgs; we install
# the static musl release binary, so there is nothing to patch or build.
#
# Bump procedure: change `version`, then take the new hash from the release's
# published rodeo-x86_64-unknown-linux-musl.tar.gz.sha256 (convert the hex with
# `nix hash convert --hash-algo sha256 <hex>`).
stdenvNoCC.mkDerivation rec {
  pname = "rodeo";
  version = "0.2.1";

  src = fetchurl {
    url = "https://github.com/lukeed/rodeo/releases/download/v${version}/rodeo-x86_64-unknown-linux-musl.tar.gz";
    hash = "sha256-0r7u6VCW4N8f9w5BbjIY+Xh8olC8hmunHAH/yBxYNco=";
  };

  # The tarball holds a single `rodeo` binary at its root.
  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 rodeo $out/bin/rodeo
    runHook postInstall
  '';

  meta = {
    description = "Keyboard-first TUI for herdr-core";
    homepage = "https://github.com/lukeed/rodeo";
    license = lib.licenses.mit;
    mainProgram = "rodeo";
    platforms = [ "x86_64-linux" ];
  };
}
