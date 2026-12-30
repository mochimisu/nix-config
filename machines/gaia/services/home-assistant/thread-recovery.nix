{
  config,
  pkgs,
  inputs,
}: let
  containerImages = import ../../container-images.nix;
  matterServerUnit = "podman-matter-server.service";
  matterThreadZbt2Recover = pkgs.writeShellApplication {
    name = "matter-thread-zbt2-recover";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.iproute2
      pkgs.systemd
    ];
    text = builtins.readFile ./scripts/matter-thread-zbt2-recover.sh;
  };
in {
  environment.systemPackages = [
    matterThreadZbt2Recover
  ];

  # Detects Thread/RCP bad states and self-heals OTBR + Matter server.
  systemd.services.matter-thread-watchdog = let
    threadWatchdog = inputs.matter-tools.lib.watchdog {
      inherit pkgs;
      otbrImage = containerImages.otbr;
      recover = matterThreadZbt2Recover;
    };
  in {
    enable = true;
    description = "Watchdog for Matter/Thread bad states";
    wantedBy = ["multi-user.target"];
    after = [
      "podman-otbr.service"
      matterServerUnit
      "network-online.target"
    ];
    wants = [
      "podman-otbr.service"
      matterServerUnit
      "network-online.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "matter-thread-watchdog-fast";
      RuntimeDirectoryMode = "0700";
      RuntimeDirectoryPreserve = "yes";
      EnvironmentFile = config.sops.secrets."matter-env".path;
      ExecStart = "${threadWatchdog}/bin/matter-thread-watchdog";
      # Avoid false failures caused by lingering podman exec cleanup helpers.
      KillMode = "none";
      TimeoutStopSec = "5s";
    };
  };

  systemd.timers.matter-thread-watchdog = {
    enable = true;
    wantedBy = ["timers.target"];
    timerConfig = {
      OnBootSec = "3min";
      OnUnitInactiveSec = "1min";
      Unit = "matter-thread-watchdog.service";
    };
  };
}
