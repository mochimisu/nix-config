{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  peer = "PRIVATE-MEDIA-PEER";
  sync = config.services.syncthing;
  device = sync.settings.devices.iphoneduo;
  folder = sync.settings.folders.gaia-media-iphoneduo;
  # The stock updater reads one JSON file per device and folder. Mount
  # rendered copies only inside syncthing-init, preserving folder pruning.
  privateConfig = kind: attrs: let
    name = "${kind}-${attrs.id}-conf-pre-secrets.json";
    text = builtins.toJSON (removeAttrs attrs ["ignorePatterns"]);
    original = pkgs.writeTextFile {inherit name text;};
  in {
    inherit name original;
    template = {
      owner = sync.user;
      content = builtins.replaceStrings [peer] [config.sops.placeholder.media-peer] text;
    };
  };
  configs = [
    (privateConfig "devs" (device // {deviceID = peer;}))
    (privateConfig "dirs" (folder // {devices = [{deviceId = peer;}];}))
  ];
  iphoneExport = "/earth/media-exports/iphoneduo";
  mediaFolder = import "${inputs.gaia-file-dispatch}/folders.nix";
in {
  sops.secrets.media-peer = {
    sopsFile = ../secrets/local-services.json;
    format = "json";
    restartUnits = ["syncthing-init.service"];
  };
  sops.templates = builtins.listToAttrs (map (c: lib.nameValuePair c.name c.template) configs);
  systemd.services.syncthing-init.serviceConfig.BindReadOnlyPaths =
    map (c: "${config.sops.templates.${c.name}.path}:${c.original}") configs;
  # Fail the build if a nixpkgs change invalidates either mount.
  system.checks = [
    (pkgs.runCommand "check-media-peer-config" {} (lib.concatMapStrings (c: ''
        grep -Fq ${c.original} ${config.systemd.services.syncthing-init.serviceConfig.ExecStart}
      '')
      configs
      + "touch $out"))
  ];

  # Synctrain receives only the dedicated iPhone outbox, never the Comet folder.
  services.syncthing.settings.devices.iphoneduo.id = peer;
  services.syncthing.settings.folders.gaia-media-iphoneduo =
    (mediaFolder {
      role = "server";
      device = "iphoneduo";
      path = iphoneExport;
    })
    // {label = "Gaia Media · iPhone";};
  # This unit already depends on /earth and verifies its volume before this runs.
  systemd.services.gaia-media-prepare.serviceConfig.ExecStartPost =
    "${pkgs.coreutils}/bin/install -d -m 0750 ${iphoneExport}/.stfolder";

  imports = [inputs.gaia-file-dispatch.nixosModules.default];
  # Approved media picker, authenticated proxy, and scoped send-only folders.
  services.gaiaMedia = {
    enable = true;
    deviceIds = {
      gaia = "XQIBVXP-GOKDEV5-SZ2JD43-VQTHAFK-XWEQW6R-JZUP7W3-OPG5OJ3-PCEO5AH";
      comet = "JM4ZRHI-OHZXM4I-UPEBQQQ-WNYIN2A-S4HWWMJ-5TXHZGN-YS5NGWN-7FD6KQA";
      oasis = "3R7C3XS-VLVI4G3-CLHAEKS-IRCFNV6-VH7TXY5-2UP7GPR-MCNSWRR-75R6YAG";
    };
  };
}
