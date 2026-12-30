{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: {
  imports = [
    ./container.nix
    ./otbr.nix
    ./cloudflare.nix
    ./devices.nix
    ./matterjs.nix
    ./bedroom-subscription.nix
    ./matter-tools.nix
    ./pantry-route.nix
    ./device-route.nix
    ./solar-api.nix
    ./pairing-tools.nix
  ];

  # Keep the firewall and recovery tools at this module's position in the
  # host's ordered interface and package lists.
  config = lib.mkMerge [
    (import ./thread-network.nix {inherit config pkgs lib;})
    (import ./thread-recovery.nix {inherit config pkgs inputs;})
    {
      # Home Assistant runs as the upstream Container install type, while Matter.js
      # and OTBR remain separately managed host containers/services.
      virtualisation.podman.enable = true;
      virtualisation.oci-containers.backend = "podman";

      systemd.tmpfiles.rules = [
        "d /earth/backups 0755 root root - -"
        "d /earth/backups/matter 0750 root root - -"
        "d /earth/home-assistant 0750 hass hass - -"
        "d /earth/home-assistant/matter-server 0755 root root - -"
        "d /earth/home-assistant/matter-server/paa-root-certs 0755 root root - -"
        "d /earth/home-assistant/otbr 0755 root root - -"
        "d /var/lib/matter-thread-watchdog 0750 root root - -"
      ];
    }
  ];
}
