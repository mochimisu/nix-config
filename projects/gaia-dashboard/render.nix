{
  pkgs,
  hostName ? "localhost",
  hostLabel ? pkgs.lib.toUpper hostName,
  sambaShare ? "",
  statsMountsJson ? "[]",
  btrfsMountsJson ? "[]",
  haEnvFile ? "/dev/null",
  dotTasksLan ? "",
  sureLan ? "",
  matterjsWebPort ? "5580",
  otbrWebPort ? "8080",
  enableFileDispatch ? false,
}: let
  inherit (pkgs) lib;
  renderTemplate = file: values:
    lib.replaceStrings
    (map (name: "@${name}@") (builtins.attrNames values))
    (builtins.attrValues values)
    (builtins.readFile file);
  statsCollector = pkgs.writeTextFile {
    name = "gaia-homepage-stats.py";
    executable = true;
    text = renderTemplate ./stats.py.in {
      python = "${pkgs.python3}";
      coreutils = "${pkgs.coreutils}";
      btrfs = "${pkgs.btrfs-progs}";
      procps = "${pkgs.procps}";
      nut = "${pkgs.nut}";
      inherit haEnvFile;
      iproute2 = "${pkgs.iproute2}";
      inherit statsMountsJson btrfsMountsJson;
    };
  };
  homepage = pkgs.writeTextDir "index.html" (renderTemplate ./index.html {
    inherit hostName hostLabel sambaShare dotTasksLan sureLan matterjsWebPort otbrWebPort;
    fileDispatchCard = lib.optionalString enableFileDispatch (builtins.readFile ./file-dispatch.html);
  });
in
  pkgs.runCommand "gaia-dashboard" {passthru = {inherit homepage statsCollector;};} ''
    mkdir -p "$out/bin"
    ln -s ${homepage} "$out/public"
    ln -s ${statsCollector} "$out/bin/gaia-homepage-stats"
  ''
