{
  networking.hostName = "m2-air";
  networking.computerName = "m2-air";
  networking.localHostName = "m2-air";
  system.stateVersion = 6;

  # Native macOS app; the Linux package and its patches do not apply here.
  homebrew = {
    casks = ["chatgpt"];
    onActivation.autoUpdate = true;
    onActivation.cleanup = "none";
  };
}
