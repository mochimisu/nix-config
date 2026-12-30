{
  config,
  pkgs,
  lib,
  ...
}: {
  home.stateVersion = "24.11";
  catppuccin.autoEnable = false;

  home.packages = with pkgs; [
    btop
    tree
    obsidian
  ];

  imports = [
    ./capabilities.nix
    ./shell/nix.nix
    ./apps/rex.nix
    ./wikimem.nix
    ../lib/options.nix
    ./theme
    ./apps/chatgpt.nix
    ./shell/tmux.nix
    ./apps/nixvim
    ./shell/zsh
    ./apps/kitty.nix

    ./apps/rofi.nix
  ];

  home.sessionPath = ["$HOME/bin"];

  programs = {
    git = {
      enable = true;
      signing.format = "openpgp";
      settings = lib.mkIf config.variables.gitIdentity {
        user.name = "mochimisu";
        user.email = "brandonwang@me.com";
      };
    };
    spotify-player.enable = true;
  };

  programs.direnv.enable = true;

  home.shellAliases.steam = "mangohud steam";
}
