{inputs, ...}: {
  imports = [
    inputs.catppuccin.homeModules.catppuccin

    # Local options, shell and user settings.
    ./options.nix
    ./capabilities.nix
    ./shell/nix.nix
    ./shell/tmux.nix
    ./shell/zsh
    ./wikimem.nix
    ./theme
  ];

  home.stateVersion = "24.11";
  home.sessionPath = ["$HOME/bin"];
  catppuccin.autoEnable = false;
}
