{
  config,
  lib,
  pkgs,
  ...
}: let
  spotlight = lib.generators.toPlist {escape = true;} {
    enabled = true;
    value = {
      type = "standard";
      parameters = [32 49 524288]; # Option-Space
    };
  };
  alfredDir = "${config.home.homeDirectory}/Library/Application Support/Alfred";
  alfredHotkey = pkgs.writeShellScript "alfred-hotkey" ''
    set -eu
    prefs="${alfredDir}/prefs.json"
    [[ -f "$prefs" ]] || exit 0
    root=$(/usr/bin/plutil -extract current raw -o - "$prefs")
    host=$(/usr/bin/plutil -extract localhash raw -o - "$prefs")
    file="$root/preferences/local/$host/hotkey/prefs.plist"
    hotkey='{"key":49,"mod":1048576,"string":" "}' # Command-Space
    if [[ ! -f "$file" ]]; then
      mkdir -p "$(dirname "$file")"
      /usr/bin/plutil -create xml1 "$file"
    fi
    if ! /usr/bin/plutil -extract default json -o - "$file" 2>/dev/null |
      ${lib.getExe pkgs.jq} -e --argjson key "$hotkey" '. == $key' >/dev/null; then
      /usr/bin/plutil -replace default -json "$hotkey" "$file"
    fi
  '';
in {
  # Alfred creates prefs.json on first launch, which can be after the first switch.
  launchd.agents.alfred-hotkey = {
    enable = true;
    config = {
      ProgramArguments = ["${alfredHotkey}"];
      WatchPaths = [alfredDir];
    };
  };

  home.activation.shortcuts = lib.hm.dag.entryAfter ["writeBoundary"] ''
    # Merge just Spotlight Search (64) into the user's symbolic shortcuts.
    run /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 ${lib.escapeShellArg spotlight}
    run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    # Apply the linear mouse preference to the current HID session without logging out.
    run /usr/bin/hidutil property --set '{"HIDUseLinearScalingMouseAcceleration":1}'
    run mkdir -p "${alfredDir}"
    run ${alfredHotkey}
    run ${pkgs.python3}/bin/python3 ${./karabiner.py}
  '';
}
