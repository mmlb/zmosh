{
  description = "zmosh - mosh-like roaming client and server for zmx";

  inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        zmosh = pkgs.callPackage ./package.nix { };
        default = zmosh;
      });

      overlays.default = final: prev: {
        zmosh = final.callPackage ./package.nix { };
      };

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.zig_0_17 ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
