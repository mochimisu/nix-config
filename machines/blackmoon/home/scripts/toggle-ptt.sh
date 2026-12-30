#!/usr/bin/env bash
set -euo pipefail

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-ptt/state"
mkdir -p "$(dirname "$state_file")"

current="enabled"
if [ -f "$state_file" ]; then
  current=$(tr -d '[:space:]' <"$state_file")
fi

if [ "$current" = "enabled" ]; then
  echo "disabled" >"$state_file"
  pactl set-source-mute @DEFAULT_SOURCE@ 0
else
  echo "enabled" >"$state_file"
fi
