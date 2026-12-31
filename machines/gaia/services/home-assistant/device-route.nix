{
  config,
  pkgs,
  ...
}: let
  python = pkgs.python3.withPackages (ps: [ps.websockets]);
  name = "matter-device-route-recovery";
  recovery = pkgs.writeShellApplication {
    inherit name;
    runtimeInputs = [pkgs.iproute2 pkgs.iputils];
    runtimeEnv.MATTER_WS_URL = config.gaia.homeAssistant.matterjs.wsUrl;
    text = ''
      exec ${python}/bin/python3 -I ${./scripts/matter-device-route-recovery.py} "$@"
    '';
  };
in {
  system.build.matter-device-route-recovery = recovery;
  systemd.services.${name} = {
    description = "Recover unreachable paired Thread devices over individually verified local routes";
    after = ["network-online.target" "podman-matter-server.service" "podman-otbr.service" "matter-pantry-route-recovery.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${recovery}/bin/${name}";
      RuntimeDirectory = name;
      RuntimeDirectoryMode = "0700";
      RuntimeDirectoryPreserve = "yes";
      TimeoutStartSec = "2min";
      ProtectSystem = "strict";
      ProtectHome = true;
      NoNewPrivileges = true;
      CapabilityBoundingSet = ["CAP_NET_ADMIN" "CAP_NET_RAW"];
    };
  };
  systemd.timers.${name} = {
    description = "Check paired Thread devices in small batches";
    wantedBy = ["timers.target"];
    conflicts = ["matter-pantry-route-recovery.timer"];
    timerConfig = {
      OnActiveSec = "5s";
      OnUnitInactiveSec = "20s";
      AccuracySec = "1s";
    };
  };
  system.build.matter-device-route-activate = pkgs.writeShellApplication {
    name = "matter-device-route-activate";
    runtimeInputs = [pkgs.coreutils pkgs.hostname pkgs.nix pkgs.systemd];
    text = ''
      [[ "$(hostname)" == gaia && "$(id -u)" == 0 ]] || { echo "Run with sudo on Gaia" >&2; exit 1; }
      name=${name}
      base="/run/$name-units"
      service=${config.systemd.units."${name}.service".unit}
      timer=${config.systemd.units."${name}.timer".unit}
      for kind in service timer; do
        if [[ "$kind" == service ]]; then path="$service"; else path="$timer"; fi
        unit="$name.$kind"
        desired="$path/$unit"
        fragment="$(systemctl show -P FragmentPath "$unit" || true)"
        if [[ -n "$fragment" && "$(readlink -f "$fragment")" != "$(readlink -f "$desired")" ]]; then
          echo "Existing $unit differs; leaving it in place" >&2
          exit 1
        fi
      done
      install -d -m 0755 "$base"
      for kind in service timer; do
        if [[ "$kind" == service ]]; then path="$service"; else path="$timer"; fi
        unit="$name.$kind"
        nix-store --add-root "$base/$kind" --realise "$path" >/dev/null
        if [[ -z "$(systemctl show -P FragmentPath "$unit" || true)" ]]; then
          systemctl link --runtime "$path/$unit"
        fi
      done
      systemctl start "$name.timer"
      systemctl is-active "$name.timer"
    '';
  };
}
