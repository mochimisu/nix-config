{
  config,
  lib,
  pkgs,
}: {
  # Avoid serial probing races on the Thread radio (common with ttyACM devices).
  networking.modemmanager.enable = lib.mkForce false;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Keep the Thread radio awake; autosuspend can destabilize OTBR/RCP transport.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="303a", ATTR{idProduct}=="831a", ATTR{serial}=="DCB4D9123AF0", TEST=="power/control", ATTR{power/control}="on"
    ACTION=="add|change", SUBSYSTEM=="tty", ATTRS{idVendor}=="303a", ATTRS{idProduct}=="831a", ENV{ID_MM_DEVICE_IGNORE}="1"
    # Realtek RTL8761BU Bluetooth adapter: keep it out of USB autosuspend or it
    # can time out, reset, and come back as a new hci index mid-commissioning.
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="0bda", ATTR{idProduct}=="a729", TEST=="power/control", ATTR{power/control}="on"
  '';

  # mDNS is required for many Matter devices (discovery + commissioning).
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    nssmdns6 = true;
    openFirewall = true;
  };

  networking.firewall = {
    # Matter operates over UDP/5540.
    allowedUDPPorts = [
      5540
    ];
    allowedTCPPorts = [
      8123
      config.gaia.homeAssistant.matterjs.port
    ];

    # Thread/Matter event reports may enter Gaia either directly through the
    # local ZBT-2 OTBR (`wpan0`) or through same-dataset Ethernet border routers
    # such as the Aqara M3 hubs and IKEA DIRIGERA on `enp5s0`. Thread OMR
    # prefixes are ULA /64s and can change when the dataset is rebuilt, so keep
    # the Ethernet fallback broad enough for any current same-LAN border router
    # while still scoped to Matter-over-Thread traffic.
    trustedInterfaces = lib.mkAfter [
      "wpan0"
    ];
    extraCommands = ''
      ${pkgs.iptables}/bin/ip6tables -A nixos-fw -i enp5s0 -s fc00::/7 -p udp --dport 5540 -j nixos-fw-accept -m comment --comment "Allow Matter-over-Thread from ULA OMR routes via Ethernet border routers"
      ${pkgs.iptables}/bin/ip6tables -A nixos-fw -i enp5s0 -s fc00::/7 -p udp --sport 5540 -j nixos-fw-accept -m comment --comment "Allow Matter-over-Thread replies from ULA OMR routes via Ethernet border routers"
    '';
  };

  boot.kernel.sysctl = {
    "net.ipv4.ip_forward" = 1;
    "net.ipv6.conf.all.forwarding" = 1;
    "net.ipv6.conf.default.forwarding" = 1;
    "net.ipv6.conf.all.disable_ipv6" = 0;
    "net.ipv6.conf.default.disable_ipv6" = 0;
    # When forwarding is enabled, keep RA processing active on the infra NIC
    # so Thread/Matter route updates are not dropped.
    "net.ipv6.conf.enp5s0.accept_ra" = 2;
    "net.ipv6.conf.enp5s0.accept_ra_rt_info_max_plen" = 64;
  };
  boot.kernelModules = [
    "ip6table_filter"
    "ip6table_nat"
    "iptable_filter"
    "iptable_nat"
    "nf_conntrack"
    "nf_nat"
  ];

  # NetworkManager can occasionally reset per-interface RA handling on links where
  # forwarding is enabled. Re-assert accept_ra on the HA infra NIC so alternate
  # Thread BRs (e.g. Aqara M3) remain usable during OTBR recovery.
  systemd.services.enforce-enp5s0-accept-ra = {
    description = "Enforce IPv6 RA acceptance on enp5s0 for Thread BR failover";
    after = [
      "NetworkManager.service"
      "network-online.target"
    ];
    wants = [
      "NetworkManager.service"
      "network-online.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "enforce-enp5s0-accept-ra" ''
        set -euo pipefail
        ${pkgs.procps}/bin/sysctl -w net.ipv6.conf.enp5s0.accept_ra=2 >/dev/null
        ${pkgs.procps}/bin/sysctl -w net.ipv6.conf.enp5s0.accept_ra_rt_info_max_plen=64 >/dev/null
      '';
    };
  };

  systemd.timers.enforce-enp5s0-accept-ra = {
    enable = true;
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "2min";
      Unit = "enforce-enp5s0-accept-ra.service";
    };
  };
}
