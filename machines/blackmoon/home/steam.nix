{
  config,
  pkgs,
  lib,
  inputs,
  ...
}: let
  steamCaptureOutput = (inputs.desktop-tools.lib.forPkgs pkgs).steamCapture {
    make = "Dell Inc.";
    model = "Dell AW3423DW";
  };
in
  lib.mkIf config.variables.gaming {
    home.packages = [steamCaptureOutput];

    systemd.user.services.steam-autostart = {
      Unit = {
        Description = "Start Steam silently";
        After = ["graphical-session.target"];
        PartOf = ["graphical-session.target"];
      };

      Service = {
        Type = "exec";
        # Reconcile only Steam's existing permission; never bypass the portal picker.
        ExecStartPre = "${steamCaptureOutput}/bin/steam-capture-output";
        ExecStart = "/run/current-system/sw/bin/steam -silent -pipewire";
      };

      Install.WantedBy = ["graphical-session.target"];
    };

    # Let the portal remember the explicitly approved monitor for Remote Play.
    wayland.windowManager.hyprland.xdph.settings.screencopy.allow_token_by_default = true;

    # SteamVR's runtime-selection button can fail to create this registration.
    xdg.configFile."openxr/1/active_runtime.json".source =
      config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/.local/share/Steam/steamapps/common/SteamVR/steamxr_linux64.json";
  }
