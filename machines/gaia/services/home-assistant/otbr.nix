{
  config,
  lib,
  pkgs,
  ...
}: let
  containerImages = import ../../container-images.nix;
in {
  virtualisation.oci-containers.containers.otbr = {
    image = containerImages.otbr;
    autoStart = true;
    environment = {
      BACKBONE_INTERFACE = "enp5s0";
      FIREWALL = "0";
      OTBR_FIREWALL = "0";
      INFRA_IF_NAME = "enp5s0";
      NAT64 = "0";
      # Keep OTBR's native web UI loopback-only and off port 80 so Gaia's
      # nginx homepage can own HTTP normally. homepage.nix proxies it back
      # out for LAN/tailnet users on :8088.
      HTTP_HOST = "127.0.0.1";
      HTTP_PORT = "8080";
    };
    cmd = [
      "--radio-url"
      # Match Home Assistant's ZBT-2 Thread setup: 460800 baud with RTS/CTS.
      "spinel+hdlc+uart:///dev/ttyACM0?uart-baudrate=460800&uart-flow-control"
    ];
    volumes = [
      "/earth/home-assistant/otbr:/data"
    ];
    extraOptions = [
      "--network=host"
      "--cap-add=NET_ADMIN"
      "--cap-add=NET_RAW"
      # The host-side path is prepared by podman-otbr preStart; map it to the
      # container's expected radio path.
      "--device=/run/otbr-thread-radio:/dev/ttyACM0"
      "--device=/dev/net/tun"
    ];
  };

  systemd.services."podman-otbr" = {
    after = ["earth.mount"];
    requires = ["earth.mount"];
    unitConfig = {
      RequiresMountsFor = ["/earth"];
      # Skip start when no ACM serial devices exist at all.
      ConditionPathExistsGlob = "/dev/ttyACM*";
    };
    preStart = ''
      ${pkgs.coreutils}/bin/mkdir -p /earth/home-assistant/otbr

      thread_dev_by_id="/dev/serial/by-id/usb-Nabu_Casa_ZBT-2_DCB4D9123AF0-if00"
      thread_dev=""
      if [ -e "$thread_dev_by_id" ]; then
        thread_dev="$(${pkgs.coreutils}/bin/readlink -f "$thread_dev_by_id" 2>/dev/null || true)"
      fi
      if [ -z "$thread_dev" ]; then
        for candidate in /dev/ttyACM*; do
          if [ -e "$candidate" ]; then
            thread_dev="$candidate"
            break
          fi
        done
      fi
      if [ -z "$thread_dev" ]; then
        echo "podman-otbr: no Thread RCP device found" >&2
        exit 1
      fi
      ${pkgs.coreutils}/bin/ln -sfn "$thread_dev" /run/otbr-thread-radio
      echo "podman-otbr: using Thread RCP $thread_dev"
    '';
    serviceConfig = {
      # OTBR can wedge after transient RCP/USB faults; keep trying automatically.
      Restart = lib.mkForce "always";
      RestartSec = "5s";
    };
  };

  # OTBR can occasionally lose active dataset after RCP/USB faults. Re-seed from
  # decrypted sops env file and bring Thread back up when needed.
  systemd.services.otbr-ensure-dataset = let
    otbrEnsureDataset = pkgs.writeShellApplication {
      name = "otbr-ensure-dataset";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.gnugrep
        pkgs.podman
      ];
      text = lib.replaceStrings ["@otbrImage@"] [containerImages.otbr] (builtins.readFile ./scripts/otbr-ensure-dataset.sh);
    };
  in {
    description = "Ensure OTBR has active Thread dataset";
    after = [
      "podman-otbr.service"
      "network-online.target"
    ];
    wants = [
      "podman-otbr.service"
      "network-online.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      EnvironmentFile = config.sops.secrets."matter-env".path;
      ExecStart = "${otbrEnsureDataset}/bin/otbr-ensure-dataset";
      # podman exec may leave short-lived helper processes behind; do not fail
      # the unit on cgroup cleanup timing issues after successful execution.
      KillMode = "none";
      TimeoutStopSec = "5s";
    };
  };

  systemd.timers.otbr-ensure-dataset = {
    wantedBy = [
      "timers.target"
    ];
    timerConfig = {
      OnBootSec = "20s";
      OnUnitInactiveSec = "30min";
      Unit = "otbr-ensure-dataset.service";
    };
  };

  # Prefer Gaia's ZBT-2 OTBR as an active Thread router. Thread parent and
  # leader selection remains autonomous, but keeping the ZBT-2 router-eligible
  # and quickly promoted avoids it sitting as a child behind the Aqara M3.
  systemd.services.otbr-prefer-zbt2-router = let
    otbrPreferZbt2Router = pkgs.writeShellApplication {
      name = "otbr-prefer-zbt2-router";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.podman
      ];
      text = lib.replaceStrings ["@otbrImage@"] [containerImages.otbr] (builtins.readFile ./scripts/otbr-prefer-zbt2-router.sh);
    };
  in {
    description = "Prefer Gaia ZBT-2 as an active Thread router";
    after = [
      "podman-otbr.service"
      "otbr-ensure-dataset.service"
      "network-online.target"
    ];
    wants = [
      "podman-otbr.service"
      "network-online.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${otbrPreferZbt2Router}/bin/otbr-prefer-zbt2-router";
      KillMode = "none";
      TimeoutStopSec = "5s";
    };
  };

  systemd.timers.otbr-prefer-zbt2-router = {
    wantedBy = [
      "timers.target"
    ];
    timerConfig = {
      OnBootSec = "90s";
      OnUnitInactiveSec = "5min";
      Unit = "otbr-prefer-zbt2-router.service";
    };
  };
}
