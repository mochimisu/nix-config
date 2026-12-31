# Gaia is the Obsidian hub. Other NixOS hosts use the client defaults.
let
  clients = {
    blackmoon.id = "76MRCNR-ILIME3O-6ERD6DK-I6NQ4K2-FBOXCY6-SFRXXHR-5Y5XK6M-TSIXUAK";
    oasis.id = "3R7C3XS-VLVI4G3-CLHAEKS-IRCFNV6-VH7TXY5-2UP7GPR-MCNSWRR-75R6YAG";
    comet.id = "JM4ZRHI-OHZXM4I-UPEBQQQ-WNYIN2A-S4HWWMJ-5TXHZGN-YS5NGWN-7FD6KQA";
  };
  phone = {
    "Z Flip 7".id = "3MH7HAJ-X7S3ELW-IVQVNF7-5DFLL4X-JP252S7-FSFMFRZ-K2IHDMY-ER7XIQJ";
  };
in {
  services.syncthing = {
    dataDir = "/earth/syncthing";
    configDir = "/earth/syncthing/.config/syncthing";
    guiAddress = "0.0.0.0:8384";
    overrideFolders = true;
    settings = {
      devices = clients // phone;
      folders =
        (import ../../../lib/obsidian.nix).retiredFolders
        // {
          obsidian = {
            path = "/earth/syncthing/obsidian";
            devices = builtins.attrNames clients ++ builtins.attrNames phone;
          };
        };
    };
  };

  systemd.services.syncthing = {
    unitConfig.RequiresMountsFor = ["/earth"];
  };

  systemd.tmpfiles.rules = [
    "d /earth/syncthing 0775 brandon users - -"
    "d /earth/syncthing/.config 0775 brandon users - -"
    "d /earth/syncthing/.config/syncthing 0775 brandon users - -"
    "d /earth/syncthing/obsidian 0775 brandon users - -"
    "d /earth/syncthing/obsidian/.stversions 0775 brandon users - -"
  ];
}
