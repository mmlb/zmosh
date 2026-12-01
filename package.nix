# Builds zmosh with the Zig 0.17 from nixpkgs.
# Other flakes can build it with their own pkgs: pkgs.callPackage "${zmosh}/package.nix" { }.
{
  apple-sdk,
  lib,
  stdenv,
  writeShellScriptBin,
  zig_0_17,
  # build.zig.zon's version, unless the caller passes one with a revision in it.
  version ? lib.head (
    builtins.match ''.*\.version = "([^"]+)".*'' (builtins.readFile ./build.zig.zon)
  ),
}:
let
  zig = zig_0_17;

  # Zig asks xcrun and xcode-select for the macOS SDK.
  # These wrappers point it at the Nix SDK, the same way nixpkgs builds zmx.
  sdkRoot = apple-sdk.sdkroot;
  xcrunWrapper = writeShellScriptBin "xcrun" ''echo "${sdkRoot}"'';
  xcodeselectWrapper = writeShellScriptBin "xcode-select" ''echo "${sdkRoot}"'';
in
stdenv.mkDerivation (finalAttrs: {
  pname = "zmosh";
  inherit version;
  __structuredAttrs = true;
  strictDeps = true;

  # Only what the build reads, so edits to docs or the flake don't rebuild zmosh.
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./build.zig
      ./build.zig.zon
      ./include
      ./src
    ];
  };

  zigDeps = zig.fetchDeps {
    inherit (finalAttrs) src pname version;
    fetchAll = true;
    hash = "sha256-IzsmQbZbk3RrdiixlMdc3W1C6ydpx52gQX8x3oZsyX8=";
  };

  postConfigure = ''
    # Zig may write cache metadata next to fetched dependencies while checking them.
    cp -rLT ${finalAttrs.zigDeps} "$ZIG_GLOBAL_CACHE_DIR/p"
    chmod -R u+w "$ZIG_GLOBAL_CACHE_DIR/p"
  '';

  nativeBuildInputs = [
    zig
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    xcrunWrapper
    xcodeselectWrapper
  ];

  doCheck = true;

  meta = {
    homepage = "https://github.com/matthyx/zmosh";
    description = "Mosh-like roaming client and server for zmx";
    license = lib.licenses.mit;
    mainProgram = "zmosh";
    platforms = lib.platforms.unix;
  };
})
