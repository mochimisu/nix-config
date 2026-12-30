# Pins and compatibility overrides

Last reviewed: **2026-10-14**. `flake.lock` is the normal reproducibility boundary;
old lock timestamps alone are not reasons to remove a dependency. Prefer targeted
`nix flake update INPUT` and review the resulting diff.

| Component | Policy / reason | Removal or update condition | Verified |
| --- | --- | --- | --- |
| ChatGPT patchelf 0.15.2 | 0.19.2 corrupts bundled Node 24.22.1 load-segment layout, causing loader SIGSEGV during task workspace preparation | A newer patcher must pass the shipped-Node install check after all ELF fixups | 2026-10-29: same upstream Node crashes with 0.19.2 and starts with 0.15.2 |
| Hyprgrass `355ee6e6…` | ABI pairing for locked Hyprland 0.57.1; local tap-count patch preserves gesture behavior | Advance together using upstream `hyprpm.toml`; build and test touch gestures | 2026-11-08: Oasis full build and gesture tests passed |
| HyprWindowShade `c84e9bae…` | Upstream ABI pairing for Hyprland 0.57.1; Blackmoon window effects and source-crop coordinates | Advance with compositor using upstream `hyprpm.toml`; test rendering before live load | 2026-11-07: package built; live rendering pending |
| AC Infinity `2.3.1` | Custom HA component absent from locked nixpkgs | Review release/manifest, update source hash, build, then verify devices after activation | 2026-10-14: updated from 2.2.0 |
| Bambu Lab `2.2.26` | Custom HA component absent from locked nixpkgs | Review upstream release and dependency changes; migrate when nixpkgs provides it | 2026-10-14: retained |
| BM6 `1.0.3`, `53437905346a0da5f2a6aa62bed3402a0b40bb43` | Gaia ANCEL BM200 telemetry; exact PyCryptodome version from locked nixpkgs and bounded polling/fallback patch | Review GATT writes and dependency manifest; run connector regression tests and verify garage proxy telemetry | 2026-10-31: activated; acknowledgement filter tested; live BM200 telemetry verified |
| BlackVue Sync `2.2.0` | Fixed upstream source with firmware API support | Review release, update hash, verify both camera workers | 2026-10-14: retained |
| File Dispatch | `flake.lock` owns reviewed revision `ad0637c…`; URL no longer repeats it | Targeted input update after upstream review | 2026-10-14: source unchanged |
| ChatGPT | Local version/hashes and guarded ASAR patch in `pkgs/chatgpt/` | Run updater, review patch anchors and build; retain guarded customization | 2026-12-20: 26.1215.41732 bootstrap runtime chunk and inline helpers reviewed; x64 build, ASAR integrity and shipped-Node checks passed |
| NVIDIA stable on Blackmoon | Kernel compatibility override, not an exact-version freeze | Verify another driver builds against the selected kernel and test graphics | 2026-10-14: retained |
| Proton VPN and SC Controller | Match the Python distribution names and supply SC Controller’s release version to setuptools-scm in [proton-vpn](../pkgs/proton-vpn/) and [sc-controller](../pkgs/sc-controller/) | Remove when nixpkgs builds both with Python metadata checks enabled | 2026-12-25: Proton VPN 4.22.0 and SC Controller 0.7.6 passed metadata and package tests |
| [Avante](../pkgs/avante-nvim/) 0.4.8 native library | Scoped AWS-LC and Oniguruma dependencies for the system-library Rust hook | Remove when nixpkgs declares both dependencies | 2026-11-14: native build and tests passed; full Blackmoon build passed |
| [wvkbd](../pkgs/wvkbd/) / [Qt virtual keyboard](../pkgs/qtvirtualkeyboard/) | Local layout, sizing and touch behavior | Remove only after equivalent behavior and device tests | 2026-10-14: retained |
| [Codex zlib wrapper](../pkgs/codex-cli/) / X11 Rofi | Runtime library and host-specific behavior | Demonstrate upstream runtime fixes before removing | 2026-10-14: retained |
| SOPS Go-builder override | **Removed**: locked upstream now uses `buildGoModule` | Stock and overridden installer derivations were identical; shared NixOS and Comet HM shims removed | 2026-10-14 |

## Container images

`machines/gaia/container-images.nix` owns immutable registry manifest references.
Matter.js uses the `gaia.homeAssistant.matterjs.image` option. OTBR's recovery
scripts use the same configured image reference for their ancestor filters.
Matter.js no longer pulls a floating tag on each restart.

The registry index and linux/amd64 manifests were checked on November 28 for Matter.js and October 14 for the other images (2026).

