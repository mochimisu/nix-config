{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: {
  imports = [inputs.wikimem-skill.homeManagerModules.default];

  programs.wikimem = {
    enable = lib.mkDefault pkgs.stdenv.hostPlatform.isLinux;
    url = "https://wikimem.bwang.dev/mcp";
    keyFile = lib.mkDefault "${config.home.homeDirectory}/.config/wikimem/codex.key";
    sshTarget = lib.mkDefault "brandon@gaia";
  };

  # Account plugins can provide Wikimem even without the local MCP bridge.
  # Preserve machine-specific instructions and leave enrollment unchanged.
  home.activation.wikimemInstructions =
    lib.mkIf
    (config.programs.wikimem.enable
      || pkgs.stdenv.hostPlatform.isDarwin
      || config.targets.genericLinux.enable)
    (lib.hm.dag.entryAfter ["writeBoundary"] ''
      (
        set -eu
        dir="$HOME/.codex"
        target="$dir/AGENTS.md"
        if [ -s "$dir/AGENTS.override.md" ]; then
          target="$dir/AGENTS.override.md"
        fi
        if [ -L "$target" ] || { [ -e "$target" ] && [ ! -f "$target" ]; }; then
          echo "Skipping externally managed $target" >&2
        elif [ ! -e "$target" ] || ! ${pkgs.gnugrep}/bin/grep -Fxq '# Wikimem on every turn' "$target"; then
          if [[ ! -v DRY_RUN ]]; then
            umask 077
            mkdir -p "$dir"
            tmp=$(mktemp "$dir/.wikimem-instructions.XXXXXX")
            trap 'rm -f "$tmp"' EXIT
            cat ${./wikimem-policy.md} > "$tmp"
            if [ -e "$target" ]; then
              printf '\n' >> "$tmp"
              cat "$target" >> "$tmp"
            fi
            mv "$tmp" "$target"
          fi
        fi
      )
    '');
}
