{
  config,
  lib,
  pkgs,
  ...
}: let
  privatePath = name: {
    sopsFile = ../secrets/local-services.json;
    format = "json";
    key = name;
    owner = "brandon";
    restartUnits = ["schedule-display.service"];
  };
  address = "192.168.1.35";
  trustedSubnet = "192.168.1.0/24";
  port = 3758;
  runtime = pkgs.python3.withPackages (ps: [ps.pillow]);
  font = "${pkgs.noto-fonts-cjk-sans}/share/fonts/opentype/noto-cjk/NotoSansCJK-VF.otf.ttc";
  launcher = pkgs.writeShellScriptBin "schedule-display" ''
    export DISPLAY_EN_FONT=${font}
    export DISPLAY_BOLD_FONT=${font}
    export DISPLAY_ZH_FONT=${font}
    set -eu
    project="$(<${config.sops.secrets.display-project.path})"
    DISPLAY_CONFIG="$(<${config.sops.secrets.display-plan.path})"
    export DISPLAY_CONFIG
    cd "$project"
    exec ${runtime}/bin/python3 ./display.py "$@"
  '';
in {
  assertions = [
    {
      assertion = config.networking.firewall.enable && !config.networking.nftables.enable;
      message = "Schedule display uses Gaia's interface- and source-restricted iptables firewall rules.";
    }
  ];

  sops.secrets.display-project = privatePath "display-project";
  sops.secrets.display-plan = privatePath "display-plan";
  environment.systemPackages = [launcher];

  systemd.services.schedule-display = {
    description = "Household schedule for local e-paper displays";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    unitConfig.RequiresMountsFor = "/earth";
    serviceConfig = {
      Type = "simple";
      User = "brandon";
      ExecCondition = pkgs.writeShellScript "check-display-project" ''
        test -f "$(<${config.sops.secrets.display-project.path})/display.py"
      '';
      ExecStart = "${launcher}/bin/schedule-display --bind ${address} --port ${toString port} --allow ${trustedSubnet}";
      Restart = "on-failure";
      RestartSec = "5s";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = "read-only";
      RestrictAddressFamilies = ["AF_INET" "AF_UNIX"];
      UMask = "0077";
    };
  };

  networking.firewall.extraCommands = lib.mkAfter ''
    ${pkgs.iptables}/bin/iptables -A nixos-fw -i enp5s0 -s ${trustedSubnet} -d ${address}/32 -p tcp --dport ${toString port} -j nixos-fw-accept
  '';
}
