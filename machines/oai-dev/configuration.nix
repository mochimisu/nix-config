{pkgs, ...}: {
  system.primaryUser = "brandonw";
  system.defaults.CustomUserPreferences.NSGlobalDomain."com.apple.mouse.linear" = true;
  imports = [
    ../../system/darwin/aerospace.nix
  ];
  nixpkgs.config = {
    allowUnfree = true;
  };
  homebrew = {
    enable = true;
    casks = [
      "alfred"
      "karabiner-elements"
    ];
  };
  nix.settings.experimental-features = "nix-command flakes";
  programs.zsh = {
    enable = true;
    loginShellInit = ''
      if [ -z "$LANG" ]; then
        export LANG=C.UTF-8
      fi

      # Include macOS /etc/paths{,.d}, preserving Nix's existing PATH priority.
      if [ -x /usr/libexec/path_helper ]; then
        typeset -aU _oai_dev_path
        _oai_dev_path=("''${path[@]}")
        eval "$(/usr/libexec/path_helper -s)"
        _oai_dev_path+=("''${path[@]}")
        path=("''${_oai_dev_path[@]}")
        unset _oai_dev_path
      fi
    '';
    interactiveShellInit = ''
      # Preserve useful macOS defaults displaced by nix-darwin's /etc/zshrc.
      if [[ ! -x /usr/bin/locale ]] || [[ "$(/usr/bin/locale LC_CTYPE)" == UTF-8 ]]; then
        setopt COMBINING_CHARS
      fi
      disable log
      [[ -n "$terminfo[kdch1]" ]] && bindkey "$terminfo[kdch1]" delete-char
      [[ -n "$terminfo[khome]" ]] && bindkey "$terminfo[khome]" beginning-of-line
      [[ -n "$terminfo[kend]" ]] && bindkey "$terminfo[kend]" end-of-line
      if [[ -r "/etc/zshrc_$TERM_PROGRAM" ]]; then
        source "/etc/zshrc_$TERM_PROGRAM"
      fi
    '';
  };
  system.stateVersion = 5;

  users.users.brandonw = {
    home = "/Users/brandonw";
    shell = pkgs.zsh;
  };
}
