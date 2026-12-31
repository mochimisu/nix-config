# The desktop needs these for its bindings even without the default app group.
{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../apps/kitty.nix
    ../apps/rofi.nix
    ../apps/thunar.nix
  ];

  home.packages = lib.optionals config.desktopCapabilities.linuxGui (with pkgs; [
    brightnessctl
    cliphist
    grim
    slurp
    wl-clipboard
    xdg-utils
  ]);
}
