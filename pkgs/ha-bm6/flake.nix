{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    overlays.default = import ./overlay.nix;
    packages = each (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [self.overlays.default];
      };
    in {
      default = pkgs.home-assistant-custom-components.bm6;
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      component = "${self.packages.${system}.default}/custom_components/bm6";
    in {
      connector = pkgs.runCommand "bm6-tests" {nativeBuildInputs = [pkgs.python3];} ''
        python3 ${./test-bm6-state.py} ${component}
        python3 ${./test-bm6-telemetry.py} ${component}/bm6_connect.py
        python3 ${./test-coordinator.py} ${component}/coordinator.py
        touch "$out"
      '';
    });
  };
}