| Image | Manifest/index digest | amd64 config/image ID | Deployment comparison |
| --- | --- | --- | --- |
| Matter.js 1.6.1 | `5591f9f65926ca4b13b34cfd9c9888cb9d9ee9f147fe0b04c8e025cbeeee0eb7` | `e0c80a6a58ca8a44fe3ffbd05137f1308a11a414ccf4a8f297fc88a7632322f4` | Official stable release, Matter.js 0.18.1. Tested in an isolated rootless container. |
| Keystone AI Key | `cc9b5a68aa9fe068a74c189f8bef509d4ed564dc4bb0c266d45aa9a04dbe3621` | `a0f041a175cc196686d1053577972788bd1f9653ebcca7f4ccde2c70c9771d3f` | Upstream a5f27f1, verified for Luna captions. Check unrestricted camera/event handling and the AI Key and AI Port features before updates. |
| KOReader sync | `bb3f13615365703315a43b9059f65e71e876440f867e23a42bf27f2fa18264e1` | `d8449a32a7f08c839e9edde34aa2b1715022b0743e3ea7870761d9873eb656f7` | Matches Gaia's October 12 pull event |
| OTBR | `0010a108f54d352e293ea352e58a10a0831dcf7595e5eb598f4162b6267f28d1` | `3c9b07ad03c544b721f6f63fd1bc6f5f2e6c58398b3837f6ef57d7ccabac84f2` | **Update**: recent Gaia pull events show `fe1fc0ad…`; registry latest was published October 13 |

The optional Gaia bedroom subscription trial targets fabric 1, node 715 on the 1.6.1 image. It suppresses automatic data-version filters for the default bootstrap and subscription, keeping all attribute paths, event paths, and the stored event watermark. The sensor may send a larger initial report. The trial is disabled by default. Build `nixosConfigurations.gaia.config.system.build.matter-bedroom-subscription-trial` and run the helper with `--check` for a read-only baseline comparison. Its `start` and `rollback` commands restart only the Matter controller. During a trial, verify subscription success, a fresh acknowledged data report, and a real occupancy transition through Matter Layer. Before carrying the patch to another image, rerun both `projects/matter-tools/subscription/test-gaia-bedroom-subscription*.mjs` fixtures with the stock and patched images on an isolated network, and recheck whether the stock build still needs the change.

The previous Matter Server 1.4.0 index was `54232d0d3e7dff5a54759469d2753399270412b4c30c55b31750a4595e4cb236`. Keep its matching controller data backup for rollback. [Matter Server 1.6.1 release notes](https://github.com/matter-js/matterjs-server/blob/v1.6.1/CHANGELOG.md).

These are source pins, not a claim of runtime verification. The OTBR update must
be verified for radio attachment and Matter/Thread reports after activation.
Root Podman inspection was unavailable during preparation; comparisons above use
readable service journal events. No containers were restarted by this maintenance.
Home Assistant's existing package-version tag policy is unchanged.

To update: inspect the release and registry manifest, record the digest and image
ID here, change only the corresponding reference, run repository validation and
build Gaia. Keep the previous digest for rollback. After activation, check the
service and its real function (Thread attachment/reports, Matter devices, or
KOReader health/sync), not merely a running process. Rolling back configuration
does not roll back persistent application data.

## Sources

- [Hyprgrass compatibility map](https://github.com/horriblename/hyprgrass/blob/main/hyprpm.toml)
- [AC Infinity 2.3.1](https://github.com/dalinicus/homeassistant-acinfinity/releases/tag/2.3.1)
- [SOPS installer at the locked revision](https://github.com/Mic92/sops-nix/blob/ee48786c6f9160d2c1a084aac841f68195b8420c/pkgs/sops-install-secrets/default.nix)
- [Container reference syntax](https://github.com/containers/image/blob/main/docs/containers-transports.5.md)
- Registry APIs: `ghcr.io/v2/matter-js/matterjs-server/manifests/`,
  `registry-1.docker.io/v2/openthread/otbr/manifests/`, and
  `registry-1.docker.io/v2/koreader/kosync/manifests/`.

## Validation of the maintenance change

- Flake output check passed; AC Infinity 2.3.1 built with the manifest check.
- Full Blackmoon and Gaia system builds passed, without activation.
- All five NixOS Home Manager generation derivations match the pre-change baseline.
- Extracted homepage HTML, statistics collector and Matter naming tools preserve
  their generated store outputs. Python syntax and shell syntax checks passed.
- The all-output validation command passed 13 of 14 targets. It reports Comet's ARM Catppuccin palette build
  as a platform mismatch on Blackmoon; the known Comet SSH address was unreachable.
  Validate that target natively before deploying it.
