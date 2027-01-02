{
  config,
  inputs,
  pkgs,
  lib,
  ...
}: {
  imports = [
    inputs.sops-nix.nixosModules.sops
    ./nix
    ./nix/cache.nix
    ./services/obsidian-sync.nix
    ./services/wikimem.nix
  ];

  # NixOS daemon and registry
  nixpkgs.config.allowUnfree = true;
  nix = {
    extraOptions = "experimental-features = nix-command flakes";
    registry = {
      nixpkgs.flake = inputs.nixpkgs;
      n.flake = inputs.nixpkgs;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    optimise.automatic = true;
  };

  # System administration and recovery tools, including on the Gaia ISO.
  environment.systemPackages = (import ../lib/packages.nix pkgs).tools;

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

  # Power
  services.upower.enable = true;

  # Ledger
  hardware.ledger.enable = true;

  # QMK dev
  hardware.keyboard.qmk.enable = true;

  # User
  users.users.brandon = {
    isNormalUser = true;
    # The Gaia installer also imports this account without a Home Manager profile.
    linger = true;
    extraGroups = ["wheel" "networkmanager"]; # Enable sudo + NetworkManager without admin auth.
    shell = pkgs.zsh;
  };

  # Allow SSH for brandon
  services.openssh = {
    enable = true;
    settings = {
      AllowUsers = ["brandon"];
      PermitRootLogin = "no";
    };
  };

  boot = {
    # Latest kernel
    kernelPackages = pkgs.linuxPackages_latest;
    tmp.cleanOnBoot = true;
  };
}
