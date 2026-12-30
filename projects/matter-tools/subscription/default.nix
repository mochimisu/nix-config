{
  pkgs,
  image,
}: let
  pinnedImage = "ghcr.io/matter-js/matterjs-server@sha256:5591f9f65926ca4b13b34cfd9c9888cb9d9ee9f147fe0b04c8e025cbeeee0eb7";
  member = "dist/esm/behavior/system/network/NetworkClient.js";
  archive = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@matter/node/-/node-0.18.1.tgz";
    hash = "sha256-JyLKOQBBphgMkxGvSVpHojHZYaKoQqt2D0t8eGOE7Aw=";
  };
  networkClient = assert pkgs.lib.assertMsg (image == pinnedImage) "Revalidate the bedroom subscription module against the new Matter Server image.";
    pkgs.runCommand "gaia-bedroom-subscription-NetworkClient.js" {} ''
      tar -xOzf ${archive} package/${member} > NetworkClient.js
      echo "2f8096fd8306fa25e6848dc77ab4edd9086d684639f1fc32ae7e16e1636b1a18  NetworkClient.js" | sha256sum -c -
      patch --fuzz=0 NetworkClient.js ${./matter-bedroom-subscription.patch}
      ${pkgs.nodejs}/bin/node --input-type=module --check < NetworkClient.js
      cp NetworkClient.js "$out"
    '';
in {
  inherit member networkClient;
  trialScript = ./matter-bedroom-subscription-trial.sh;
}
