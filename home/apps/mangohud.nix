{
  config,
  lib,
  ...
}: let
  inherit (config.variables.mangohud) cpuTemp extraConfig;
in {
  programs.mangohud.enable = true;
  xdg.configFile."MangoHud/MangoHud.conf" = lib.mkIf config.desktopCapabilities.nativeHyprland {
    text = ''
      horizontal
      hud_no_margin
      font_size=16
      background_alpha=0
      toggle_hud=F8

      ${lib.optionalString cpuTemp "cpu_temp"}
      ${extraConfig}
      battery
    '';
  };
}
