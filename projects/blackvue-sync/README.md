# BlackVue sync

NixOS module and status wrapper around acolomba/blackvuesync 2.2.0. Import
`nixosModules.default` and provide a list of cameras. Create and mount each
destination separately. Workers run as root and enforce the retention and disk
limits on that destination. Use a dedicated directory per camera.

```nix
services.blackvue-sync = {
  enable = true;
  cameras = [{
    serviceName = "driveway-sync";
    label = "Driveway";
    address = "192.0.2.10";
    destination = "/srv/recordings/driveway";
    interval = "15min";
    keepDays = 90;
    maxDiskPercent = 90;
    retryAfter = "1h";
  }];
};
```

Each timer triggers a launcher and a separate `-worker.service`. The worker
probes the modern and legacy APIs, groups by day and atomically updates
`.blackvue-status.json`. An unreachable camera at startup is a normal offline
result. Downloader failures preserve the original exit status.

Use `nix flake check` for offline tests. The default package provides
`blackvuesync-with-status ADDRESS DESTINATION STATUS_FILE WORKER_SERVICE`.
`nix run .#blackvuesync -- --help` shows the underlying downloader's options.
