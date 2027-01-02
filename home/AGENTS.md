# Home Manager

Use [typed policy](options.nix) for configurable values and [derived capabilities](capabilities.nix) for desktop availability. Check the [desktop matrix](../projects/desktop-tools/style-tests/README.md) after changing either.

## App packages

Keep small, single-use overrides in the app or group that installs them. See
[compatibility notes](../docs/pins.md) before removing a workaround.

[XIVLauncher-RB](apps/xivlauncher-rb.nix) no longer provides a flake. Call its
directory with the host package set and keep the upstream platform check for
x86-64 Linux.

## Desktop ownership

- UWSM owns the graphical session: keep Home Manager's Hyprland systemd integration disabled when UWSM is enabled.
- Home Manager conditional file overrides must gate the file entry (or `xdg.configFile`), not only its `onChange` leaf. The latter leaves an empty `mako/config` entry on headless Gaia and fails evaluation with a missing `source`. Keep the Mako reload override gated by both `linuxGui` and `nestedDesktop`.
- Hyprland Lua gradient options require `{ colors = {...}, angle = 45 }`, not legacy multi-color strings. After changing generated Hyprland settings, run the pinned `Hyprland --verify-config -c <generated-file>`; Nix evaluation/build alone does not validate the compositor parser.
- Desktop styling defaults are capability-based in `home/capabilities.nix`, `home/theme/default.nix` and `system/desktop/style`; see `docs/desktop-style.md` for SteamOS exceptions. Shared boot styling uses `system/desktop/style/boot.nix` and `lib/app-palette.json` and deterministic generated PNGs. Preserve the shared GRUB policy, recovery menu, verbosity and disabled Plymouth. Use `nixos-rebuild boot` to stage a boot-only change without switching the running desktop; firmware/NVIDIA handoff still needs a real boot check. See `docs/blackmoon-boot-style.md`.
- Shared ChatGPT hidden startup is declared in `home/apps/chatgpt.nix` for graphical Linux clients. Native UWSM desktops use a graphical-session user service; SteamOS uses XDG autostart only, avoiding a second nested-Hyprland launch that reveals the existing app. The Nix-owned window-options JSON sets only `startMinimized=true`; Mini/pet visibility is app-owned. Headless Gaia and Darwin are excluded.
- The `sekai-shell` flake provides the launcher and user service. Keep desktop capability defaults and bindings in `home/theme/`, the sidebar and its scripts in `home/apps/quickshell/sidebar/`, and host overrides under `variables.quickshellSidebar`. Blackmoon still needs Eww for sysmon. See [project sources](../docs/standalone-projects.md) for Sekai Shell, dot-executor, Wikimem and in-tree BlackVue Sync development.

## Standalone clients

- The standalone `tmux-rex-bridge` flake owns the Rex release, CLI, server, shell hooks, launchd/systemd units and tmux mirror. Shared policy lives in `home/apps/rex.nix`. Keep `oai-dev` excluded and use the account's actual login shell for startup hooks. The embedded Tailscale node uses a unique `rex-<host>` name and needs one-time owner enrollment per machine. After publishing a bridge revision, run `nix flake update tmux-rex-bridge` here. For local development use `--no-write-lock-file --override-input tmux-rex-bridge "git+file://$HOME/stuff/tmux-rex-bridge"`. Never commit that local override. Restarting only `tmux-rex-bridge.service` preserves tmux jobs and existing Rex clients. After upgrading, reload the generated tmux configuration once in a running server for the desktop switch guards. Use `tmux-rex-bridge status` to inspect `healthy`, individual bindings and the `recoverable` window IDs before using `recover @ID`.
- Wikimem clients are now declared by `home/wikimem.nix` plus `system/services/wikimem.nix`; all managed Linux clients use the Nix-built bridge/skill, while `oai-dev` is excluded. Gaia prefers loopback; other clients prefer pinned SSH to Gaia LAN then public HTTPS. Per-host keys live in SOPS `secrets/wikimem-HOST.enc`, never Nix values. See `docs/wikimem.md` for enrollment and activation. The old filesystem daemon is disabled on every host; Gaia's replacement worker/collector are deployed from the private service project. Do not restore legacy Wikiskill services, Drive sync or skill-discovery links.
- The portable Wikimem skill, bridge and Home Manager implementation come from the public `github:mochimisu/wikimem-skill` flake, pinned in `flake.lock`. Keep only host policy and SOPS wiring here; automation belongs to the private Wikimem service project, with a submission-only local collector. Do not vendor its implementation here. Update with `nix flake update wikimem-skill`; never commit a developer-local input override.
- The standalone `dot-executor` flake provides `services.dot-executor` and packages the supervisor for x86-64 and ARM Linux. Gaia opts in through `machines/gaia/home/dot-executor.nix`; other hosts require their own approved identity and private login. Preserve the existing granted environment ID and keep writable login state outside Git/store. Do not run the GUI and headless service against the same ID concurrently. Use only scoped user-unit activation when the host checkout has unrelated changes; retain `home-manager-files` ownership links and GC roots. See `docs/dot-executor.md` for setup and service-name migration; `docs/history/gaia-dot-executor.md` retains historical verification and rollback.

## Scoped deployment

- For scoped live Home Manager file deployment, point home symlinks at `/nix/store/*-home-manager-files/<relative-path>`. Resolve only the generation's `home-files` directory, not each leaf: resolving a leaf to `*-shell.qml` or `hm_*` loses Home Manager ownership detection and later activation can fail with “would be clobbered”. Run the generated `check-link-targets.sh` collision check after deployment; do not hide this mistake with broad `force = true` or overwrite policies.
