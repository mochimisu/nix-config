{
  config,
  pkgs,
  lib,
  ...
}: {
  imports = [
    ./sddm
    ../../system/hardware/nvidia.nix
    ./services/uni-sync.nix
    ./steam-pointer.nix
  ];

  # Local policy
  gaming.performance = "desktop";

  # NixOS
  services.syncthing.settings.folders = (import ../../lib/obsidian.nix).retiredFolders;
  networking.hostName = "blackmoon";
  # GeoClue has occasionally alternated between Los Angeles and New York while
  # this stationary desktop is under load, making every local-time display jump
  # by three hours. Keep location-based timezone changes for mobile hosts only.
  services.automatic-timezoned.enable = false;
  time.timeZone = "America/Los_Angeles";

  # Follow XanMod main; the unqualified package selects LTS and lacks the
  # Steam Frame adapter driver on 6.18.
  boot.kernelPackages = lib.mkForce pkgs.linuxPackages_xanmod_latest;
  # The shared beta driver (595.45.04) fails against Linux 7.2 headers.
  hardware.nvidia.package = lib.mkForce config.boot.kernelPackages.nvidiaPackages.stable;
  environment.systemPackages = with pkgs; [
    samba
    spacenavd
  ];

  users.users.brandon.extraGroups = ["fuse" "dialout"];
  services.hardware.bolt.enable = true;

  services.xserver.xkb = {
    layout = "us";
    variant = "dvorak";
  };

  services.hardware.openrgb.enable = true;

  #v4l2loopback for screen sharing
  boot.extraModulePackages = with config.boot.kernelPackages; [
    v4l2loopback
  ];
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=1 video_nr=10 card_label="VirtualCam" exclusive_caps=1
  '';
  boot.kernelModules = [
    # sensors for temps
    "nct6775"
    # loopback for screen sharing
    "v4l2loopback"
  ];
  boot.kernelParams = [
    "acpi_enforce_resources=lax"
    # disable GSP for frame stuttering
    "NVreg_EnableGpuFirmware=0"
  ];
  boot.kernel.sysctl = {
    "fs.inotify.max_user_watches" = 1048576;
  };

  # consistent udev for highflownext
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="hwmon", ATTRS{idVendor}=="0c70", ATTRS{idProduct}=="f012", ATTRS{serial}=="03550-34834", RUN+="/bin/sh -c 'ln -s /sys$devpath /dev/highflow_next'"
  '';

  # fix sddm, eDP-3 (ultrawide) doesnt show with wayland.
  services.xserver.enable = lib.mkForce config.programs.hyprland.enable;
  services.displayManager.sddm.wayland.enable = lib.mkForce false;

  system.stateVersion = "24.11";
}
