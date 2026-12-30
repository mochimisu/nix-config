{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    lib.render = import ./render.nix;
    packages = each (system: {
      default = self.lib.render {pkgs = nixpkgs.legacyPackages.${system};};
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline = pkgs.runCommand "dashboard-tests" {} ''
        ${pkgs.python3}/bin/python3 ${./.}/test-homepage-boxster.py
        touch "$out"
      '';
    });
  };
}
