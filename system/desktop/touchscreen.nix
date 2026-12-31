# SDDM starts before Home Manager. Both touchscreens use QWERTY at login.
{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: let
  keyboard = inputs.qtvirtualkeyboard.lib;
  layout = keyboard.layouts.qwerty;
  wayland = config.services.displayManager.sddm.wayland.enable;
in
  lib.mkIf config.programs.hyprland.enable {
    # Local patches for the system Hyprland and on-screen keyboard packages.
    nixpkgs.overlays = [
      inputs.wvkbd.overlays.default
      inputs.hyprgrass-patched.overlays.default
    ];

    environment.systemPackages = [pkgs.ydotool];
    users.users.brandon.extraGroups = lib.mkAfter ["input"];

    services.udev.extraRules = ''
      SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_TOUCHSCREEN}=="1", SYMLINK+="input/touchscreen"
    '';

    systemd.services.ydotoold = {
      description = "ydotool daemon";
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        ExecStart = "${pkgs.ydotool}/bin/ydotoold --socket-path=/run/ydotoold.socket --socket-perm=0666";
        Restart = "on-failure";
      };
    };

    services.displayManager.sddm = {
      settings.General = {
        InputMethod = "qtvirtualkeyboard";
        GreeterEnvironment =
          "QT_VIRTUALKEYBOARD_STYLE=compact,QT_VIRTUALKEYBOARD_LAYOUT_PATH=/etc/xdg/qtvirtualkeyboard/layouts,QML2_IMPORT_PATH=/etc/xdg/qtvirtualkeyboard/qml"
          + lib.optionalString wayland ",QML_DISABLE_DISK_CACHE=1";
      };
      extraPackages = [
        (keyboard.mkPackage pkgs {
          inherit layout;
          maxWidth = 1440;
        })
      ];
    };
    environment.etc = {
      "xdg/qtvirtualkeyboard/layouts/en_US/main.qml".source = layout;
      "xdg/qtvirtualkeyboard/qml/QtQuick/VirtualKeyboard/Styles/compact/style.qml".source =
        ./style/qtvirtualkeyboard/qml/QtQuick/VirtualKeyboard/Styles/compact/style.qml;
    };
  }
