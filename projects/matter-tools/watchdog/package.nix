{
  pkgs,
  otbrImage,
  recover,
}:
pkgs.writeShellApplication {
  name = "matter-thread-watchdog";
  runtimeInputs = [
    pkgs.coreutils
    pkgs.curl
    pkgs.iproute2
    pkgs.iputils
    pkgs.jq
    pkgs.util-linux
    pkgs.gawk
    pkgs.gnugrep
    pkgs.hostname
    pkgs.podman
    pkgs.systemd
    recover
  ];
  text = pkgs.lib.replaceStrings ["@gnugrep@" "@otbrImage@"] ["${pkgs.gnugrep}" otbrImage] (builtins.readFile ./matter-thread-watchdog.sh);
}
