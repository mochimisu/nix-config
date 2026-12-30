{
  pkgs,
  lib,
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
  programs.wofi.enable = lib.mkForce false;
  nixConfig.darwinViaNixRun = true;

  home.shellAliases = {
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
  programs.kitty.settings = {
    allow_remote_control = "yes";
    font_family = "CaskaydiaCove Nerd Font";
    bold_font = "CaskaydiaCove Nerd Font Bold";
    italic_font = "CaskaydiaCove Nerd Font Italic";
  };
}
