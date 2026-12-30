#!/usr/bin/env bash
set -euo pipefail

state_file="${XDG_STATE_HOME:-$HOME/.local/state}/hypr/hdr-enabled"
mkdir -p "${state_file%/*}"

monitor_cm=$(
  hyprctl -j monitors |
    jq -r '.[] | select(.name == "DP-3") | .colorManagementPreset // "unknown"' |
    tail -n 1
)

if [ "$monitor_cm" = "hdr" ] || [ "$monitor_cm" = "hdredid" ]; then
  printf "0" > "$state_file"
  hyprctl eval 'hl.config({ render = { cm_enabled = true, cm_auto_hdr = 1 } })'
  hyprctl eval 'hl.monitor({
    output = "DP-3",
    mode = "3440x1440@175",
    position = "0x0",
    scale = 1,
  })'
else
  printf "1" > "$state_file"
  hyprctl eval 'hl.config({ render = { cm_enabled = true, cm_auto_hdr = 0 } })'
  hyprctl eval 'hl.monitor({
    output = "DP-3",
    mode = "3440x1440@175",
    position = "0x0",
    scale = 1,
    bitdepth = 10,
    cm = "hdr",
    sdrbrightness = 1.20,
  })'
fi
