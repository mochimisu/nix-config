# In-tree projects

Each directory here owns a first-party tool or a set of related tools. Each
has a flake with a default package and checks. Related components share the
parent flake and keep tests next to the code they exercise.

| Project | Interface | Configuration |
| --- | --- | --- |
| [BlackVue Sync](blackvue-sync/) | Worker, status and NixOS module | [Gaia cameras](../machines/gaia/services/blackvue-sync.nix) |
| [Desktop tools](desktop-tools/) | Media OSD and display helpers via `lib.forPkgs` | [Shared theme](../home/theme/) and [Blackmoon](../machines/blackmoon/) |
| [Gaia dashboard](gaia-dashboard/) | `lib.render` builds the page and stats collector | [Routes](../machines/gaia/networking/homepage-routes.nix) and [service](../machines/gaia/networking/homepage.nix) |
| [Jellyfin organizer](jellyfin-organizer/) | CLI and `services.jellyfin-organizer` | [Gaia media directories](../machines/gaia/services/jellyfin.nix) |
| [Matter tools](matter-tools/) | Diagnostics, watchdog and controller helpers | [Gaia Home Assistant](../machines/gaia/services/home-assistant/) and [house rules](../machines/gaia/services/matter-layer/) |
| [SteamOS tools](steamos-tools/) | Steam registration, caffeine and travel mode via `lib.forPkgs` | [Comet](../machines/comet/) and [Cove](../machines/cove/) |

## Working on a project

Run from the repository root, substituting the relevant directory.

```sh
nix build --no-link ./projects/jellyfin-organizer
nix flake check ./projects/jellyfin-organizer
nix flake check ./pkgs/ha-bm6
```

The root flake consumes relative path inputs and makes their nixpkgs follow
its own. A child lock pins standalone development. Stage new files before
evaluating the Git flake. Editing local source requires no remote push or
input update. When changing dependencies, [review both locks](../docs/maintenance.md#change-a-dependency).

Use [pkgs/](../pkgs/) for third-party packaging. Keep overlays and patches in
the owning package flake. Select them in the consuming module to preserve
host scope. Keep shared policy at the root and in `home/` or `system/`.
Hardware selections, paths, service enablement and private runtime inputs
belong with their hosts.

## Integration checks

[Desktop fixtures](desktop-tools/style-tests/README.md) use the root configuration
and a generated desktop. [Matter house tests](matter-tools/house/) exercise
the local rules with a matching Matter Layer checkout. The subscription
fixtures require the pinned controller image as described in [pins](../docs/pins.md).
These are separate from offline flake checks. Run `python3 scripts/validate.py`
to evaluate the consuming machines and root packages without activation.
