{
  config,
  lib,
  pkgs,
  ...
}: let
  hostName = config.networking.hostName;
  hostLabel = lib.toUpper hostName;
  sambaShares = builtins.attrNames (builtins.removeAttrs config.services.samba.settings ["global"]);
  sambaShare = lib.head sambaShares;
  statsMounts = ["/"] ++ lib.optionals (config.fileSystems ? "/earth") ["/earth"];
  statsMountsJson = builtins.toJSON statsMounts;
  btrfsMounts = builtins.filter (mount: (config.fileSystems.${mount}.fsType or "") == "btrfs") (builtins.attrNames config.fileSystems);
  btrfsMountsJson = builtins.toJSON btrfsMounts;
  homepageListen = [
    # OTBR's own web process is moved to 127.0.0.1:8080 in
    # home-assistant/default.nix, so nginx can own normal HTTP everywhere.
    { addr = "0.0.0.0"; port = 80; }
    { addr = "[::]"; port = 80; extraParameters = ["ipv6only=on"]; }
  ];
  otbrUpstreamPort = 8080;
  otbrWebPort = 8088;
  matterjsWebPort = config.gaia.homeAssistant.matterjs.port;
  proxiedServiceHeaders = prefix: ''
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Forwarded-Host $host;
    proxy_set_header X-Forwarded-Prefix ${prefix};
    proxy_set_header Accept-Encoding "";
    proxy_redirect off;
  '';
  # Bump when response rewrites change: upstream asset hashes do not include them.
  blackvueAssetPrefix = "/blackvue/proxy-v2/assets/";
  blackvueSubstitutions = ''
    sub_filter_once off;
    sub_filter_types text/html application/javascript text/javascript application/json;
    sub_filter 'src="/assets/' 'src="${blackvueAssetPrefix}';
    sub_filter 'href="/assets/' 'href="${blackvueAssetPrefix}';
    # Cover JS string/template literals and all URL fields returned in JSON,
    # including index, compatibility playback, thumbnails, and vehicle art.
    sub_filter '"/api/' '"/blackvue/api/';
    sub_filter '`/api/' '`/blackvue/api/';
  '';
  otbrWebListen = [
    { addr = "0.0.0.0"; port = otbrWebPort; }
    { addr = "[::]"; port = otbrWebPort; extraParameters = ["ipv6only=on"]; }
  ];
  renderTemplate = file: values:
    lib.replaceStrings
      (map (name: "@${name}@") (builtins.attrNames values))
      (builtins.attrValues values)
      (builtins.readFile file);
  statsCollector = pkgs.writeTextFile {
    name = "gaia-homepage-stats.py";
    executable = true;
    text = renderTemplate ./homepage/stats.py.in {
      python = "${pkgs.python3}";
      coreutils = "${pkgs.coreutils}";
      btrfs = "${pkgs.btrfs-progs}";
      procps = "${pkgs.procps}";
      nut = "${pkgs.nut}";
      haEnvFile = "/etc/secret/matter-reconcile.env";
      iproute2 = "${pkgs.iproute2}";
      inherit statsMountsJson btrfsMountsJson;
    };
  };
  lanApps = config.gaia.lanAppPorts;
  lanAddress = "192.168.1.35";
  lanCard = enabled: port: wan: lib.optionalString enabled
    '' data-lan-href="http://${lanAddress}:${toString port}/" data-lan-label="LAN · Port ${toString port}" data-wan-href="${wan}" data-wan-label="Private · Google sign-in"'';
  homepage = pkgs.writeTextDir "index.html" (renderTemplate ./homepage/index.html {
    inherit hostName hostLabel sambaShare;
    dotTasksLan = lanCard lanApps.dotTasks 3748 "https://gaia.bwang.dev/dot-tasks/";
    sureLan = lanCard lanApps.sure 3717 "https://sure.bwang.dev/";
    matterjsWebPort = toString matterjsWebPort;
    otbrWebPort = toString otbrWebPort;
    fileDispatchCard = lib.optionalString config.services.gaiaMedia.enable
      (builtins.readFile ./homepage/file-dispatch.html);
  });
