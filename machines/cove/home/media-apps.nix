# Native Flatpak apps and additive Steam Library registration, as on Comet.
{
  config,
  pkgs,
  inputs,
  ...
}: let
  tools = inputs.steamos-tools.lib.forPkgs pkgs;
  vacuumtube =
    pkgs.writeTextFile {
      name = "cove-vacuumtube";
      destination = "/bin/cove-vacuumtube";
      executable = true;
      text = ''#!/bin/sh
    unset LD_LIBRARY_PATH LD_PRELOAD QT_PLUGIN_PATH QML2_IMPORT_PATH
    ${tools.vacuumtubeGuard "cove"}
    # Preserve the existing Flatpak profile and Steam's display/session variables.
    /usr/bin/flatpak run --user rocks.shy.VacuumTube "$@"
  '';
    };
  apps = [
    {
      key = "mpv";
      name = "mpv";
      appId = null;
      executable = "${config.home.profileDirectory}/bin/cove-mpv";
      desktop = "${config.xdg.dataHome}/applications/cove-mpv.desktop";
    }
    {
      key = "vacuumtube";
      name = "VacuumTube";
      appId = "rocks.shy.VacuumTube";
      executable = "${config.home.profileDirectory}/bin/cove-vacuumtube";
      desktop = "${config.xdg.dataHome}/applications/cove-vacuumtube.desktop";
    }
  ];
  manifest = pkgs.writeText "cove-steam-apps.json" (builtins.toJSON apps);
  register = tools.register "cove-steam-apps" manifest;
in {
  imports = [
    (args:
      import "${inputs.flatpaks}/modules/home-manager.nix" (args
        // {
          pkgs = pkgs // {flatpak = tools.nativeFlatpak;};
        }))
  ];
  services.flatpak = {
    enable = true;
    packages = [
      {
        appId = "rocks.shy.VacuumTube";
        origin = "flathub";
      }
    ];
    uninstallUnmanaged = false;
    uninstallUnused = false;
    update.onActivation = false;
    update.auto.enable = false;
    restartOnFailure.enable = false;
  };
  home.packages = [vacuumtube register];
  xdg.desktopEntries.cove-vacuumtube = {
    name = "VacuumTube";
    exec = "${config.home.profileDirectory}/bin/cove-vacuumtube";
    icon = "rocks.shy.VacuumTube";
    categories = ["AudioVideo"];
  };
  xdg.dataFile."applications/cove-vacuumtube.desktop".source =
    "${config.home.path}/share/applications/cove-vacuumtube.desktop";
}
