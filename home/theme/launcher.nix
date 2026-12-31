{
  config,
  inputs,
  lib,
  ...
}: let
  cfg = config.variables.desktopStyle.launcher;
  launcher = config.programs.sekai-shell.launcher.package;
in {
  imports = [inputs.sekai-shell.homeManagerModules.default];
  config = lib.mkIf cfg.enable {
    programs.sekai-shell.launcher = {
      enable = true;
      hyprland = config.wayland.windowManager.hyprland.package;
      inherit (cfg) wallpaperPackage;
    };
    # The shared Super+Space binding invokes menu; run/clipboard menus stay Rofi.
    wayland.windowManager.hyprland.settings.menu._var = lib.mkForce "${launcher}/bin/sekai-launcher";
    wayland.windowManager.hyprland.settings.bind = [
      {
        _args = [
          "SUPER + ALT + space"
          (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("${launcher}/bin/sekai-launcher")'')
        ];
      }
    ];
  };
}
