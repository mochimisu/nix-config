{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: {
    lib.mkPackage = import ./package.nix;
    packages = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux" "aarch64-darwin"] (system: {
      default = self.lib.mkPackage nixpkgs.legacyPackages.${system};
    });
  };
}
