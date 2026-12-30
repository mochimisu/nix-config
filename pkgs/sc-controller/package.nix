pkgs:
# The source archive lacks Git metadata, so setuptools otherwise emits 0.0.0.
pkgs.sc-controller.overrideAttrs (old: {
  pname = "sccontroller";
  nativeBuildInputs = old.nativeBuildInputs ++ [pkgs.python3Packages.setuptools-scm];
  env = old.env // {SETUPTOOLS_SCM_PRETEND_VERSION = old.version;};
})
