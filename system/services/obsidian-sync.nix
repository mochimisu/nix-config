# NixOS manages the persistent daemon, firewall and device identity.
{
  config,
  lib,
  ...
}: let
  vault = import ../../lib/obsidian.nix;
  home = config.users.users.brandon.home;
in {
  services.syncthing = {
    enable = true;
    user = "brandon";
    group = "users";
    dataDir = lib.mkDefault "${home}/Sync";
    configDir = lib.mkDefault "${home}/.config/syncthing";
    guiAddress = lib.mkDefault "127.0.0.1:8384";
    openDefaultPorts = true;
    overrideDevices = lib.mkDefault false;
    overrideFolders = lib.mkDefault false;
    settings = {
      options.urAccepted = -1;
      devices.gaia.id = vault.gaiaId;
      folders.obsidian =
        vault.folder
        // {
          path = lib.mkDefault "${home}/Obsidian Vault";
          devices = lib.mkDefault ["gaia"];
        };
    };
  };
}
