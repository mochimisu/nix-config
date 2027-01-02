# nix-config

This flake configures five NixOS machines, two Macs and three standalone
Home Manager profiles. Start with [flake.nix](flake.nix) to see which modules
and pinned inputs each machine uses.

| System | Outputs | Start here |
| --- | --- | --- |
| NixOS desktop | [Blackmoon](machines/blackmoon/), [Glasscastle](machines/glasscastle/), [Oasis](machines/oasis/), [Espresso](machines/espresso/) | [Graphical defaults](system/common-gui.nix) and [Hyprland](home/apps/hypr/) |
| NixOS server | [Gaia](machines/gaia/) | [Services and recovery](machines/gaia/README.md) |
| nix-darwin | [m2-air](machines/m2-air/), [oai-dev](machines/oai-dev/) | [macOS defaults](system/darwin.nix) and [user settings](home/platforms/darwin.nix) |
| Standalone Home Manager | `brandon`, [deck@cove](machines/cove/), [steamos@comet](machines/comet/) | [Shared home](home/) and [SteamOS settings](home/platforms/steamos.nix) |

## Where changes go

- Configure a single machine in `machines/<name>/`. Its `home/` directory owns
  account settings.
- Put shared system settings in [common.nix](system/common.nix),
  [common-gui.nix](system/common-gui.nix) or [darwin.nix](system/darwin.nix).
- Install each user app alongside its settings in [home/apps](home/apps/).
  Pick the group for [common apps](home/apps/default.nix), [GUI apps](home/apps/gui.nix),
  [gaming](home/apps/gaming.nix) or [3D printing](home/apps/3d-printing.nix).
  A machine can also import an app directly.
- Build a first-party tool in [projects](projects/README.md) or package third-party
  software in [pkgs](pkgs/README.md). Each component has its own flake and owns
  its patches and tests.

## Check a change

Run from the checkout with Nix flakes enabled. Stage new source files first
so the Git flake can see them. These commands leave the running system alone.

```sh
nix run .#validate -- --list
nix flake check --no-update-lock-file
nix run .#validate -- --all
```

`nix fmt` formats tracked Nix files. The full validation command evaluates
the deployment targets and runs the root and component checks. Use
`python3 scripts/validate.py` for evaluation alone.

See the [architecture](docs/architecture.md), [development workflow](docs/development.md),
[maintenance guide](docs/maintenance.md) and [runbook index](docs/README.md).
