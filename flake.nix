{
  description = "Shared NixOS, nix-darwin and Home Manager configurations";
  inputs = {
    # System and Home Manager modules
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

    # Published projects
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

    # First-party tools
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

    # Third-party packaging and compatibility fixes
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
    pkgsX86Linux = import nixpkgs {
      system = "x86_64-linux";
      config.allowUnfree = true;
    };
    dotExecutorFor = pkgs:
      pkgs.callPackage "${inputs.dot-executor}/package.nix" {
        codex = inputs.codex-cli.lib.mkPackage pkgs;
      };
    mkNixosHost = import ./lib/mkNixosHost.nix inputs;
    mkDarwinHost = import ./lib/mkDarwinHost.nix inputs;
    mkHome = import ./lib/mkHome.nix inputs;
    desktop = ./system/desktop;
    gaming = ./system/gaming;
    touchscreen = ./system/desktop/touchscreen.nix;
  in
    (import ./lib/development.nix {
      inherit nixpkgs;
      src = self.outPath;
    })
    // {
      nixosConfigurations = builtins.mapAttrs mkNixosHost {
        blackmoon = {
          profiles = [desktop gaming];
          homeArgs.skwdSuite = inputs.skwd-wall.packages.x86_64-linux.default;
        };
        espresso.profiles = [desktop gaming touchscreen];
        gaia.profiles = [inputs.sops-nix.nixosModules.sops];
        glasscastle.profiles = [desktop gaming];
        oasis.profiles = [desktop gaming touchscreen];
      };

      darwinConfigurations = builtins.mapAttrs mkDarwinHost {
        m2-air = {
          user = "brandonwang";
          backupFileExtension = "before-m2-air";
        };
        oai-dev = {
          user = "brandonw";
          homeModules = [./home/desktop];
        };
      };

      homeConfigurations = builtins.mapAttrs mkHome {
        "deck@cove" = {modules = [./machines/cove/home ./home/platforms/steamos.nix];};
        "steamos@comet" = {
          system = "aarch64-linux";
          modules = [./machines/comet/home ./home/platforms/steamos.nix];
        };
        brandon = {
          modules = [
            ./home/desktop
            {
              home.username = "brandon";
              home.homeDirectory = "/home/brandon";
            }
          ];
        };
      };

      homeModules.home = {
        imports = [
          inputs.sekai-shell.homeManagerModules.default
          inputs.dot-executor.homeManagerModules.default
          ({
            lib,
            pkgs,
            ...
          }: {
            services.dot-executor.package = lib.mkDefault (dotExecutorFor pkgs);
          })
          inputs.tmux-rex-bridge.homeModules.default
          inputs.wikimem-skill.homeManagerModules.default
          inputs.nixvim.homeModules.nixvim
          ./home
        ];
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
