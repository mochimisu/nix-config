# Host preferences stay valid even when their optional group is absent.
{lib, ...}: {
  options.gaming.performance = lib.mkOption {
    type = lib.types.enum ["off" "desktop" "mobile"];
    default = "off";
    description = "CPU and scheduling policy applied by the gaming group.";
  };
}
