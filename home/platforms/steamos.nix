# SteamOS owns the desktop, graphics drivers and application launch environment.
{
  config,
  inputs,
  pkgs,
  lib,
  ...
}: let
  inherit (import ../../lib/packages.nix pkgs) tools fonts;
  inherit (inputs.steamos-tools.lib.forPkgs pkgs) nativeFlatpak;
in {
  # Use SteamOS Flatpak and leave updates and existing installs to SteamOS.
  imports = [
    (args:
      import "${inputs.flatpaks}/modules/home-manager.nix" (args
        // {
          pkgs = pkgs // {flatpak = nativeFlatpak;};
        }))
  ];
  services.flatpak = {
    enable = true;
    uninstallUnmanaged = false;
    uninstallUnused = false;
    update.onActivation = false;
    update.auto.enable = false;
    restartOnFailure.enable = false;
  };

  # Local application preferences
  variables.isGui = true;
  variables.gitIdentity = false;
  variables.desktopStyle = {
    apps.desktopIntegration.enable = false;
    shell.enable = false;
    launcher.enable = false;
    mediaFeedback.enable = false;
  };

  # Home Manager
  home.homeDirectory = "/home/${config.home.username}";
  home.stateVersion = lib.mkForce "26.05";
  # NixOS supplies these commands and fonts system-wide on managed hosts.
  home.packages = tools ++ fonts;
  fonts.fontconfig.enable = true;
  targets.genericLinux = {
    enable = true;
    gpu.enable = false;
  };

  # Leave account enrollment alone.
  programs.wikimem.enable = lib.mkForce false;
  # Rex uses the account's Bash login hook independently of the shell in tmux.
  programs.bash.enable = true;
}
