{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.nixConfig) checkout target darwinViaNixRun;
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  standalone = config.targets.genericLinux.enable;
  repo = lib.escapeShellArg checkout;
  flake = "${repo}#${lib.escapeShellArg target}";
  darwin =
    if darwinViaNixRun
    then "sudo nix run nix-darwin --"
    else "sudo darwin-rebuild";
  switch =
    if standalone
    then "home-manager switch --flake ${flake}"
    else if isDarwin
    then "${darwin} switch --flake ${flake}"
    else "nh os switch ${repo}";
  updateChatGPT = lib.optionalString (!standalone && !isDarwin) " && nix run .#update-chatgpt";
in {
  options.nixConfig = {
    checkout = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/stuff/nix-config";
      description = "Local configuration checkout for shell commands and untracked assets.";
    };
    target = lib.mkOption {
      type = lib.types.str;
      default = config.home.username;
      description = "Home Manager or nix-darwin flake output selected by the host constructor.";
    };
    darwinViaNixRun = lib.mkEnableOption "running nix-darwin through nix run";
  };

  config = {
    home.shellAliases = {
      nix-rs = switch;
      nix-rsf =
        if standalone
        then switch
        else if isDarwin
        then "nix-rs"
        else "${switch} -- --fast";
      nix-up = "(cd ${repo} && nix flake update${updateChatGPT})";
      nixpkgs = "nix search nixpkgs";
      nixdir = "cd ${repo}";
    };

    # SteamOS checkouts are provisioned separately.
    home.activation.cloneRepo = lib.hm.dag.entryAfter ["writeBoundary"] (lib.optionalString (!standalone) ''
      set -e
      if [ -d ${repo} ]; then
        echo "skipping clone, nix-config exists"
      else
        ${pkgs.git}/bin/git clone https://github.com/mochimisu/nix-config.git ${repo} || true
      fi
    '');
  };
}
