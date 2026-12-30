{
  lib,
  pkgs,
  ...
}: let
  palette = (import ../../../home/theme/palettes.nix {inherit lib;}).app;

  ewwProcs =
    pkgs.writeShellScriptBin "eww-procs" (builtins.replaceStrings ["@jq@" "@coreutils@"] ["${pkgs.jq}" "${pkgs.coreutils}"]
      (builtins.readFile ./eww-sysmon/eww-procs.sh));

  ewwSensors = pkgs.writeShellScriptBin "eww-sensors" (builtins.readFile ./eww-sysmon/eww-sensors.sh);

  ewwNet = pkgs.writeShellScriptBin "eww-net" (builtins.readFile ./eww-sysmon/eww-net.sh);
in {
  programs.eww = {
    enable = lib.mkDefault true;
  };

  home.file.".config/eww/sysmon/eww.yuck".text =
    builtins.replaceStrings ["@ewwProcs@" "@ewwSensors@" "@ewwNet@"] ["${ewwProcs}" "${ewwSensors}" "${ewwNet}"]
    (builtins.readFile ./eww-sysmon/eww.yuck);

  home.file.".config/eww/sysmon/eww.scss".text =
    builtins.replaceStrings ["@text@"] [palette.text]
    (builtins.readFile ./eww-sysmon/eww.scss);

  # Higher order reserves the full-width bottom edge before the vertical sidebar,
  # independent of startup/reload order. The sidebar then ends above these 112px.
  wayland.windowManager.hyprland.settings.layer_rule = [
    {
      name = "blackmoon-sysmon-layout";
      match.namespace = "^(blackmoon-sysmon)$";
      order = 20;
      blur = true;
      ignore_alpha = 0;
    }
  ];

  # Autostart bar when Hyprland launches
  wayland.windowManager.hyprland.settings.on = [
    {
      _args = [
        "hyprland.start"
        (lib.generators.mkLuaInline ''
          function()
            hl.exec_cmd("eww daemon --config ~/.config/eww/sysmon && eww --config ~/.config/eww/sysmon close sysmon; eww --config ~/.config/eww/sysmon open sysmon")
          end
        '')
      ];
    }
  ];
}
