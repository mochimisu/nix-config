# mapAttrs supplies the machine directory name. Profiles are selected in flake.nix.
inputs: name: {
  profiles,
  homeArgs ? {},
}: let
  host = ../machines + "/${name}";
in
  inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {inherit inputs;};
    modules =
      [
        ./options.nix
        (host + "/hardware-configuration.nix")
        (host + "/configuration.nix")
        ../system/boot/efi.nix
        ../system
      ]
      ++ profiles
      ++ [
        inputs.home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            extraSpecialArgs = {inherit inputs;};
            users.brandon = {
              _module.args = homeArgs;
              imports = [
                inputs.catppuccin.homeModules.catppuccin
                (host + "/home")
                inputs.self.homeModules.home
                ../home/desktop
              ];
            };
          };
        }
      ];
  }
