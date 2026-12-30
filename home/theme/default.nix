{
  config,
  lib,
  ...
}: let
  style = config.variables.desktopStyle;
  inherit (config.desktopCapabilities) linuxGui externalDesktop nativeHyprland notifications;
  anyStyle = style.apps.enable || style.notifications.enable || style.shell.enable || style.launcher.enable || style.mediaFeedback.enable;
in {
  imports = [./kirakira ./apps.nix ./notifications.nix ./shell.nix ./media-feedback.nix ./launcher.nix];
  # Capability defaults do not install a compositor, greeter, or notification owner.
  variables.desktopStyle = {
    apps.enable = lib.mkDefault linuxGui;
    apps.desktopIntegration.enable = lib.mkDefault (linuxGui && config.gtk.enable && !externalDesktop);
    notifications.enable = lib.mkDefault notifications;
    shell.enable = lib.mkDefault nativeHyprland;
    launcher.enable = lib.mkDefault nativeHyprland;
    mediaFeedback.enable = lib.mkDefault (nativeHyprland && config.services.mako.enable);
  };
  assertions = [
    {
      assertion = !anyStyle || linuxGui;
      message = "Desktop style features require a Linux GUI home.";
    }
    {
      assertion = !(style.shell.enable || style.launcher.enable) || config.wayland.windowManager.hyprland.enable;
      message = "Shell styling and the phone launcher require Hyprland.";
    }
    {
      assertion = !style.mediaFeedback.enable || config.services.mako.enable;
      message = "Media feedback requires the existing Mako notification owner.";
    }
    {
      assertion = !style.launcher.enable || !config.variables.nestedDesktop;
      message = "The phone launcher needs renderer/session validation before nested desktop use.";
    }
  ];
}
