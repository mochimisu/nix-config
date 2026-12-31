{
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.dot-executor.homeManagerModules.default];
  services.dot-executor = {
    enable = true;
    package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.dot-executor;
  };
}
