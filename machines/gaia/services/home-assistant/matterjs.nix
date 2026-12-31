{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.gaia.homeAssistant.matterjs;
  otbrSystemdDeps = [
    "otbr-ensure-dataset.service"
  ];

  matterjsDataDir = "/earth/home-assistant/matterjs-server";
  matterjsOtaDir = "${matterjsDataDir}/ota-provider";
  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.websockets
  ]);

  setThreadDatasetScript =
    pkgs.writeText "matterjs-set-thread-dataset.py"
    (builtins.readFile ./scripts/matterjs-set-thread-dataset.py);

  setThreadDataset = pkgs.writeShellApplication {
    name = "matterjs-set-thread-dataset";
    runtimeInputs = [
      pythonEnv
    ];
    text = ''
      set -euo pipefail
      export MATTERJS_THREAD_DATASET_WS_URL="''${1:-${cfg.wsUrl}}"
      exec ${pythonEnv}/bin/python3 ${setThreadDatasetScript}
    '';
  };
in {
  options.gaia.homeAssistant.matterjs = {
    image = lib.mkOption {
      type = lib.types.str;
      default = (import ../../container-images.nix).matterjs;
      description = "matter-js/matterjs-server immutable image reference to use for Gaia's primary Matter backend.";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 5580;
      description = "WebSocket/dashboard port for Gaia's primary Matter backend.";
    };
    wsUrl = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "ws://127.0.0.1:${toString cfg.port}/ws";
      description = "Local endpoint used by Gaia's Matter services and command-line tools.";
    };
  };

  config = {
    virtualisation.oci-containers.containers.matter-server = {
      inherit (cfg) image;
      pull = "missing";
      autoStart = true;
      environment = {
        STORAGE_PATH = "/data";
        PORT = toString cfg.port;
        LISTEN_ADDRESS = "0.0.0.0";
        LOG_LEVEL = "debug";
        PRIMARY_INTERFACE = "enp5s0";
        ENABLE_TEST_NET_DCL = "true";
        OTA_PROVIDER_DIR = "/data/ota-provider";
        BLUETOOTH_ADAPTER = "1";
      };
      volumes = [
        "${matterjsDataDir}:/data"
        "/earth/home-assistant/matter-server/paa-root-certs:/data/paa-root-certs:ro"
        "/run/dbus:/run/dbus:ro"
      ];
      extraOptions = [
        "--network=host"
        "--security-opt=apparmor=unconfined"
        "--user=0:0"
      ];
    };

    systemd.services."podman-matter-server" = {
      after = [
        "earth.mount"
        "network-online.target"
        "podman-otbr.service"
        "otbr-ensure-dataset.service"
        "otbr-prefer-zbt2-router.service"
      ];
      wants = [
        "network-online.target"
        "podman-otbr.service"
        "otbr-ensure-dataset.service"
        "otbr-prefer-zbt2-router.service"
      ];
      requires = ["earth.mount"];
      unitConfig.RequiresMountsFor = ["/earth"];
      serviceConfig.TimeoutStopSec = lib.mkForce "2min";
      preStart = ''
        ${pkgs.coreutils}/bin/mkdir -p /earth/home-assistant/matter-server/paa-root-certs
        ${pkgs.coreutils}/bin/mkdir -p ${matterjsDataDir} ${matterjsDataDir}/ota-provider
      '';
    };

    environment.systemPackages = [
      setThreadDataset
    ];

    systemd.tmpfiles.rules = [
      "d ${matterjsDataDir} 0755 root root - -"
      "d ${matterjsOtaDir} 0755 root root - -"
    ];

    systemd.services.matterjs-set-thread-dataset = {
      description = "Seed Thread credentials into Matter.js";
      wantedBy = [
        "podman-matter-server.service"
      ];
      after =
        [
          "podman-matter-server.service"
          "network-online.target"
        ]
        ++ otbrSystemdDeps;
      wants =
        [
          "network-online.target"
        ]
        ++ otbrSystemdDeps;
      serviceConfig = {
        Type = "oneshot";
        EnvironmentFile = config.sops.secrets."matter-env".path;
        ExecStartPre = "${pkgs.bash}/bin/bash -c 'for i in {1..60}; do (echo > /dev/tcp/127.0.0.1/${toString cfg.port}) >/dev/null 2>&1 && exit 0; sleep 1; done; echo matterjs ws not ready >&2; exit 1'";
        ExecStart = "${setThreadDataset}/bin/matterjs-set-thread-dataset";
      };
    };
  };
}
