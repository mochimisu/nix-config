{
  lib,
  pkgs,
  inputs,
  ...
}: let
  launcher = inputs.xivlauncher-rb.lib.mkPackage pkgs;
in {
  config = lib.mkIf (lib.meta.availableOn pkgs.stdenv.hostPlatform launcher) {
    home.packages = [launcher];
    xdg.desktopEntries.xivlauncher-rb = {
      name = "XIVLauncher-RB";
      icon = "xivlauncher";
      exec = "env SDL_VIDEODRIVER=wayland ${launcher}/bin/XIVLauncher.Core";
      terminal = false;
      type = "Application";
      categories = ["Game"];
    };
  };
}
