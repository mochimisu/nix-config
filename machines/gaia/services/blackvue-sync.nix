{
  inputs,
  pkgs,
  ...
}: let
  cameras = [
    {
      label = "Boxster";
      address = "192.168.1.198";
      destination = "/earth/blackvue/blackvue-boxster";
      serviceName = "blackvuesync";
      homeAssistantUniqueId = "gaia_blackvue_sync_status";
    }
    {
      label = "Taycan";
      address = "192.168.1.88";
      destination = "/earth/blackvue/blackvue-taycan";
      serviceName = "blackvuesync-taycan";
      homeAssistantUniqueId = "gaia_blackvue_taycan_sync_status";
    }
  ];

  statusFile = camera: "${camera.destination}/.blackvue-status.json";

  homeAssistantSensor = camera: {
    sensor = {
      name = "BlackVue ${camera.label} Sync Status";
      unique_id = camera.homeAssistantUniqueId;
      command = "if [ -f ${statusFile camera} ]; then ${pkgs.coreutils}/bin/cat ${statusFile camera}; else printf '%s\\n' '{\"connected\": false, \"sync_status\": \"unknown\", \"last_attempt\": null, \"last_success\": null, \"last_error\": null, \"pending_count\": -1, \"latest_synced_footage\": null, \"sync_speed_mib_s\": null}'; fi";
      value_template = "{{ value_json.sync_status if value_json is defined else 'unknown' }}";
      json_attributes = [
        "connected"
        "last_attempt"
        "last_success"
        "last_error"
        "pending_count"
        "latest_synced_footage"
        "sync_speed_mib_s"
        "local_recordings_range"
        "dashcam_recordings_range"
      ];
      scan_interval = 60;
    };
  };
in {
  imports = [inputs.blackvue-sync.nixosModules.default];
  services.blackvue-sync = {
    enable = true;
    cameras =
      map (c: {
        inherit (c) label address destination serviceName;
        interval = "15min";
        keepDays = 90;
        maxDiskPercent = 90;
        retryAfter = "1h";
      })
      cameras;
  };
  systemd.tmpfiles.rules = map (camera: "d ${camera.destination} 0775 brandon users - -") cameras;
  services.home-assistant.config.command_line = map homeAssistantSensor cameras;
}
