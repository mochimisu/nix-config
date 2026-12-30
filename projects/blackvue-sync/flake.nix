{
  description = "BlackVue recording sync with per-camera timers and JSON status";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    nixosModules.default = ./module.nix;
    packages = each (system: rec {
      default = nixpkgs.legacyPackages.${system}.callPackage ./package.nix {};
      inherit (default) blackvuesync;
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline =
        pkgs.runCommand "blackvue-offline-tests" {
          nativeBuildInputs = [pkgs.bash pkgs.python3 pkgs.gnused];
        } ''
          bash ${./test.sh} ${./worker.sh} ${./metrics.py}
          touch "$out"
        '';
    });
  };
}
