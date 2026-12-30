{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../../../home/desktop/native.nix
    ../../../home/desktop/touchscreen.nix
    ./fastfetch.nix
    ./hyprland.nix
    ./touchscreen.nix
  ];

  variables.keyboardLayout = "dvorak";
  variables.mangohud = {
    cpuTemp = false;
    extraConfig = ''
      custom_text=CPU
      exec=${pkgs.gawk}/bin/awk '{ printf "%dC", $1 / 1000 }' /sys/devices/pci0000:00/0000:00:08.1/0000:c4:00.0/hwmon/hwmon9/temp1_input
    '';
  };
  variables.rofi = {
    useX11 = true;
  };
  variables.hyprpaper-config = ''
    wallpaper {
      monitor = DP-2
      path = ${config.home.homeDirectory}/.config/hypr/black.png
    }
  '';
}
