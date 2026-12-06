{config, lib, pkgs, inputs, ...}: {
  home.packages = with pkgs; [
    fd
    ripgrep
    ffmpeg
    watch
    fx
    lazygit
    nerd-fonts.caskaydia-cove
    source-sans
    inputs.codex-cli-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  programs.fastfetch.enable = true;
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
  home.shellAliases = {
    nix-rs = lib.mkForce "sudo darwin-rebuild switch --flake ${config.home.homeDirectory}/stuff/nix-config#m2-air";
    nix-rsf = lib.mkForce "nix-rs";
    nix-up = lib.mkForce "(cd ${lib.escapeShellArg "${config.home.homeDirectory}/stuff/nix-config"} && nix flake update)";
  };
}
