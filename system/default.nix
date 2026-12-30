{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: let
  isGaia = config.networking.hostName == "gaia";
in {
  imports = [
    ./nix
    ./services/obsidian-sync.nix
    ./services/wikimem.nix
  ];

  # Packages
  environment.systemPackages = (import ../lib/packages.nix {inherit pkgs inputs;}).base;

  programs = {
    git.enable = true;
    nh = {
      enable = true;
      flake = "${config.users.users.brandon.home}/stuff/nix-config";
    };
    nix-ld.enable = true;
    nix-index.enable = true;
    zsh.enable = true;
  };

  # Locale
  i18n.defaultLocale = "en_US.UTF-8";
  # Mobile hosts may override this. Stationary hosts can disable it and pin a
  # timezone without fighting an equal-priority shared definition.
  services.automatic-timezoned.enable = lib.mkDefault true;

  # Networking
  networking.networkmanager.enable = true;

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  services.cloudflare-warp.enable = true;

  services.syncthing = {
    enable = true;
    user = "brandon";
    group = "users";
    dataDir = lib.mkDefault "/home/brandon/Sync";
    configDir = lib.mkDefault "/home/brandon/.config/syncthing";
    guiAddress = lib.mkDefault "127.0.0.1:8384";
    openDefaultPorts = true;
    overrideDevices = lib.mkDefault false;
    overrideFolders = lib.mkDefault false;
  };

  # Power
  services.upower.enable = true;

  # Ledger
  hardware.ledger.enable = true;

  # QMK dev
  hardware.keyboard.qmk.enable = true;

  # User
  users.users.brandon = {
    isNormalUser = true;
    # The Gaia installer also imports this account without the host constructor.
    linger = true;
    extraGroups = ["wheel" "networkmanager"]; # Enable sudo + NetworkManager without admin auth.
    packages = with pkgs; [
      tree
    ];
    shell = pkgs.zsh;
  };

  # Allow SSH for brandon
  services.openssh = {
    enable = true;
    extraConfig = ''
      AllowUsers brandon${lib.optionalString isGaia " teslausb"}
    '';
    settings = {
      PermitRootLogin = "no";
    };
  };

  boot = {
    # Latest kernel
    kernelPackages = pkgs.linuxPackages_latest;
    tmp.cleanOnBoot = true;
  };
}
