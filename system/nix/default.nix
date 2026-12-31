# Linux Nix defaults shared by NixOS and standalone Home Manager.
{
  lib,
  pkgs,
  ...
}: {
  nix = {
    package = pkgs.nixVersions.stable;
    settings = {
      max-jobs = lib.mkDefault 4;
      cores = lib.mkDefault 6;
    };
  };
}
