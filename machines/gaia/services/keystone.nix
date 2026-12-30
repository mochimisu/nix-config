{
  config,
  lib,
  pkgs,
  ...
}: let
  privateSetting = {
    sopsFile = ../secrets/local-services.json;
    format = "json";
    restartUnits = ["podman-keystone.service"];
  };
  # The OCI module quotes extraOptions literally. Supply the DHCP identity
  # only to this container's run command, using the same MAC as the AI Key.
  podman = pkgs.writeShellScriptBin "podman" ''
    set -eu
    if [[ "$1" == run ]]; then
      shift
      set -- run "--dns=$(<${config.sops.secrets.keystone-dns.path})" \
        "--mac-address=$(<${config.sops.secrets.keystone-mac.path})" "$@"
    fi
    exec ${config.virtualisation.podman.package}/bin/podman "$@"
  '';
  settings = {
    device = {
      hostname = "gaia-keystone";
      mac = config.sops.placeholder.keystone-mac;
    };
    vision = {
      provider = "openai";
      base_url = "https://api.openai.com/v1";
      model = "gpt-6-luna";
      extra_body.reasoning_effort = "none";
      # Empty lists allow every camera and event type, including future additions.
      caption_object_types = [];
      allowed_cameras = [];
    };
    embeddings = {
      enabled = true;
      retroactive_processing = true;
    };
    stt = {
      enabled = true;
      backend = "onnx";
    };
    faces = {
      enabled = true;
      detector = "yunet";
      det_size = 640;
      recognizer = "sface";
    };
    enhance.enabled = true;
    lpr.enabled = true;
    aiport = {
      enabled = true;
      hostname = "gaia-keystone-aiport";
    };
    web.bind_host = "127.0.0.1";
  };
in {
  sops.secrets.keystone-dns = privateSetting;
  sops.secrets.keystone-host = privateSetting;
  sops.secrets.keystone-mac = privateSetting;
  sops.secrets.keystone-vision = {
    sopsFile = ../secrets/keystone.env;
    format = "dotenv";
    key = "";
    restartUnits = ["podman-keystone.service"];
  };
  sops.templates."keystone.yaml" = {
    content = builtins.toJSON settings;
    restartUnits = ["podman-keystone.service"];
  };
  sops.templates."keystone.env".content = "KEYSTONE_CONTROLLER_HOST=${config.sops.placeholder.keystone-host}\n";

  # Netavark leases a separate LAN address for Protect discovery. The stable MAC
  # makes a UniFi DHCP reservation possible without guessing an unused address.
  systemd.sockets.netavark-dhcp-proxy.socketConfig = {
    ListenStream = "%t/podman/nv-proxy.sock";
    SocketMode = "0660";
  };
  systemd.services.netavark-dhcp-proxy = {
    requires = ["netavark-dhcp-proxy.socket"];
    after = ["netavark-dhcp-proxy.socket"];
    serviceConfig = {
      Type = "exec";
      ExecStart = "${pkgs.netavark}/bin/netavark dhcp-proxy -a 30";
    };
  };

  virtualisation.oci-containers.containers.keystone = {
    image = (import ../container-images.nix).keystone;
    environment.KEYSTONE_CONFIG = "/config/keystone.yaml";
    environmentFiles = [
      config.sops.secrets.keystone-vision.path
      config.sops.templates."keystone.env".path
    ];
    volumes = [
      "/earth/keystone:/data"
      "${config.sops.templates."keystone.yaml".path}:/config/keystone.yaml:ro"
    ];
    networks = ["keystone-lan"];
  };
  systemd.services.podman-keystone = {
    path = lib.mkBefore [podman];
    requires = ["netavark-dhcp-proxy.socket"];
    after = ["netavark-dhcp-proxy.socket"];
    unitConfig.RequiresMountsFor = "/earth/keystone";
    serviceConfig.RuntimeDirectoryMode = "0700";
    preStart = ''
      umask 077
      # postgres and keystone each own a private 0700 subdirectory inside /data.
      install -d -m 0711 /earth/keystone
      ${pkgs.podman}/bin/podman network create --ignore --driver macvlan \
        --opt parent=enp5s0 --ipam-driver dhcp keystone-lan
    '';
  };
}
