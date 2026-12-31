# Blackmoon phone launcher

The pinned [Sekai Shell](https://github.com/mochimisu/sekai-shell) flake owns
the launcher, IPC, service and rendering tests. [Shared policy](../home/theme/launcher.nix)
wires the launcher to the current Hyprland package and menu bindings.
[Blackmoon](../machines/blackmoon/home/wallpaper.nix) supplies the Skwd package.
The [sidebar](../home/apps/quickshell/sidebar/) remains local.

## Expected behavior

- Each show request resolves the pointer's current output, including scale,
  negative coordinates and rotated displays. A superseded query must never
  reopen a dismissed launcher.
- The header uses the selected output's [current Skwd media](skwd-wall.md).
  Its muted decoder pauses when hidden. Unsupported scenes use a neutral
  header. Text remains outside the supersampled media mask.
- Preserve the Qt Multimedia import and plugin paths. The launcher's
  `KillMode=process` setting lets applications survive a scoped service restart.

Use [the local override workflow](standalone-projects.md#external-project-development)
for launcher changes. Run the [desktop fixtures](../projects/desktop-tools/style-tests/README.md),
then check repeated show and dismiss requests on both monitors after deployment.
See the [historical trials](history/blackmoon-phone-launcher.md) for previous
rendering, timing and early typing experiments.
