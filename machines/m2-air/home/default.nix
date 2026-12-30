{
  pkgs,
  inputs,
  ...
}: {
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
}
