{
  homepage,
  matterLayerPort,
  matterjsWebPort,
  otbrWebPort,
}: let
  homepageListen = [
    # OTBR's own web process is moved to 127.0.0.1:8080 in
    # home-assistant/otbr.nix, so nginx can own normal HTTP everywhere.
    {
      addr = "0.0.0.0";
      port = 80;
    }
    {
      addr = "[::]";
      port = 80;
      extraParameters = ["ipv6only=on"];
    }
  ];
  otbrUpstreamPort = 8080;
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
    {
      addr = "0.0.0.0";
      port = otbrWebPort;
    }
    {
      addr = "[::]";
      port = otbrWebPort;
      extraParameters = ["ipv6only=on"];
    }
  ];
in {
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
      proxyPass = "http://127.0.0.1:${toString matterLayerPort}";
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
      extraConfig =
        (proxiedServiceHeaders "/blackvue")
        + blackvueSubstitutions
        + ''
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
}
