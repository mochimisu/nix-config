{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    lib.mkPackage = pkgs: pkgs.callPackage ./package.nix {};
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      updater = pkgs.runCommand "chatgpt-updater-tests" {} ''
        ${pkgs.python3}/bin/python3 ${./.}/test-update.py
        touch "$out"
      '';
    });
    packages = each (system: let
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = p: nixpkgs.lib.getName p == "chatgpt";
      };
    in {
      default = self.lib.mkPackage pkgs;
      update-chatgpt = pkgs.callPackage ./update.nix {};
    });
  };
}
