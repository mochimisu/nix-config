#!/usr/bin/env bash
set -euo pipefail

move_launcher_to_visible_area() {
  local addr="$1" pos x y dx dy

  for _ in $(seq 1 30); do
    pos="$(
      hyprctl -j clients |
        jq -r --arg addr "$addr" '
          .[]
          | select(.address == $addr)
          | "\(.at[0]) \(.at[1])"
        ' |
        tail -n 1
    )"
    [ -n "$pos" ] || return 0

    read -r x y <<<"$pos"
    dx=$((100 - x))
    dy=$((100 - y))
    if [ "$dx" != 0 ] || [ "$dy" != 0 ]; then
      hyprctl dispatch "hl.dsp.window.move({x = $dx, y = $dy, relative = true, window = \"address:$addr\"})" >/dev/null
    fi
    sleep 0.1
  done
}

move_offscreen_launchers() {
  clients="$(hyprctl -j clients)"
  monitors="$(hyprctl -j monitors)"

  jq -r --argjson monitors "$monitors" '
    .[]
    | select((.class | startswith("steam_app_")) and .title == "GRYPHLINK")
    | . as $client
    | select(
        [
          $monitors[]
          | select(.disabled == false)
          | select(
              .x <= $client.at[0]
              and .y <= $client.at[1]
              and (.x + .width) >= ($client.at[0] + $client.size[0])
              and (.y + .height) >= ($client.at[1] + $client.size[1])
            )
        ]
        | length == 0
      )
    | .address
  ' <<<"$clients" | while read -r addr; do
    [ -n "$addr" ] || continue
    # The launcher re-applies stale geometry a few times after mapping, so
    # keep forcing it back to the visible area briefly.
    move_launcher_to_visible_area "$addr"
  done
}

if [[ ${1:-} == --once ]]; then
  addr="$(
    hyprctl -j clients |
      jq -r '
        .[]
        | select((.class | startswith("steam_app_")) and .title == "GRYPHLINK")
        | .address
      ' |
      tail -n 1
  )"

  if [ -z "$addr" ]; then
    echo "No GRYPHLINK window found." >&2
    exit 1
  fi
  move_launcher_to_visible_area "$addr"
  exit 0
fi

while true; do
  move_offscreen_launchers
  sleep 1
done
