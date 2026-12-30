#!/usr/bin/env sh
set -eu

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hyprgrass-3tap"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/hyprgrass-3tap.lock"
LOG_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/hyprgrass-3tap.log"
exec 9>"$LOCK_FILE"
@util-linux@/bin/flock 9

now="$(@coreutils@/bin/date +%s%3N)"
min_delta=120
max_delta=800
coalesce_window=60
action_cooldown=500
last_tap=0
last_event=0
last_action=0

log() {
  @coreutils@/bin/mkdir -p "$(@coreutils@/bin/dirname "$LOG_FILE")"
  printf '%s %s\n' "$now" "$*" >> "$LOG_FILE"
}

# Older versions recorded only the previous tap and the last action.
if [ -r "$STATE_FILE" ] && read -r tap event action extra < "$STATE_FILE"; then
  if [ -n "$event" ] && [ -z "$extra" ]; then
    last_tap="$tap"
    if [ -n "$action" ]; then
      last_event="$event"
      last_action="$action"
    else
      last_action="$event"
    fi
  fi
fi

if [ "$((now - last_event))" -lt "$coalesce_window" ]; then
  log "coalesce last_tap=$last_tap last_event=$last_event last_action=$last_action"
  printf '%s %s %s\n' "$last_tap" "$last_event" "$last_action" > "$STATE_FILE"
  exit 0
fi

if [ "$((now - last_action))" -lt "$action_cooldown" ]; then
  log "cooldown last_tap=$last_tap last_event=$last_event last_action=$last_action"
  printf '0 %s %s\n' "$now" "$last_action" > "$STATE_FILE"
  exit 0
fi

delta=$((now - last_tap))
if [ "$delta" -ge "$min_delta" ] && [ "$delta" -le "$max_delta" ]; then
  log "action delta=$delta"
  printf '0 %s %s\n' "$now" "$now" > "$STATE_FILE"
  if output="$(@hyprland@/bin/hyprctl eval @command@ 2>&1)"; then
    log "launch ok"
  else
    log "launch failed: $output"
  fi
  exit 0
fi

log "tap delta=$delta"
printf '%s %s %s\n' "$now" "$now" "$last_action" > "$STATE_FILE"
