set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "usage: blackvuesync-with-status ADDRESS DESTINATION STATUS_FILE WORKER_SERVICE" >&2
  exit 2
fi

address="$1"
destination="$2"
status_file="$3"
worker_service="$4"
keep_days="${BLACKVUE_KEEP_DAYS:-90}"

last_attempt="$(date --iso-8601=seconds)"
last_success=""
connected=false
sync_status="unknown"
pending_count=-1
last_error=""
latest_synced_footage=""
sync_speed_mib_s=""
local_recordings_range=""
dashcam_recordings_range=""
probe_error="$(mktemp)"
sync_log=""
updater_pid=""

# shellcheck disable=SC2329
cleanup() {
  rm -f "$probe_error"
  if [ -n "$sync_log" ]; then
    rm -f "$sync_log"
  fi
  if [ -n "$updater_pid" ]; then
    kill "$updater_pid" 2>/dev/null || true
    wait "$updater_pid" 2>/dev/null || true
  fi
}

trap cleanup EXIT

if [ -f "$status_file" ]; then
  mapfile -t previous < <(python3 @metrics@ previous "$status_file")
  last_success="${previous[0]}"
  pending_count="${previous[1]}"
  latest_synced_footage="${previous[2]}"
  sync_speed_mib_s="${previous[3]}"
  local_recordings_range="${previous[4]}"
  dashcam_recordings_range="${previous[5]}"
fi

write_status() {
  STATUS_FILE="$status_file" \
  LAST_ATTEMPT="$last_attempt" \
  LAST_SUCCESS="$last_success" \
  CONNECTED="$connected" \
  SYNC_STATUS="$sync_status" \
  PENDING_COUNT="$pending_count" \
  LAST_ERROR="$last_error" \
  LATEST_SYNCED_FOOTAGE="$latest_synced_footage" \
  SYNC_SPEED_MIB_S="$sync_speed_mib_s" \
  LOCAL_RECORDINGS_RANGE="$local_recordings_range" \
  DASHCAM_RECORDINGS_RANGE="$dashcam_recordings_range" \
  python3 @metrics@ write_status
}

normalize_offline_error() {
  local raw
  raw="$1"
  case "$raw" in
    *"Could not connect to server"*|*"Connection timed out"*|*"Failed to connect to "*|*"timed out"*|*"No route to host"*|*"Network is unreachable"*|*"Host is unreachable"*|*"Connection refused"*)
      printf '%s\n' "offline"
      ;;
    *)
      printf '%s\n' "$raw"
      ;;
  esac
}

probe_dashcam_status() {
  local api_format
  local vod_file
  vod_file="$(mktemp)"
  trap 'rm -f "$vod_file"' RETURN

  if curl -fsS --max-time 10 "http://$address/accessible" >/dev/null 2>&1; then
    api_format="modern"
    curl -fsS --max-time 10 "http://$address/vodList" > "$vod_file" || return 1
  else
    api_format="legacy"
    curl -fsS --max-time 10 "http://$address/blackvue_vod.cgi" > "$vod_file" || return 1
  fi

  python3 @metrics@ inventory "$vod_file" "$destination" "$keep_days" "$api_format"
}

status_metrics() {
  python3 @metrics@ metrics "$destination"
}

compute_speed_mib_s() {
  local ingress_bytes="$1"
  local started_epoch="$2"
  local current_epoch="$3"
  python3 @metrics@ speed "$ingress_bytes" "$started_epoch" "$current_epoch"
}

start_sync_updater() {
  (
    while true; do
      sleep 15
      ingress_bytes="$(systemctl show --property=IPIngressBytes --value "$worker_service" 2>/dev/null || printf '0\n')"
      current_epoch="$(date +%s)"
      sync_speed_mib_s="$(compute_speed_mib_s "$ingress_bytes" "$sync_started_epoch" "$current_epoch")"
      write_status || true
    done
  ) &
  updater_pid="$!"
}

metrics_bootstrap="$(status_metrics)"
local_range_bootstrap="$(printf '%s\n' "$metrics_bootstrap" | sed -n '1p')"
latest_bootstrap="$(printf '%s\n' "$metrics_bootstrap" | sed -n '2p')"
if [ -z "$latest_synced_footage" ] && [ -n "$latest_bootstrap" ]; then
  latest_synced_footage="$latest_bootstrap"
fi
if [ -z "$local_recordings_range" ] && [ -n "$local_range_bootstrap" ]; then
  local_recordings_range="$local_range_bootstrap"
fi

