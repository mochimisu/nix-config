# Comet

Comet is a Steam Frame running SteamOS on `aarch64-linux`. Its standalone
Home Manager output is `steamos@comet` with home directory `/home/steamos`.
Valve's OS owns boot, networking, SSH, GPU drivers and the VR session.

## Configuration

- The [SteamOS profile](../../home/platforms/steamos.nix) supplies native Flatpak
  integration, tools and fonts. Comet selects [common apps](../../home/apps/default.nix),
  [GUI apps](../../home/apps/gui.nix) and [gaming](../../home/apps/gaming.nix).
  The pinned Parsec client, Wine and XIVLauncher require x86-64. The nested
  desktop imports [Hyprland](../../home/apps/hypr/default.nix).
  Bash remains the login shell, with Zsh inside tmux. Leave Git identity and
  Wikimem enrollment off.
- [The local home](home/default.nix) adds the native VLC wrapper, mpv,
  desktop entries and the caffeine recovery service. [The nested desktop](home/nested-desktop.nix)
  imports shared desktop preferences without replacing the SteamOS session.
- [Media apps](home/media-apps.nix) and [SteamOS tools](../../projects/steamos-tools/)
  manage launcher registration and Travel Mode. Opening Travel Mode reads
  the setting. Use the explicit controls to change it and verify live readback.
  Closing the window leaves the setting unchanged.

## Validate and apply

From the repository root, evaluate the pinned target on a Nix build host.
Build and switch as `steamos` on Comet or use a compatible ARM builder for the build.

```sh
nix eval --raw --no-update-lock-file '.#homeConfigurations."steamos@comet".activationPackage.drvPath'
nix build --no-link --no-update-lock-file '.#homeConfigurations."steamos@comet".activationPackage'
```

The managed checkout is `/home/steamos/stuff/nix-config`. SteamOS profiles
leave checkout provisioning to the owner. After reviewing changes and
backups, `home-manager switch --flake '/home/steamos/stuff/nix-config#steamos@comet'`
activates the profile. Verify native app discovery, nested session startup
and the original SteamOS desktop fallback on the device.

## Caffeine and rollback

`caffeine [COMMAND ...]` temporarily leases Steam's **AC-only** inactivity
timer and holds a logind idle/sleep inhibitor. Ctrl-C releases a foreground
run. Overlapping clients share a lease. The `comet-caffeine.service` guard
recovers exits and preserves observed manual overrides. Leave battery timers
and debugging settings alone.

Check `caffeine --status` and restore pending leases before removing the
service or rolling back. Use `home-manager generations` to identify a local
known-good generation. The [installation record](../../docs/history/comet.md#existing-backups-and-rollback)
preserves original shell backups, migration details and device test results.
Confirm backups still exist before use. Restore original files by replacing
symlinks so writes never follow them into the Nix store.
