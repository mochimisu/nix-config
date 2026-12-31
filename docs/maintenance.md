# Maintenance

## Change a dependency

Check [pins and compatibility](pins.md) and the owning [package](../pkgs/README.md)
or [project](../projects/README.md). Update one root input with
`nix flake update INPUT`, inspect the lock diff and [validate](development.md).
In-tree flakes follow the root nixpkgs in system builds and keep a separate
lock for standalone development. After updating a shared input, compare
the locks and, when intended, synchronize the affected standalone inputs.

```sh
python3 scripts/check-locks.py
python3 scripts/check-locks.py --sync
git diff -- flake.lock 'projects/*/flake.lock' 'pkgs/*/flake.lock'
```

The first command only reports drift. `--sync` asks Nix to lock each
drifted child input to its corresponding reviewed GitHub revision. It leaves
the root lock alone. If an upstream revision is explicit in a child
`flake.nix`, review and change that source pin first.

The [Nix shell commands](../home/shell/nix.nix) use the managed checkout.
`nixdir` enters it. `nix-up` updates inputs and, on the NixOS path, refreshes
the packaged ChatGPT release. `nix run .#update-chatgpt` runs the latter step
alone. `nix-rs` and `nix-rsf` apply configurations and can change a running
machine. The Macs use their selected nix-darwin command. Each standalone
home switches only its matching Home Manager output.

## First switch after moving apps to Home Manager

- On NixOS desktops check `flatpak info --system com.bambulab.BambuStudio`
  and `flatpak info --user com.bambulab.BambuStudio`. The [3D printing group](../home/apps/3d-printing.nix)
  installs the user copy and leaves existing system copies alone. Verify
  the user copy opens with the expected profiles before retiring a shared install.
- On macOS check for an existing `~/.aerospace.toml`. Reconcile any manual
  changes with the [AeroSpace module](../home/apps/aerospace.nix) before switching.
  Home Manager now owns its launch agent.
- On Blackmoon check `systemctl --user status gaia-earth-sshfs gaia-stuff-sshfs`
  after the switch. The [user units](../machines/blackmoon/home/mounts.nix)
  keep the same names and mount paths.
- User apps are available in the managed account after activation. For any
  system service that runs one, declare the dependency in that service’s path.

## Review before publication

Check that every new file is intended for Git. Keep plaintext secrets, local
media, generated results, developer-only path overrides and local agent notes
out of commits. Review newly published hostnames, account details, device
identifiers, network addresses and logs as well as credentials. The root scan
covers the tracked snapshot. Review each unpublished commit too, including
files that were subsequently removed. A scanner cannot decide which details
belong in a public repository.

Keep SOPS inputs encrypted. In systemd options, use a quoted runtime path
such as `"/etc/secret/matter-reconcile.env"`. Nix path literals can import
file contents into the store. For client keys see [Wikimem enrollment](wikimem.md).

## Apply and recover

Verify the target, generation and rollback path before activation. For a scoped
Home Manager file deployment, point links into `*-home-manager-files/<relative-path>`.
Resolve the generation's `home-files` directory only. Resolving individual leaves
breaks Home Manager ownership detection. Run the generated link collision check.

[Host runbooks](README.md) cover the hardware, power and persistent data checks
that evaluation cannot perform. Rolling back a configuration does not restore
a migrated database or device firmware.
