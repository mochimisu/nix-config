{config, ...}: {
  programs.nixvim.plugins.obsidian = {
    enable = true;
    settings = {
      workspaces = [
        {
          name = "vault";
          path = config.variables.obsidianVaultPath;
        }
      ];
      legacy_commands = false;
      opts.legacy_commands = false;
    };
  };
}
