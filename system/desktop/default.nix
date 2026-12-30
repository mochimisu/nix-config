{
  pkgs,
  inputs,
  lib,
  ...
}: {
  imports = [./session.nix inputs.flatpaks.nixosModules.nix-flatpak];

  # Shared policy, not a fleet activation. Ordinary per-home assignments win.
  home-manager.sharedModules = [
    ({lib, ...}: {
      variables.desktopStyle.kirakira.enable = lib.mkDefault true;
    })
  ];

  # Packages
  environment.systemPackages = (import ../../lib/packages.nix {inherit pkgs inputs;}).gui;

  programs = {
    steam = {
      enable = true;
      extest.enable = true;
      localNetworkGameTransfers.openFirewall = true;
      extraCompatPackages = with pkgs; [
        proton-ge-bin
      ];
    };
    gamemode.enable = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;
  services.dbus.implementation = "broker";
  services.power-profiles-daemon.enable = true;

  # Fonts
  fonts.packages = (import ../../lib/packages.nix {inherit pkgs inputs;}).fonts;

  # Gamepad remapping
  services.input-remapper.enable = true;

  # Audio
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  services.flatpak = {
    enable = lib.mkDefault true;
    packages = [
      {
        appId = "com.bambulab.BambuStudio";
        origin = "flathub";
      }
    ];
  };

  boot.kernelModules = [
    # Recent Proton titles are more stable when ntsync is available.
    "ntsync"
  ];
}
