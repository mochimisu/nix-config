# Build the recovery ISO with Gaia's services and the minimal installation boot profile.
inputs: let
  filesystems = ["ext4" "vfat" "btrfs" "xfs"];
  installer = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = {inherit inputs;};
    system = "x86_64-linux";
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      ../../lib/options.nix
      inputs.sops-nix.nixosModules.sops
      ({lib, ...}: {
        boot.supportedFilesystems = lib.mkForce filesystems;
        boot.initrd.supportedFilesystems = lib.mkForce filesystems;
        # Both the installer and Gaia set this for Redis.
        boot.kernel.sysctl."vm.overcommit_memory" = lib.mkForce "1";
      })
      ../../system
      ./configuration.nix
      inputs.home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
      }
    ];
  };
in
  installer.config.system.build.isoImage
