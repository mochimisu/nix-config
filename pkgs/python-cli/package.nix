pkgs: let
  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.websockets
  ]);
in
  pkgs.runCommand "python-cli" {} ''
    mkdir -p "$out/bin"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python3"
    ln -s ${pythonEnv}/bin/python3 "$out/bin/python"
  ''
