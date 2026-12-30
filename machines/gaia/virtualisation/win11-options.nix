{lib, ...}: {
  options.virtualisation.win11Vfio = {
    enable = lib.mkEnableOption "Windows 11 VFIO VM (libvirt + GPU passthrough)";
    retainLibvirtHost = lib.mkEnableOption "existing libvirt host infrastructure without the Windows guest";

    name = lib.mkOption {
      type = lib.types.str;
      default = "win11";
    };

    iommu = lib.mkOption {
      type = lib.types.enum ["intel" "amd" "both"];
      default = "both";
    };

    spice = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Expose a SPICE console (QXL). Disable for a pure GPU-passthrough (headless) VM.";
      };

      listenAddress = lib.mkOption {
        type = lib.types.str;
        default = "127.0.0.1";
        description = "SPICE listen address (only used when spice.enable = true).";
      };
    };

    network = {
      type = lib.mkOption {
        type = lib.types.enum ["network" "bridge" "direct"];
        default = "network";
        description = "Use libvirt NAT network (network), a host bridge (bridge), or a macvtap-style direct interface (direct).";
      };

      networkName = lib.mkOption {
        type = lib.types.str;
        default = "default";
        description = "libvirt network name (only used when network.type = \"network\").";
      };

      bridgeName = lib.mkOption {
        type = lib.types.str;
        default = "br0";
        description = "Host bridge interface name (only used when network.type = \"bridge\").";
      };

      directDev = lib.mkOption {
        type = lib.types.str;
        default = "enp5s0";
        description = "Host NIC device name (only used when network.type = \"direct\").";
      };

      directMode = lib.mkOption {
        type = lib.types.enum ["bridge" "vepa" "private" "passthrough"];
        default = "bridge";
        description = "Direct interface mode (only used when network.type = \"direct\").";
      };
    };

    hostAccess = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Add a second NIC on a libvirt network (default: 'default') so the VM can always reach the host (useful with macvtap/direct, where host<->guest traffic is blocked).";
      };

      networkName = lib.mkOption {
        type = lib.types.str;
        default = "default";
        description = "libvirt network name for the host-access NIC.";
      };
    };

    gpuDeviceIds = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["10de:1b80" "10de:10f0"];
      description = "PCI vendor:device IDs to bind to vfio-pci (GPU + GPU audio, etc).";
    };

    gpuDevices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["0000:0a:00.0" "0000:0a:00.1"];
      description = "PCI addresses to attach to the VM as hostdev devices.";
    };

    diskPath = lib.mkOption {
      type = lib.types.str;
      default = "/earth/libvirt/images/win11.qcow2";
    };

    diskSizeGiB = lib.mkOption {
      type = lib.types.int;
      default = 200;
    };

    attachInstallMedia = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Attach Windows + VirtIO ISO drives (set false after install).";
    };

    memoryMiB = lib.mkOption {
      type = lib.types.int;
      default = 16384;
    };

    vcpus = lib.mkOption {
      type = lib.types.int;
      default = 8;
    };

    winIsoPath = lib.mkOption {
      type = lib.types.str;
      default = "/earth/libvirt/iso/Win11.iso";
    };

    virtioIsoPath = lib.mkOption {
      type = lib.types.str;
      default = "/earth/libvirt/iso/virtio-win.iso";
    };
  };
}
