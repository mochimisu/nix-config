upstream:
upstream.lib.composeManyExtensions [
  upstream.overlay
  (_: prev: {
    hyprlandPlugins =
      prev.hyprlandPlugins
      // {
        hyprgrass = prev.hyprlandPlugins.hyprgrass.overrideAttrs (old: {
          patches = (old.patches or []) ++ [./hyprgrass-tap-count.patch];
        });
      };
  })
]
