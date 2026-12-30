{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  outputs = {
    self,
    nixpkgs,
  }: let
    each = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"];
  in {
    lib = {
      watchdog = import ./watchdog/package.nix;
      subscription = import ./subscription;
      identityHelper = ./house/matter-layer-identities.mjs;
    };
    packages = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      python = pkgs.python3.withPackages (ps: [ps.websockets]);
      tool = name:
        pkgs.writeShellScriptBin name ''
          exec ${python}/bin/python3 ${./src}/${name}.py "$@"
        '';
    in rec {
      inspect-matter-backup = pkgs.writeShellScriptBin "inspect-matter-backup" ''
        exec ${pkgs.python3}/bin/python3 ${./inspect-matter-backup.py} "$@"
      '';
      health = tool "matter-health";
      events = tool "matter-events";
      default = pkgs.symlinkJoin {
        name = "matter-tools";
        paths = [events health (tool "matter-watch") (tool "matter-keepalive")];
      };
    });
    checks = each (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      package = self.packages.${system}.default;
      offline = pkgs.runCommand "matter-tools-tests" {nativeBuildInputs = [pkgs.util-linux pkgs.jq];} ''
        PYTHONPATH=${./src} ${pkgs.python3}/bin/python3 ${./test_client.py}
        ${pkgs.nodejs_24}/bin/node --test ${./house}/test-matter-layer-identities.mjs
        ${self.packages.${system}.default}/bin/matter-health --help
        mkdir backup
        echo '{"nodes":[{}]}' > backup/fixture.json
        ${self.packages.${system}.inspect-matter-backup}/bin/inspect-matter-backup backup | grep 'nodes len 1'
        bash ${./watchdog/test.sh} ${./watchdog/matter-thread-watchdog.sh}
        touch "$out"
      '';
    });
  };
}
