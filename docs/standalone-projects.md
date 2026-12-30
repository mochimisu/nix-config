# Project boundaries

These three external projects follow this configuration's nixpkgs. Their reviewed
GitHub revisions are pinned in `flake.lock`.

| Input | Standalone code | Host configuration |
| --- | --- | --- |
| [sekai-shell](https://github.com/mochimisu/sekai-shell) | Launcher, IPC, Home Manager service and rendering tests | [Launcher policy](../home/theme/launcher.nix) and [sidebar](../home/apps/quickshell/sidebar/) |
| [dot-executor](https://github.com/mochimisu/dot-executor) | Supervisor, tests and Home Manager module | Wrapped Codex CLI in [flake.nix](../flake.nix) and host-specific enrollment |
| [wikimem-skill](https://github.com/mochimisu/wikimem-skill) | Skill, plugin, client bridge and Home Manager module | [Routing](../home/wikimem.nix), [SOPS wiring](../system/services/wikimem.nix) and [enrollment](wikimem.md) |

## In-tree projects

See the [project catalog](../projects/README.md) for local packages, checks,
and the division between shared configuration and host-specific settings.

[BlackVue Sync](../projects/blackvue-sync/) lives in this repository as a
relative flake input. Edit the worker, inventory, timers and tests there.
Keep camera addresses, destinations and Home Assistant identities in
[Gaia's module](../machines/gaia/services/blackvue-sync.nix). Run
`nix flake check ./projects/blackvue-sync` from the repository root.
The former standalone repository is archived.

## External project development

Run `nix flake check` in the standalone checkout. To test a local revision
from nix-config without changing the lock file, use an input override.

```sh
nix eval --raw --no-write-lock-file \
  --override-input sekai-shell "git+file://$HOME/stuff/sekai-shell" \
  .#nixosConfigurations.blackmoon.config.system.build.toplevel.drvPath
```

After publishing the standalone change, run `nix flake update sekai-shell`,
substituting the relevant input name. Check the revision in `git diff flake.lock`
and validate affected hosts before committing. Keep local overrides out of Git.
