{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.virtualisation.win11Vfio;

  guest = import ./win11-guest.nix {inherit cfg pkgs lib;};
  inherit (guest) win11Restart ovmfCode ovmfVars ensureDisk defineWin11;

  defaultNetworkXml = pkgs.writeText "libvirt-default-network.xml" ''
    <network>
      <name>default</name>
      <forward mode='nat'/>
      <bridge name='virbr0' stp='on' delay='0'/>
      <ip address='192.168.122.1' netmask='255.255.255.0'>
        <dhcp>
          <range start='192.168.122.2' end='192.168.122.254'/>
        </dhcp>
      </ip>
    </network>
  '';

  ensureDefaultNetwork = pkgs.writeShellScript "ensure-libvirt-default-network" ''
    set -euo pipefail

    uri="qemu:///system"

    if ! ${pkgs.libvirt}/bin/virsh -c "$uri" net-info default >/dev/null 2>&1; then
      ${pkgs.libvirt}/bin/virsh -c "$uri" net-define "${defaultNetworkXml}" >/dev/null
      ${pkgs.libvirt}/bin/virsh -c "$uri" net-autostart default >/dev/null || true
    fi

    ${pkgs.libvirt}/bin/virsh -c "$uri" net-autostart default >/dev/null || true
    ${pkgs.libvirt}/bin/virsh -c "$uri" net-start default >/dev/null 2>&1 || true
  '';
in {
  imports = [./win11-options.nix];

  config = lib.mkIf (cfg.enable || cfg.retainLibvirtHost) {
    assertions = lib.optionals cfg.enable [
      {
        assertion = builtins.pathExists ovmfCode && builtins.pathExists ovmfVars;
        message = "Could not find OVMF firmware images at ${ovmfCode} / ${ovmfVars}.";
      }
    ];

    warnings = lib.optionals cfg.enable (
      (lib.optionals (cfg.gpuDeviceIds == []) [
        "virtualisation.win11Vfio: gpuDeviceIds is empty; vfio-pci binding will be skipped."
      ])
      ++ (lib.optionals (cfg.gpuDevices == []) [
        "virtualisation.win11Vfio: gpuDevices is empty; the VM will be defined without GPU passthrough (SPICE/QXL only)."
      ])
    );

    boot.kernelParams =
      (lib.optionals (cfg.iommu == "intel" || cfg.iommu == "both") ["intel_iommu=on"])
      ++ (lib.optionals (cfg.iommu == "amd" || cfg.iommu == "both") ["amd_iommu=on"])
      ++ ["iommu=pt"]
      ++ (lib.optionals (cfg.enable && cfg.gpuDeviceIds != []) ["vfio-pci.ids=${lib.concatStringsSep "," cfg.gpuDeviceIds}"]);

    boot.initrd.kernelModules = lib.optionals (cfg.enable && cfg.gpuDeviceIds != []) [
      "vfio"
      "vfio_pci"
      "vfio_iommu_type1"
    ];

    boot.blacklistedKernelModules = lib.optionals (cfg.enable && cfg.gpuDeviceIds != []) [
      "nouveau"
      "nvidia"
      "nvidia_drm"
      "nvidia_modeset"
      "nvidia_uvm"
    ];

    boot.extraModprobeConfig = lib.mkAfter (lib.optionalString (cfg.enable && cfg.gpuDeviceIds != []) ''
      options vfio-pci ids=${lib.concatStringsSep "," cfg.gpuDeviceIds} disable_vga=1
    '');

    virtualisation.libvirtd = {
      enable = true;
      qemu = {
        swtpm.enable = true;
      };
    };

    virtualisation.spiceUSBRedirection.enable = true;

    environment.systemPackages = with pkgs;
      [
        libvirt
        qemu
        swtpm
        pciutils
      ]
      ++ lib.optional cfg.enable win11Restart;

    networking.firewall.trustedInterfaces = lib.mkAfter (
      lib.optionals (
        (cfg.network.type == "network" && cfg.network.networkName == "default")
        || (cfg.hostAccess.enable && cfg.hostAccess.networkName == "default")
      ) ["virbr0"]
    );

    systemd.tmpfiles.rules = [
      "d ${builtins.dirOf cfg.winIsoPath} 0755 root root - -"
      "d ${builtins.dirOf cfg.virtioIsoPath} 0755 root root - -"
      "d ${builtins.dirOf cfg.diskPath} 0755 root root - -"
    ];

    users.users.brandon.extraGroups = [
      "kvm"
      "libvirtd"
    ];

    systemd.services.libvirt-default-network =
      lib.mkIf (
        (cfg.network.type == "network" && cfg.network.networkName == "default")
        || (cfg.hostAccess.enable && cfg.hostAccess.networkName == "default")
      ) {
        description = "Ensure libvirt 'default' network is defined and active";
        wantedBy = ["multi-user.target"];
        after = ["libvirtd.service"];
        requires = ["libvirtd.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = ensureDefaultNetwork;
        };
      };

    systemd.services.libvirt-guests = {
      # Don't race /earth-backed disk availability.
      after = ["earth.mount"];
      requires = ["earth.mount"];
      # VFIO passthrough guests cannot be "suspended" with libvirt save.
      # Use shutdown semantics and avoid boot-time auto-start from libvirt-guests.
      environment = {
        ON_BOOT = lib.mkForce "ignore";
        ON_SHUTDOWN = lib.mkForce "shutdown";
        SHUTDOWN_TIMEOUT = lib.mkForce "45";
      };
    };

    systemd.services."win11-${cfg.name}-disk" = lib.mkIf cfg.enable {
      description = "Create libvirt disk for ${cfg.name}";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      before = ["libvirtd.service"];
      unitConfig.RequiresMountsFor = ["/earth"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = ensureDisk;
      };
    };

    systemd.services."win11-${cfg.name}-define" = lib.mkIf cfg.enable {
      description = "Define libvirt domain for ${cfg.name}";
      wantedBy = ["multi-user.target"];
      after =
        ["local-fs.target" "libvirtd.service"]
        ++ (lib.optionals (cfg.network.type == "network" && cfg.network.networkName == "default") ["libvirt-default-network.service"]);
      requires =
        ["libvirtd.service"]
        ++ (lib.optionals (cfg.network.type == "network" && cfg.network.networkName == "default") ["libvirt-default-network.service"]);
      unitConfig.RequiresMountsFor = ["/earth"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = defineWin11;
      };
    };
  };
}
