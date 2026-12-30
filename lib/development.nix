{
  nixpkgs,
  src,
}: let
  eachSystem = f:
    nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux" "aarch64-darwin"]
    (system: f nixpkgs.legacyPackages.${system});
in {
  formatter = eachSystem (pkgs:
    pkgs.writeShellApplication {
      name = "format-nix";
      runtimeInputs = [pkgs.alejandra pkgs.gitMinimal pkgs.findutils];
      text = ''
        if [ "$#" -gt 0 ]; then
          exec alejandra "$@"
        fi
        # Only tracked Nix files are part of the Git flake.
        git ls-files -z -- '*.nix' | xargs -0 -r alejandra
      '';
    });

  apps = eachSystem (pkgs: let
    validate = pkgs.writeShellApplication {
      name = "validate";
      runtimeInputs = [pkgs.nix pkgs.gitMinimal pkgs.python3];
      text = ''
        export NIX_CONFIG_CHECKOUT="$PWD"
        exec python3 ${../scripts/validate.py} "$@"
      '';
    };
  in {
    validate = {
      type = "app";
      program = nixpkgs.lib.getExe validate;
      meta.description = "Evaluate exported configurations and optionally run component checks";
    };
  });

  # These run on tracked source in the build sandbox. Evaluating the host
  # outputs and invoking child flakes needs the Nix daemon and runs separately.
  checks = eachSystem (pkgs: let
    check = name: tools: command:
      pkgs.runCommand "nix-config-${name}" {nativeBuildInputs = tools;} ''
        cd ${src}
        ${command}
        touch "$out"
      '';
  in {
    nix = check "nix" [pkgs.alejandra pkgs.deadnix pkgs.statix] ''
      alejandra --check .
      deadnix --fail .
      statix check .
    '';
    python = check "python" [pkgs.ruff] ''
      ruff check --isolated --no-cache --select E4,E7,E9,F .
    '';
    shell = check "shell" [pkgs.shellcheck] ''
      while IFS= read -r -d "" script; do
        # Files embedded in writeShellApplication inherit Bash from Nix.
        if head -n 1 "$script" | grep -q '^#!'; then
          shellcheck -x -P SCRIPTDIR "$script"
        else
          shellcheck -x -P SCRIPTDIR -s bash "$script"
        fi
      done < <(find . -type f -name '*.sh' -print0)
    '';
    documentation = check "documentation" [pkgs.python3] "python3 scripts/check-docs.py";
    locks = check "locks" [pkgs.python3] "python3 scripts/check-locks.py";
    secrets = check "secrets" [pkgs.gitleaks] "gitleaks dir --no-banner --redact .";
  });
}
