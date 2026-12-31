{
  # Local policy
  gaming.performance = "mobile";

  # NixOS
  networking.hostName = "espresso";
  services.hardware.bolt.enable = true;

  system.stateVersion = "24.11";
}
