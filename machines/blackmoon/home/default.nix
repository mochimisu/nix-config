{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  desktop = osConfig.programs.hyprland.enable;
  moonWallpaper = builtins.fetchurl {
    url = "https://w.wallhaven.cc/full/l8/wallhaven-l8mlyy.jpg";
    sha256 = "sha256:1571r0sz1qfz9xdqqkbpzfx8wx22azrhmsmdj14km427qcyiiap6";
  };
in {
  imports =
    [./mounts.nix ./fastfetch.nix]
    ++ lib.optionals desktop [
      ./hyprland.nix
      ./steam.nix
      ./eww-sysmon.nix
      ./wallpaper.nix
      ./window-animation.nix
    ];

  config = lib.mkIf desktop {
    # Local options from home/options.nix
    variables.quickshellSidebar.blockedAudioDescriptions = [
      "AD102 High Definition Audio Controller Digital Stereo (HDMI)"
      "USB Audio Front Headphones"
      "USB Audio Speakers"
      "RZ19-0229 Gaming Microphone Analog Stereo"
    ];
    variables.keyboardLayout = "dvorak";
    variables.quickshellSidebar.pttStateFile = "${config.home.homeDirectory}/.local/state/hypr-ptt/state";
    variables.hyprpaper-config = ''
      wallpaper {
        monitor = DP-3
        path = ${config.home.homeDirectory}/.config/hypr/moon.jpg
      }
    '';

    variables.quickshellSidebar.screens = [
      "DP-3"
      "DP-1"
    ];

    # Home Manager
    home.file.".config/hypr/moon.jpg".source = moonWallpaper;
    home.packages = with pkgs; [
      cage
      wlr-randr
      nvidia-vaapi-driver
    ];

    programs.kitty.settings = {
      auto_reload_config = -1;
      # The default 10 ms repaint delay underserves Blackmoon's 120/175 Hz displays.
      # Keep presentation paced by the monitor rather than the ~100 FPS timer.
      repaint_delay = 1;
      sync_to_monitor = true;
    };

    services.mako.settings = {
      output = "DP-1";
    };
  };
}
