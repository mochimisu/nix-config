# Configured apps own their packages. Only plain utilities belong in these lists.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (config.desktopCapabilities) linuxGui;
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
    # Local flakes in pkgs/.
    ++ lib.optionals isLinux [
      (inputs.python-cli.lib.mkPackage pkgs)
    ]
    ++ lib.optional linuxGui (inputs.proton-vpn.lib.mkPackage pkgs);
}
