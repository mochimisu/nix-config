{pkgs, ...}: let
  pythonEnv = pkgs.python3.withPackages (ps: [ps.websockets]);
  pantryRouteTool = pkgs.writeShellApplication {
    name = "matter-pantry-route-trial";
    runtimeInputs = [pkgs.iproute2 pkgs.iputils pkgs.systemd];
    text = ''
      exec ${pythonEnv}/bin/python3 -I ${./scripts/matter-pantry-route-trial.py} "$@"
    '';
  };
in {
  system.build.matter-pantry-route-trial = pantryRouteTool;

  systemd.services.matter-pantry-route-recovery = {
    description = "Temporarily use the local Thread route for an unreachable pantry switch";
    after = ["network-online.target" "podman-matter-server.service" "podman-otbr.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pantryRouteTool}/bin/matter-pantry-route-trial --recover-if-offline";
      TimeoutStartSec = "50s";
    };
  };
  systemd.timers.matter-pantry-route-recovery = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnActiveSec = "1min";
      OnUnitInactiveSec = "20min";
      Unit = "matter-pantry-route-recovery.service";
    };
  };
}
