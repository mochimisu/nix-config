# One catalog for NixOS and standalone SteamOS. Host modules own service policy.
{
  pkgs,
  inputs,
}: let
  baseNames = [
    "dhcpcd"
    "networkmanager"
    "tailscale"
    "cloudflare-warp"
    "neovim"
    "ripgrep"
    "wget"
    "git"
    "fastfetch"
    "fzf"
    "nodejs"
    "python-cli"
    "openssh"
    "lm_sensors"
    "jq"
    "rclone"
    "sops"
    "proton-pass-cli"
    "fx"
    "unzip"
    "unrar"
    "zlib"
    "sshfs"
    "lf"
    "pulsemixer"
    "spotify-player"
    "codex-cli"
  ];
  guiNames = [
    "chromium"
    "cliphist"
    "xdg-utils"
    "brightnessctl"
    "grim"
    "slurp"
    "wf-recorder"
    "wl-clipboard"
    "seahorse"
    "pulseaudio"
    "chatgpt"
    "discord"
    "proton-pass"
    "caprine"
    "vlc"
    "signal-desktop"
    "ani-cli"
    "transmission-remote-gtk"
    "ledger-live-desktop"
    "proton-vpn"
    "thunar"
    "mangohud"
    "parsec-bin"
    "xivlauncher-rb"
    "itch"
    "wine"
    "antimicrox"
    "sc-controller"
    "obs-studio"
    "appimage-run"
    "seventeenlands"
    "protonplus"
  ];

  overrides = {
    chromium = pkgs.chromium.override {enableWideVine = true;};
    chatgpt = inputs.chatgpt.lib.mkPackage pkgs;
    codex-cli = inputs.codex-cli.lib.mkPackage pkgs;
    proton-vpn = inputs.proton-vpn.lib.mkPackage pkgs;
    python-cli = inputs.python-cli.lib.mkPackage pkgs;
    sc-controller = inputs.sc-controller.lib.mkPackage pkgs;
    xivlauncher-rb = inputs.xivlauncher-rb.lib.mkPackage pkgs;
  };
  package = name: overrides.${name} or pkgs.${name};

  # On SteamOS, omit only packages that cannot run on the target platform.
  available = name: let
    pkg = package name;
    result = builtins.tryEval (pkgs.lib.meta.availableOn pkgs.stdenv.hostPlatform pkg && !(pkg.meta.broken or false));
  in
    result.success && result.value;
  classified = builtins.partition available (baseNames ++ guiNames);
in {
  base = map package baseNames;
  gui = map package guiNames;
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
  sharedApps = map package classified.right;
  exclusions =
    map (name: {
      inherit name;
      reason = "Unavailable on this platform in the locked package set";
    })
    classified.wrong;
}
