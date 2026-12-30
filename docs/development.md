# Development and validation

Run these commands from the checkout with Nix flakes enabled. Stage new files
before evaluating the Git flake. Check `git status --short` for untracked files
and inspect both `git diff` and `git diff --cached`.

## Evaluate the deployment targets

```sh
python3 scripts/validate.py --list
python3 scripts/validate.py --target 'nixosConfigurations."gaia".config.system.build.toplevel.drvPath'
python3 scripts/validate.py
nix flake check --no-build --no-update-lock-file
```

The validator discovers each NixOS system, Darwin system, standalone home and
root package, including the Gaia ISO. `--target` is repeatable. A failed target
makes the complete command fail. Evaluation can build dependencies used by
Nix expressions. With the pinned Catppuccin palette read directly from source,
the ARM home can be evaluated on x86 Linux. Building an ARM package still
requires a compatible builder.

## Exercise a component

```sh
nix build --no-link --no-update-lock-file ./pkgs/extest
nix flake check --no-update-lock-file ./projects/blackvue-sync
nix eval --impure --json --file projects/desktop-tools/style-tests/options.nix
nix eval --impure --json --file projects/desktop-tools/style-tests/matrix.nix --apply 'f: f {}'
```

Use the [project catalog](../projects/README.md) for integration fixtures.
Desktop changes also have [headless renderer tests](../projects/desktop-tools/style-tests/README.md).
Check generated Lua with the pinned Hyprland parser. Oasis has four known
standalone Hyprgrass diagnostics when the plugin is absent. Compare against
the baseline and check live diagnostics with the plugin loaded on that host.

For layout-only work, compare evaluated derivation paths before and after.
If a path changes, inspect the affected packages, generated files and units.
Nix module list ordering and indented strings can affect runtime behavior.

For a [published dependency](standalone-projects.md), verify a local override
with `--no-write-lock-file` before updating its pin.
