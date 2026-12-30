# Gaia

Read [Gaia operations](README.md) before working on the relevant service.
Keep this machine headless. Preserve the fixed timezone, retained libvirt
host and disabled Windows guest unless the task specifically changes them.

- [Container images](container-images.nix) pin deployment digests. Keep the
  OTBR helper filters on the same image as the container. Review
  [compatibility notes](../../docs/pins.md) before upgrades.
- Keep `services.matter-layer.environmentFile` set to the quoted runtime
  path `"/etc/secret/matter-reconcile.env"`. Keep identifiers and setup codes
  for new devices in SOPS. Use the [pairing inventory](services/home-assistant/pairings.nix)
  and the [house directory](services/matter-layer/). Run the strict house
  checks described in [operations](README.md#matter-and-thread).
- Preserve the Home Assistant unit alias, the ZBT-2 path, Ethernet Thread
  fallback and watchdog dependencies. Verify live reports before changing
  route or timing policy. Keep datasets and controller credentials out of logs.
- Syncthing must require and start after `earth.mount`. Preserve its identity
  and folder IDs. Each camera needs separate storage, status and HA sensors.
  Check [UPS precautions](../../docs/gaia-ups.md). FSD and output-off commands
  are disruptive.
- Preserve [nginx routes](networking/homepage-routes.nix), BlackVue asset
  rewriting and the separation of Cloudflare-owned routes from Nix.
  Keep File Dispatch permissions scoped. Avoid activating unrelated services.
- Gaia's Codex Remote service uses the standalone installer. Leave its release
  link under installer control. Keep owner login state out of Git and the store.
