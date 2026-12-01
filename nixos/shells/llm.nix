{ pkgs, pkgsLlm }:

let
  agent-deck = pkgs.stdenv.mkDerivation rec {
    pname = "agent-deck";
    version = "1.16.16";

    src = pkgs.fetchurl {
      url = "https://github.com/asheshgoplani/agent-deck/releases/download/v${version}/agent-deck_${version}_linux_amd64.tar.gz";
      sha256 = "0mp1xkzay18si7xgydk4s9mhlfxbslcmvisxhc0l04lgcpwsjiq2";
    };

    sourceRoot = ".";

    installPhase = ''
      install -Dm755 agent-deck $out/bin/agent-deck
    '';

    meta = {
      description = "Mission control TUI for AI coding agents";
      homepage = "https://github.com/asheshgoplani/agent-deck";
      license = pkgs.lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
    };
  };

  # nixpkgs-llm lags upstream opencode; bump version + both hashes here.
  # To get the node_modules hash, set it to lib.fakeHash and build.
  opencode = pkgsLlm.opencode.overrideAttrs (final: prev: {
    version = "2.4.3";
    src = pkgsLlm.fetchFromGitHub {
      owner = "anomalyco";
      repo = "opencode";
      tag = "v${final.version}";
      hash = "sha256-pNxwS2rlG+P3513tUl2XojZBLzbMfaO3gr/EkgYZgfA=";
    };
    # node_modules already follows version/src (it's built from finalAttrs).
    node_modules = prev.node_modules.overrideAttrs {
      outputHash = "sha256-8o8VzhRp/9hHY9ShXYNgC2LenEYvMNPYxrk9yofxYOU=";
    };
  });
in
{
  llm = pkgs.mkShell {
    name = "llm";
    packages = [
      pkgs.nodejs_24
      # AI CLIs come from pkgsLlm (independent nixpkgs pin — see flake.nix)
      pkgsLlm.claude-code
      pkgsLlm.codex
      opencode
      agent-deck
      # Pennyworth runs every agent under bwrap, to hide the gcloud sign-ins from it.
      pkgs.bubblewrap
    ];
  };
}
