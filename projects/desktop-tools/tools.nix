{pkgs}: {
  mediaOsd = import ./media-osd {inherit pkgs;};
  rotateDisplays = {
    portrait,
    primary,
  }:
    pkgs.writeScript "sddm-displays" (
      "#!${pkgs.python3}/bin/python3\n"
      + builtins.replaceStrings ["@xrandr@" "@portrait@" "@primary@"]
      ["${pkgs.xrandr}/bin/xrandr" portrait primary]
      (builtins.readFile ./displays/rotate-displays.py)
    );
  steamCapture = {
    make,
    model,
  }:
    pkgs.writeScriptBin "steam-capture-output" (
      "#!${pkgs.python3}/bin/python3\n"
      + builtins.replaceStrings
      ["@busctl@" "@hyprctl@" ''"@make@"'' ''"@model@"'']
      ["${pkgs.systemd}/bin/busctl" "${pkgs.hyprland}/bin/hyprctl" (builtins.toJSON make) (builtins.toJSON model)]
      (builtins.readFile ./displays/steam-capture-output.py)
    );
}
