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

  disabledModules = [
    ../../../home/apps/codex.nix
    ../../../home/apps/rex.nix
    ../../../home/wikimem.nix
  ];

  # Local rebuild command selection.
  nixConfig.darwinViaNixRun = true;

  # Home Manager
  home.packages = [pkgs.autoraise pkgs.discord];

  home.shellAliases = {
    "gitp" = "GIT_SSH_COMMAND='ssh -i ~/.ssh/id_ed25519_personal -o IdentitiesOnly=yes' git push --no-verify";
    "cdc" = "cd ~/code/openai/chatgpt";
    "cdcw" = "cd ~/code/openai/chatgpt/web";
    "cdcs" = "cd ~/code/openai/chatgpt/search-service";
  };
  # The work Mac supplies its own Codex installation and launch policy.
  programs.zsh.shellAliases = {
    cdx = "codex";
    cdxr = "cdx resume";
  };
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
