{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  hostName = config.networking.hostName;
  hostLabel = lib.toUpper hostName;
  sambaShares = builtins.attrNames (builtins.removeAttrs config.services.samba.settings ["global"]);
  sambaShare = lib.head sambaShares;
  statsMounts = ["/"] ++ lib.optionals (config.fileSystems ? "/earth") ["/earth"];
  statsMountsJson = builtins.toJSON statsMounts;
  btrfsMounts = builtins.filter (mount: (config.fileSystems.${mount}.fsType or "") == "btrfs") (builtins.attrNames config.fileSystems);
  btrfsMountsJson = builtins.toJSON btrfsMounts;
  otbrWebPort = 8088;
  matterjsWebPort = config.gaia.homeAssistant.matterjs.port;
  lanApps = config.gaia.lanAppPorts;
  lanAddress = "192.168.1.35";
  lanCard = enabled: port: wan:
    lib.optionalString enabled
    ''data-lan-href="http://${lanAddress}:${toString port}/" data-lan-label="LAN · Port ${toString port}" data-wan-href="${wan}" data-wan-label="Private · Google sign-in"'';
  dashboard = inputs.gaia-dashboard.lib.render {
    inherit pkgs statsMountsJson btrfsMountsJson;
    haEnvFile = "/etc/secret/matter-reconcile.env";
    inherit hostName hostLabel sambaShare;
    dotTasksLan = lanCard lanApps.dotTasks 3748 "https://gaia.bwang.dev/dot-tasks/";
    sureLan = lanCard lanApps.sure 3717 "https://sure.bwang.dev/";
    matterjsWebPort = toString matterjsWebPort;
    otbrWebPort = toString otbrWebPort;
    enableFileDispatch = config.services.gaiaMedia.enable;
  };
  inherit (dashboard) homepage statsCollector;
in {
  options.gaia.lanAppPorts = {
    dotTasks = lib.mkEnableOption "Dot Tasks on the trusted Gaia LAN (no app login)";
    sure = lib.mkEnableOption "Sure on the trusted Gaia LAN (HTTP; keeps its own login)";
  };

  config = {
    assertions = lib.optional (lanApps.dotTasks || lanApps.sure) {
      assertion = config.networking.firewall.enable && !config.networking.nftables.enable;
      message = "The Gaia LAN app ports require the existing scoped IPv4 firewall backend.";
    };
    environment.etc = lib.optionalAttrs lanApps.dotTasks {
      "systemd/user/gaia-task-board.service.d/50-gaia-lan.conf".text = ''
        [Service]
        Environment=GAIA_BOARD_LAN_IP=${lanAddress}
      '';
    };
    home-manager.users = lib.mkIf lanApps.sure {
      brandon.home.file.".config/containers/systemd/sure-finance-web.container.d/50-gaia-lan.conf".text = ''
        [Container]
        PublishPort=${lanAddress}:3717:3000
      '';
    };
    networking.firewall.extraCommands = lib.mkAfter (lib.concatMapStrings (
      port: ''
        ${pkgs.iptables}/bin/iptables -A nixos-fw -i enp5s0 -s 192.168.1.0/24 -d ${lanAddress}/32 -p tcp --dport ${toString port} -j nixos-fw-accept
      ''
    ) (lib.optional lanApps.dotTasks 3748 ++ lib.optional lanApps.sure 3717));

    services.nginx = import ./homepage-routes.nix {
      inherit homepage matterjsWebPort otbrWebPort;
      matterLayerPort = config.services.matter-layer.port;
    };

    systemd.services.gaia-homepage-stats = {
      description = "Gaia homepage live stats writer";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      serviceConfig = {
        ExecStart = statsCollector;
        Restart = "always";
        RestartSec = "2s";
        StateDirectory = "gaia-homepage";
        RuntimeDirectory = "gaia-homepage";
        RuntimeDirectoryMode = "0755";
      };
    };

    networking.firewall.allowedTCPPorts = [80 otbrWebPort];
    # Direct agent access is LAN-only; the existing homepage also proxies it.
    networking.firewall.interfaces.enp5s0.allowedTCPPorts = [4317];
  };
}
