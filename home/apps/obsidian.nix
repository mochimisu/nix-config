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
  home.packages = lib.optional config.variables.isGui pkgs.obsidian;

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

  xdg.configFile."obsidian/obsidian.json" = lib.mkIf config.desktopCapabilities.linuxGui {
    # Preserve existing SteamOS vault registrations.
    force = !config.targets.genericLinux.enable;
    text = builtins.toJSON {
      vaults.vault = {
        path = vaultPath;
        ts = 0;
        open = true;
      };
    };
  };
}
