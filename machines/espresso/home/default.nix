{
  config,
  lib,
  ...
}: {
  # Local options from home/options.nix
  variables.keyboardLayout = "qwerty";
  variables.quickshellSidebar = lib.mkIf config.variables.touchscreen.enable {
    fontSize = "18px";
    iconSize = "24";
  };
  variables.touchscreen.enableHyprgrass = config.variables.touchscreen.enable;

  # Home Manager
  wayland.windowManager.hyprland.settings = lib.mkIf config.desktopCapabilities.nativeHyprland {
    monitor = [
      {
        output = "eDP-1";
        mode = "preferred";
        position = "0x0";
        scale = 1.6;
        transform = 3;
      }
    ];
    config.input = lib.mkIf config.variables.touchscreen.enable {
      touchdevice = {
        transform = 3;
      };
    };
    on = lib.mkIf config.variables.gaming [
      {
        _args = [
          "hyprland.start"
          (lib.generators.mkLuaInline ''
            function()
              hl.exec_cmd("mangohud steam")
            end
          '')
        ];
      }
    ];
    gesture = [
      {
        fingers = 3;
        direction = "left";
        action = lib.generators.mkLuaInline ''function() hl.dispatch(hl.dsp.focus({ workspace = "e-1" })) end'';
      }
      {
        fingers = 3;
        direction = "right";
        action = lib.generators.mkLuaInline ''function() hl.dispatch(hl.dsp.focus({ workspace = "e+1" })) end'';
      }
    ];
  };
}
