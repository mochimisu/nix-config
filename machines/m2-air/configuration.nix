{pkgs, ...}: {
  imports = [../../system/darwin/aerospace.nix];

  networking.hostName = "m2-air";
  networking.computerName = "m2-air";
  networking.localHostName = "m2-air";
  system.primaryUser = "brandonwang";
  system.stateVersion = 6;

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = ["nix-command" "flakes"];
  programs.zsh.enable = true;
  users.users.brandonwang = {
    home = "/Users/brandonwang";
    shell = pkgs.zsh;
  };

  # Native macOS app; the Linux package and its patches do not apply here.
  homebrew = {
    enable = true;
    casks = ["chatgpt"];
    onActivation.autoUpdate = true;
    onActivation.cleanup = "none";
  };
}
