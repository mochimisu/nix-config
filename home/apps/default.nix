# Common apps for graphical and headless homes.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  # Expose only the two interpreter names from the Python environment.
  pythonEnv = pkgs.python3.withPackages (ps: [ps.websockets]);
  pythonCli = pkgs.runCommand "python-cli" {} ''
    mkdir -p "$out/bin"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python3"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python"
  '';
in {
  imports = [
    ./codex.nix
    ./nixvim
    ./rex.nix
  ];

  # Home Manager programs install their own packages.
  programs = {
    direnv.enable = true;
    fastfetch.enable = true;
    git = {
      enable = true;
      signing.format = "openpgp";
      settings = lib.mkIf config.variables.gitIdentity {
        user.name = "mochimisu";
        user.email = "brandonwang@me.com";
      };
    };
    spotify-player.enable = isLinux;
  };

  home.packages =
    (with pkgs; [btop tree])
    ++ lib.optionals isLinux (with pkgs; [
      ripgrep
      nodejs
      proton-pass-cli
      fx
      lf
      pulsemixer
    ])
    ++ lib.optional isLinux pythonCli;
}
