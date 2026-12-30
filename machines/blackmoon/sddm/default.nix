{
  lib,
  pkgs,
  inputs,
  ...
}: let
  rotateDisplays = (inputs.desktop-tools.lib.forPkgs pkgs).rotateDisplays {
    portrait = "51cdbaefa141f439750ae35893bf37932a55acd40369fb59778cc8ae47374b0c";
    primary = "d0d528e1d18f4976d2d87923d4d0c16958fdbe8a200847674035479c46466318";
  };
in {
  # Physical EDIDs and rotation are Blackmoon-only, independent of shared appearance.
  services.xserver.displayManager.setupCommands = lib.mkAfter ''
    ${rotateDisplays}
  '';
}
