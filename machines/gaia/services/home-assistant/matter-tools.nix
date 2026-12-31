{
  config,
  pkgs,
  inputs,
  matterNodeRooms ? {},
  matterNodeRoomsByLabel ? {},
  ...
}: let
  keepaliveIntervalSec = 30;

  tools = inputs.matter-tools.packages.${pkgs.stdenv.hostPlatform.system};
  matterNodeRoomsJson = builtins.toJSON matterNodeRooms;
  matterNodeRoomsByLabelJson = builtins.toJSON matterNodeRoomsByLabel;

  # Also set the endpoint for non-login shells and the watchdog.
  tool = name: setup:
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        export MATTER_WS_URL="''${MATTER_WS_URL:-${config.gaia.homeAssistant.matterjs.wsUrl}}"
        ${setup}
        exec ${tools.default}/bin/${name} "$@"
      '';
    };
  health = tool "matter-health" "";
in {
  systemd.services.matter-thread-watchdog.path = [health];

  environment.systemPackages = [
    health
    (tool "matter-events" "")
    # Keepalive remains a manual tool while Matter Layer handles stale probes.
    (tool "matter-keepalive" ''
      export MATTER_KEEPALIVE_INTERVAL_SEC=''${MATTER_KEEPALIVE_INTERVAL_SEC:-${toString keepaliveIntervalSec}}
      export MATTER_KEEPALIVE_READ_TIMEOUT_SEC=''${MATTER_KEEPALIVE_READ_TIMEOUT_SEC:-4}
      export MATTER_KEEPALIVE_SKIP_SLEEPY=''${MATTER_KEEPALIVE_SKIP_SLEEPY:-1}
      export MATTER_KEEPALIVE_NODE_BACKOFF_BASE_SEC=''${MATTER_KEEPALIVE_NODE_BACKOFF_BASE_SEC:-60}
      export MATTER_KEEPALIVE_NODE_BACKOFF_MAX_SEC=''${MATTER_KEEPALIVE_NODE_BACKOFF_MAX_SEC:-900}
      export MATTER_KEEPALIVE_MAX_ATTRIBUTES_PER_PASS=''${MATTER_KEEPALIVE_MAX_ATTRIBUTES_PER_PASS:-1}
      export MATTER_KEEPALIVE_FORCE_PRODUCT_KEYWORDS="''${MATTER_KEEPALIVE_FORCE_PRODUCT_KEYWORDS:-fp300,presence,bilresa,myggbett}"
      export MATTER_KEEPALIVE_FORCE_ATTRIBUTE_PATHS="''${MATTER_KEEPALIVE_FORCE_ATTRIBUTE_PATHS:-1/69/0,2/1030/0,1/1030/0,0/47/12,0/40/5}"
    '')
    (tool "matter-watch" ''
      export MATTER_NODE_ROOMS_JSON='${matterNodeRoomsJson}'
      export MATTER_NODE_ROOMS_BY_LABEL_JSON='${matterNodeRoomsByLabelJson}'
      export MATTER_WATCH_ZBT2_ENABLE='1'
    '')
  ];
}
