# Blackmoon

See the [desktop runbooks](../../docs/README.md#desktop) and [host Home Manager modules](home/). Paths in these notes start at the repository root.

## Host and displays

- Blackmoon is a stationary Los Angeles desktop and pins `time.timeZone = "America/Los_Angeles"` in `machines/blackmoon/configuration.nix`; do not re-enable `automatic-timezoned` there. GeoClue caused repeated New York/Los Angeles timezone flapping on 2026-07-25, which made all local-time displays jump by three hours even though their update loops were healthy.
- Blackmoon follows `linuxPackages_xanmod_latest` (7.2.8 at the September 27 change), rather than the unqualified XanMod LTS package. The 7.2 kernel includes `rtw89_8852cu` for Steam Frame USB adapter `28de:2432`; 6.18 did not. Blackmoon overrides the shared NVIDIA beta selection with `nvidiaPackages.stable` (595.104.02): beta 595.45.04 failed on removed `linux/of_gpio.h`, while stable built successfully against XanMod 7.2.8.
- Blackmoon's Acer bottom bar is Eww `sysmon` (112px), not Waybar. Its `blackmoon-sysmon` layer has order 20 so it reserves the full bottom width before the right sidebar, independent of startup order. SDDM's X11 setup identifies Acer/Dell by EDID fingerprints at runtime before rotation; never copy Hyprland connector names into Xrandr commands. See `docs/blackmoon-acer-layout.md`.
- Blackmoon wallpapers use the pinned upstream `skwd-wall` input and `machines/blackmoon/home/wallpaper.nix`. `blackmoon-wallpaper.service` explicitly reconciles Snowfall in Forest on DP-3 and DP-1, including reconnects; mutable picker history is not policy. Keep mute/fill/bottom-layer playback, Hyprpaper underlay and the fullscreen Kitty exception. Skwd pause is global. The legacy cat service is retired and its media/cache were moved to Trash. See `docs/skwd-wall.md` for deployment; do not restore cat fallbacks or add a custom Rust package.

## Desktop effects

- Blackmoon phone launcher resolves pointer output and that output's current Skwd media on each show; preserve the request-serial guard and rotated/scaled monitor geometry. Its Qt Multimedia wrapper needs both QML_IMPORT_PATH and QT_PLUGIN_PATH. Keep text outside the supersampled media mask, and pause the phone's decoder while hidden. The launcher service uses KillMode=process to preserve desktop apps launched into its cgroup during a scoped restart. See `docs/blackmoon-phone-launcher.md`.
- Blackmoon window effects live in `machines/blackmoon/home/window-animation.nix`: 400 ms materialization, 240 ms closing and static focus borders (continuous border particles retired for CPU overhead). Close effects must normalize through `window_rect` because snapshots span the monitor. Its `workspace-card` import provides the click-through hostname/number title card; preserve the `no_anim` layer rule and see `docs/blackmoon-desktop-cues.md`. HyprWindowShade is pinned in `pkgs/hyprwindowshade/package.nix` to the upstream 0.57.1 pairing; advance with Hyprland and preserve the `libHyprWindowShade.so` filename expected by Home Manager. See `docs/blackmoon-window-animation.md` for scoped deployment and rollback.

## Streaming and VR

- Blackmoon enables `programs.steam.remotePlay.openFirewall` in its host configuration. SteamVR’s `cap_sys_nice` setup warning is separate: Steam runs with `NoNewPrivs=1` and an empty capability bounding set in its Nix FHS sandbox, so a root service repeatedly applying setcap does not enable privileged scheduling. Do not add an automatic capability-repair daemon as a streaming fix.
- Blackmoon Steam autostart uses `-silent -pipewire`. Its host Home Manager module registers SteamVR via `openxr/1/active_runtime.json` and enables the portal restore-token checkbox. Main monitor is DP-3 (Dell AW3423DW); DP-1 is the rotated secondary. If SteamVR restart hangs with namespace socket errno=98, inspect `/proc/PID/exe`: a surviving vrserver may display a vrwebhelper thread name and hold the socket after normal shutdown.
