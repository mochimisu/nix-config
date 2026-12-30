# Comet

Read the [current operating notes](README.md) before changing the nested desktop, native launchers or power management.

## Host boundaries

- Use the [SteamOS profile](../../home/platforms/steamos.nix) and [package catalog](../../lib/packages.nix). SteamOS owns networking, the GPU and the VR session. Keep the desktop nested, Git identity unset and Wikimem enrollment off.
- Comet caffeine now owns a lease on Steam's AC-only idle timer via the installed UI settings wrapper, in addition to logind idle:sleep. `projects/steamos-tools/caffeine.py` and its user service save/restore the previous value, share overlapping leases, recover dead clients and preserve observed manual overrides. Never alter battery timers or enable debugging to make caffeine work. Restore active leases before rolling back/removing the service; consult `caffeine --status` and the Comet README.
