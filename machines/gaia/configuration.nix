{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./services/immich.nix
    ./services/nix-cache.nix
    ./services/blackvue-sync.nix
    ./services/blackvue-viewer.nix
    ./services/ebooks.nix
    ./services/keystone.nix
    ./services/ups.nix
    ./services/jellyfin.nix
    ./sops.nix
    ./storage/teslausb.nix
    ./services/transmission.nix
    ./storage/samba.nix
    ./services/home-assistant
    inputs.matter-layer.nixosModules.default
    ./services/matter-layer
    ./networking/homepage.nix
    ./services/file-dispatch.nix
    ./services/schedule-display.nix
    ./virtualisation/win11-vfio.nix
  ];

  networking.hostName = "gaia";

  # Cloudflare's browser SSH client only offers these non-ETM SHA-2 MACs.
  # Keep NixOS's preferred ETM algorithms first for regular SSH clients.
  services.openssh.settings.Macs = [
    "hmac-sha2-512-etm@openssh.com"
    "hmac-sha2-256-etm@openssh.com"
    "umac-128-etm@openssh.com"
    "hmac-sha2-256"
    "hmac-sha2-512"
  ];

  # Gaia is a stationary home server. GeoClue can incorrectly move automatic
  # timezone detection between Los Angeles and New York, shifting wall-clock
  # automations such as bathroom day/night behavior and blind schedules.
  services.automatic-timezoned.enable = false;
  time.timeZone = "America/Los_Angeles";

  # Disable the GUI stack on this host by skipping the shared GUI module.
  services.xserver.enable = lib.mkForce false;
  services.pipewire.enable = lib.mkForce false;
  variables.isGui = lib.mkForce false;

  # Don't block activation on "online" detection (the VM networking + bridges can
  # confuse nm-online and make rebuilds fail).
  systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;

  environment.systemPackages =
    [
      pkgs.kitty.terminfo
      pkgs.gh
    ]
    ++ import ./storage/document-tools.nix {inherit config pkgs;};

  # FUSE's setuid helpers are required for user mounts.
  programs.fuse.enable = true;
  systemd.tmpfiles.rules = [
    "d /earth/documents 0770 brandon media - -"
    "d /earth/documents_enc 0770 brandon media - -"
  ];

  # Headless host graphics for GTX 1070 (Pascal); keep X/desktop disabled.
  # To restore passthrough, remove this graphics block and uncomment VM enable
  # below, remove the render group, then build and reboot.
  hardware.graphics.enable = true;
  hardware.enableRedistributableFirmware = true;
  boot.kernelModules = ["nouveau"];

  virtualisation.win11Vfio = {
    # enable = true; # Keep the Windows guest definition and disk for later.
    retainLibvirtHost = true;
    iommu = "amd";
    attachInstallMedia = false;
    network = {
      type = "direct";
      directDev = "enp5s0";
    };
    hostAccess = {
      enable = true;
      networkName = "default";
    };
    gpuDeviceIds = [
      "10de:1b81" # GTX 1070
      "10de:10f0" # HDMI/DP audio
    ];
    gpuDevices = [
      "0000:06:00.0"
      "0000:06:00.1"
    ];
    winIsoPath = "/earth/libvirt/iso/Win11.iso";
    virtioIsoPath = "/earth/libvirt/iso/virtio-win.iso";
    diskPath = "/earth/libvirt/images/win11.qcow2";
    diskSizeGiB = 500;
  };

  users.users.brandon = {
    extraGroups = ["fuse" "render"];
  };

  system.stateVersion = "24.11";
}
