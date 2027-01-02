# Working on nix-config

Read [the architecture](docs/architecture.md) and the notes for the files
you change. Keep single-machine exceptions under `machines/<name>/`.
List each machine’s imports directly in [flake.nix](flake.nix).

## Boundaries

- Keep user packages and settings together in [Home Manager](home/AGENTS.md).
  Import the module from [default, GUI, gaming or 3D printing](home/apps/) or one
  host’s home. Define local `variables` in [home/options.nix](home/options.nix).
- Use [system modules](system/AGENTS.md) for hardware, boot, login and system
  services. UWSM owns the native Hyprland session. Keep account settings out
  of the recovery ISO.
- Each immediate directory in [projects](projects/README.md) and
  [pkgs](pkgs/AGENTS.md) owns a flake. Keep tests with the component.
  Preserve explicit Nix substitutions and verify generated files after moves.
- Consult [pins](docs/pins.md) before changing inputs or compatibility fixes.
  Keep developer overrides out of lock files. Keep the upstream SOPS installer.
  Wikiskill, Drive sync, the old Wikimem daemon and Openclaw are retired.
  Preserve archived data and leave legacy services disabled.
- Store credentials in encrypted SOPS files. Keep any plaintext agent notes
  in ignored `.AGENTS.LOCAL.md` only. Use quoted strings for runtime secret
  paths so evaluation never imports secret files into the Nix store.

## Before committing

Stage new source files, review both staged and unstaged changes, and follow
[validation instructions](docs/development.md). Use `nix fmt` for Nix files.
Run `nix run .#validate -- --all` for the root and component checks, or evaluate
all exported systems, homes and packages with `python3 scripts/validate.py`.
Report any failures.
Evaluation, building and activation are separate operations.

Record durable guidance with its owning module or runbook. Keep dated reports
in [history](docs/history/README.md). Historical pending work is not an instruction.

## Machine notes

- [Gaia](machines/gaia/AGENTS.md) covers persistent storage, containers, Matter and proxies.
- [Blackmoon](machines/blackmoon/AGENTS.md) covers graphics, desktop effects and Steam.
- [Oasis](machines/oasis/AGENTS.md) covers displays, input and Wikimem.
- [Comet](machines/comet/AGENTS.md) and [Cove](machines/cove/README.md) run SteamOS.
