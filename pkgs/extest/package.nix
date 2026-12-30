pkgs:
pkgs.extest.overrideAttrs (old: {
  patches = (old.patches or []) ++ [./steam-pointer.patch];
  doCheck = true;
})
