{
  config,
  pkgs,
  ...
}: let
  user = config.system.primaryUser;
in {
  imports = [./aerospace.nix];
  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = ["nix-command" "flakes"];
  programs.zsh.enable = true;
  homebrew.enable = true;
  users.users.${user} = {
    home = "/Users/${user}";
    shell = pkgs.zsh;
  };
}
