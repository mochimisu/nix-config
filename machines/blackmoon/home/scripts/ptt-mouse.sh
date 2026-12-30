#!/usr/bin/env bash
set -euo pipefail

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/hypr-ptt/state"

state="enabled"
if [ -f "$state_file" ]; then
  state=$(tr -d '[:space:]' <"$state_file")
fi

if [ "$state" != "enabled" ]; then
  exit 0
fi

case "${1:-}" in
  press)
    pactl set-source-mute @DEFAULT_SOURCE@ 0
    ;;
  release)
    pactl set-source-mute @DEFAULT_SOURCE@ 1
    ;;
esac
