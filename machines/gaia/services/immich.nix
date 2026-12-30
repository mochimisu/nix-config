{pkgs, ...}: {
  services.immich = {
    enable = true;
    host = "0.0.0.0";
    port = 2283;
    openFirewall = true;
    mediaLocation = "/earth/immich-app";
    accelerationDevices = null;
  };

  # Keep the Immich database on the same disk as the media so it can be moved as
  # a unit (note: raw PGDATA reuse requires the same Postgres major version).
  services.postgresql = {
    # Immich module enables PostgreSQL; we override the storage location.
    # Keep it outside the Immich media folder to avoid permission/cleanup issues.
    dataDir = "/earth/immich-db";
    package = pkgs.postgresql_16;
  };

  systemd.tmpfiles.rules = [
    "d /earth/immich-app 0775 immich media - -"
    "d /earth/immich-app/library 0775 immich media - -"
    "d /earth/immich-db 0700 postgres postgres - -"
  ];
}
