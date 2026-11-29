{config, extendModules, lib, pkgs, ...}: let
  cfg = config.gaia.homeAssistant.matterjs;
  pinnedImage = "ghcr.io/matter-js/matterjs-server@sha256:5591f9f65926ca4b13b34cfd9c9888cb9d9ee9f147fe0b04c8e025cbeeee0eb7";
  member = "dist/esm/behavior/system/network/NetworkClient.js";
  archive = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@matter/node/-/node-0.18.1.tgz";
    hash = "sha256-JyLKOQBBphgMkxGvSVpHojHZYaKoQqt2D0t8eGOE7Aw=";
  };
  networkClient = assert lib.assertMsg (cfg.image == pinnedImage) "Revalidate the bedroom subscription module against the new Matter Server image.";
    pkgs.runCommand "gaia-bedroom-subscription-NetworkClient.js" {} ''
    tar -xOzf ${archive} package/${member} > NetworkClient.js
    echo "2f8096fd8306fa25e6848dc77ab4edd9086d684639f1fc32ae7e16e1636b1a18  NetworkClient.js" | sha256sum -c -
    patch --fuzz=0 NetworkClient.js ${./scripts/matter-bedroom-subscription.patch}
    ${pkgs.nodejs}/bin/node --input-type=module --check < NetworkClient.js
    cp NetworkClient.js "$out"
  '';
  trial = extendModules {modules = [{gaia.homeAssistant.matterjs.bedroomCompactSubscription = true;}];};
  unitName = "podman-matter-server.service";
  baseline = config.systemd.units.${unitName}.unit;
  trialUnit = trial.config.systemd.units.${unitName}.unit;
  dropin = pkgs.runCommand "gaia-bedroom-subscription.conf" {} ''
    echo '[Service]' > "$out"
    echo 'ExecStart=' >> "$out"
    grep '^ExecStart=' ${trialUnit}/${unitName} >> "$out"
    # A controller-only trial may replace the start command and nothing else.
    diff <(grep -v '^ExecStart=' ${baseline}/${unitName}) <(grep -v '^ExecStart=' ${trialUnit}/${unitName})
    old=$(awk '/^ExecStart=/ {sub(/^ExecStart=/, ""); print $1}' ${baseline}/${unitName})
    new=$(awk '/^ExecStart=/ {sub(/^ExecStart=/, ""); print $1}' ${trialUnit}/${unitName})
    test "$(grep -Fc '${networkClient}:/app/node_modules/@matter/node/${member}:ro' "$new")" = 1
    diff "$old" <(grep -Fv '${networkClient}:/app/node_modules/@matter/node/${member}:ro' "$new")
  '';
  python = pkgs.python3.withPackages (ps: [ps.websockets]);
  health = pkgs.writeScript "check-bedroom-controller" ''
    #!${python}/bin/python3 -I
    import asyncio, runpy, sys
    request = runpy.run_path("${./scripts/matter-pantry-route-trial.py}")["request"]
    try:
        node = asyncio.run(request("get_node", {"node_id": 715}, timeout=2))
        attrs = node["attributes"]
        sys.exit(0 if (attrs.get("0/40/5"), attrs.get("0/40/3")) == ("MBR Presence 2", "Smart Presence Sensor") else 1)
    except Exception:
        sys.exit(1)
  '';
in {
  options.gaia.homeAssistant.matterjs.bedroomCompactSubscription = lib.mkEnableOption
    "a compact default Matter subscription for Gaia's bedroom presence sensor (fabric 1, node 715)";
  config = lib.mkMerge [
    {
      system.build.matter-bedroom-subscription-module = networkClient;
      system.build.matter-bedroom-subscription-trial = pkgs.writeShellApplication {
        name = "matter-bedroom-subscription-trial";
        runtimeInputs = [pkgs.coreutils pkgs.diffutils pkgs.hostname pkgs.nix pkgs.systemd pkgs.util-linux];
        text = lib.replaceStrings ["@baseline@" "@dropin@" "@health@"] (map toString [baseline dropin health])
          (builtins.readFile ./scripts/matter-bedroom-subscription-trial.sh);
      };
    }
    (lib.mkIf cfg.bedroomCompactSubscription {
      virtualisation.oci-containers.containers.matter-server.volumes = [
        "${networkClient}:/app/node_modules/@matter/node/${member}:ro"
      ];
    })
  ];
}
