{
  lib,
  pkgs,
  inputs,
  config,
  ...
}: let
  variables = config.variables;
  nestedDesktop = variables.nestedDesktop;
  inherit (config.desktopCapabilities) linuxGui;
  quickshellSidebar = variables.quickshellSidebar;
  sidebarScreens = quickshellSidebar.screens;
  pttStateFile = quickshellSidebar.pttStateFile;

  mkScript = name: path: "${pkgs.writeShellScriptBin name (builtins.readFile path)}/bin/${name}";

  workspacesBin = mkScript "qs-workspaces" ./scripts/workspaces.sh;
  windowsBin = mkScript "qs-windows" ./scripts/windows.sh;

  clockBin = mkScript "qs-clock" ./scripts/clock.sh;
  networkBin = mkScript "qs-network" ./scripts/network.sh;
  batteryBin = mkScript "qs-battery" ./scripts/battery.sh;
  cavaBin = mkScript "qs-cava" ./scripts/cava.sh;
  qwertyBin = mkScript "qs-qwerty" ./scripts/qwerty.sh;

  qwertyWatchBin = "${pkgs.writeShellScriptBin "qs-qwerty-watch" (pkgs.replaceVars ./scripts/qwerty-watch.sh {
    inherit qwertyBin;
  })}/bin/qs-qwerty-watch";

  pttWatchBin = "${pkgs.writeShellScriptBin "qs-ptt-watch" (pkgs.replaceVars ./scripts/ptt-watch.sh {
    inherit pttStateFile;
  })}/bin/qs-ptt-watch";

  namedSidebarScreens = builtins.filter (screen: builtins.match "[0-9]+" screen == null) sidebarScreens;
  requiredScreensJson = builtins.toJSON namedSidebarScreens;
  hyprctlBin = "${config.wayland.windowManager.hyprland.package}/bin/hyprctl";
  startupScript = pkgs.writeShellScript "quickshell-sidebar-start" ''
    set -eu

    required='${requiredScreensJson}'
    i=0
    while [ "$i" -lt 100 ]; do
      monitors="$(${hyprctlBin} -j monitors 2>/dev/null || echo '[]')"
      if printf '%s\n' "$monitors" | ${pkgs.jq}/bin/jq -e --argjson required "$required" '
        ($required | length) == 0 or
        ([.[].name] as $names | all($required[]; . as $requiredName | $names | index($requiredName)))
      ' >/dev/null; then
        break
      fi
      i=$((i + 1))
      sleep 0.1
    done

    ${lib.optionalString nestedDesktop ''
      # Nix Qt's EGL stack is incompatible with Valve's driver on Frame.
      export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software
    ''}
    exec ${pkgs.quickshell}/bin/qs -n -d -c sidebar
  '';
in {
  home = lib.mkIf linuxGui {
    packages = with pkgs; [
      quickshell
      cava
      jq
      hyprland-workspaces
      hyprland-activewindow
    ];

    file = {
      ".config/quickshell/sidebar/shell.qml".source = pkgs.replaceVars ./shell.qml {
        sizesByOutputJson = builtins.toJSON quickshellSidebar.sizesByOutput;
        sidebarScreensJson = builtins.toJSON sidebarScreens;
        mediaOsdBin =
          if config.variables.desktopStyle.mediaFeedback.enable
          then "${(inputs.desktop-tools.lib.forPkgs pkgs).mediaOsd}/bin/sekai-media-osd"
          else "";
        mediaFeedbackEnabled =
          if config.variables.desktopStyle.mediaFeedback.enable
          then "true"
          else "false";
        blockedAudioDescriptionsJson = builtins.toJSON quickshellSidebar.blockedAudioDescriptions;
        kirakiraMenusEnabled =
          if config.variables.desktopStyle.kirakira.menus.enable
          then "true"
          else "false";
        menuPaletteJson = builtins.toJSON ((lib.importJSON ../../../theme/app-palette.json)
          // {
            background = "#c2181d21";
          });
        themePaletteJson = builtins.toJSON (
          if config.variables.desktopStyle.shell.enable
          then (import ../../../theme/palettes.nix {inherit lib;}).shell
          else {}
        );
        sessionControlsEnabled =
          if nestedDesktop
          then "false"
          else "true";
        fontSize = quickshellSidebar.fontSize;
        iconSize = quickshellSidebar.iconSize;
        workspaceHeight = quickshellSidebar.workspaceHeight;
        workspaceSpacing = quickshellSidebar.workspaceSpacing;
        inherit pttStateFile;

        inherit workspacesBin windowsBin;
        inherit clockBin networkBin batteryBin;
        inherit cavaBin qwertyWatchBin pttWatchBin;
      };
    };
  };

  wayland.windowManager.hyprland = lib.mkIf linuxGui {
    settings.on = lib.mkAfter [
      {
        _args = [
          "hyprland.start"
          (lib.generators.mkLuaInline ''
            function()
              hl.exec_cmd("${startupScript}")
            end
          '')
        ];
      }
    ];
  };
}
