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
      pkgs = nixpkgs.legacyPackages.${system};
      inherit (self.lib.forPkgs pkgs) caffeine travelMode steamApps;
    in {
      inherit caffeine;
      travel-mode = travelMode;
      steam-apps = steamApps;
      default = pkgs.symlinkJoin {
        name = "steamos-tools";
        paths = [caffeine travelMode steamApps];
      };
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline = pkgs.runCommand "steamos-tests" {} ''
        ${pkgs.python3}/bin/python3 ${./.}/test-caffeine.py
        ${pkgs.python3}/bin/python3 ${./.}/test-travel-mode.py
        export HOME="$TMPDIR/home"
        mkdir -p "$HOME/.local/share/Steam/userdata/1/config"
        echo '[]' > apps.json
        ${self.packages.${system}.steam-apps}/bin/steam-apps apps.json --account 1
        test ! -e "$HOME/.local/state"
        touch "$out"
      '';
    });
  };
}
