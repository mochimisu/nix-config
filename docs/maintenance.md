# Maintenance

## Change a dependency

Check [pins and compatibility](pins.md) and the owning [package](../pkgs/README.md)
or [project](../projects/README.md). Update one root input with
`nix flake update INPUT`, inspect the lock diff and [validate](development.md).
In-tree flakes follow the root nixpkgs in system builds and keep a separate
lock for standalone development. Review both when changing a dependency.

The [Nix shell commands](../home/shell/nix.nix) use the managed checkout.
`nixdir` enters it. `nix-up` updates inputs and, on the NixOS path, refreshes
the packaged ChatGPT release. `nix run .#update-chatgpt` runs the latter step
alone. `nix-rs` and `nix-rsf` apply configurations and can change a running
machine. The Macs use their selected nix-darwin command. SteamOS switches
only the matching Home Manager output.

## Review before publication

Check that every new file is intended for Git. Keep plaintext secrets, local
media, generated results, developer-only path overrides and local agent notes
out of commits. Review newly published hostnames, account details, device
identifiers, network addresses and logs as well as credentials. A scanner
cannot decide which details belong in a public repository.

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
