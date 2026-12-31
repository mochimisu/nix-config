# NixOS login, session, audio and graphics for machines with a screen.
{
  pkgs,
  inputs,
  ...
}: {
  imports = [
    inputs.catppuccin.nixosModules.catppuccin
    ./hardware/keyboard.nix
    ./desktop/style
  ];

  # Bluetooth, keyring and portal packages come from the services below.
  environment.systemPackages = [pkgs.mesa];
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "wayland";
  };

  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services = {
    libinput.enable = true;
    xserver.enable = false;
    displayManager.sddm = {
      enable = true;
      package = pkgs.kdePackages.sddm;
      wayland.enable = true;
    };
    gnome.gnome-keyring.enable = true;
    blueman.enable = true;
    dbus.implementation = "broker";
    power-profiles-daemon.enable = true;
    input-remapper.enable = true;
    pipewire = {
      enable = true;
      pulse.enable = true;
    };
  };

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

  catppuccin = {
    enable = true;
    autoEnable = true;
    flavor = "mocha";
  };

  # The greeter and console need fonts before any user logs in.
  fonts.packages = (import ../lib/packages.nix pkgs).fonts;
}
