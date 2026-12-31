# Package maintenance

Keep third-party source patches, overlays and regression checks in the package flake. Check the [package catalog](README.md) and [compatibility notes](../docs/pins.md) first.

## Desktop integrations

- Hyprgrass is pinned to upstream-supported commit `355ee6e6e95bdfdf051d8f23eba4973ae6a21bd7` using the Hyprland 0.57.1 compatibility mapping (see upstream `hyprpm.toml`). The old 0.56.2 pairing fails on the moved KeybindManager header. Advance this compatibility pin together with Hyprland; retain the tap-count patch. The old `callLuaFnBind` substitution is no longer needed.
- wvkbd 0.21 moved motion-key lookup ahead of the swipe branch; `pkgs/wvkbd/wvkbd-nodrag.patch` must match that body while preserving disabled drag/popups and single-touch handling.
- Avante 0.4.8 needs system AWS-LC and Oniguruma with the current Rust setup hook. `pkgs/avante-nvim/package.nix` adds them to its native library through a scoped package override; remove when upstream declares both dependencies.
- XIVLauncher-RB upstream removed flake.nix. Keep nixos-xivlauncher-rb as a non-flake input and use the host package set to call its xivlauncher-rb directory. Upstream meta.platforms handles the x86_64-linux restriction.

## ChatGPT

- ChatGPT desktop is packaged in `pkgs/chatgpt/package.nix`, installed by `home/apps/chatgpt.nix`, and exposed as `nix build .#chatgpt`. `nix-up` refreshes its version and both architecture hashes from OpenAI's Debian indexes after updating flake inputs; `nix run .#update-chatgpt` runs only that step from the repo root. `nix-rs` builds and installs the update. The old `~/stuff/chatgpt-nix` checkout is no longer a configuration dependency. Remove the legacy `chatgpt-nix` user-profile entry only after successful system activation.
- ChatGPT's bundled Node 24.22.1 in 26.1023.51421 crashes in glibc `dl_main` after patchelf 0.19.2 rewrites its ELF segments. `pkgs/chatgpt/package.nix` pins patchelf 0.15.2 locally and runs the shipped Node in `installCheckPhase`, after autoPatchelf's post-fixup hook. Preserve that runtime regression check when revisiting the compatibility pin; do not substitute a build-time Node test.
- ChatGPT app upgrades can rename minified symbols and trip the guarded ASAR patch in `pkgs/chatgpt/patch-bundled-copy.py`. Its bootstrap runtime chunk, inline permission helpers and window-control test symbols were reviewed against 26.1218.51550 on 2026-12-25. The patcher targets the exact reviewed `early-bootstrap-601-8efd8a7a6c8f8eea.js` member and hashes the complete customization function; the new `early-bootstrap.js` entry point is not the patch target. Inspect both bundled-plugin customization and executor-copy helpers before updating anchors; preserve exact-match guards, ASAR integrity checks, and the narrow writable-file policy.
- ChatGPT optional window controls live in `pkgs/chatgpt/window-controls.py` and `launcher.py`: `--start-minimized` starts hidden (Hyprland-compatible), Mini/pet suppression is retired; use the app’s native Show pet / Hide pet preference. Legacy Mini flags/settings are migration no-ops. Persistent JSON settings and inverse flags are documented in `pkgs/chatgpt/README.md`. Preserve exact lifecycle guards and normal second-instance reveal; Removing an already-running Mini patch requires a full app restart.
