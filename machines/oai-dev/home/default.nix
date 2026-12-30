{
  pkgs,
  lib,
  config,
  ...
}: {
  imports = [
    ./fastfetch.nix
    ./mac-apps.nix
    ./shortcuts.nix
  ];

  disabledModules = [../../../home/apps/rex.nix];

  home.packages = with pkgs; [
    # FZF replacement
    fd
    # vconv
    ffmpeg

    # utils
    watch
    fx
    autoraise
    lazygit

    nerd-fonts.caskaydia-cove
    source-sans

    discord
  ];
  programs.aerospace.settings.start-at-login = true;
  programs.nixvim = {
    plugins.fzf-lua = {
      settings = {
        files = {
          git_icons = false;
        };
      };
    };
    plugins.lsp.capabilities = ''
      capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false
    '';
  };
  programs.wofi.enable = lib.mkForce false;
  programs.spotify-player.enable = lib.mkForce false;

  home.file.".config/lazygit/config.yml".text = ''
    git:
      autoFetch: false
  '';

  home.shellAliases = {
    "nix-rs" = lib.mkForce "sudo nix run nix-darwin -- switch --flake ${config.home.homeDirectory}/stuff/nix-config#oai-dev";
    "nix-rsf" = lib.mkForce "nix-rs";
    "nix-up" = lib.mkForce "(cd ${lib.escapeShellArg "${config.home.homeDirectory}/stuff/nix-config"} && nix flake update)";
    "gitp" = "GIT_SSH_COMMAND='ssh -i ~/.ssh/id_ed25519_personal -o IdentitiesOnly=yes' git push --no-verify";
    "cdc" = "cd ~/code/openai/chatgpt";
    "cdcw" = "cd ~/code/openai/chatgpt/web";
    "cdcs" = "cd ~/code/openai/chatgpt/search-service";
  };
  # Override the shared cdx flags on this host only (cdxr inherits this alias).
  programs.zsh.shellAliases.cdx = lib.mkForce "codex";
  programs.zsh.sessionVariables = lib.mkForce {};
  programs.zsh.profileExtra = ''
    if [[ -x /opt/homebrew/bin/brew ]]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    fi

    if [[ -r ~/.zprofile-local ]]; then
      source ~/.zprofile-local
    fi
  '';
  programs.zsh.envExtra = ''
    if [[ -r ~/.zshenv-local ]]; then
      source ~/.zshenv-local
    fi
  '';

  # Prefer kitty on macOS for this machine.
  programs.alacritty.enable = lib.mkForce false;
  programs.kitty = {
    enable = lib.mkForce true;
    font = {
      name = "CaskaydiaCove Nerd Font";
      size = 13;
    };
    keybindings = {
      "cmd+enter" = "toggle_fullscreen";
    };
    settings = {
      allow_remote_control = "yes";
      background_opacity = 0.8;
      font_family = "CaskaydiaCove Nerd Font";
      bold_font = "CaskaydiaCove Nerd Font Bold";
      italic_font = "CaskaydiaCove Nerd Font Italic";
      hide_window_decorations = "yes";
      macos_traditional_fullscreen = true;
      macos_thicken_font = 0.05;
    };
  };
}
