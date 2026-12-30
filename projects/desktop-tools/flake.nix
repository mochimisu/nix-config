{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    lib.forPkgs = pkgs: import ./tools.nix {inherit pkgs;};
    packages = each (system: let
      tools = self.lib.forPkgs nixpkgs.legacyPackages.${system};
    in {
      default = tools.mediaOsd;
      media-osd = tools.mediaOsd;
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline =
        pkgs.runCommand "desktop-tools-tests" {
          nativeBuildInputs = [pkgs.python3 pkgs.util-linux];
        } ''
          python3 ${./media-osd}/test_media_osd.py
          python3 ${./displays}/test_rotate_displays.py
          python3 ${./displays}/test-steam-capture-output.py
          touch "$out"
        '';
    });
  };
}
