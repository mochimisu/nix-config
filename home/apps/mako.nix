{
  lib,
  config,
  pkgs,
  ...
}: let
  inherit (config.catppuccin) accent;
  palette = import ../theme/palette.nix config.catppuccin;
  inherit (config) variables;
  nestedDesktop = variables.nestedDesktop;
  inherit (config.desktopCapabilities) linuxGui;
in {
  services.mako = lib.mkIf linuxGui {
    enable = true;
    # Private nested sessions start Mako directly, without global D-Bus activation.
    package = lib.mkIf nestedDesktop null;

    settings = {
      "anchor" = "top-right";
      "margin" = "10,50"; # y,x from anchor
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

  home.packages = lib.mkIf (linuxGui && nestedDesktop) [pkgs.mako];
  xdg.configFile = lib.mkIf (linuxGui && nestedDesktop) {
    "mako/config".onChange = lib.mkForce "";
  };
  wayland.windowManager.hyprland.settings.on = lib.mkIf (linuxGui && nestedDesktop) (lib.mkAfter [
    {
      _args = [
        "hyprland.start"
        (lib.generators.mkLuaInline ''
          function() hl.exec_cmd("${pkgs.mako}/bin/mako") end
        '')
      ];
    }
  ]);

  # Mako owns the notification server; Quickshell only provides the sidebar.
}
