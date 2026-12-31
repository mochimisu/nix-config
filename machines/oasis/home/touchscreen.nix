{
  config,
  pkgs,
  lib,
  ...
}: let
  command = lib.escapeShellArg "hl.dispatch(hl.dsp.exec_cmd(${builtins.toJSON "${pkgs.kitty}/bin/kitty"}))";
in
  lib.mkIf config.variables.touchscreen.enable {
    home.packages = [pkgs.styluslabs-write-bin];

    # Show the sidebar on every output. Only the touchscreen needs larger controls.
    variables.quickshellSidebar.screens = [];
    variables.quickshellSidebar.sizesByOutput."eDP-1" = {
      fontSize = 24;
      iconSize = 32;
      workspaceHeight = 38;
      workspaceSpacing = 8;
    };
    variables.touchscreen = {
      enableHyprgrass = true;
      enableScroll = true;
      onScreenKeyboard = true;
      hyprgrassConfig = {
        sensitivity = 1.0;
        long_press_delay = 700;
        resize_on_border_long_press = true;
        edge_margin = 10;
      };
      hyprgrassBinds = [
        ",tap:3,exec,${config.home.homeDirectory}/.config/hypr/three-finger-double-tap.sh"
      ];
    };

    home.file.".config/hypr/three-finger-double-tap.sh" = {
      executable = true;
      text =
        lib.replaceStrings
        ["@util-linux@" "@coreutils@" "@hyprland@" "@command@"]
        [(toString pkgs.util-linux) (toString pkgs.coreutils) (toString config.wayland.windowManager.hyprland.package) command]
        (builtins.readFile ./three-finger-double-tap.sh);
    };
  }