if dashcam_probe="$(probe_dashcam_status 2>"$probe_error")"; then
  pending_count="$(printf '%s\n' "$dashcam_probe" | sed -n '1p')"
  dashcam_recordings_range_probe="$(printf '%s\n' "$dashcam_probe" | sed -n '2p')"
  if [ -n "$dashcam_recordings_range_probe" ]; then
    dashcam_recordings_range="$dashcam_recordings_range_probe"
  fi
  connected=true
  if [ "$pending_count" -eq 0 ]; then
    sync_status="up_to_date"
  else
    sync_status="pending"
  fi
else
  connected=false
  sync_status="offline"
  last_error="$(tr '\n' ' ' < "$probe_error" | sed 's/  */ /g; s/ $//')"
  if [ -z "$last_error" ]; then
    last_error="failed to reach BlackVue dashcam"
  fi
  last_error="$(normalize_offline_error "$last_error")"
  write_status
  echo "$last_error" >&2
  exit 0
fi

write_status
sync_status="syncing"
write_status

sync_log="$(mktemp)"
metrics_before="$(status_metrics)"
local_range_before="$(printf '%s\n' "$metrics_before" | sed -n '1p')"
latest_before="$(printf '%s\n' "$metrics_before" | sed -n '2p')"
size_before="$(printf '%s\n' "$metrics_before" | sed -n '3p')"
sync_started_epoch="$(date +%s)"
sync_speed_mib_s="0.00"
start_sync_updater

if blackvuesync "$address" \
  --destination "$destination" \
  --grouping daily \
  --keep "${keep_days}d" \
  --max-used-disk "${BLACKVUE_MAX_DISK:-90}" \
  --retry-failed-after "${BLACKVUE_RETRY:-1h}" 2>&1 | tee "$sync_log"; then
  last_success="$(date --iso-8601=seconds)"
  last_error=""
  sync_finished_epoch="$(date +%s)"
  metrics_after="$(status_metrics)"
  local_range_after="$(printf '%s\n' "$metrics_after" | sed -n '1p')"
  latest_after="$(printf '%s\n' "$metrics_after" | sed -n '2p')"
  size_after="$(printf '%s\n' "$metrics_after" | sed -n '3p')"

  if [ -n "$latest_after" ]; then
    latest_synced_footage="$latest_after"
  elif [ -n "$latest_before" ]; then
    latest_synced_footage="$latest_before"
  fi

  if [ -n "$local_range_after" ]; then
    local_recordings_range="$local_range_after"
  elif [ -n "$local_range_before" ]; then
    local_recordings_range="$local_range_before"
  fi

  sync_speed_mib_s="$(python3 @metrics@ transfer_speed "$size_before" "$size_after" "$sync_started_epoch" "$sync_finished_epoch"
)"

  kill "$updater_pid" 2>/dev/null || true
  wait "$updater_pid" 2>/dev/null || true
  updater_pid=""

  if dashcam_probe_after="$(probe_dashcam_status 2>"$probe_error")"; then
    pending_after="$(printf '%s\n' "$dashcam_probe_after" | sed -n '1p')"
    dashcam_recordings_range_after="$(printf '%s\n' "$dashcam_probe_after" | sed -n '2p')"
    if [ -n "$dashcam_recordings_range_after" ]; then
      dashcam_recordings_range="$dashcam_recordings_range_after"
    fi
    connected=true
    pending_count="$pending_after"
    if [ "$pending_count" -eq 0 ]; then
      sync_status="up_to_date"
    else
      sync_status="pending"
    fi
  else
    connected=false
    sync_status="offline"
    last_error="$(tr '\n' ' ' < "$probe_error" | sed 's/  */ /g; s/ $//')"
    if [ -z "$last_error" ]; then
      last_error="sync completed but the dashcam was unreachable for the post-sync probe"
    fi
    last_error="$(normalize_offline_error "$last_error")"
  fi

  write_status
  exit 0
else
  rc=$?
fi

kill "$updater_pid" 2>/dev/null || true
wait "$updater_pid" 2>/dev/null || true
updater_pid=""
connected=true
last_error="$(python3 @metrics@ error_summary "$sync_log"
)"
ingress_bytes="$(systemctl show --property=IPIngressBytes --value "$worker_service" 2>/dev/null || printf '0\n')"
current_epoch="$(date +%s)"
sync_speed_mib_s="$(compute_speed_mib_s "$ingress_bytes" "$sync_started_epoch" "$current_epoch")"
if normalized_error="$(normalize_offline_error "$last_error")" && [ "$normalized_error" = "offline" ]; then
  connected=false
  sync_status="offline"
  last_error="offline"
else
  sync_status="error"
fi
write_status
exit "$rc"
