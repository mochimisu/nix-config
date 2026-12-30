{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  # Query the kernel table without resolving paths through a possibly dead FUSE mount.
  docsMountState = ''
    MOUNT_DIR=/earth/documents
    if mount_type="$(${pkgs.util-linux}/bin/findmnt --kernel=mountinfo --nocanonicalize --raw --noheadings --mountpoint "$MOUNT_DIR" --output FSTYPE)"; then
      if [ "$mount_type" != fuse.gocryptfs ]; then
        echo "Unexpected filesystem at $MOUNT_DIR; inspect findmnt before proceeding." >&2
        exit 1
      fi
    else
      status=$?
      if [ "$status" -ne 1 ]; then
        echo "Cannot read mount state for $MOUNT_DIR; inspect findmnt before proceeding." >&2
        exit 1
      fi
      mount_type=
    fi
  '';

  mountDocs = pkgs.writeShellScriptBin "mountdocs" ''
    set -euo pipefail
    # gocryptfs must find the privileged NixOS FUSE helper before package binaries.
    export PATH=${config.security.wrapperDir}:"$PATH"
    ${docsMountState}

    if [ -n "$mount_type" ]; then
      if ${pkgs.coreutils}/bin/timeout --kill-after=1s 5s ${pkgs.coreutils}/bin/stat -L -- "$MOUNT_DIR/." >/dev/null 2>&1; then
        echo "$MOUNT_DIR is already mounted and responding."
        exit 0
      fi
      echo "$MOUNT_DIR is mounted but unavailable or stale. Close users of the mount, run umountdocs, then retry mountdocs. No mount was changed." >&2
      exit 1
    fi

    ENC_DIR=/earth/documents_enc
    if ! [ -d "$ENC_DIR" ]; then
      echo "Encrypted directory $ENC_DIR does not exist or is inaccessible." >&2
      exit 1
    fi
    if ! [ -d "$MOUNT_DIR" ]; then
      ${pkgs.coreutils}/bin/install -d -m 0770 "$MOUNT_DIR"
    fi
    exec ${pkgs.gocryptfs}/bin/gocryptfs "$ENC_DIR" "$MOUNT_DIR" "$@"
  '';

  umountDocs = pkgs.writeShellScriptBin "umountdocs" ''
    set -euo pipefail
    ${docsMountState}

    if [ -z "$mount_type" ]; then
      echo "$MOUNT_DIR is not currently mounted."
      exit 0
    fi
    if ! ${pkgs.coreutils}/bin/timeout --kill-after=1s 5s ${pkgs.coreutils}/bin/stat -L -- "$MOUNT_DIR/." >/dev/null 2>&1; then
      echo "$MOUNT_DIR is unavailable or stale; attempting a normal unmount." >&2
    fi
    if ! ${config.security.wrapperDir}/fusermount3 -u "$MOUNT_DIR"; then
      echo "Normal unmount failed. Close processes using $MOUNT_DIR, inspect findmnt, and retry umountdocs. No forced or lazy unmount was attempted." >&2
      exit 1
    fi
  '';

  win11Restart = pkgs.writeShellScriptBin "win11-restart" ''
    set -euo pipefail

    if [ "$(${pkgs.coreutils}/bin/id -u)" -ne 0 ]; then
      exec sudo "$0" "$@"
    fi

    name="''${1:-win11}"
    uri="qemu:///system"

    ${pkgs.systemd}/bin/systemctl start libvirtd.service
    if ${pkgs.systemd}/bin/systemctl status libvirt-default-network.service >/dev/null 2>&1; then
      ${pkgs.systemd}/bin/systemctl start libvirt-default-network.service || true
    fi
    ${pkgs.systemd}/bin/systemctl start "win11-$name-disk.service" || true

    if ${pkgs.libvirt}/bin/virsh -c "$uri" dominfo "$name" >/dev/null 2>&1; then
      state="$(${pkgs.libvirt}/bin/virsh -c "$uri" domstate "$name" | ${pkgs.coreutils}/bin/tr -d '\r')"
      if [ "$state" = "running" ]; then
        ${pkgs.libvirt}/bin/virsh -c "$uri" destroy "$name" || true
      fi
      ${pkgs.libvirt}/bin/virsh -c "$uri" undefine --nvram "$name" || true
    fi

    ${pkgs.systemd}/bin/systemctl reset-failed "win11-$name-define.service" || true
    ${pkgs.systemd}/bin/systemctl start "win11-$name-define.service"
    ${pkgs.libvirt}/bin/virsh -c "$uri" start "$name"
  '';
in {

  imports = [
    ./nix-cache.nix
    ./blackvue-sync.nix
    ./blackvue-viewer.nix
    ./ebooks.nix
    ./keystone.nix
    ./ups.nix
    ./jellyfin.nix
    ./sops.nix
    ./teslausb.nix
    ./transmission.nix
    ./samba.nix
    ./home-assistant
    inputs.matter-layer.nixosModules.default
    ./matter-layer
    ./homepage.nix
    ./file-dispatch.nix
    ./schedule-display.nix
    ./win11-vfio.nix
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

  # Installing fuse alone does not provide the setuid helpers for user mounts.
  programs.fuse.enable = true;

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

  environment.systemPackages = [
    pkgs.kitty.terminfo
    pkgs.gh
    pkgs.gocryptfs
    mountDocs
    umountDocs
    # win11Restart # Restore along with the VM below.
  ];

  services.immich = {
    enable = true;
    host = "0.0.0.0";
    port = 2283;
    openFirewall = true;
    mediaLocation = "/earth/immich-app";
    accelerationDevices = null;
  };

  # Headless host graphics for GTX 1070 (Pascal); keep X/desktop disabled.
  # To restore passthrough, remove this graphics block and uncomment VM enable
  # and win11Restart below, remove the render group, then build and reboot.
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

  # Keep the Immich database on the same disk as the media so it can be moved as
  # a unit (note: raw PGDATA reuse requires the same Postgres major version).
  services.postgresql = {
    # Immich module enables PostgreSQL; we override the storage location.
    # Keep it outside the Immich media folder to avoid permission/cleanup issues.
    dataDir = "/earth/immich-db";
    package = pkgs.postgresql_16;
  };

  users.users.brandon = {
    extraGroups = ["fuse" "render"];
    # Keep the user manager and Codex Remote alive after the final SSH logout.
    linger = true;
  };

  systemd.tmpfiles.rules = [
    "d /earth/documents 0770 brandon media - -"
    "d /earth/documents_enc 0770 brandon media - -"
    "d /earth/immich-app 0775 immich media - -"
    "d /earth/immich-app/library 0775 immich media - -"
    "d /earth/immich-db 0700 postgres postgres - -"
  ];

  system.stateVersion = "24.11";
}
