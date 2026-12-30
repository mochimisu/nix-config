# Oasis

Keep the [panel and keyboard](home/hyprland.nix), [Dell](home/dell.lua), [Xreal](home/xreal.lua) and [touchscreen](home/touchscreen.nix) rules separate.

## Docking and input

- Oasis uses `machines/oasis/home/dell.lua` for the Dell AW3423DW. The current HDMI connection advertises 120 Hz at 2560×1440 and tops out at 100 Hz at 3440×1440. Keep the Dell distinct from the DP-1 Xreal glasses. Oasis shows Quickshell on all outputs (empty sidebar screen list). Only eDP-1 uses larger touchscreen sizes via sizesByOutput. The QK Alice uses standard US Dvorak because the laptop's custom Dvorak layout swaps Backspace and backslash.
- Oasis disables automatic HDR switching with `settings.config.render.cm_auto_hdr = 0`. On Hyprland 0.57.2, monitor reconnect and workspace restoration triggered a SEGV in `supportsWideColor()` via `getAutoHDRImageDescription()` on December 8 and 25. Recheck the output lifetime guard before restoring auto HDR. Standalone verification flags four Hyprgrass keys even on the baseline, so compare with the baseline and check live `hyprctl configerrors` with Hyprgrass loaded.

## Wikimem

- Oasis Wikimem credential is enrolled at `secrets/wikimem-oasis.enc` under its published host recipient and the recovery recipient. Its separate read/write “Oasis Codex (Nix)” key expires 2027-10-04 UTC. Nix selects `/run/secrets/wikimem` automatically; rebuild Oasis and restart Codex to activate. Never copy another host’s key.
