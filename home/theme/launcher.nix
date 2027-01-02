{
  config,
  inputs,
  lib,
  ...
}: let
  cfg = config.variables.desktopStyle.launcher;
  launcher = config.programs.sekai-shell.launcher.package;
  launch = lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${launcher}/bin/sekai-launcher")'';
in {
  imports = [inputs.sekai-shell.homeManagerModules.default];
  config = lib.mkIf cfg.enable {
    programs.sekai-shell.launcher = {
      enable = true;
      hyprland = config.wayland.windowManager.hyprland.package;
      inherit (cfg) wallpaperPackage;
    };
    wayland.windowManager.hyprland.settings.bind =
      [
        {_args = ["SUPER + space" launch];}
        {_args = ["SUPER + ALT + space" launch];}
      ]
      ++ lib.optional (config.variables.keyboardLayout == "qwerty") {_args = ["SUPER + o" launch];};
  };
}
