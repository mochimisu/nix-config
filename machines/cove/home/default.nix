{
  imports = [
    ../../../home/apps/dot-executor.nix

    ./media-apps.nix
    ./mpv.nix
    ./mounts.nix
    ./power.nix
  ];
  home.username = "deck";
  services.dot-executor = {
    hostName = "cove";
    environmentId = "ccarenv_b64_Y2NhcmVudl82YWZlYjliMDhjMDQ4MTkxODlkODgxZWNiZjA2Yjk2Ng";
  };
}
