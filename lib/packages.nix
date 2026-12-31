# Plain packages needed system-wide on NixOS and in the SteamOS user profile.
# User applications live in home/apps/.
pkgs: {
  tools = with pkgs; [
    dhcpcd
    networkmanager
    tailscale
    cloudflare-warp
    openssh
    lm_sensors
    wget
    jq
    rclone
    sops
    unzip
    unrar
    zlib
    sshfs
  ];
  fonts = with pkgs; [
    font-awesome
    powerline-fonts
    powerline-symbols
    liberation_ttf
    wqy_zenhei
    nerd-fonts.ubuntu-sans
    # coding font
    cascadia-code
    # general sans font
    montserrat
  ];
}
