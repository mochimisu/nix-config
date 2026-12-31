# Derived Home Manager facts. Hosts choose policy through home/options.nix.
{
  config,
  pkgs,
  lib,
  ...
}: let
  capability = value:
    lib.mkOption {
      type = lib.types.bool;
      readOnly = true;
      internal = true;
      default = value;
    };
  inherit (config.desktopCapabilities) linuxGui externalDesktop;
in {
  options.desktopCapabilities = {
    linuxGui = capability (pkgs.stdenv.hostPlatform.isLinux && config.variables.isGui);
    externalDesktop = capability (config.targets.genericLinux.enable || config.variables.nestedDesktop);
    nativeHyprland = capability (linuxGui && !externalDesktop && config.wayland.windowManager.hyprland.enable);
    # Notification styling can follow Mako. Mako itself must only depend on linuxGui.
    notifications = capability (linuxGui && config.services.mako.enable);
  };
}
