{
  config,
  lib,
  ...
}: let
  inherit (config.variables) defaultApps gaming;
  lua = lib.generators.mkLuaInline;
  executable = path: {
    executable = true;
    text = builtins.readFile path;
  };
in {
  wayland.windowManager.hyprland.settings = {
    monitor = [
      {
        output = "DP-1";
        mode = "2560x1440@120";
        position = "3440x-560";
        scale = 1;
        transform = 1;
      }
      {
        output = "DP-3";
        mode = "3440x1440@175";
        position = "0x0";
        scale = 1;
      }
    ];

    workspace_rule = [
      {
        workspace = "1";
        monitor = "DP-3";
        default = true;
      }
      {
        workspace = "2";
        monitor = "DP-1";
        default = true;
      }
      {
        workspace = "3";
        monitor = "DP-3";
        default = true;
      }
    ];

    window_rule =
      lib.optionals defaultApps [
        {
          name = "discord-workspace";
          match.class = "^(discord)$";
          workspace = "2 silent";
        }
      ]
      ++ lib.optionals gaming [
        # Endfield's launcher sometimes restores stale XWayland coordinates off-screen.
        {
          name = "endfield-launcher-center";
          match = {
            class = "^(steam_app_.*)$";
            title = "^(GRYPHLINK)$";
          };
          center = true;
        }
        {
          name = "monster-hunter-render-unfocused";
          match.class = "^(Monster Hunter Wilds)$";
          render_unfocused = true;
        }
        {
          name = "ffxiv-monitor";
          match.class = "^(ffxiv_dx11.exe)$";
          monitor = "DP-3 tile";
        }
      ];

    config.input = {
      kb_layout = "us,us";
      kb_variant = "dvorak,";
    };

    on = [
      {
        _args = [
          "hyprland.start"
          (lua ''
            function()
              ${lib.optionalString defaultApps ''hl.exec_cmd("discord")''}
              hl.exec_cmd("wlr-randr --output DP-3 --primary")
              hl.exec_cmd("DISPLAY=:1 xrandr --output DP-3 --primary")
              hl.exec_cmd("openrgb --profile /home/brandon/.config/OpenRGB/moon.orp")
              ${lib.optionalString gaming ''hl.exec_cmd("~/.config/hypr/endfield-launcher-fix.sh")''}
            end
          '')
        ];
      }
    ];

    env =
      [
        # NVIDIA VA-API decode path.
        {_args = ["LIBVA_DRIVER_NAME" "nvidia"];}
        {_args = ["XDG_SESSION_TYPE" "wayland"];}
        # Force GBM NVIDIA backend for Wayland.
        {_args = ["GBM_BACKEND" "nvidia-drm"];}
        {_args = ["__GLX_VENDOR_LIBRARY_NAME" "nvidia"];}
        {_args = ["NVD_BACKEND" "direct"];}
        {_args = ["NIXOS_OZONE_WL" "1"];}
        # Enable HDR WSI path for Vulkan clients.
        {_args = ["ENABLE_HDR_WSI" "1"];}
      ]
      ++ lib.optionals gaming [
        # Enable HDR metadata path for DXVK titles.
        {_args = ["DXVK_HDR" "1"];}
        # Enable HDR for vkd3d-proton (D3D12) titles.
        {_args = ["VKD3D_CONFIG" "hdr"];}
      ];

    config.opengl.nvidia_anti_flicker = 0;

    config.render = {
      # Enable color-management pipeline required for HDR output.
      cm_enabled = true;
      # Auto-enable HDR when the app advertises HDR output.
      cm_auto_hdr = 1;
    };

    config.misc = {
      # VRR can introduce microstutter on NVIDIA; disable to test.
      vrr = 0;
    };
    config.cursor = {
      default_monitor = "DP-3";
    };
    bind =
      lib.optionals gaming [
        {_args = [(lua "mod .. \" + F2\"") (lua "hl.dsp.exec_cmd(\"~/.config/hypr/gamemode2.sh\")")];}
      ]
      ++ [
        {_args = [(lua "mod .. \" + F3\"") (lua "hl.dsp.exec_cmd(\"~/.config/hypr/toggle-ptt.sh\")")];}
        {_args = [(lua "mod .. \" + F6\"") (lua "hl.dsp.exec_cmd(\"~/.config/hypr/toggle-hdr.sh\")")];}
        {_args = ["mouse:275" (lua "hl.dsp.exec_cmd(\"~/.config/hypr/ptt-mouse.sh press\")")];}
        {_args = ["mouse:275" (lua "hl.dsp.exec_cmd(\"~/.config/hypr/ptt-mouse.sh release\")") {release = true;}];}
      ];
  };

  home.file =
    {
      ".config/hypr/toggle-hdr.sh" = executable ./scripts/toggle-hdr.sh;
      ".config/hypr/ptt-mouse.sh" = executable ./scripts/ptt-mouse.sh;
      ".config/hypr/toggle-ptt.sh" = executable ./scripts/toggle-ptt.sh;
    }
    // lib.optionalAttrs gaming {
      ".config/hypr/gamemode2.sh" = executable ./scripts/gamemode2.sh;
      ".config/hypr/endfield-launcher-fix.sh" = executable ./scripts/endfield-launcher.sh;
      ".local/bin/fix-endfield-launcher" = {
        executable = true;
        text = ''
          #!/usr/bin/env bash
          exec "$HOME/.config/hypr/endfield-launcher-fix.sh" --once
        '';
      };
    };
}
