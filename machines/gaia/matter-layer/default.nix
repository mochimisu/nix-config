{ config, ... }: {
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
  };

  systemd.services.matter-layer = {
    after = [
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
