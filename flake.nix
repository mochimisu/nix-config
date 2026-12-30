{
  description = "my flake";
  inputs = {
    sekai-shell = {
      url = "github:mochimisu/sekai-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dot-executor = {
      url = "github:mochimisu/dot-executor";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    chatgpt = {
      url = "path:./pkgs/chatgpt";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprwindowshade = {
      url = "path:./pkgs/hyprwindowshade";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mako-kirakira = {
      url = "path:./pkgs/mako-kirakira";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-ac-infinity = {
      url = "path:./pkgs/ha-ac-infinity";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-bm6 = {
      url = "path:./pkgs/ha-bm6";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-bambulab = {
      url = "path:./pkgs/ha-bambulab";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    wvkbd = {
      url = "path:./pkgs/wvkbd";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprgrass-patched = {
      url = "path:./pkgs/hyprgrass";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.upstream.follows = "hyprgrass";
    };
    steamos-tools = {
      url = "path:./projects/steamos-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    matter-tools = {
      url = "path:./projects/matter-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jellyfin-organizer = {
      url = "path:./projects/jellyfin-organizer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gaia-dashboard = {
      url = "path:./projects/gaia-dashboard";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    desktop-tools = {
      url = "path:./projects/desktop-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    blackvue-sync = {
      url = "path:./projects/blackvue-sync";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tmux-rex-bridge = {
      url = "github:mochimisu/tmux-rex-bridge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Published File Dispatch source; the reviewed revision lives in flake.lock.
    gaia-file-dispatch.url = "github:mochimisu/file-dispatch";
    wikimem-skill = {
      url = "github:mochimisu/wikimem-skill";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    hyprgrass = {
      # Upstream hyprpm.toml's supported pairing for nixpkgs Hyprland 0.57.1.
      # Revisit with Hyprland upgrades; master targets newer compositor APIs.
      url = "github:horriblename/hyprgrass/355ee6e6e95bdfdf051d8f23eba4973ae6a21bd7";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rose-pine-hyprcursor.url = "github:ndom91/rose-pine-hyprcursor";
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
    flatpaks = {
      url = "github:gmodena/nix-flatpak";
    };
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-xivlauncher-rb = {
      url = "github:drakon64/nixos-xivlauncher-rb";
      flake = false;
    };
    catppuccin.url = "github:catppuccin/nix";
    matter-layer = {
      url = "github:mochimisu/matter-layer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dashcam-viewer = {
      url = "github:mochimisu/dashcam-viewer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = {
    self,
    nixpkgs,
    home-manager,
    nix-darwin,
    ...
  } @ inputs: let
    pkgsX86Linux = import nixpkgs {
      system = "x86_64-linux";
      config.allowUnfree = true;
    };
    dotExecutorFor = pkgs: pkgs.callPackage "${inputs.dot-executor}/package.nix" {
      codex = (import ./common-packages.nix { inherit pkgs inputs; }).codexCli;
    };
    standaloneNixBuildSettings = {pkgs, ...}: {
      imports = [./nix-build-parallelism.nix];
      # Home Manager uses this package to validate the user-level nix.conf.
      nix.package = pkgs.nix;
    };
    # Host policy stays explicit below; this helper owns only common wiring.
    mkNixosHost = {hostModules, modules ? [], homeModules, homeArgs ? {}}:
      nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {inherit inputs;};
        modules = [./vars.nix] ++ hostModules ++ [
          ./boot-efi.nix
          ./common.nix
        ] ++ modules ++ [
          home-manager.nixosModules.home-manager
          {
            users.users.brandon.linger = true;
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = {inherit inputs;};
            home-manager.users.brandon = {
              _module.args = homeArgs;
              imports = [
                inputs.catppuccin.homeModules.catppuccin
              ] ++ homeModules ++ [
                self.homeModules.home
                ./home/desktop.nix
              ];
            };
          }
        ];
      };
  in {
    packages.x86_64-linux = {
      default = self.nixosConfigurations.oasis.config.system.build.toplevel;
      chatgpt = inputs.chatgpt.lib.mkPackage pkgsX86Linux;
      dot-executor = dotExecutorFor pkgsX86Linux;
      skwd-wall = inputs.skwd-wall.packages.x86_64-linux.default;
      update-chatgpt = inputs.chatgpt.packages.x86_64-linux.update-chatgpt;

      gaia-iso = let
        isoSystem = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          system = "x86_64-linux";
          modules = [
            "${nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
            ./vars.nix
            inputs.sops-nix.nixosModules.sops
            ({lib, ...}: {
              boot.supportedFilesystems = lib.mkForce [
                "ext4"
                "vfat"
                "btrfs"
                "xfs"
              ];
              boot.initrd.supportedFilesystems = lib.mkForce [
                "ext4"
                "vfat"
                "btrfs"
                "xfs"
              ];
              # The installer profile and Gaia service stack both set this for
              # Redis; keep the ISO evaluation deterministic.
              boot.kernel.sysctl."vm.overcommit_memory" = lib.mkForce "1";
            })
            ./common.nix
            ./machines/gaia/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
            }
          ];
        };
      in
        isoSystem.config.system.build.isoImage;
    };

    packages.aarch64-linux.dot-executor = dotExecutorFor nixpkgs.legacyPackages.aarch64-linux;

    homeModules.home = {
      imports = [
        inputs.sekai-shell.homeManagerModules.default
        inputs.dot-executor.homeManagerModules.default
        ({ lib, pkgs, ... }: {
          services.dot-executor.package = lib.mkDefault (dotExecutorFor pkgs);
        })
        inputs.tmux-rex-bridge.homeModules.default
        inputs.wikimem-skill.homeManagerModules.default
        inputs.nixvim.homeModules.nixvim
        ./home
      ];
    };

    homeConfigurations = {
      "deck@cove" = home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsX86Linux;
        extraSpecialArgs = {inherit inputs;};
        modules = [
          standaloneNixBuildSettings
          inputs.catppuccin.homeModules.catppuccin
          self.homeModules.home
          ./machines/cove/home.nix
        ];
      };

      "steamos@comet" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "aarch64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {inherit inputs;};
        modules = [
          standaloneNixBuildSettings
          inputs.catppuccin.homeModules.catppuccin
          self.homeModules.home
          ./machines/comet/home.nix
        ];
      };

      brandon = home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsX86Linux;
        extraSpecialArgs = {inherit inputs;};
        modules = [
          standaloneNixBuildSettings
          inputs.catppuccin.homeModules.catppuccin
          self.homeModules.home
          ./home/desktop.nix
          {
            home.username = "brandon";
            home.homeDirectory = "/home/brandon";
          }
        ];
      };
    };

    darwinConfigurations = {
      m2-air = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        specialArgs = {inherit inputs;};
        modules = [
          ./nix-build-parallelism.nix
          ./vars.nix
          ./machines/m2-air/configuration.nix
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "before-m2-air";
            home-manager.extraSpecialArgs = {inherit inputs;};
            home-manager.users.brandonwang.imports = [
              inputs.catppuccin.homeModules.catppuccin
              self.homeModules.home
              ./machines/m2-air/home
            ];
          }
        ];
      };
      oai-dev = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          ./nix-build-parallelism.nix
          ./vars.nix
          ./machines/oai-dev/configuration.nix
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.brandonw = {
              imports = [
                inputs.catppuccin.homeModules.catppuccin
                ./machines/oai-dev/home
                self.homeModules.home
                ./home/desktop.nix
              ];
            };
          }
        ];
      };
    };

    nixosConfigurations = {
      glasscastle = mkNixosHost {
        hostModules = [
          ./machines/glasscastle/hardware-configuration.nix
          ./machines/glasscastle/configuration.nix
        ];
        modules = [
          ./common-gui.nix
          ./desktop.nix
          ./common-gaming.nix
        ];
        homeModules = [./machines/glasscastle/home.nix];
      };
      espresso = mkNixosHost {
        hostModules = [
          ./machines/espresso/hardware-configuration.nix
          ./machines/espresso/configuration.nix
        ];
        modules = [
          ./common-gui.nix
          ./desktop.nix
          ./common-gaming.nix
        ];
        homeModules = [./machines/espresso/home.nix];
      };
      blackmoon = mkNixosHost {
        hostModules = [
          ./machines/blackmoon/hardware-configuration.nix
          ./machines/blackmoon/configuration.nix
        ];
        modules = [
          ./common-gui.nix
          ./desktop.nix
          ./common-gaming.nix
        ];
        homeModules = [./machines/blackmoon/home];
        homeArgs.skwdSuite = inputs.skwd-wall.packages.x86_64-linux.default;
      };
      oasis = mkNixosHost {
        hostModules = [
          ./machines/oasis/hardware-configuration.nix
          ./machines/oasis/configuration.nix
        ];
        modules = [
          ./common-gui.nix
          ./desktop.nix
          ./common-gaming.nix
        ];
        homeModules = [./machines/oasis/home];
      };
      gaia = mkNixosHost {
        hostModules = [
          ./machines/gaia/hardware-configuration.nix
          ./machines/gaia/configuration.nix
        ];
        modules = [
          inputs.sops-nix.nixosModules.sops
        ];
        homeModules = [./machines/gaia/home];
      };
    };
  };
}
