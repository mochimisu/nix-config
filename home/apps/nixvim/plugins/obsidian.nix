{
  config,
  lib,
  pkgs,
  ...
}: let
  defaultVaultPath = "${config.home.homeDirectory}/Obsidian Vault";
  vaultPath =
    if config.variables.obsidianVaultPath == null
    then defaultVaultPath
    else config.variables.obsidianVaultPath;
in {
  programs.nixvim.plugins.obsidian = {
    enable = true;
    settings = {
      workspaces = [
        {
          name = "vault";
          path = vaultPath;
        }
      ];
      legacy_commands = false;
      opts = {
        legacy_commands = false;
      };
    };
  };

  home.file."Obsidian/.keep" = lib.mkIf (vaultPath == defaultVaultPath) {
    text = "";
  };

  xdg.configFile."obsidian/obsidian.json" = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    force = true;
    text = builtins.toJSON {
      vaults.vault = {
        path = vaultPath;
        ts = 0;
        open = true;
      };
    };
  };
}
