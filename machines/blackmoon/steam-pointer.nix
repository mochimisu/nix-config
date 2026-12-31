{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  # Only substitute extest for the matching Blackmoon desktop geometry.
  dellExtest = inputs.extest.lib.mkPackage pkgs;
in {
  programs.steam = lib.mkIf config.programs.steam.enable {
    remotePlay.openFirewall = true;
    package = pkgs.steam.override {
      extraProfile = ''
        if /run/current-system/sw/bin/hyprctl -j monitors | \
          ${pkgs.jq}/bin/jq -e '
            length == 2 and
            any(.[]; [.model,.x,.y,.width,.height,.scale,.transform] ==
              ["Dell AW3423DW",0,0,3440,1440,1,0]) and
            any(.[]; [.model,.x,.y,.width,.height,.scale,.transform] ==
              ["XB271HU",3440,-560,2560,1440,1,1])
          ' >/dev/null; then
          dell=$(${pkgs.xrandr}/bin/xrandr --query 2>/dev/null |
            ${pkgs.gnused}/bin/sed -nE 's/^([^ ]+) connected (primary )?3440x1440\+(0|1440)\+0 .*/\1:\3/p')
          dell_x="''${dell##*:}"
          case "$dell_x" in
            0|1440)
              ${pkgs.xrandr}/bin/xrandr --output "''${dell%:*}" --primary || true
              export STEAM_DELL_X="$dell_x"
              export LD_PRELOAD=${dellExtest}/lib/libextest.so
              ;;
          esac
        fi
      '';
    };
  };
}
