{lib, ...}: {
  nix.settings = {
    max-jobs = lib.mkDefault 4;
    cores = lib.mkDefault 6;
  };
}
