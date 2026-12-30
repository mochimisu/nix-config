# Import only for hosts that use the patched touchscreen packages.
{inputs, ...}: {
  nixpkgs.overlays = [
    inputs.wvkbd.overlays.default
    inputs.hyprgrass-patched.overlays.default
  ];
}
