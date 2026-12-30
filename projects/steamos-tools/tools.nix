{pkgs}: let
  python = pkgs.python3.withPackages (ps: [ps.vdf]);
in {
  caffeine = pkgs.writeShellScriptBin "caffeine" ''
    exec ${pkgs.python3}/bin/python3 ${./caffeine.py} "$@"
  '';
  travelMode = pkgs.writeShellScriptBin "comet-travel-mode" ''
    unset LD_LIBRARY_PATH LD_PRELOAD QT_PLUGIN_PATH QML2_IMPORT_PATH
    exec ${pkgs.python3.withPackages (ps: [ps.tkinter])}/bin/python3 ${./travel-mode.py} --client-source ${./caffeine.py} "$@"
  '';
  nativeFlatpak = pkgs.runCommand "steamos-flatpak" {} ''
    mkdir -p "$out/bin"
    ln -s /usr/bin/flatpak "$out/bin/flatpak"
  '';
  steamApps = pkgs.writeShellScriptBin "steam-apps" ''
    exec ${python}/bin/python ${./steam-apps.py} "$@"
  '';
  register = name: manifest:
    pkgs.writeShellScriptBin name ''
      exec ${python}/bin/python ${./steam-apps.py} ${manifest} "$@"
    '';
  vacuumtubeGuard = host: ''
    # The installed app has no singleton lock. Two Electron instances can
    # contend for the same persistent browser profile. Keep one + launch.
    exec 9>"''${XDG_RUNTIME_DIR:-/run/user/$UID}/${host}-vacuumtube.lock"
    ${pkgs.util-linux}/bin/flock -n 9 || exit 0
    if /usr/bin/flatpak ps --columns=application | ${pkgs.gnugrep}/bin/grep -Fxq rocks.shy.VacuumTube; then
      echo "VacuumTube is already running; use its existing window."
      exit 0
    fi
  '';
}
