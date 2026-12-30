# Guest resources are evaluated only when the Windows VM is enabled.
{
  cfg,
  pkgs,
  lib,
}: let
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

  ovmfDir = "${pkgs.OVMF.fd}/FV";
  ovmfCode = "${ovmfDir}/OVMF_CODE.fd";
  ovmfVars = "${ovmfDir}/OVMF_VARS.fd";

  installMediaXml =
    if cfg.attachInstallMedia
    then ''
      <disk type='file' device='cdrom'>
        <driver name='qemu' type='raw'/>
        <source file='${cfg.winIsoPath}'/>
        <target dev='sda' bus='sata'/>
        <readonly/>
      </disk>

      <disk type='file' device='cdrom'>
        <driver name='qemu' type='raw'/>
        <source file='${cfg.virtioIsoPath}'/>
        <target dev='sdb' bus='sata'/>
        <readonly/>
      </disk>
    ''
    else "";

  spiceXml =
    if cfg.spice.enable
    then ''
      <graphics type='spice' autoport='yes' listen='${cfg.spice.listenAddress}'>
        <listen type='address' address='${cfg.spice.listenAddress}'/>
      </graphics>
      <video>
        <model type='qxl' ram='65536' vram='65536' vgamem='16384' heads='1' primary='yes'/>
      </video>
    ''
    else ''
      <video>
        <model type='none'/>
      </video>
    '';

  interfaceXml =
    if cfg.network.type == "bridge"
    then ''
      <interface type='bridge'>
        <source bridge='${cfg.network.bridgeName}'/>
        <model type='virtio'/>
      </interface>
    ''
    else if cfg.network.type == "direct"
    then ''
      <interface type='direct'>
        <source dev='${cfg.network.directDev}' mode='${cfg.network.directMode}'/>
        <model type='virtio'/>
      </interface>
    ''
    else ''
      <interface type='network'>
        <source network='${cfg.network.networkName}'/>
        <model type='virtio'/>
      </interface>
    '';

  hostAccessInterfaceXml = lib.optionalString cfg.hostAccess.enable ''
    <interface type='network'>
      <source network='${cfg.hostAccess.networkName}'/>
      <model type='virtio'/>
    </interface>
  '';

  pciAddrToHostdev = addr: let
    m = builtins.match "([0-9a-fA-F]{4}):([0-9a-fA-F]{2}):([0-9a-fA-F]{2})\\.([0-7])" addr;
  in
    if m == null
    then throw "virtualisation.win11Vfio.gpuDevices must look like 0000:0a:00.0 (got: ${addr})"
    else ''
      <hostdev mode='subsystem' type='pci' managed='yes'>
        <source>
          <address domain='0x${builtins.elemAt m 0}' bus='0x${builtins.elemAt m 1}' slot='0x${builtins.elemAt m 2}' function='0x${builtins.elemAt m 3}'/>
        </source>
      </hostdev>
    '';

  hostdevsXml = lib.concatStringsSep "\n" (map pciAddrToHostdev cfg.gpuDevices);

  win11DomainXml = pkgs.writeText "win11-${cfg.name}.xml" ''
    <domain type='kvm'>
      <name>${cfg.name}</name>
      <memory unit='MiB'>${toString cfg.memoryMiB}</memory>
      <currentMemory unit='MiB'>${toString cfg.memoryMiB}</currentMemory>
      <vcpu placement='static'>${toString cfg.vcpus}</vcpu>
      <os>
        <type arch='x86_64' machine='q35'>hvm</type>
        <loader readonly='yes' type='pflash'>${ovmfCode}</loader>
        <nvram template='${ovmfVars}'>/var/lib/libvirt/qemu/nvram/${cfg.name}_VARS.fd</nvram>
        <boot dev='cdrom'/>
        <boot dev='hd'/>
      </os>
      <features>
        <acpi/>
        <apic/>
        <hyperv mode='custom'>
          <relaxed state='on'/>
          <vapic state='on'/>
          <spinlocks state='on' retries='8191'/>
          <vpindex state='on'/>
          <runtime state='on'/>
          <synic state='on'/>
          <stimer state='on'/>
          <reset state='on'/>
          <vendor_id state='on' value='NixOSKVM'/>
        </hyperv>
        <kvm>
          <hidden state='on'/>
        </kvm>
      </features>
      <cpu mode='host-passthrough' check='none' migratable='on'>
        <feature policy='disable' name='hypervisor'/>
      </cpu>
      <clock offset='localtime'>
        <timer name='hpet' present='no'/>
        <timer name='hypervclock' present='yes'/>
      </clock>
      <devices>
        <emulator>${pkgs.qemu_kvm}/bin/qemu-system-x86_64</emulator>

        <disk type='file' device='disk'>
          <driver name='qemu' type='qcow2' discard='unmap'/>
          <source file='${cfg.diskPath}'/>
          <target dev='vda' bus='virtio'/>
        </disk>

        ${installMediaXml}

        <controller type='usb' model='qemu-xhci'/>
        <controller type='sata' index='0'/>
        <controller type='pci' model='pcie-root'/>

        ${interfaceXml}
        ${hostAccessInterfaceXml}

        <tpm model='tpm-crb'>
          <backend type='emulator' version='2.0'/>
        </tpm>

        ${hostdevsXml}

        ${spiceXml}
        <sound model='ich9'/>
        <input type='tablet' bus='usb'/>
        <input type='mouse' bus='ps2'/>
        <input type='keyboard' bus='ps2'/>
      </devices>
    </domain>
  '';

  defineWin11 = pkgs.writeShellScript "define-win11-${cfg.name}" ''
    set -euo pipefail

    uri="qemu:///system"
    name="${cfg.name}"
    xml="${win11DomainXml}"

    if [ "${toString cfg.attachInstallMedia}" = "1" ]; then
      if [ ! -r "${cfg.winIsoPath}" ]; then
        exit 0
      fi
      if [ ! -r "${cfg.virtioIsoPath}" ]; then
        exit 0
      fi
    fi

    if ${pkgs.libvirt}/bin/virsh -c "$uri" dominfo "$name" >/dev/null 2>&1; then
      state="$(${pkgs.libvirt}/bin/virsh -c "$uri" domstate "$name" | ${pkgs.coreutils}/bin/tr -d '\r')"
      if [ "$state" = "running" ]; then
        exit 0
      fi

      # Don't fail the host activation if a domain already exists (or libvirt
      # refuses to redefine it). If you need to apply a changed definition:
      #   virsh -c qemu:///system undefine --nvram "$name"
      #   systemctl start "win11-$name-define.service"
      ${pkgs.libvirt}/bin/virsh -c "$uri" define "$xml" >/dev/null 2>&1 || exit 0
      exit 0
    fi

    ${pkgs.libvirt}/bin/virsh -c "$uri" define "$xml" >/dev/null
  '';

  ensureDisk = pkgs.writeShellScript "ensure-win11-disk-${cfg.name}" ''
    set -euo pipefail

    img="${cfg.diskPath}"
    if [ -e "$img" ]; then
      exit 0
    fi

    ${pkgs.coreutils}/bin/install -d -m 0755 "$(${pkgs.coreutils}/bin/dirname "$img")"
    ${pkgs.qemu}/bin/qemu-img create -f qcow2 "$img" "${toString cfg.diskSizeGiB}G" >/dev/null

    if ${pkgs.coreutils}/bin/id -u libvirt-qemu >/dev/null 2>&1; then
      ${pkgs.coreutils}/bin/chown libvirt-qemu:kvm "$img" || true
    fi
    ${pkgs.coreutils}/bin/chmod 0660 "$img"
  '';
in {
  inherit win11Restart ovmfCode ovmfVars ensureDisk defineWin11;
}
