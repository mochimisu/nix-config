#!/usr/bin/env bash

format_rate() {
  local bytes="$1"
  awk -v b="$bytes" 'BEGIN {
    if (b >= 1048576) printf "%.1fM", b / 1048576;
    else if (b >= 1024) printf "%.0fK", b / 1024;
    else printf "%dB", b;
  }'
}

read_totals() {
  local rx=0 tx=0 iface state
  for iface in /sys/class/net/*; do
    iface="${iface##*/}"
    case "$iface" in
      lo|docker*|podman*|veth*|br-*|virbr*|tailscale*) continue ;;
    esac
    state="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || true)"
    [ "$state" = "up" ] || continue
    rx=$((rx + $(cat "/sys/class/net/$iface/statistics/rx_bytes" 2>/dev/null || echo 0)))
    tx=$((tx + $(cat "/sys/class/net/$iface/statistics/tx_bytes" 2>/dev/null || echo 0)))
  done
  printf '%s %s\n' "$rx" "$tx"
}

read -r prev_rx prev_tx < <(read_totals)
while true; do
  sleep 1
  read -r rx tx < <(read_totals)
  down=$((rx - prev_rx))
  up=$((tx - prev_tx))
  [ "$down" -ge 0 ] || down=0
  [ "$up" -ge 0 ] || up=0
  printf '{"down":"%s","up":"%s"}\n' "$(format_rate "$down")" "$(format_rate "$up")"
  prev_rx="$rx"
  prev_tx="$tx"
done
