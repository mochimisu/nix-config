# Standalone Home Manager profiles have no system module to supply Nix settings.
inputs: target: {
  system ? "x86_64-linux",
  modules,
}:
inputs.home-manager.lib.homeManagerConfiguration {
  pkgs = import inputs.nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
  extraSpecialArgs = {inherit inputs;};
  modules =
    [
      ({pkgs, ...}: {
        imports = [../system/nix/parallelism.nix];
        nix.package = pkgs.nix;
        nixConfig.target = target;
      })
      inputs.catppuccin.homeModules.catppuccin
      inputs.self.homeModules.home
    ]
    ++ modules;
}
