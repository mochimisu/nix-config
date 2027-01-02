# Configured apps own their packages. Only plain utilities belong in these lists.
{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (config.desktopCapabilities) linuxGui;

  # Expose only the two interpreter names from the Python environment.
  pythonEnv = pkgs.python3.withPackages (ps: [ps.websockets]);
  pythonCli = pkgs.runCommand "python-cli" {} ''
    mkdir -p "$out/bin"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python3"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python"
  '';
  # Match the Python wheel distribution name checked at install time.
  protonVpn = pkgs.proton-vpn.overrideAttrs {pname = "proton-vpn-gtk-app";};
in {
  imports = [
    ./chatgpt.nix
    ./chromium.nix
    ./codex.nix
    ./nixvim
    ./obsidian.nix
    ./rex.nix
    ../desktop/tools.nix
  ];

  variables.defaultApps = true;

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
    ++ lib.optionals linuxGui (lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) (with pkgs; [
      wf-recorder
      seahorse
      pulseaudio
      discord
      proton-pass
      caprine
      vlc
      signal-desktop
      ani-cli
      transmission-remote-gtk
      ledger-live-desktop
      obs-studio
      appimage-run
    ]))
    # Local packages.
    ++ lib.optional isLinux pythonCli
    ++ lib.optional linuxGui protonVpn;
}
