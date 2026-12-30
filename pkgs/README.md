# Third-party packages

Each directory is a standalone flake. Use the default package for an isolated
build, or use its Nix interface to apply the same fix to a host package set.
Keep configuration such as monitor geometry and service enablement with the
consumer. Put first-party programs and their tests in [projects](../projects/).

| Consumer | Packages | Interface |
| --- | --- | --- |
| [Application catalog](../lib/packages.nix) | [ChatGPT](chatgpt/), [Codex](codex-cli/), [Python CLI](python-cli/), [Proton VPN](proton-vpn/), [SC Controller](sc-controller/), [XIVLauncher](xivlauncher-rb/) | `lib.mkPackage pkgs` |
| Home Manager and Steam | [Avante](avante-nvim/), [HyprWindowShade](hyprwindowshade/), [Mako](mako-kirakira/), [extest](extest/) | `lib.mkPackage pkgs` |
| [SDDM](../system/desktop/session.nix) | [Qt Virtual Keyboard](qtvirtualkeyboard/) | `lib.mkPackage pkgs { layout = …; maxWidth = …; }` |
| [Touchscreens](../system/desktop/touchscreen.nix) | [Hyprgrass](hyprgrass/), [wvkbd](wvkbd/) | `overlays.default` |
| [Home Assistant](../machines/gaia/services/home-assistant/) | [AC Infinity](ha-ac-infinity/), [Bambu Lab](ha-bambulab/), [BM6](ha-bm6/) | `overlays.default` |

For example, from the repository root run `nix build --no-link ./pkgs/extest`
to build the patched library and run its upstream tests. See [pins](../docs/pins.md)
for the reason behind compatibility patches and when to retire them.
