{
  description = "Shared NixOS, nix-darwin and Home Manager configurations";
  inputs = {
    # Upstream NixOS, nix-darwin and Home Manager modules
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin.url = "github:catppuccin/nix";
    flatpaks = {
      url = "github:gmodena/nix-flatpak";
    };

    # External projects pinned from GitHub
    dashcam-viewer = {
      url = "github:mochimisu/dashcam-viewer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dot-executor = {
      url = "github:mochimisu/dot-executor";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gaia-file-dispatch.url = "github:mochimisu/file-dispatch";
    matter-layer = {
      url = "github:mochimisu/matter-layer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sekai-shell = {
      url = "github:mochimisu/sekai-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tmux-rex-bridge = {
      url = "github:mochimisu/tmux-rex-bridge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    wikimem-skill = {
      url = "github:mochimisu/wikimem-skill";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Desktop and package sources
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
    hyprgrass = {
      # Upstream hyprpm.toml's supported pairing for nixpkgs Hyprland 0.57.1.
      # Revisit with Hyprland upgrades; master targets newer compositor APIs.
      url = "github:horriblename/hyprgrass/355ee6e6e95bdfdf051d8f23eba4973ae6a21bd7";
    };
    nixos-xivlauncher-rb = {
      url = "github:drakon64/nixos-xivlauncher-rb";
      flake = false;
    };
    rose-pine-hyprcursor.url = "github:ndom91/rose-pine-hyprcursor";
    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Local tools in projects/
    blackvue-sync = {
      url = "path:./projects/blackvue-sync";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    desktop-tools = {
      url = "path:./projects/desktop-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gaia-dashboard = {
      url = "path:./projects/gaia-dashboard";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jellyfin-organizer = {
      url = "path:./projects/jellyfin-organizer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    matter-tools = {
      url = "path:./projects/matter-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    steamos-tools = {
      url = "path:./projects/steamos-tools";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Local package definitions and overlays in pkgs/
    avante-nvim = {
      url = "path:./pkgs/avante-nvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    chatgpt = {
      url = "path:./pkgs/chatgpt";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    codex-cli = {
      url = "path:./pkgs/codex-cli";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.upstream.follows = "codex-cli-nix";
    };
    extest = {
      url = "path:./pkgs/extest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-ac-infinity = {
      url = "path:./pkgs/ha-ac-infinity";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-bambulab = {
      url = "path:./pkgs/ha-bambulab";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ha-bm6 = {
      url = "path:./pkgs/ha-bm6";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprgrass-patched = {
      url = "path:./pkgs/hyprgrass";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.upstream.follows = "hyprgrass";
    };
    hyprwindowshade = {
      url = "path:./pkgs/hyprwindowshade";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mako-kirakira = {
      url = "path:./pkgs/mako-kirakira";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    proton-vpn = {
      url = "path:./pkgs/proton-vpn";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    python-cli = {
      url = "path:./pkgs/python-cli";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    qtvirtualkeyboard = {
      url = "path:./pkgs/qtvirtualkeyboard";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sc-controller = {
      url = "path:./pkgs/sc-controller";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    wvkbd = {
      url = "path:./pkgs/wvkbd";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    xivlauncher-rb = {
      url = "path:./pkgs/xivlauncher-rb";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.upstream.follows = "nixos-xivlauncher-rb";
    };
  };
  outputs = {
    self,
    nixpkgs,
    ...
  } @ inputs: let
    inherit (nixpkgs) lib;
    pkgsX86Linux = import nixpkgs {
      system = "x86_64-linux";
      config.allowUnfree = true;
    };
    dotExecutorFor = pkgs:
      pkgs.callPackage "${inputs.dot-executor}/package.nix" {
        codex = inputs.codex-cli.lib.mkPackage pkgs;
      };

    # System and Home Manager meet here. Each machine selects its own modules below.
    common = {config, ...}: {
      imports = [
        ./system/common.nix
        ./system/options.nix
        ./system/boot-efi.nix
        inputs.home-manager.nixosModules.home-manager
      ];
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        extraSpecialArgs = {inherit inputs;};
        sharedModules = [
          self.homeModules.home
          {programs.wikimem = {inherit (config.services.wikimemClient) enable keyFile;};}
        ];
      };
    };
    defaultApps = {home-manager.sharedModules = [./home/apps];};
    gui = {
      imports = [./system/common-gui.nix];
      home-manager.sharedModules = [./home/apps/hypr];
    };
    touchscreen = {config, ...}: {
      imports = [./system/desktop/touchscreen.nix];
      home-manager.sharedModules = lib.optional config.programs.hyprland.enable ./home/desktop/touchscreen.nix;
    };
    gaming = {config, ...}: {
      imports = [./system/gaming.nix];
      home-manager.sharedModules = lib.optional config.programs.hyprland.enable ./home/apps/gaming.nix;
    };
    printing = {config, ...}:
      lib.mkIf config.programs.hyprland.enable {
        services.flatpak.enable = true;
        home-manager.sharedModules = [./home/apps/3d-printing.nix];
      };

    darwin = {
      imports = [./system/darwin.nix inputs.home-manager.darwinModules.home-manager];
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        extraSpecialArgs = {inherit inputs;};
        sharedModules = [self.homeModules.home ./home/platforms/darwin.nix];
      };
    };
    standalone = {
      imports = [self.homeModules.home ./system/nix];
      programs.home-manager.enable = true;
      nixConfig.standalone = true;
    };
  in
    (import ./lib/development.nix {
      inherit nixpkgs;
      src = self.outPath;
    })
    // {
      homeModules.home = ./home;

      nixosConfigurations = {
        blackmoon = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            common
            defaultApps
            gui
            gaming
            printing
            ./machines/blackmoon/hardware-configuration.nix
            ./machines/blackmoon/configuration.nix
            ({config, ...}: {
              home-manager.users.brandon =
                if config.programs.hyprland.enable
                then ./machines/blackmoon/home/desktop.nix
                else ./machines/blackmoon/home;
            })
          ];
        };
        espresso = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            common
            defaultApps
            gui
            gaming
            printing
            touchscreen
            ./machines/espresso/hardware-configuration.nix
            ./machines/espresso/configuration.nix
            {home-manager.users.brandon = ./machines/espresso/home;}
          ];
        };
        gaia = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            common
            defaultApps
            ./machines/gaia/hardware-configuration.nix
            ./machines/gaia/configuration.nix
            {home-manager.users.brandon = ./machines/gaia/home;}
          ];
        };
        glasscastle = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            common
            defaultApps
            gui
            gaming
            printing
            ./machines/glasscastle/hardware-configuration.nix
            ./machines/glasscastle/configuration.nix
            {home-manager.users.brandon = ./machines/glasscastle/home;}
          ];
        };
        oasis = nixpkgs.lib.nixosSystem {
          specialArgs = {inherit inputs;};
          modules = [
            common
            defaultApps
            gui
            gaming
            printing
            touchscreen
            ./machines/oasis/hardware-configuration.nix
            ./machines/oasis/configuration.nix
            {home-manager.users.brandon = ./machines/oasis/home;}
          ];
        };
      };

      darwinConfigurations = {
        m2-air = inputs.nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = {inherit inputs;};
          modules = [
            darwin
            defaultApps
            ./machines/m2-air/configuration.nix
            {
              system.primaryUser = "brandonwang";
              home-manager.backupFileExtension = "before-m2-air";
              home-manager.users.brandonwang = {
                imports = [./machines/m2-air/home];
                nixConfig.target = "m2-air";
              };
            }
          ];
        };
        oai-dev = inputs.nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = {inherit inputs;};
          modules = [
            darwin
            defaultApps
            ./machines/oai-dev/configuration.nix
            {
              system.primaryUser = "brandonw";
              home-manager.users.brandonw = {
                imports = [./machines/oai-dev/home];
                nixConfig.target = "oai-dev";
              };
            }
          ];
        };
      };

      homeConfigurations = {
        brandon = inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsX86Linux;
          extraSpecialArgs = {inherit inputs;};
          modules = [
            standalone
            ./home/apps
            ./home/desktop
            ./home/apps/gaming.nix
            {
              home.username = "brandon";
              home.homeDirectory = "/home/brandon";
            }
          ];
        };
        "deck@cove" = inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsX86Linux;
          extraSpecialArgs = {inherit inputs;};
          modules = [
            standalone
            ./home/apps
            ./home/platforms/steamos.nix
            ./home/apps/gaming.nix
            ./machines/cove/home
            {nixConfig.target = "deck@cove";}
          ];
        };
        "steamos@comet" = inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          extraSpecialArgs = {inherit inputs;};
          modules = [
            standalone
            ./home/apps
            ./home/platforms/steamos.nix
            ./home/apps/gaming.nix
            ./machines/comet/home
            {nixConfig.target = "steamos@comet";}
          ];
        };
      };

      packages.x86_64-linux = {
        default = self.nixosConfigurations.oasis.config.system.build.toplevel;
        chatgpt = inputs.chatgpt.lib.mkPackage pkgsX86Linux;
        dot-executor = dotExecutorFor pkgsX86Linux;
        skwd-wall = inputs.skwd-wall.packages.x86_64-linux.default;
        update-chatgpt = inputs.chatgpt.packages.x86_64-linux.update-chatgpt;
        gaia-iso = import ./machines/gaia/installer.nix inputs;
      };
      packages.aarch64-linux.dot-executor = dotExecutorFor nixpkgs.legacyPackages.aarch64-linux;
    };
}
