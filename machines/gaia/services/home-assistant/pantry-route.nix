{
  config,
  pkgs,
  ...
}: let
  pythonEnv = pkgs.python3.withPackages (ps: [ps.websockets]);
  pantryRouteTool = pkgs.writeShellApplication {
    name = "matter-pantry-route-trial";
    runtimeInputs = [pkgs.iproute2 pkgs.iputils pkgs.systemd];
    runtimeEnv.MATTER_WS_URL = config.gaia.homeAssistant.matterjs.wsUrl;
    text = ''
      exec ${pythonEnv}/bin/python3 -I ${./scripts/matter-pantry-route-trial.py} "$@"
    '';
  };
in {
  system.build.matter-pantry-route-trial = pantryRouteTool;
  system.build.matter-bedroom-route-trial = pkgs.writeShellApplication {
    name = "matter-bedroom-route-trial";
    runtimeInputs = [pkgs.iproute2 pkgs.systemd];
    runtimeEnv.MATTER_WS_URL = config.gaia.homeAssistant.matterjs.wsUrl;
    text = ''
      exec ${pythonEnv}/bin/python3 -I ${./scripts/matter-bedroom-route-trial.py} \
        ${./scripts/matter-device-route-recovery.py} ${./scripts/matter-pantry-route-trial.py} "$@"
    '';
  };

  # Activate just these units pending the next normal NixOS switch. The runtime
  # roots keep their store paths alive until reboot, including between runs.
  system.build.matter-pantry-route-activate = pkgs.writeShellApplication {
    name = "matter-pantry-route-activate";
    runtimeInputs = [pkgs.coreutils pkgs.hostname pkgs.nix pkgs.systemd];
    text = ''
      [[ "$(hostname)" == gaia && "$(id -u)" == 0 ]] || { echo "Run with sudo on Gaia" >&2; exit 1; }
      base=/run/gaia-pantry-route-units
      install -d -m 0755 "$base"
      service=${config.systemd.units."matter-pantry-route-recovery.service".unit}
      timer=${config.systemd.units."matter-pantry-route-recovery.timer".unit}
      name=matter-pantry-route-recovery
      for kind in service timer; do
        unit="$name.$kind"
        fragment="$(systemctl show -P FragmentPath "$unit" || true)"
        desired="''${!kind}/$unit"
        if [[ -n "$fragment" && "$(readlink -f "$fragment")" != "$(readlink -f "$desired")" ]]; then
          echo "Existing $unit differs; leaving it in place" >&2
          exit 1
        fi
      done
      nix-store --add-root "$base/service" --realise "$service" >/dev/null
      nix-store --add-root "$base/timer" --realise "$timer" >/dev/null
      for kind in service timer; do
        unit="$name.$kind"
        if [[ -z "$(systemctl show -P FragmentPath "$unit" || true)" ]]; then
          systemctl link --runtime "''${!kind}/$unit"
        fi
      done
      systemctl start "$name.timer" "$name.service"
      systemctl is-active "$name.timer"
    '';
  };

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
    # Kept for manual rollback. The fleet timer also manages the pantry.
    timerConfig = {
      OnActiveSec = "1min";
      OnUnitInactiveSec = "4min";
      Unit = "matter-pantry-route-recovery.service";
    };
  };
}
