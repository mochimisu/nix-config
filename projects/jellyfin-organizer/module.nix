{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.services.jellyfin-organizer;
  package = pkgs.callPackage ./package.nix {};
  jellyfinOrganizerTool = pkgs.writeShellScriptBin "jellyfin-organizer" ''
    exec ${package}/bin/jellyfin-organizer ${lib.escapeShellArgs [
      "--source"
      cfg.source
      "--target"
      cfg.target
    ]} "$@"
  '';
in {
  options.services.jellyfin-organizer = {
    enable = lib.mkEnableOption "the Jellyfin hardlink organizer";
    source = lib.mkOption {type = lib.types.str;};
    target = lib.mkOption {type = lib.types.str;};
    group = lib.mkOption {
      type = lib.types.str;
      default = "media";
    };
    scanInterval = lib.mkOption {
      type = lib.types.str;
      default = "15m";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [jellyfinOrganizerTool];
    systemd.tmpfiles.rules = ["d /var/lib/jellyfin-organizer 0750 root ${cfg.group} - -"];

    systemd.services.jellyfin-organizer = {
      description = "Build clean Jellyfin hardlink library from downloaded media";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      path = [
        pkgs.coreutils
        jellyfinOrganizerTool
      ];
      serviceConfig = {
        Type = "simple";
        User = "root";
        Group = cfg.group;
        ExecStart = "${jellyfinOrganizerTool}/bin/jellyfin-organizer --watch";
        Restart = "always";
        RestartSec = "10s";
        ReadWritePaths = [
          cfg.target
          "/var/lib/jellyfin-organizer"
        ];
        ReadOnlyPaths = [cfg.source];
      };
    };

    systemd.services.jellyfin-organizer-scan = {
      description = "Reconcile clean Jellyfin hardlink library from downloaded media";
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        Group = cfg.group;
        ExecStart = "${jellyfinOrganizerTool}/bin/jellyfin-organizer";
        ReadWritePaths = [
          cfg.target
          "/var/lib/jellyfin-organizer"
        ];
        ReadOnlyPaths = [cfg.source];
      };
    };

    systemd.timers.jellyfin-organizer-scan = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "5m";
        OnUnitActiveSec = cfg.scanInterval;
        Unit = "jellyfin-organizer-scan.service";
      };
    };
  };
}
