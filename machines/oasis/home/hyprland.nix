{
  config,
  lib,
  ...
}: let
  lua = lib.generators.mkLuaInline;
  xrealLua = action: lua (lib.replaceStrings ["@action@"] [action] (builtins.readFile ./xreal.lua));
in {
  wayland.windowManager.hyprland = lib.mkIf config.desktopCapabilities.nativeHyprland {
    systemd.enable = false;
    extraConfig = lib.mkAfter (builtins.readFile ./dell.lua);
    # Hyprland 0.57.2 can dereference a detached output in supportsWideColor
    # during workspace restoration on hotplug. Skip the automatic HDR probe.
    settings.config.render.cm_auto_hdr = 0;
    settings = {
      config.input = {
        kb_layout = "custom";
        kb_variant = "dvorak-custom";
      };
      # The Alice already places Backspace and backslash on the intended keys.
      device = map (name: {
        inherit name;
        kb_layout = "us";
        kb_variant = "dvorak";
      }) ["alice-qk-alice" "alice-qk-alice-keyboard"];

      monitor = [
        {
          output = "eDP-1";
          mode = "2560x1600@180";
          position = "0x0";
          scale = 1.25;
        }
      ];

      bind = [
        {
          _args = [
            (lua "mod .. \" + F2\"")
            (xrealLua "toggle")
          ];
        }
      ];

      on = [
        {
          _args = [
            "hyprland.start"
            (lua ''
              function()
                ${lib.optionalString config.variables.gaming ''hl.exec_cmd("steam -silent")''}
                _G.oasis_xreal_glasses_only = false
              end
            '')
          ];
        }
        {
          _args = [
            "monitor.added"
            (xrealLua "sync")
          ];
        }
        {
          _args = [
            "monitor.removed"
            (xrealLua "sync")
          ];
        }
      ];
    };
  };
}
