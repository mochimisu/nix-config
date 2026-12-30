{lib, ...}: {
  programs.spotify-player.enable = lib.mkForce false;
  programs.nixvim.plugins.lsp.capabilities = ''
    capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false
  '';
  programs.nixvim.plugins.fzf-lua.settings.files.git_icons = false;

  programs.kitty = {
    enable = true;
    font = {
      name = "CaskaydiaCove Nerd Font";
      size = 13;
    };
    keybindings."cmd+enter" = "toggle_fullscreen";
    settings = {
      background_opacity = 0.8;
      hide_window_decorations = "yes";
      macos_traditional_fullscreen = true;
      macos_thicken_font = 0.05;
    };
  };

  home.file.".config/lazygit/config.yml".text = ''
    git:
      autoFetch: false
  '';
}
