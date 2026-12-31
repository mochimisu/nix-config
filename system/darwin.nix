{
  config,
  lib,
  pkgs,
  ...
}: let
  user = config.system.primaryUser;
in {
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    max-jobs = lib.mkDefault 4;
    cores = lib.mkDefault 6;
  };
  programs.zsh.enable = true;
  homebrew.enable = true;
  users.users.${user} = {
    home = "/Users/${user}";
    shell = pkgs.zsh;
  };
}
