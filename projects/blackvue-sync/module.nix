{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.blackvue-sync;
  inherit (cfg) cameras;
  blackvuesyncWithStatus = pkgs.callPackage ./package.nix {};
  statusFile = camera: "${camera.destination}/.blackvue-status.json";
  inherit (lib) mkOption types;
  cameraType = types.submodule {
    options = {
      serviceName = mkOption {type = types.strMatching "[a-zA-Z0-9_-]+";};
      label = mkOption {type = types.str;};
      address = mkOption {type = types.str;};
      destination = mkOption {type = types.strMatching "/[^[:space:]%]+";};
      interval = mkOption {
        type = types.str;
        default = "15min";
      };
      keepDays = mkOption {
        type = types.ints.positive;
        default = 90;
      };
      maxDiskPercent = mkOption {
        type = types.ints.between 1 100;
        default = 90;
      };
      retryAfter = mkOption {
        type = types.str;
        default = "1h";
      };
    };
  };
  serviceEntries =
    lib.concatMap (camera: let
      workerName = "${camera.serviceName}-worker";
    in [
      {
        name = camera.serviceName;
        value = {
          description = "Sync ${camera.label} BlackVue recordings from dashcam";
          restartIfChanged = false;
          stopIfChanged = false;
          unitConfig.X-OnlyManualStart = true;
          after = ["network-online.target"];
          wants = ["network-online.target"];
          serviceConfig = {
            Type = "oneshot";
            User = "root";
            Group = "root";
            ExecStart = "${pkgs.systemd}/bin/systemctl start --no-block ${workerName}.service";
          };
        };
      }
      {
        name = workerName;
        value = {
          description = "Run ${camera.label} BlackVue recordings sync from dashcam";
          restartIfChanged = false;
          stopIfChanged = false;
          unitConfig.X-OnlyManualStart = true;
          after = ["network-online.target"];
          wants = ["network-online.target"];
          serviceConfig = {
            Type = "oneshot";
            User = "root";
            Group = "root";
            Environment = [
              "BLACKVUE_KEEP_DAYS=${toString camera.keepDays}"
              "BLACKVUE_MAX_DISK=${toString camera.maxDiskPercent}"
              "BLACKVUE_RETRY=${camera.retryAfter}"
            ];
            WorkingDirectory = camera.destination;
            Nice = 10;
            ExecStart = let
              args = lib.escapeShellArgs [
                camera.address
                camera.destination
                (statusFile camera)
                "${workerName}.service"
              ];
            in "${blackvuesyncWithStatus}/bin/blackvuesync-with-status ${args}";
          };
        };
      }
    ])
    cameras;

  timerEntries =
    map (camera: {
      name = camera.serviceName;
      value = {
        enable = true;
        wantedBy = ["timers.target"];
        timerConfig = {
          OnActiveSec = camera.interval;
          OnUnitActiveSec = camera.interval;
          Unit = "${camera.serviceName}.service";
        };
      };
    })
    cameras;
in {
  options.services.blackvue-sync = {
    enable = lib.mkEnableOption "BlackVue sync workers";
    cameras = mkOption {
      type = types.listOf cameraType;
      default = [];
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          cameras
          != []
          && lib.allUnique (map (c: c.destination) cameras)
          && lib.allUnique (map (e: e.name) serviceEntries);
        message = "BlackVue needs distinct camera destinations and launcher/worker unit names.";
      }
    ];
    environment.systemPackages = [blackvuesyncWithStatus.blackvuesync blackvuesyncWithStatus];
    systemd.services = builtins.listToAttrs serviceEntries;
    systemd.timers = builtins.listToAttrs timerEntries;
  };
}
