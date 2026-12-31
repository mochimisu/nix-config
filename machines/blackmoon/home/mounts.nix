{
  config,
  lib,
  pkgs,
  ...
}: let
  mount = remote: directory: let
    path = "${config.home.homeDirectory}/${directory}";
  in {
    Unit = {
      Description = "Mount ${remote} at ${path}";
      Wants = ["network-online.target"];
      After = ["network-online.target"];
    };
    Service = {
      Type = "exec";
      Environment = "PATH=/run/wrappers/bin:${lib.makeBinPath [pkgs.fuse3 pkgs.openssh pkgs.sshfs]}";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${path}";
      ExecStart = "${pkgs.sshfs}/bin/sshfs -f -o reconnect -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -o ConnectTimeout=10 -o ConnectionAttempts=3 ${remote} ${path}";
      ExecStop = "${pkgs.fuse3}/bin/fusermount3 -uz ${path}";
      Restart = "always";
      RestartSec = "10s";
      TimeoutStopSec = "15s";
    };
    Install.WantedBy = ["default.target"];
  };
in {
  systemd.user.services = {
    gaia-earth-sshfs = mount "gaia:/earth" "earth";
    gaia-stuff-sshfs = mount "gaia:/home/brandon/stuff" "gaia-stuff";
  };
}
