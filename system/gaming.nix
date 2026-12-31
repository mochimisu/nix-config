{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.gaming) performance;
in {
  config = lib.mkIf config.programs.hyprland.enable (lib.mkMerge [
    {
      # Steam needs the NixOS runtime, firewall integration and kernel support.
      programs.steam = {
        enable = true;
        extest.enable = true;
        localNetworkGameTransfers.openFirewall = true;
        extraCompatPackages = [pkgs.proton-ge-bin];
      };
      programs.gamemode.enable = true;
      boot.kernelModules = ["ntsync"];

      # scx_lavd caused visible desktop microstutter on blackmoon.
      services.scx-loader.enable = false;

      # Prefer "none" for NVMe and "kyber" for non-rotational SATA/virt disks.
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="block", KERNEL=="nvme[0-9]n[0-9]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="none"
        ACTION=="add", SUBSYSTEM=="block", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="kyber"
        ACTION=="add", SUBSYSTEM=="block", KERNEL=="vd[a-z]", ATTR{queue/rotational}=="0", ATTR{queue/scheduler}="kyber"
      '';
    }
    (lib.mkIf (performance == "desktop") {
      powerManagement.cpuFreqGovernor = "performance";
    })
    (lib.mkIf (performance != "off") {
      services.irqbalance.enable = true;
      services.ananicy = {
        enable = true;
        package = pkgs.ananicy-cpp;
        rulesProvider = pkgs.ananicy-rules-cachyos;
      };

      zramSwap = {
        enable = true;
        memoryPercent = 50;
        algorithm = "zstd";
      };

      programs.gamemode.settings = {
        general = {
          renice = 15;
          ioprio = 0;
          softrealtime = "auto";
          desiredgov = "performance";
          inhibit_screensaver = 1;
        };
      };

      boot.kernel.sysctl = {
        # Keep swap fallback less eager on gaming desktops with physical swap.
        "vm.swappiness" = 10;
        # Hold onto inode/dentry caches a bit longer to reduce disk churn.
        "vm.vfs_cache_pressure" = 50;
        # Helps avoid VM map exhaustion in some Wine/Proton titles and modded games.
        "vm.max_map_count" = 2147483642;
      };
    })
    (lib.mkIf (performance == "mobile") {
      systemd.services.ac-power-governor = {
        description = "Set CPU governor based on AC adapter state";
        wantedBy = ["multi-user.target"];
        after = ["multi-user.target"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "ac-power-governor" ''
            set -eu

            governor="powersave"
            for supply in /sys/class/power_supply/*; do
              [ -d "$supply" ] || continue
              [ -f "$supply/type" ] || continue
              [ -f "$supply/online" ] || continue
              if [ "$(cat "$supply/type")" = "Mains" ] && [ "$(cat "$supply/online")" = "1" ]; then
                governor="performance"
                break
              fi
            done

            for cpu_gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
              [ -w "$cpu_gov" ] || continue
              printf '%s' "$governor" > "$cpu_gov"
            done
          '';
        };
      };

      services.udev.extraRules = ''
        SUBSYSTEM=="power_supply", ATTR{type}=="Mains", ACTION=="add|change", TAG+="systemd", ENV{SYSTEMD_WANTS}+="ac-power-governor.service"
      '';
    })
  ]);
}
