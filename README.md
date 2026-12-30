# nix-config

This flake configures five NixOS machines, two Macs and three standalone
Home Manager profiles. Start with [flake.nix](flake.nix) to see which modules
and pinned inputs each machine uses.

| System | Outputs | Start here |
| --- | --- | --- |
| NixOS desktop | [Blackmoon](machines/blackmoon/), [Glasscastle](machines/glasscastle/), [Oasis](machines/oasis/), [Espresso](machines/espresso/) | [Desktop profile](system/desktop/) and [user session](home/desktop/) |
| NixOS server | [Gaia](machines/gaia/) | [Services and recovery](machines/gaia/README.md) |
| nix-darwin | [m2-air](machines/m2-air/), [oai-dev](machines/oai-dev/) | [macOS defaults](system/darwin/) and [user settings](home/platforms/darwin.nix) |
| Standalone Home Manager | `brandon`, [deck@cove](machines/cove/), [steamos@comet](machines/comet/) | [Shared home](home/) and [SteamOS settings](home/platforms/steamos.nix) |

## Where changes go

- Configure a single machine in `machines/<name>/`. Its `home/` directory owns
  account settings.
- Share system policy in [system](system/) and Home Manager settings in [home](home/).
  [lib](lib/) contains constructors, [typed options](lib/options.nix) and
  the [application catalog](lib/packages.nix).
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
