{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  identityFile = "/run/matter-layer-uids.env";
  identities = lib.unique (lib.filter (v: v != null) (map
    (device: device.unique_id_env)
    (lib.attrValues config.services.matter-layer.bindings)));
in {
  services.matter-layer = {
    enable = true;
    waitForMatter = true;
    devLiveLock = true;
    webBasePath = "/matter-layer/";
    # Keep direct API and display clients alongside the prefixed dashboard.
    environment.MATTER_LAYER_DIRECT_API = "1";
    group = "users";
    port = 3010;
    openFirewall = true;
    matterWsUrl = "ws://127.0.0.1:${toString config.gaia.homeAssistant.matterjs.port}/ws";
    house = ./.;
    # Keep secrets as a runtime path; a Nix path literal is copied to the store.
    environmentFile = "/etc/secret/matter-reconcile.env";
    extraEnvironmentFiles = [identityFile];
  };

  # Pairing data lives in SOPS. Only the variables referenced by bindings
  # should reach rules or a local administrator's live development session.
  systemd.services.matter-layer-identities = {
    description = "Prepare the configured Matter Layer identities";
    serviceConfig = {
      Type = "oneshot";
      Group = "wheel";
      PrivateNetwork = true;
      NoNewPrivileges = true;
      LimitCORE = 0;
      ExecStart = lib.escapeShellArgs ([
          "${pkgs.nodejs_24}/bin/node"
          "${inputs.matter-tools.lib.identityHelper}"
          config.sops.secrets."matter-env".path
          identityFile
        ]
        ++ identities);
    };
  };

  systemd.services.matter-layer = {
    requires = ["matter-layer-identities.service"];
    after = [
      "matter-layer-identities.service"
      "podman-home-assistant.service"
      "podman-matter-server.service"
    ];
    wants = [
      "podman-home-assistant.service"
      "podman-matter-server.service"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/matter-layer 0775 matter-layer users -"
  ];
}
