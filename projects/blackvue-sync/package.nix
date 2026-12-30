{pkgs}: let
  blackvuesyncScript = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/acolomba/blackvuesync/v2.2.0/blackvuesync.py";
    hash = "sha256-9e1JdIkz/wsvnVcieLqbfDi/ReNUafJTuDF0WglURZ8=";
  };

  blackvuesync = pkgs.writeShellApplication {
    name = "blackvuesync";
    runtimeInputs = [pkgs.python3];
    text = ''
      exec ${pkgs.python3}/bin/python3 ${blackvuesyncScript} "$@"
    '';
  };
in
  pkgs.writeShellApplication {
    name = "blackvuesync-with-status";
    runtimeInputs = [blackvuesync pkgs.coreutils pkgs.curl pkgs.gnused pkgs.python3 pkgs.systemd];
    text = builtins.replaceStrings ["@metrics@"] ["${./metrics.py}"] (builtins.readFile ./worker.sh);
    passthru = {inherit blackvuesync;};
  }
