{
  config,
  pkgs,
  lib,
  ...
}: let
  inherit (config.desktopCapabilities) linuxGui externalDesktop;
in {
  programs.chromium = lib.mkIf linuxGui {
    enable = true;
    package = pkgs.chromium.override {enableWideVine = true;};
  };

  xdg.mimeApps = lib.mkIf (linuxGui && !externalDesktop) {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "chromium-browser.desktop";
      "x-scheme-handler/https" = "chromium-browser.desktop";
      "text/html" = "chromium-browser.desktop";
    };
  };
}
