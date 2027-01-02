{
  config,
  lib,
  options,
  pkgs,
  ...
}: let
  inherit (config.variables) isGui obsidianVaultPath;
in {
  home.packages = lib.optional isGui pkgs.obsidian;

  home.file."Obsidian/.keep" = lib.mkIf (isGui && obsidianVaultPath == options.variables.obsidianVaultPath.default) {
    text = "";
  };

  xdg.configFile."obsidian/obsidian.json" = lib.mkIf config.desktopCapabilities.linuxGui {
    # Preserve existing SteamOS vault registrations.
    force = !config.targets.genericLinux.enable;
    text = builtins.toJSON {
      vaults.vault = {
        path = obsidianVaultPath;
        ts = 0;
        open = true;
      };
    };
  };
}
