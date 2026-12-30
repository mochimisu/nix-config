# Blackmoon window effects

[The Home Manager module](../machines/blackmoon/home/window-animation.nix)
renders both effects from [one shader](../machines/blackmoon/home/materialize-open.glsl)
and the [shared palette](../home/theme/sekai-palette.json). Opening takes
400 ms and closing takes 240 ms. The opening shader handles the reveal,
so native `windowsIn` and `fadeIn` are off. The active border is a static
gradient. Leave continuous particle effects off to avoid idle CPU use.

The close snapshot can span the monitor. Preserve the `window_rect`
normalization and output transform handling. The [workspace title card](blackmoon-desktop-cues.md)
has a separate layer and keeps its `no_anim` rule.

## Verify

Check [the plugin pin](../pkgs/hyprwindowshade/package.nix) with the compositor.
The Home Manager module expects `libHyprWindowShade.so`. From the repository root
on a Linux build host, build the generated configuration and run the same
Hyprland parser as the target.

```sh
host=.#nixosConfigurations.blackmoon.config
home=$(nix build --no-link --print-out-paths "$host.home-manager.users.brandon.home.activationPackage")
hypr=$(nix build --no-link --print-out-paths "$host.programs.hyprland.package")
"$hypr/bin/Hyprland" --verify-config -c "$home/home-files/.config/hypr/hyprland.lua"
```

On Blackmoon, check `hyprctl configerrors` and plugin loading after deployment.
Exercise opening and closing on both the landscape and rotated monitors. The
parser alone cannot verify rendering.

## Rollback

Return to a known-good Home Manager generation or revert the module and shader
together. Removing the import also removes the workspace card. For a scoped
change, follow [Home Manager link ownership](maintenance.md#apply-and-recover).
Previous live paths and earlier shader designs are in the [trial record](history/blackmoon-window-animation.md).