in {
  options.gaia.lanAppPorts = {
    dotTasks = lib.mkEnableOption "Dot Tasks on the trusted Gaia LAN (no app login)";
    sure = lib.mkEnableOption "Sure on the trusted Gaia LAN (HTTP; keeps its own login)";
  };

  config = {
    assertions = lib.optional (lanApps.dotTasks || lanApps.sure) {
      assertion = config.networking.firewall.enable && !config.networking.nftables.enable;
      message = "The Gaia LAN app ports require the existing scoped IPv4 firewall backend.";
    };
    environment.etc = lib.optionalAttrs lanApps.dotTasks {
      "systemd/user/gaia-task-board.service.d/50-gaia-lan.conf".text = ''
        [Service]
        Environment=GAIA_BOARD_LAN_IP=${lanAddress}
      '';
    };
    home-manager.users.brandon.home.file = lib.optionalAttrs lanApps.sure {
      ".config/containers/systemd/sure-finance-web.container.d/50-gaia-lan.conf".text = ''
        [Container]
        PublishPort=${lanAddress}:3717:3000
      '';
    };
    networking.firewall.extraCommands = lib.mkAfter (lib.concatMapStrings (port:
      ''
        ${pkgs.iptables}/bin/iptables -A nixos-fw -i enp5s0 -s 192.168.1.0/24 -d ${lanAddress}/32 -p tcp --dport ${toString port} -j nixos-fw-accept
      ''
    ) (lib.optional lanApps.dotTasks 3748 ++ lib.optional lanApps.sure 3717));

  services.nginx = {
    enable = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;

    # House model: existing LAN/phone access plus the Cloudflare-protected hostname.
    appendHttpConfig = ''
      # Cloudflare Access remains at the edge; only its local origin route is added.
      map $host $house_cloudflare_host {
        default 0;
        gaia.bwang.dev 1;
      }
      geo $house_lan_client {
        default 0;
        192.168.1.0/24 1;
      }
      # The existing Gaia Cloudflare hostname is Access-protected. This map
      # admits only LAN clients and the loopback origin, not the tailnet.
      map "$server_addr:$house_lan_client:$remote_addr:$host" $syncthing_route_allowed {
        default 0;
        ~^192[.]168[.]1[.]35:1: 1;
        "127.0.0.1:0:127.0.0.1:gaia.bwang.dev" 1;
        "::1:0:::1:gaia.bwang.dev" 1;
      }
      # Exact destination/source pairs: existing LAN, approved Z Flip7 and localhost.
      map "$server_addr:$house_lan_client:$remote_addr" $house_route_allowed {
        default 0;
        ~^192[.]168[.]1[.]35:1: 1;
        "100.120.132.40:0:100.106.218.115" 1;
        "127.0.0.1:0:127.0.0.1" $house_cloudflare_host;
        "::1:0:::1" $house_cloudflare_host;
      }
    '';

    virtualHosts.gaia-home = {
      default = true;
      listen = homepageListen;
      root = homepage;
      locations."= /house" = {
        extraConfig = ''
          if ($house_route_allowed = 0) { return 403; }
          return 302 /house/;
        '';
      };
      locations."/house/" = {
        proxyPass = "http://100.120.132.40:18841/";
        extraConfig = ''
          if ($house_route_allowed = 0) { return 403; }
          proxy_set_header Host $host;
        '';
      };
      locations."= /pixel-sync" = {
        extraConfig = ''
          absolute_redirect off;
          return 308 /pixel-sync/;
        '';
      };
      locations."^~ /pixel-sync/" = {
        proxyPass = "http://192.168.1.62:8787/";
        extraConfig = ''
          proxy_set_header Accept-Encoding "";
          proxy_set_header Cookie "";
          proxy_set_header Authorization "";
          proxy_set_header Cf-Access-Jwt-Assertion "";
          proxy_set_header Cf-Access-Authenticated-User-Email "";
          # Compatibility with the existing Pixel build until its next update.
          sub_filter_once off;
          sub_filter "src='/preview/" "src='/pixel-sync/preview/";
          sub_filter '<h2>Latest verified photo</h2>' '<h2>Latest verified photo and sync time</h2>';
        '';
      };
      locations."= /syncthing" = {
        extraConfig = ''
          if ($syncthing_route_allowed = 0) { return 403; }
          absolute_redirect off;
          return 308 /syncthing/;
        '';
      };
      locations."^~ /syncthing/" = {
        proxyPass = "http://127.0.0.1:8384/";
        extraConfig = ''
          if ($syncthing_route_allowed = 0) { return 403; }
          proxy_set_header Host $host;
        '';
      };
      locations."= /stats.json" = {
        alias = "/run/gaia-homepage/stats.json";
        extraConfig = ''
          add_header Cache-Control "no-store";
          add_header X-Content-Type-Options nosniff;
        '';
      };
      locations."/stats-events" = {
        proxyPass = "http://127.0.0.1:8090";
        extraConfig = ''
          proxy_buffering off;
          proxy_cache off;
          add_header Cache-Control "no-store";
          add_header X-Accel-Buffering no;
          add_header X-Content-Type-Options nosniff;
        '';
      };
      locations."= /matter-layer" = {
        return = "302 /matter-layer/";
      };
      locations."/matter-layer/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.matter-layer.port}";
        proxyWebsockets = true;
        extraConfig = proxiedServiceHeaders "/matter-layer";
      };
      locations."= /blackvue" = {
        return = "302 /blackvue/";
      };
      locations."/blackvue/" = {
        proxyPass = "http://127.0.0.1:3000/";
        extraConfig = (proxiedServiceHeaders "/blackvue") + blackvueSubstitutions;
      };
      locations.${blackvueAssetPrefix} = {
        proxyPass = "http://127.0.0.1:3000/assets/";
        extraConfig = (proxiedServiceHeaders "/blackvue") + blackvueSubstitutions + ''
          proxy_hide_header Cache-Control;
          add_header Cache-Control "private, no-cache" always;
          add_header X-Content-Type-Options nosniff;
        '';
      };
      locations."/blackvue/assets/" = {
        proxyPass = "http://127.0.0.1:3000/assets/";
        extraConfig = (proxiedServiceHeaders "/blackvue") + blackvueSubstitutions;
      };
      locations."/blackvue/api/" = {
        proxyPass = "http://127.0.0.1:3000/api/";
        extraConfig = (proxiedServiceHeaders "/blackvue") + blackvueSubstitutions;
      };
      locations."= /seed-capital" = {
        return = "302 /seed-capital/";
      };
      locations."/seed-capital/" = {
        proxyPass = "http://127.0.0.1:4317/";
        extraConfig = ''
          # The app natively supports this prefix; no fragile JS rewriting.
          # Preserve the real Origin for the app's trusted-proxy checks.
          proxy_set_header Host 127.0.0.1:4317;
          proxy_set_header X-Forwarded-Host $host;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Prefix /seed-capital;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header Authorization $http_authorization;
          proxy_buffering off;
          proxy_cache off;
          proxy_redirect off;
          client_max_body_size 64k;
        '';
      };
      locations."= /jellyfin" = {
        return = "302 /jellyfin/";
      };
      locations."/jellyfin/" = {
        proxyPass = "http://127.0.0.1:8096/";
        proxyWebsockets = true;
        extraConfig = proxiedServiceHeaders "/jellyfin";
      };
      locations."= /otbr" = {
        return = "302 /otbr/";
      };
      locations."/otbr/" = {
        proxyPass = "http://127.0.0.1:${toString otbrUpstreamPort}/";
        extraConfig = proxiedServiceHeaders "/otbr";
      };
      locations."= /matterjs" = {
        return = "302 /matterjs/";
      };
      locations."/matterjs/" = {
        proxyPass = "http://127.0.0.1:${toString matterjsWebPort}/";
        proxyWebsockets = true;
        extraConfig = proxiedServiceHeaders "/matterjs";
      };
      extraConfig = ''
        add_header X-Content-Type-Options nosniff;
      '';
    };

    virtualHosts.otbr-web = {
      listen = otbrWebListen;
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString otbrUpstreamPort}";
      };
      extraConfig = ''
        add_header X-Content-Type-Options nosniff;
      '';
    };
  };

  systemd.services.gaia-homepage-stats = {
    description = "Gaia homepage live stats writer";
    wantedBy = ["multi-user.target"];
    after = ["local-fs.target"];
    serviceConfig = {
      ExecStart = statsCollector;
      Restart = "always";
      RestartSec = "2s";
      StateDirectory = "gaia-homepage";
      RuntimeDirectory = "gaia-homepage";
      RuntimeDirectoryMode = "0755";
    };
  };

  networking.firewall.allowedTCPPorts = [80 otbrWebPort];
  # Direct agent access is LAN-only; the existing homepage also proxies it.
  networking.firewall.interfaces.enp5s0.allowedTCPPorts = [4317];
  };
}
