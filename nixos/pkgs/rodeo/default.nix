{
  lib,
  rustPlatform,
  fetchFromGitHub,
  callPackage,
  runCommand,
  zig_0_15,
  herdr-core,
  tmux,
  gitMinimal,
}:
# Rodeo: keyboard-first TUI for herdr-core (`hc`). Not in nixpkgs.
#
# We build Peter Kieltyka's fork (the one Factory's docs link to): upstream
# lukeed/rodeo 0.2.1 plus child terminals shown under their agent, copy
# terminal ID from the pane menu, the folder on unnamed tabs, and a fix for
# which tab gets focus after one closes. The fork has no releases, so this
# pins a commit and builds from source.
#
# Needs Rust >= 1.99 and Zig 0.15, so call it with pkgsLlm.callPackage.
#
# libghostty-vt-sys would `git clone` Ghostty during the build. Instead we
# hand it Ghostty at the exact commit it pins (GHOSTTY_COMMIT in the crate's
# build.rs) and Ghostty's Zig packages, prefetched from its own
# build.zig.zon.nix, so Zig resolves everything offline.
#
# Bump procedure: set `rev` to a new fork commit and update `hash` and
# `cargoHash` (set each to lib.fakeHash, build, take the "got:" hash). If the
# lockfile moves libghostty-vt-sys, update `ghosttySrc` to its new
# GHOSTTY_COMMIT as well.
let
  ghosttySrc = fetchFromGitHub {
    owner = "ghostty-org";
    repo = "ghostty";
    rev = "a887df42c56f6de86c0fe6da9c4eeca37931e083";
    hash = "sha256-1Zz65SCk3rkJ9+Q0MmyNOTNiDSLBRIHRd3IvFM4iNXw=";
  };

  # Copy-farm rather than symlinks: Zig computes relative paths lexically and
  # trips over symlinked package dirs (same workaround as nixpkgs'
  # libghostty-vt; https://codeberg.org/ziglang/zig/issues/32121).
  ghosttyZigDeps = callPackage "${ghosttySrc}/build.zig.zon.nix" {
    name = "ghostty-zig-deps";
    linkFarm =
      name: entries:
      runCommand name { } ''
        mkdir -p $out
        ${lib.concatMapStringsSep "\n" (e: "cp -rL ${e.path} $out/${e.name}") entries}
      '';
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rodeo";
  version = "0.2.1-unstable-2026-11-30";

  src = fetchFromGitHub {
    owner = "pkieltyka";
    repo = "rodeo";
    rev = "9d9ad2141af52aa9e429bdd664a9a4e55b28d7b1";
    hash = "sha256-Zh+kNFXYMRer94UqyHFB8WjwTcYbc3UMphOHyfG16AI=";
  };

  cargoHash = "sha256-XNQGfx7p4NpcdKdTGPDaIJOba1r11n+SwtCxPDZflXY=";

  cargoBuildFlags = [ "-p" "rodeo" ];
  cargoTestFlags = [ "-p" "rodeo" ];

  # zig is only for the build script, so keep its setup hook from taking
  # over the build/install/check phases.
  nativeBuildInputs = [ zig_0_15 ];
  dontUseZigBuild = true;
  dontUseZigInstall = true;
  dontUseZigCheck = true;

  # The integration tests drive a real, throwaway hc core; the CLI tests run
  # rodeo inside tmux to get a tty; the machines tests make git worktrees.
  nativeCheckInputs = [ herdr-core tmux gitMinimal ];
  # Runs `hc login` / `hc update`, which need the network (and we never use
  # `hc update`; upgrades come from the flake).
  checkFlags = [ "--skip=login_and_update_run_this_hc_against_this_core" ];

  # Zig writes into the source tree, so give it a writable copy.
  preBuild = ''
    cp -r ${ghosttySrc} "$TMPDIR/ghostty"
    chmod -R u+w "$TMPDIR/ghostty"
    export GHOSTTY_SOURCE_DIR="$TMPDIR/ghostty"
    export GHOSTTY_ZIG_SYSTEM_DIR=${ghosttyZigDeps}
    export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-global-cache"
  '';

  meta = {
    description = "Keyboard-first TUI for herdr-core (pkieltyka's fork)";
    homepage = "https://github.com/pkieltyka/rodeo";
    license = lib.licenses.mit;
    mainProgram = "rodeo";
    platforms = [ "x86_64-linux" ];
  };
})
