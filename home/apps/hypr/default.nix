{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: let
  nested = config.variables.nestedDesktop;
in {
  imports = [
    ../../desktop
    ./hyprland.nix
    ./hyprpaper.nix
    ./hyprlock.nix
    ./hyprland-binds-common.nix
    ./hyprland-binds-dvorak.nix
    ./hyprland-binds-qwerty.nix
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    package = pkgs.hyprland;
    configType = "lua";
    # Native sessions use UWSM. Comet starts its own private nested session.
    systemd.enable = false;
    portalPackage = lib.mkIf nested null;
  };

  variables.desktopStyle.kirakira.enable = lib.mkDefault (!nested);
  home.packages = lib.optionals (!nested) [
    pkgs.networkmanagerapplet
    pkgs.hyprpolkitagent
    pkgs.hyprpicker
    inputs.rose-pine-hyprcursor.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
