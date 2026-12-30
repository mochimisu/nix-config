{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    lib.mkPackage = pkgs: pkgs.callPackage ./package.nix {};
    packages = each (system: {
      default = self.lib.mkPackage nixpkgs.legacyPackages.${system};
    });
  };
}
