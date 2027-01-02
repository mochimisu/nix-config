# Graphical apps for Linux and macOS. Configured apps install their own packages.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # Match the Python wheel distribution name checked at install time.
  protonVpn = pkgs.proton-vpn.overrideAttrs {pname = "proton-vpn-gtk-app";};
in {
  imports = [
    ./chatgpt.nix
    ./chromium.nix
    ./obsidian.nix
    ../desktop/tools.nix
  ];

  variables.guiApps = config.variables.isGui;

  home.packages = lib.optionals config.desktopCapabilities.linuxGui (
    lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) (with pkgs; [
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
    ])
    ++ [protonVpn]
  );
}
