# Configuration layout

The [root flake](../flake.nix) selects inputs, host profiles and public outputs.
A constructor connects each output to its modules. Machine directories remain
explicit, so adding a directory alone cannot enable a host or service.

| Output | Constructor | Composition |
| --- | --- | --- |
| `nixosConfigurations` | [mkNixosHost](../lib/mkNixosHost.nix) | Hardware, host policy, EFI boot, shared system, selected profiles and integrated Home Manager |
| `darwinConfigurations` | [mkDarwinHost](../lib/mkDarwinHost.nix) | macOS system defaults, primary account and shared and host-specific homes |
| `homeConfigurations` | [mkHome](../lib/mkHome.nix) | Standalone Home Manager with its own Nix package, shared home and selected modules |
| `packages` | [Root outputs](../flake.nix) | Build entry points, including the [Gaia installer](../machines/gaia/installer.nix) |

## Desktop and packages

The [package catalog](../lib/packages.nix) supplies base packages, graphical
applications and fonts. NixOS consumes those lists in the system and desktop
profiles. SteamOS uses the same lists, filtering for platform support and
broken packages. `exclusions` records the package names and reasons.

[System desktop modules](../system/desktop/) configure the compositor,
greeter and session. [Home Manager](../home/desktop/) configures user-facing
programs. UWSM owns the native graphical session. SteamOS owns its drivers
and session even when Comet runs a nested desktop.

Hosts set [typed policy](../lib/options.nix). The [capabilities module](../home/capabilities.nix)
derives which desktop features can run. Styling reads these values without
starting a compositor or a notification server. See [desktop styling](desktop-style.md).

## Choosing a home for code

| Change | Location |
| --- | --- |
| Host service, device assignment, path or private runtime setting | `machines/<name>/` |
| User preference, sidebar QML or a short configuration helper | [home](../home/) or the machine's `home/` |
| Reusable first-party program or component with its own tests | [projects](../projects/README.md) |
| Third-party derivation, dependency fix, overlay or patch | [pkgs](../pkgs/README.md) |
| Separate release cycle or independently consumed tool | [Pinned external project](standalone-projects.md) |
| Operations on the repository itself | [scripts](../scripts/) |

Keep a tool's tests with its implementation. Related subcomponents can share
one project flake. The root selects the package or module and supplies local
policy. For example, [BlackVue Sync](../projects/blackvue-sync/) owns its worker
and timers. [Gaia](../machines/gaia/services/blackvue-sync.nix) supplies cameras,
storage policy and sensor identities.
