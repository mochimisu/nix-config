# Home Manager desktop/session settings, separate from shared applications.
{
  config,
  lib,
  ...
}: let
  inherit (config.desktopCapabilities) linuxGui externalDesktop;
in {
  imports = [
    ./tools.nix
    ../apps/quickshell/sidebar
    ../apps/mako.nix
  ];

  variables.isGui = true;

  programs.zsh.sessionVariables = lib.mkIf (linuxGui && !externalDesktop) {
    SDL_VIDEODRIVER = "wayland";
    SSH_AUTH_SOCK = "/run/user/$(id -u)/gcr/ssh";
  };

  # Dark mode
  dconf.settings = lib.mkIf (linuxGui && !externalDesktop) {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  gtk = lib.mkIf linuxGui {
    enable = true;
    gtk4.theme = config.gtk.theme;
    gtk3.extraConfig = {
      "gtk-application-prefer-dark-theme" = "1";
    };

    gtk4.extraConfig = {
      "gtk-application-prefer-dark-theme" = "1";
    };
  };
}
