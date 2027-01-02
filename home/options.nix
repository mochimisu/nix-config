# Local Home Manager options for this repository. App-owned settings remain
# extensible only where they intentionally pass through to an upstream format.
{
  config,
  lib,
  ...
}: let
  inherit (lib) mkOption types;
  option = type: default: description: mkOption {inherit type default description;};
  str = option types.str;
  bool = option types.bool;
  strings = option (types.listOf types.str);
  settings = option (types.attrsOf types.anything);
in {
  options.variables = {
    guiApps = bool false "Enable host settings for the graphical app group.";
    gaming = bool false "Enable host gaming settings with the gaming app group.";
    isGui = bool false "Enable graphical Home Manager settings.";
    nestedDesktop = bool false "Run desktop settings inside an existing host session.";
    desktopStyle = {
      kirakira = {
        enable = bool false "Default kirakira embellishments for compatible GUI homes.";
        menus.enable = bool false "Use kirakira sidebar and tray menus.";
        volume.enable = bool false "Use the bounded volume sparkle overlay.";
        notifications.enable = bool false "Use animated Mako notification stars.";
      };
      apps = {
        enable = bool false "Use the shared charcoal style for managed applications.";
        desktopIntegration.enable = bool false "Manage GTK/Qt desktop integration; disabled on externally owned desktops.";
      };
      notifications.enable = bool false "Style an already-owned Mako notification server.";
      shell.enable = bool false "Use the illustrated shell style and motion.";
      launcher = {
        enable = bool false "Use the phone launcher in a native Hyprland session.";
        wallpaperPackage = option (types.nullOr types.package) null "Optional Skwd package for the launcher wallpaper context.";
      };
      mediaFeedback.enable = bool false "Use Mako volume and brightness feedback.";
    };
    gitIdentity = bool true "Install the shared Git author identity.";
    keyboardLayout = option (types.enum ["qwerty" "dvorak"]) "qwerty" "Hyprland keyboard binding layout.";
    obsidianVaultPath = str "${config.home.homeDirectory}/Obsidian Vault" "Vault shared by Nixvim and Obsidian.";
    hyprpaper-config = option types.lines "" "Additional Hyprpaper configuration.";
    kitty = {
      sshBackground = str "" "SSH background override; empty uses host-derived color.";
      sshForeground = str "" "SSH foreground override; empty uses the default.";
    };
    mangohud = {
      cpuTemp = bool true "Display CPU temperature in MangoHud.";
      extraConfig = option types.lines "" "Additional MangoHud settings.";
    };
    rofi.useX11 = bool false "Use the X11 Rofi package.";
    quickshellSidebar = {
      pttStateFile = str "" "Push-to-talk state file; empty hides the indicator.";
      screens = strings ["0"] "Sidebar output names or indices.";
      fontSize = str "13px" "Sidebar CSS font size.";
      iconSize = str "16" "Sidebar icon size.";
      blockedAudioDescriptions = strings [] "Host-specific audio devices excluded from the sidebar.";
      sizesByOutput = option (types.attrsOf (types.submodule {
        options = {
          fontSize = mkOption {type = types.ints.positive;};
          iconSize = mkOption {type = types.ints.positive;};
          workspaceHeight = mkOption {type = types.ints.positive;};
          workspaceSpacing = mkOption {type = types.ints.unsigned;};
        };
      })) {} "Sidebar pixel sizes by output name. Other outputs use the host defaults.";
      workspaceHeight = str "18" "Workspace button height in QML.";
      workspaceSpacing = str "2" "Workspace button spacing in QML.";
    };
    touchscreen = {
      enable = bool false "Enable Home Manager touchscreen support.";
      enableScroll = bool true "Enable touch scrolling.";
      onScreenKeyboard = bool false "Enable the on-screen keyboard.";
      enableHyprgrass = bool config.variables.touchscreen.onScreenKeyboard "Enable Hyprgrass gestures.";
      enableHyprgrassWorkspaceSwipe = bool true "Enable touchscreen workspace swipes.";
      device = str "/dev/input/touchscreen" "Touchscreen input device.";
      ydotoolSocket = str "/run/ydotoold.socket" "Ydotool daemon socket.";
      hyprgrassBinds = strings [] "Extra Hyprgrass gesture bindings.";
      hyprgrassBindm = strings [",longpress:2,movewindow" ",longpress:3,resizewindow"] "Hyprgrass mouse bindings.";
      hyprgrassConfig = settings {
        sensitivity = 4.0;
        long_press_delay = 400;
        resize_on_border_long_press = true;
        edge_margin = 10;
      } "Upstream Hyprgrass settings.";
      hyprlandGesturesConfig = settings {
        workspace_swipe_touch = true;
        workspace_swipe_cancel_ratio = 0.15;
      } "Upstream Hyprland gesture settings.";
    };
  };
}
