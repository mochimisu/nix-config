{
  config,
  pkgs,
  ...
}: let
  matterScriptsDir = pkgs.linkFarm "solar-api" {
    "matter-solar-api.py" = ./scripts/matter-solar-api.py;
    "solar_window.py" = ./scripts/solar_window.py;
  };
  matterSolarApiScript = "${matterScriptsDir}/matter-solar-api.py";

  matterSolarApiTool = pkgs.writeShellApplication {
    name = "matter-solar-api";
    text = ''
      export PYTHONPATH='${matterScriptsDir}':''${PYTHONPATH:-}
      exec ${pkgs.python3}/bin/python3 ${matterSolarApiScript} "$@"
    '';
  };
in {
  environment.systemPackages = [
    matterSolarApiTool
  ];

  systemd.services.matter-solar-api = {
    description = "Local solar geometry API for Matter tools";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = "3s";
      EnvironmentFile = config.sops.secrets."matter-env".path;
      ExecStart = "${matterSolarApiTool}/bin/matter-solar-api";
    };
  };
}
