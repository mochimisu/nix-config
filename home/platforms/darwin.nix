{pkgs, ...}: {
  imports = [../apps/aerospace.nix];
  variables.isGui = true;

  home.packages = with pkgs; [
    fd
    ffmpeg
    watch
    fx
    lazygit
    nerd-fonts.caskaydia-cove
    source-sans
  ];

  home.file.".config/lazygit/config.yml".text = ''
    git:
      autoFetch: false
  '';
}
