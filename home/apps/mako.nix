{ lib, config, pkgs, ... }:
let
  inherit (config.catppuccin) flavor accent sources;
  # The pinned source already ships the JSON. Read it without building target-platform theme hooks.
  palette = (lib.importJSON "${sources.palette.src}/palette.json").${flavor}.colors;
  variables = config.variables or {};
  nestedDesktop = variables.nestedDesktop or false;
  isLinuxGui = pkgs.stdenv.hostPlatform.isLinux && (variables.isGui or true);
in
{

  services.mako = lib.mkIf isLinuxGui {
    enable = true;
    # Private nested sessions start Mako directly, without global D-Bus activation.
    package = lib.mkIf nestedDesktop null;
    
    settings =  {
      "anchor" = "top-right";
      "margin" = "10,50";                   # y,x from anchor
      "font" = "Montserrat 12";
      "background-color" = "${palette.surface0.hex}cc";
      "text-color" = palette.text.hex;
      "border-size" = 2;
      "border-radius" = 6;
      "border-color" = palette.${accent}.hex;
      "progress-color" = palette.blue.hex;
      "urgency=low" = {
        "background-color" = "${palette.surface0.hex}cc";
        "text-color" = palette.text.hex;
      };

      "urgency=critical" = {
        "background-color" = palette.red.hex;
        "text-color" = palette.crust.hex;
        "border-color" = palette.red.hex;
        "border-size" = 3;
      };
    };
  };

  home.packages = lib.mkIf (isLinuxGui && nestedDesktop) [pkgs.mako];
  xdg.configFile = lib.mkIf (isLinuxGui && nestedDesktop) {
    "mako/config".onChange = lib.mkForce "";
  };
  wayland.windowManager.hyprland.settings.on = lib.mkIf (isLinuxGui && nestedDesktop) (lib.mkAfter [
    { _args = ["hyprland.start" (lib.generators.mkLuaInline ''
      function() hl.exec_cmd("${pkgs.mako}/bin/mako") end
    '')]; }
  ]);

  # Mako owns the notification server; Quickshell only provides the sidebar.
}
