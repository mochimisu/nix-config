{
  config,
  pkgs,
  lib,
  osConfig,
  ...
}: let
  lanApps = osConfig.gaia.lanAppPorts;
in {
  # Local Home Manager options
  variables.kitty.sshBackground = "#0a3a21";
  variables.obsidianVaultPath = "/earth/syncthing/obsidian";

  imports = [
    ./fastfetch.nix
    ./dot-executor.nix
  ];

  # Keep gh login and its config under the CLI’s control.
  home.packages = [pkgs.gh];

  programs.wikimem = {
    localUrl = "http://127.0.0.1:4783/mcp";
    sshTarget = null;
  };

  # The corresponding LAN firewall rules and links live in networking/homepage.nix.
  xdg.configFile = {
    "systemd/user/gaia-task-board.service.d/50-gaia-lan.conf" = lib.mkIf lanApps.dotTasks {
      text = ''
        [Service]
        Environment=GAIA_BOARD_LAN_IP=${lanApps.address}
      '';
    };
    "containers/systemd/sure-finance-web.container.d/50-gaia-lan.conf" = lib.mkIf lanApps.sure {
      text = ''
        [Container]
        PublishPort=${lanApps.address}:${toString lanApps.surePort}:3000
      '';
    };
  };

  home.shellAliases = {
    matter-backup-sync = "sudo matter-protondrive-backup --backup-dir /earth/backups/matter --sops-config ${config.nixConfig.checkout}/.sops.yaml";
  };

  # Codex Remote needs the standalone installer-managed package tree so its
  # app-server daemon and updater agree on the active release. The standalone
  # installer owns ~/.local/bin/codex and ~/.codex/packages/standalone/current.
  systemd.user.services.codex-remote-control = {
    Unit = {
      Description = "Codex managed app-server with remote control";
      After = ["network-online.target"];
      Wants = ["network-online.target"];
      ConditionPathExists = "${config.home.homeDirectory}/.local/bin/codex";
    };

    Service = {
      Type = "oneshot";
      ExecStart = "${config.home.homeDirectory}/.local/bin/codex app-server daemon bootstrap --remote-control";
      ExecStop = "${config.home.homeDirectory}/.local/bin/codex app-server daemon stop";
      RemainAfterExit = true;
      WorkingDirectory = config.home.homeDirectory;
      Environment = [
        "HOME=${config.home.homeDirectory}"
        "CODEX_HOME=${config.home.homeDirectory}/.codex"
        "RUST_LOG=codex_app_server_transport::transport::remote_control=info"
      ];
    };

    Install.WantedBy = ["default.target"];
  };
}
