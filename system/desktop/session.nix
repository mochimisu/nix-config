# NixOS desktop/session ownership. Import explicitly for desktop hosts.
{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: let
  touchscreenVars = lib.attrByPath ["touchscreen"] {} config.variables;
  enableSddmKeyboard = touchscreenVars.sddmKeyboard or false;
  sddmKeyboardMaxWidth = touchscreenVars.sddmKeyboardMaxWidth or 1440;
  sddmKeyboardLayout =
    if touchscreenVars.sddmKeyboardLayout != null
    then touchscreenVars.sddmKeyboardLayout
    else
      (
        if
          (config.services.xserver.xkb.layout or "")
          == "custom"
          && (config.services.xserver.xkb.variant or "") == "dvorak-custom"
        then "dvorak-custom"
        else "qwerty"
      );
  sddmKeyboardLayoutFile = inputs.qtvirtualkeyboard.lib.layouts.${sddmKeyboardLayout};
  patchedQtVirtualKeyboard = inputs.qtvirtualkeyboard.lib.mkPackage pkgs {
    layout = sddmKeyboardLayoutFile;
    maxWidth = sddmKeyboardMaxWidth;
  };
in {
  imports = [
    ../hardware/keyboard.nix
    ./style
    inputs.catppuccin.nixosModules.catppuccin
  ];

  environment.systemPackages = with pkgs; [
    bluez
    mesa
    pkgs.hyprpaper
    networkmanagerapplet
    inputs.rose-pine-hyprcursor.packages.${pkgs.stdenv.hostPlatform.system}.default
    pkgs.xdg-desktop-portal-hyprland
    hyprpolkitagent
    gnome-keyring
    hyprpicker
    gamescope
  ];

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";

    # steam and other electron apps to use wayland for better perf
    ELECTRON_OZONE_PLATFORM_HINT = "wayland";
  };

  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  # Touchpad support
  services.libinput.enable = true;

  # sddm
  services.xserver.enable = false;
  services.displayManager.sddm =
    {
      enable = true;
      package = pkgs.kdePackages.sddm;
      wayland.enable = true;
    }
    // lib.optionalAttrs enableSddmKeyboard {
      settings = {
        General = {
          InputMethod = "qtvirtualkeyboard";
          GreeterEnvironment = "QT_VIRTUALKEYBOARD_STYLE=compact,QT_VIRTUALKEYBOARD_LAYOUT_PATH=/etc/xdg/qtvirtualkeyboard/layouts,QML2_IMPORT_PATH=/etc/xdg/qtvirtualkeyboard/qml,QML_DISABLE_DISK_CACHE=1";
        };
      };
      extraPackages = [
        patchedQtVirtualKeyboard
      ];
    };

  environment.etc = lib.mkIf enableSddmKeyboard {
    "xdg/qtvirtualkeyboard/layouts/en_US/main.qml".source = sddmKeyboardLayoutFile;
    "xdg/qtvirtualkeyboard/qml/QtQuick/VirtualKeyboard/Styles/compact/style.qml".source =
      ./style/qtvirtualkeyboard/qml/QtQuick/VirtualKeyboard/Styles/compact/style.qml;
  };

  # login to start ssh-agent
  services.gnome.gnome-keyring.enable = true;
  security = {
    polkit.enable = true;
    pam = {
      services = {
        login.enableGnomeKeyring = true;
        sddm = {
          enable = true;
          enableGnomeKeyring = true;
        };
      };
    };
  };

  # catppuccin
  catppuccin = {
    enable = true;
    autoEnable = true;
    flavor = "mocha";
  };
}
