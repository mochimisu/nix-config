# Cross-evaluate Comet too. Palette lookup uses source JSON, so no ARM build is needed.
{
  includeComet ? true,
}: let
  f = builtins.getFlake (toString ../../..);
  lib = f.inputs.nixpkgs.lib;
  home = c: let
    s = c.variables.desktopStyle;
  in
    assert c.programs.mangohud.enable == c.variables.gaming;
    assert c.programs.rofi.enable || !(c.xdg.configFile ? "rofi/themes/blackmoon.rasi"); {
      apps = s.apps.enable;
      desktopIntegration = s.apps.enable && s.apps.desktopIntegration.enable;
      notifications = s.notifications.enable;
      shell = s.shell.enable;
      launcher = s.launcher.enable;
      media = s.mediaFeedback.enable;
    };
  system = c: let
    h = c.home-manager.users.brandon;
  in
    assert c.programs.hyprland.enable == h.wayland.windowManager.hyprland.enable;
    assert c.programs.steam.enable == h.variables.gaming;
    assert c.programs.gamemode.enable == h.variables.gaming;
    assert c.services.flatpak.enable == (h.services.flatpak.enable or false);
    assert (c.systemd.services ? ydotoold) == h.variables.touchscreen.enable;
    assert h.variables.gaming || !(h.systemd.user.services ? steam-autostart);
      home h
      // {
        greeter = c.desktopStyle.greeter.enable or false;
        boot = c.desktopStyle.boot.enable or false;
      };
  native = lib.genAttrs ["blackmoon" "oasis" "espresso" "glasscastle"] (n: system f.nixosConfigurations.${n}.config);
  expectedNative = {
    apps = true;
    desktopIntegration = true;
    notifications = true;
    shell = true;
    launcher = true;
    media = true;
    greeter = true;
    boot = true;
  };
  coveHome = f.homeConfigurations."deck@cove".config;
  cove = home coveHome;
  cometHome = f.homeConfigurations."steamos@comet".config;
  comet = home cometHome;
  gaia = system f.nixosConfigurations.gaia.config;
  gaiaHome = f.nixosConfigurations.gaia.config.home-manager.users.brandon;
  standaloneHomes = ["brandon" "deck@cove"] ++ lib.optional includeComet "steamos@comet";
  darwinHomes =
    builtins.mapAttrs (_: host: let
      inherit (host.config) system home-manager;
    in
      home home-manager.users.${system.primaryUser})
    f.darwinConfigurations;
  darwin = darwinHomes.oai-dev;
  standaloneHome = f.homeConfigurations.brandon.config;
  standalone = home standaloneHome;
in
  # Check the programs that style and launch the desktop as well as the flags.
  assert !(gaiaHome.programs.zsh.sessionVariables ? SDL_VIDEODRIVER);
  assert !(gaiaHome.programs.zsh.sessionVariables ? SSH_AUTH_SOCK);
  assert !gaiaHome.wayland.windowManager.hyprland.enable;
  assert (coveHome.xdg.desktopEntries ? xivlauncher-rb) == coveHome.variables.gaming;
  assert !includeComet || !(cometHome.xdg.desktopEntries ? xivlauncher-rb);
  assert !includeComet || (cometHome.xdg.desktopEntries ? chromium-browser) == cometHome.programs.chromium.enable;
  assert lib.all (name: let
    h = f.homeConfigurations.${name}.config;
  in
    h.programs.home-manager.enable
    && h.home.shellAliases.nix-rs == "home-manager switch --flake ${h.nixConfig.checkout}#${name}")
  standaloneHomes;
  assert lib.all (n:
    native.${n}
    == (
      if f.nixosConfigurations.${n}.config.programs.hyprland.enable
      then expectedNative
      else gaia
    ))
  (builtins.attrNames native);
  assert cove
  == {
    apps = true;
    desktopIntegration = false;
    notifications = false;
    shell = false;
    launcher = false;
    media = false;
  };
  assert !includeComet || comet == cove // {notifications = true;};
  assert builtins.all (v: !v) (builtins.attrValues gaia);
  assert builtins.all (styles: builtins.all (v: !v) (builtins.attrValues styles)) (builtins.attrValues darwinHomes);
  assert standalone
  == {
    apps = standaloneHome.variables.isGui;
    desktopIntegration = standaloneHome.variables.isGui;
    notifications = standaloneHome.variables.isGui;
    shell = false;
    launcher = false;
    media = false;
  };
    native // {inherit cove gaia standalone darwin;} // lib.optionalAttrs includeComet {inherit comet;}
