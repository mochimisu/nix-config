# Machine configuration

This flake manages five NixOS machines, two nix-darwin machines, and standalone
Home Manager profiles for Brandon, Cove and Comet.

- `flake.nix`: inputs, explicit machine profiles and package outputs.
- `lib/` provides constructors for NixOS, Darwin and standalone Home Manager.
  The machine names in the flake select matching directories under `machines/`.
- `system/default.nix`: shared NixOS policy; `lib/packages.nix`: shared application catalog.
- `system/desktop/default.nix`, `system/desktop/session.nix`, `system/gaming/default.nix`: graphical services, NixOS
  session ownership, and gaming policy respectively.
- `home/`: shared Home Manager applications; `home/desktop/default.nix`: user desktop settings.
- `machines/<host>/`: hardware, host policy, and host-specific services/home settings.
- `lib/options.nix`: typed shared options, including touchscreen and desktop settings.
- `system/` holds shared system configuration, including desktop styling and touchscreen integration.
- `pkgs/` contains third-party package flakes with their overlays and patches.
- The [project catalog](projects/README.md) lists first-party tools, their Nix interfaces and tests.
- [Project boundaries](docs/standalone-projects.md) covers the external inputs and local development workflow.

## Maintenance

Run `python3 scripts/validate.py` from any directory to evaluate every exported
NixOS, Home Manager, Darwin and package derivation, including the Gaia ISO.
It does not activate systems or update the lock. Evaluation may build small
import-from-derivation dependencies, so ARM targets require an ARM builder or
native runner. A failed target makes the command fail; nothing is silently skipped.
Use `--list` and repeatable `--target '<exact target>'` for native-machine checks.
Run `nix flake check --no-build --no-write-lock-file` for flake output validation too.

Stage new source files before evaluating a Git flake. Review `git diff --cached`
and `git diff`; ordinary lock updates should be narrow and deliberate.

[Pin register](docs/pins.md) tracks compatibility constraints and update procedures.
[Historical incidents](docs/agent-history.md) preserve earlier diagnoses; current
operational constraints belong in `AGENTS.md` or the owning service's documentation.
