# Third-party packages

Each directory is a standalone flake. Use the default package for an isolated
build, or use its Nix interface to apply the same fix to a host package set.
The consumer owns machine settings such as monitor geometry and service
enablement. Keep small, single-use overrides with the app that needs them, as in
[Proton VPN](../home/apps/default.nix) and [SC Controller](../home/apps/gaming.nix).
Put first-party programs and their tests in [projects](../projects/).

| Consumer | Packages | Interface |
| --- | --- | --- |
| [Home Manager apps](../home/apps/) | [ChatGPT](chatgpt/), [Codex](codex-cli/), [HyprWindowShade](hyprwindowshade/), [Mako](mako-kirakira/) | `lib.mkPackage pkgs` |
| [Blackmoon Steam input](../machines/blackmoon/steam-pointer.nix) | [extest](extest/) | `lib.mkPackage pkgs` |
| [SDDM](../system/desktop/touchscreen.nix) | [Qt Virtual Keyboard](qtvirtualkeyboard/) | `lib.mkPackage pkgs { layout = …; maxWidth = …; }` |
| [Touchscreens](../system/desktop/touchscreen.nix) | [Hyprgrass](hyprgrass/), [wvkbd](wvkbd/) | `overlays.default` |
| [Home Assistant](../machines/gaia/services/home-assistant/) | [AC Infinity](ha-ac-infinity/), [Bambu Lab](ha-bambulab/), [BM6](ha-bm6/) | `overlays.default` |

For example, from the repository root run `nix build --no-link ./pkgs/extest`
to build the patched library and run its upstream tests. See [pins](../docs/pins.md)
for the reason behind compatibility patches and when to retire them.
