{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    nixosModules.default = ./module.nix;
    packages = each (system: {
      default = nixpkgs.legacyPackages.${system}.callPackage ./package.nix {};
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline = pkgs.runCommand "jellyfin-organizer-tests" {} ''
        ${pkgs.python3}/bin/python3 ${./test.py} ${self.packages.${system}.default}/bin/jellyfin-organizer
        touch "$out"
      '';
    });
  };
}
