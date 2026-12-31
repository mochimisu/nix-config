{
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [
    inputs.nixvim.homeModules.nixvim
    ./general.nix
    ./keys.nix
    ./plugins
    ./filetype
  ];
  programs.nixvim = {
    enable = true;
    defaultEditor = true;
    plugins = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      lsp.capabilities = ''
        capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false
      '';
      fzf-lua.settings.files.git_icons = false;
    };
  };
}
