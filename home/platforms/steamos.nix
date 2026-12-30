# SteamOS owns the desktop, graphics drivers and application launch environment.
{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: let
  catalog = import ../../lib/packages.nix {inherit pkgs inputs;};
in {
  home.homeDirectory = "/home/${config.home.username}";
  home.stateVersion = lib.mkForce "26.05";
  home.packages = catalog.sharedApps ++ catalog.fonts;
  fonts.fontconfig.enable = true;
  targets.genericLinux = {
    enable = true;
    gpu.enable = false;
  };

  # Leave account enrollment and existing native Obsidian registrations alone.
  variables.gitIdentity = false;
  programs.wikimem.enable = lib.mkForce false;
  xdg.configFile."obsidian/obsidian.json".force = lib.mkForce false;
  variables.desktopStyle = {
    apps.desktopIntegration.enable = false;
    shell.enable = false;
    launcher.enable = false;
    mediaFeedback.enable = false;
  };

  programs.home-manager.enable = true;
  # Rex uses the account's Bash login hook independently of the shell in tmux.
  programs.bash.enable = true;
  programs.tmux.shell = lib.mkForce "${pkgs.zsh}/bin/zsh";
  home.shellAliases.steam = lib.mkForce "steam";
}
