{
  pkgs,
  inputs,
  config,
  skwdSuite,
  ...
}: let
  moonWallpaper = builtins.fetchurl {
    url = "https://w.wallhaven.cc/full/l8/wallhaven-l8mlyy.jpg";
    sha256 = "sha256:1571r0sz1qfz9xdqqkbpzfx8wx22azrhmsmdj14km427qcyiiap6";
  };
  steamCaptureOutput = (inputs.desktop-tools.lib.forPkgs pkgs).steamCapture {
    make = "Dell Inc.";
    model = "Dell AW3423DW";
  };
in {
  variables.desktopStyle = {
    launcher.wallpaperPackage = skwdSuite;
  };
  variables.quickshellSidebar.blockedAudioDescriptions = [
    "AD102 High Definition Audio Controller Digital Stereo (HDMI)"
    "USB Audio Front Headphones"
    "USB Audio Speakers"
    "RZ19-0229 Gaming Microphone Analog Stereo"
  ];
  variables.keyboardLayout = "dvorak";
  variables.quickshellSidebar.pttStateFile = "${config.home.homeDirectory}/.local/state/hypr-ptt/state";
  home.file.".config/hypr/moon.jpg".source = moonWallpaper;
  variables.hyprpaper-config = ''
    wallpaper {
      monitor = DP-3
      path = ${config.home.homeDirectory}/.config/hypr/moon.jpg
    }
  '';

  imports = [
    ../../../home/desktop/native.nix
    ./hyprland.nix
    (import ./steam.nix steamCaptureOutput)
    ./eww-sysmon.nix
    ./fastfetch.nix
    ./wallpaper.nix
    ./window-animation.nix
  ];

  home.packages = with pkgs; [
    wlr-randr
    nvidia-vaapi-driver
    steamCaptureOutput
  ];

  programs.kitty.settings = {
    auto_reload_config = -1;
    # The default 10 ms repaint delay underserves Blackmoon's 120/175 Hz displays.
    # Keep presentation paced by the monitor rather than the ~100 FPS timer.
    repaint_delay = 1;
    sync_to_monitor = true;
  };

  variables.quickshellSidebar.screens = [
    "DP-3"
    "DP-1"
  ];

  services.mako.settings = {
    output = "DP-1";
  };
}
