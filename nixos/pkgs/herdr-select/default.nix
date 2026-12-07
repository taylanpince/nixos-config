{
  lib,
  buildGoModule,
  fetchFromGitHub,
  gitMinimal,
  bash,
}:
# herdr-select: a session picker for herdr-core. Lists hc sessions (running or
# stopped), creates, stops or deletes them, and opens the chosen one in a
# client: `herdr-select --app=rodeo`. Factory runs one team per hc session,
# so this is the front door (SUPER+SHIFT+Return in hypr/hyprland.conf).
#
# Not in nixpkgs. Upstream has a flake, but taking it as an input would add a
# third nixpkgs; this mirrors its package instead. go.mod wants Go >= 1.27.3,
# so call it with pkgsLlm.callPackage.
#
# Bump procedure: set `version` (upstream's VERSION file) and `rev`, and
# update `hash`; take `vendorHash` from upstream's flake.nix.
buildGoModule (finalAttrs: {
  pname = "herdr-select";
  version = "0.3.2";

  src = fetchFromGitHub {
    owner = "pkieltyka";
    repo = "herdr-select";
    rev = "4740855a0adee77f3cb4d135484994c574383336";
    hash = "sha256-YFu2/NqyNQz1j6aP7O8ovANTKEMzf7eFsYPIDVAhdC8=";
  };

  vendorHash = "sha256-9lANZ2fHemeABVJPxJ3sgOFvHzHpfMUigQIjzIT33SQ=";

  subPackages = [ "cmd/herdr-select" ];

  env = {
    CGO_ENABLED = "0";
    GOTOOLCHAIN = "local";
  };

  ldflags = [
    "-s"
    "-w"
    "-X main.version=v${finalAttrs.version}+${builtins.substring 0 6 finalAttrs.src.rev}"
  ];

  # Upstream's checkPhase: the full test suite, with git and bash.
  nativeCheckInputs = [ gitMinimal bash ];
  checkPhase = ''
    runHook preCheck
    export GOFLAGS=''${GOFLAGS//-trimpath/}
    go test ./...
    runHook postCheck
  '';

  meta = {
    description = "Terminal session picker for herdr and herdr-core";
    homepage = "https://github.com/pkieltyka/herdr-select";
    license = lib.licenses.mit;
    mainProgram = "herdr-select";
    platforms = [ "x86_64-linux" ];
  };
})
