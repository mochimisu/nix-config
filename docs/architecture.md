# Configuration layout

Start with a machine’s `modules` list in [flake.nix](../flake.nix). Each entry
uses the standard NixOS, nix-darwin or Home Manager constructor. The machine’s
`configuration.nix` holds its system choices and `home/` holds account settings.

## Shared configuration

| Import | What it provides |
| --- | --- |
| [common.nix](../system/common.nix) | NixOS account, networking, SOPS, system tools and shared services |
| [common-gui.nix](../system/common-gui.nix) | Login, graphics, UWSM, portals and audio |
| [darwin.nix](../system/darwin.nix) | macOS account, Nix and Homebrew defaults |
| [home](../home/default.nix) | Shell, user settings and theme |
| [defaultApps](../home/apps/default.nix) | Common tools such as Git, Nixvim and Codex, including on headless hosts |
| [guiApps](../home/apps/gui.nix) | Graphical apps such as Obsidian, Chromium and ChatGPT on supported platforms |
| [gaming](../home/apps/gaming.nix) | Games, launchers and MangoHud. On NixOS the [system module](../system/gaming.nix) handles Steam, GameMode and kernel settings |
| [printing](../home/apps/3d-printing.nix) | Bambu Studio as a user Flatpak with a system runtime |
| [touchscreen](../home/desktop/touchscreen.nix) | Gestures, scrolling and [login keyboard support](../system/desktop/touchscreen.nix) |

## Selecting groups

Remove a group’s line from one machine’s `modules` list in [flake.nix](../flake.nix).
For example, removing `gaming` drops Steam, its startup hooks, firewall rules
and performance tuning together. The machine keeps its [preferred tuning](../system/options.nix)
for the next time the group is selected. Standalone homes import `./home/apps`,
`./home/apps/gui.nix` and `./home/apps/gaming.nix` directly. SteamOS owns its native Steam session.

The `nixos` group combines [common.nix](../system/common.nix), host options,
EFI boot and Home Manager. The [Gaia recovery ISO](../machines/gaia/installer.nix)
imports `common.nix` directly and supplies its own boot setup.

Gaia selects `nixos` and `defaultApps`. Both Macs select `darwin`, `defaultApps`
and `guiApps`. The NixOS desktops add `guiApps`, `gui`, `gaming` and `printing`
to Gaia’s two groups. Oasis and Espresso also select `touchscreen`.

On NixOS, `gui` supplies the Hyprland session. Removing `guiApps` leaves the
session and its [keybinding tools](../home/desktop/tools.nix) in place.
Removing `gui` disables the graphical groups. Nixvim includes the Obsidian
plugin even on headless hosts. The graphical Obsidian app uses the same vault.

Keep app-specific options and actions with the module that provides them.
Guard machine overrides with the corresponding service or group setting.
For example, [Blackmoon’s home](../machines/blackmoon/home/default.nix) loads
its desktop settings only when NixOS enables Hyprland.
Check the machine with the import removed as well as with it present.

## Adding an app

For an unconfigured utility, add a package to the appropriate [app group](../home/apps/).
For a configured app, put the package, settings and launchers in one module,
then import it from the group or machine. Prefer `programs.<app>.enable`
when Home Manager already installs the package. Keep nixpkgs packages separate
from local `inputs.<name>` references.

For example, [Hyprland](../home/apps/hypr/default.nix) brings the compositor,
bindings, wallpaper and lock settings together. The NixOS `gui` import pairs
it with SDDM and UWSM. Comet imports the user module in its [nested session](../machines/comet/home/nested-desktop.nix)
while SteamOS keeps control of the outer session. UWSM and the nested launcher
each start their own session, so Home Manager’s Hyprland systemd integration stays off.

Standard options such as `programs.*`, `services.*` and `home.*` come from the
imported modules. This repo defines [`variables.*`](../home/options.nix),
[`nixConfig.*`](../home/shell/nix.nix) and [desktop capabilities](../home/capabilities.nix).
The [shared package lists](../lib/packages.nix) only cover utilities and fonts
that NixOS installs system-wide and SteamOS profiles install per user.

## Choosing a home for code

| Change | Location |
| --- | --- |
| Host service, device assignment, path or private runtime setting | `machines/<name>/` |
| User preference, sidebar QML or a short configuration helper | [home](../home/) or the machine's `home/` |
| Reusable first-party program or component with its own tests | [projects](../projects/README.md) |
| Small package override or wrapper used by one app or group | The owning [app module](../home/apps/) |
| Shared third-party package, overlay or package with patches or tests | [pkgs](../pkgs/README.md) |
| Separate release cycle or independently consumed tool | [Pinned external project](standalone-projects.md) |
| Operations on the repository itself | [scripts](../scripts/) |

Keep a tool's tests with its implementation. Related subcomponents can share
one project flake. The root selects the package or module and supplies local
policy. For example, [BlackVue Sync](../projects/blackvue-sync/) owns its worker
and timers. [Gaia](../machines/gaia/services/blackvue-sync.nix) supplies cameras,
storage policy and sensor identities.
