{
  lib,
  ...
}: {
  variables.keyboardLayout = "qwerty";
  variables.quickshellSidebar.fontSize = "18px";
  variables.quickshellSidebar.iconSize = "24";
  variables.touchscreen = {
    enable = true;
    enableHyprgrass = true;
    enableScroll = true;
    onScreenKeyboard = false;
  };
  wayland.windowManager.hyprland.settings = {
    monitor = [
      {
        output = "eDP-1";
        mode = "preferred";
        position = "0x0";
        scale = 1.6;
        transform = 3;
      }
    ];
    config.input = {
      touchdevice = {
        transform = 3;
      };
    };
    on = [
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
  imports = [
    ../../../home/desktop/native.nix
    ../../../home/desktop/touchscreen.nix
  ];
  home.shellAliases = {
  };
}
