{
  pkgs,
  inputs,
  ...
}: {
  imports = [inputs.jellyfin-organizer.nixosModules.default];

  services.jellyfin-organizer = {
    enable = true;
    source = "/earth/transmission";
    target = "/earth/jellyfin";
  };

  systemd.services.jellyfin-organizer.after = ["transmission.service"];

  services.jellyfin = {
    enable = true;
    group = "media";
    openFirewall = true;
  };

  environment.systemPackages = [
    pkgs.jellyfin
    pkgs.jellyfin-ffmpeg
  ];

  users.groups.media.members = ["jellyfin"];

  systemd.tmpfiles.rules = [
    "d /earth/transmission 0775 transmission media - -"
    "d /earth/jellyfin 0775 jellyfin media - -"
    "d /earth/jellyfin/movies 0775 jellyfin media - -"
    "d /earth/jellyfin/shows 0775 jellyfin media - -"
    "d /earth/jellyfin/unsorted 0775 jellyfin media - -"
  ];
}
