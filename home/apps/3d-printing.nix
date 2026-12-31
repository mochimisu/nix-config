{inputs, ...}: {
  imports = [inputs.flatpaks.homeManagerModules.nix-flatpak];

  services.flatpak = {
    enable = true;
    packages = [
      {
        appId = "com.bambulab.BambuStudio";
        origin = "flathub";
      }
    ];
    uninstallUnmanaged = false;
  };
}
