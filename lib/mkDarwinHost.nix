inputs: name: {
  user,
  homeModules ? [],
  backupFileExtension ? null,
}: let
  host = ../machines + "/${name}";
in
  inputs.nix-darwin.lib.darwinSystem {
    system = "aarch64-darwin";
    specialArgs = {inherit inputs;};
    modules = [
      ../system/nix/parallelism.nix
      ../system/darwin
      {system.primaryUser = user;}
      ./options.nix
      (host + "/configuration.nix")
      inputs.home-manager.darwinModules.home-manager
      {
        home-manager = {
          inherit backupFileExtension;
          useGlobalPkgs = true;
          useUserPackages = true;
          extraSpecialArgs = {inherit inputs;};
          users.${user}.imports =
            [
              inputs.catppuccin.homeModules.catppuccin
              inputs.self.homeModules.home
              ../home/platforms/darwin.nix
              {nixConfig.target = name;}
              (host + "/home")
            ]
            ++ homeModules;
        };
      }
    ];
  }
