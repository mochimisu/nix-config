# Gaia Matter.js Runbook

Gaia runs `matterjs-server` as the primary Matter backend. The normal service name is `podman-matter-server.service`, and Home Assistant connects to `ws://127.0.0.1:5580/ws`.

## Current Shape

- Primary controller: the immutable `ghcr.io/matter-js/matterjs-server` digest in `../../container-images.nix`.
- WebSocket/dashboard: local `ws://127.0.0.1:5580/ws` and `http://127.0.0.1:5580/`; LAN dashboard access is available at `http://gaia:5580/`.
- Matter.js storage: `/earth/home-assistant/matterjs-server`.
- Custom OTA drop directory: `/earth/home-assistant/matterjs-server/ota-provider`.
- PAA root certificate directory: `/earth/home-assistant/matter-server/paa-root-certs`.
- Thread dataset source: `MATTER_THREAD_DATASET_HEX` from `machines/gaia/secrets/matter-env.env` via sops.
- Thread border router: Gaia's local ZBT-2 OTBR is enabled and stores OTBR state in `/earth/home-assistant/otbr`.
- Keepalive: the manual `matter-keepalive` tool remains installed, but the background service is disabled while matter-layer handles targeted stale probes after 2 minutes without source updates for available devices and 5 minutes for unavailable devices.

## Startup Order

Matter.js depends on the ZBT-2 Thread border router being ready. The Matter server unit is ordered after:

- `podman-otbr.service`
- `otbr-ensure-dataset.service`
- `otbr-prefer-zbt2-router.service`

If Thread devices look unavailable while Wi-Fi Matter devices work, restart in this order:

```sh
sudo systemctl stop home-assistant.service podman-matter-server.service
sudo systemctl restart podman-otbr.service
sudo systemctl start otbr-ensure-dataset.service otbr-prefer-zbt2-router.service
sudo podman exec otbr ot-ctl state
sudo systemctl start podman-matter-server.service matterjs-set-thread-dataset.service
sleep 90
matter-health
timeout 15 matter-watch
sudo systemctl start home-assistant.service
```

`ot-ctl state` should be `router` or `leader`, not `child`.

## Validation

```sh
matter-health
timeout 15 matter-watch
matter-events --all
```

Pass criteria:

- Matter.js server info reports `thread_credentials_set=true`.
- Thread and Wi-Fi Matter nodes both respond to live reads.
- Presence sensors and remotes emit events through the default `5580` URL.
- Home Assistant's Matter integration is configured for `ws://127.0.0.1:5580/ws`.

## BILRESA Event Latency

If a BILRESA remote answers `ping_node` or Identify but button events arrive minutes late, treat that as Matter.js subscription/session delivery first. A known failure shape is a Switch-cluster event burst only when Matter.js replaces a timed-out subscription. Validate the running server with:

```sh
matter-health | head
```

or read the server's opening WebSocket message on `ws://127.0.0.1:5580/ws` to verify the running SDK. Watch the controller journal for subscription replacements and timestamped Switch events.

## Diagnosing an offline Inovelli dimmer

Matter Server schedules subscription retries. A dimmer can answer a small diagnostic read and still time out on the larger subscription bootstrap read. Check the controller journal for a successful subscription, confirm availability with `matter-health`, and watch for a fresh unsolicited report.

For Thread attachment checks, read the selected device’s current `0/51/0` network interfaces and `0/53/1` routing role. The server’s cached router locator can survive a parent change. Treat a kernel route lookup as the predicted first hop. The switch’s wireless parent can be different.

Gaia’s October 13 OTBR image can report a completed, locator-addressed `getNetworkDiagnosticTask` with an empty result ID even after the router replied. An empty result provides no forwarding counters. OpenThread fixed the result association in [PR 3632](https://github.com/openthread/ot-br-posix/pull/3632).

## Controller update and rollback

The module now selects `gaia.homeAssistant.matterjs.image`, defaulting to the digest
in `../../container-images.nix`, with `pull = "missing"`. See `docs/pins.md` at the repository root for updates.

Matter Server 1.6.1 adds recovery when an established subscription loses a report chunk or an eligible final acknowledgment. A switch that never answers the initial bootstrap read fails earlier. [SDK release notes](https://github.com/matter-js/matter.js/blob/v0.18.1/CHANGELOG.md).

1. Before maintenance, record `matter-health` and the active system generation. Pre-pull the candidate digest into the system Podman store. Compare the generated Matter unit and launcher to their active versions. For a controller-only trial, the launcher should differ only by the image digest.
2. Stop `podman-matter-server.service` and take a protected local cold backup of the entire `/earth/home-assistant/matterjs-server` directory, preserving ownership and modes. Do this before the candidate opens the data. Matter events and commands through Gaia pause while the controller is stopped.
3. For the trial, use a runtime systemd drop-in for that unit to clear `ExecStart` and set it to the verified Nix-built candidate launcher. Reload systemd and start the controller. Its existing dependencies handle Thread credential seeding. Retain the candidate store path for the trial.
4. Check the WebSocket greeting, registered-node count, Thread credential flag and `matter-health`. Compare fresh shower and bathtub reports, Front Door’s next natural retry, and report acknowledgment errors over comparable windows. Node availability can take time to settle. Once validated, deploy the reviewed pin through the normal NixOS generation and remove the trial drop-in.
5. To roll back the trial, stop the controller, move its candidate data aside, restore the cold backup, remove only the trial drop-in and reload systemd. Start the controller with its previous launcher and check its version, node count and fresh reports.
