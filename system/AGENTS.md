# Shared system modules

Host profiles are selected explicitly in [the flake](../flake.nix). Keep user settings in [Home Manager](../home/) and system session ownership in [the NixOS desktop profile](common-gui.nix).

## NixOS and desktop

- Gaia owns its HA overlays and cache server. Oasis and Espresso select the shared [touchscreen module](desktop/touchscreen.nix).
- Non-Gaia NixOS machines install a Nix post-build hook from `system/nix/cache.nix` that opportunistically runs `nix copy --to ssh://brandon@gaia $OUT_PATHS` after local builds. The hook is non-fatal and requires the building machine's root user to have SSH access to `brandon@gaia`.
- Hyprland should come from nixpkgs (`programs.hyprland.enable = true`) rather than a separate `hyprwm/Hyprland` flake input. Keep Hyprgrass active for touchscreen hosts; the touchscreen module translates old hyprgrass bind strings to the finalized `hl.plugin.hyprgrass.bind { pattern = ... }` Lua API from canonical `github:horriblename/hyprgrass`.
- Shared NixOS SDDM styling uses the 1815-inspired blue dial variant with white seconds-only railway notches, smoothly animated inner-to-outer 24-hour/minute/second wheels, a fixed-width time capsule and centered login configured in `system/desktop/style/greeter.nix`; this is the default for every host with shared greeter styling enabled, including Oasis. Preserve the shared authentication form, touch gate and separate Hyprlock. Reference timestamp and safe next-boot rollout are in `docs/desktop-style.md`.

## Shared storage

- Obsidian Syncthing is Nix-owned in `system/services/obsidian-sync.nix` and `machines/gaia/services/syncthing.nix`; Gaia hosts the canonical `/earth/syncthing/obsidian` folder and NixOS clients use `/home/brandon/Obsidian Vault`. If fixing live through the Syncthing API before a rebuild, do not restart Gaia's Syncthing afterward or the old generated config may overwrite folder membership.
