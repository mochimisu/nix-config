{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (import ./pairings.nix) matterDesiredPairings matterExtraNodeLabels matterExtraNodeRooms;

  nodeLabelKeyFromMatch = match:
    if match ? unique_id
    then "unique_id:${match.unique_id}"
    else if match ? unique_id_env
    then "unique_id_env:${match.unique_id_env}"
    else if match ? serial
    then "serial:${match.serial}"
    else if match ? serial_env
    then "serial_env:${match.serial_env}"
    else if match ? mac
    then "mac:${match.mac}"
    else if match ? mac_env
    then "mac_env:${match.mac_env}"
    else null;

  # All three views are derived from the same ordered inventory. listToAttrs
  # keeps the first match if two entries share the same key.
  indexBy = keyFor: field:
    builtins.listToAttrs (lib.concatMap (pairing: let
        name = keyFor pairing;
        value = pairing.${field} or null;
      in
        lib.optional (name != null && value != null) {inherit name value;})
      matterDesiredPairings);
  byMatch = indexBy (pairing: nodeLabelKeyFromMatch (pairing.match or {}));
  matterNodeLabels = matterExtraNodeLabels // byMatch "name";
  matterNodeRooms = matterExtraNodeRooms // byMatch "room";
  matterNodeRoomsByLabel = indexBy (pairing: pairing.name or null) "room";
  matterDesiredPairingsJson = builtins.toJSON matterDesiredPairings;

  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.websockets
  ]);

  matterPairInteractiveScript = ./scripts/matter-pair-interactive.py;
  matterPairRetryScript = ./scripts/matter-pair-retry.sh;

  matterPairInteractiveTool = pkgs.writeShellApplication {
    name = "matter-pair-interactive";
    runtimeEnv.MATTER_WS_URL = config.gaia.homeAssistant.matterjs.wsUrl;
    runtimeInputs = [pythonEnv];
    text = ''
      export MATTER_DESIRED_PAIRINGS_JSON='${matterDesiredPairingsJson}'
      export MATTER_ENV_FILE='${config.sops.secrets."matter-env".path}'
      exec ${pythonEnv}/bin/python3 ${matterPairInteractiveScript} "$@"
    '';
  };

  matterPairRetryTool = pkgs.writeShellApplication {
    name = "matter-pair-retry";
    runtimeInputs = [
      matterPairInteractiveTool
    ];
    text = builtins.readFile matterPairRetryScript;
  };
in {
  # Export to sibling modules (devices.nix) so labeler and reconcile share one source.
  _module.args.matterDesiredPairings = matterDesiredPairings;
  _module.args.matterNodeLabels = matterNodeLabels;
  _module.args.matterNodeRooms = matterNodeRooms;
  _module.args.matterNodeRoomsByLabel = matterNodeRoomsByLabel;

  environment.systemPackages = [
    matterPairInteractiveTool
    matterPairRetryTool
  ];
}
