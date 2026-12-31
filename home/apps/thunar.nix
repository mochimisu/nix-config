{
  config,
  pkgs,
  lib,
  ...
}: {
  config = lib.mkIf config.desktopCapabilities.linuxGui {
    home.packages = [pkgs.thunar];
    xdg.configFile."gtk-3.0/gtk.css" = lib.mkIf config.gtk.enable {
      source = builtins.toFile "gtk.css" ''
        .thunar .sidebar .view {
          background-color: rgba(0,0,0,0.3);
        }
        .thunar .standard-view .view {
          background-color: rgba(0,0,0,0.2);
        }
        .thunar toolbar {
          background-color: rgba(0,0,0,0.1);
        }
        .thunar,
        .thunar menubar,
        .thunar .shortcuts-pane
        {
          background-color: rgba(0,0,0,0.5);
        }
        .thunar toolbar > * > * > * > *
        {
          background-color: rgba(0,0,0,0.3);
        }
      '';
    };
  };
}
