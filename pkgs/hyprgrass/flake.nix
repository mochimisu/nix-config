{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.upstream.url = "github:horriblename/hyprgrass/355ee6e6e95bdfdf051d8f23eba4973ae6a21bd7";
  outputs = {
    self,
    nixpkgs,
    upstream,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    overlays.default = import ./overlay.nix {
      inherit (nixpkgs) lib;
      overlay = upstream.overlays.default;
    };
    packages = each (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [self.overlays.default];
      };
    in {
      default = pkgs.hyprlandPlugins.hyprgrass;
    });
  };
}
