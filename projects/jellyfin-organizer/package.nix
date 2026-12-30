{
  python3,
  writeShellApplication,
}: let
  python = python3.withPackages (ps: [ps.guessit ps.watchdog]);
in
  writeShellApplication {
    name = "jellyfin-organizer";
    text = ''
      exec ${python}/bin/python ${./organizer.py} "$@"
    '';
  }
