{
  config,
  lib,
  pkgs,
  ...
}: let
  # The source archive lacks Git metadata, so setuptools otherwise emits 0.0.0.
  scController = pkgs.sc-controller.overrideAttrs (old: {
    pname = "sccontroller";
    nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.python3Packages.setuptools-scm];
    env = old.env // {SETUPTOOLS_SCM_PRETEND_VERSION = old.version;};
  });
in {
  imports = [
    ./mangohud.nix
    ./xivlauncher-rb.nix
  ];

  variables.gaming = true;

  home.packages =
    (with pkgs; [
      antimicrox
      seventeenlands
      protonplus
    ])
    ++ lib.optional (!config.targets.genericLinux.enable) pkgs.gamescope
    # The pinned Parsec .deb is amd64-only. Wine fails to evaluate on ARM.
    ++ lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [pkgs.parsec-bin pkgs.wine]
    ++ lib.optional (lib.meta.availableOn pkgs.stdenv.hostPlatform pkgs.itch) pkgs.itch
    ++ [scController];

  # Keep FFXIV running when unfocused or on another monitor.
  wayland.windowManager.hyprland.settings.window_rule =
    lib.mkIf config.wayland.windowManager.hyprland.enable (lib.mkBefore [
      {
        name = "ffxiv-idle-inhibit";
        match.class = "^(ffxiv_dx11.exe|ffxiv.exe)$";
        idle_inhibit = "always";
      }
    ]);

  home.shellAliases = lib.mkIf (!config.targets.genericLinux.enable) {
    steam = "mangohud steam";
  };
}
