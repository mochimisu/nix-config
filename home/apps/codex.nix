{
  pkgs,
  inputs,
  ...
}: {
  home.packages = [
    (
      if pkgs.stdenv.hostPlatform.isDarwin
      then inputs.codex-cli-nix.packages.${pkgs.stdenv.hostPlatform.system}.default
      else inputs.codex-cli.lib.mkPackage pkgs
    )
  ];
  programs.zsh.shellAliases = {
    cdx = "codex --search --dangerously-bypass-approvals-and-sandbox";
    cdxr = "cdx resume";
  };
}
