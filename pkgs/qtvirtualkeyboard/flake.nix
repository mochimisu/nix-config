{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: {
    lib.mkPackage = import ./package.nix;
    lib.layouts = {
      qwerty = ./layouts/en_US/main.qml;
      dvorak-custom = ./layouts/en_US/dvorak-custom.qml;
    };
    packages = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"] (system: {
      default = self.lib.mkPackage nixpkgs.legacyPackages.${system} {
        layout = self.lib.layouts.qwerty;
        maxWidth = 1440;
      };
    });
  };
}
