{
  config,
  lib,
  pkgs,
  ...
}: {
  programs.kitty =
    if pkgs.stdenv.hostPlatform.isDarwin
    then {
      enable = true;
      font = {
        name = "CaskaydiaCove Nerd Font";
        size = 13;
      };
      keybindings."cmd+enter" = "toggle_fullscreen";
      settings = {
        background_opacity = 0.8;
        hide_window_decorations = "yes";
        macos_traditional_fullscreen = true;
        macos_thicken_font = 0.05;
      };
    }
    else
      lib.mkIf config.desktopCapabilities.linuxGui {
        enable = true;
        font = {
          name = "Cascadia Code";
          size = 10;
        };
        settings = {
          # Let the window manager place new terminals without restoring maximization.
          remember_window_size = false;
          background_opacity = 0.6;
          # Show a brief trail when the cursor moves to a new location
          cursor_trail = 1;
          # Wheel-based scrolling (low precision devices like synthetic wheel events)
          wheel_scroll_multiplier = "1.0";
          wheel_scroll_min_lines = "1";
        };
      };
}
