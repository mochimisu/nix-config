{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.upstream.url = "github:sadjow/codex-cli-nix";
  outputs = {
    self,
    nixpkgs,
    upstream,
  }: {
    lib.mkPackage = import ./package.nix upstream;
    packages = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"] (system: {
      default = self.lib.mkPackage nixpkgs.legacyPackages.${system};
    });
  };
}
