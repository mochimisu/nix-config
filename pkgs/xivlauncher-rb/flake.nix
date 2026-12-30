{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.upstream.url = "github:drakon64/nixos-xivlauncher-rb";
  inputs.upstream.flake = false;
  outputs = {
    self,
    nixpkgs,
    upstream,
  }: {
    lib.mkPackage = import ./package.nix upstream;
    packages.x86_64-linux.default = self.lib.mkPackage (import nixpkgs {
      system = "x86_64-linux";
      config.allowUnfreePredicate = p: nixpkgs.lib.getName p == "steam-unwrapped";
    });
  };
}
