# Exercise the actual worker with synthetic camera and downloader responses.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed "s|@metrics@|$2|g" "$1" > "$tmp/worker"
today="$(date +%Y%m%d)"
export dest="$tmp/recordings" today mode=modern
mkdir -p "$dest"
status="$dest/.blackvue-status.json"
curl() {
  case "$mode:${!#}" in
    offline:*) echo 'Connection refused' >&2; return 7 ;;
    legacy:*/accessible) return 1 ;;
    legacy:*/blackvue_vod.cgi) echo "n:/Record/${today}_120000_NF.mp4,s:12" ;;
    *:*/accessible) return 0 ;;
    *:*/vodList) printf '{"filelist":[{"filename":"%s_120000_NF.mp4"}]}' "$today" ;;
    *) return 90 ;;
  esac
}
blackvuesync() {
  [[ "$*" == "test --destination $dest --grouping daily --keep 90d --max-used-disk 90 --retry-failed-after 1h" ]] || return 91
  if [[ $mode == failed ]]; then echo 'download failed'; return 42; fi
  mkdir -p "$dest/$(date +%F)"
  touch "$dest/$(date +%F)/${today}_120000_NF.mp4"
}
systemctl() { echo 0; }
export -f curl blackvuesync systemctl
run_worker() { bash "$tmp/worker" test "$dest" "$status" test-worker.service; }
for mode in modern legacy; do
  rm -f "$dest/$(date +%F)/${today}_120000_NF.mp4"
  run_worker
  python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); assert s["sync_status"]=="up_to_date" and s["pending_count"]==0 and s["dashcam_recordings_range"] and s["last_success"]' "$status"
done
mode=offline
run_worker
python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); assert s["sync_status"]=="offline" and not s["connected"] and s["last_success"]' "$status"
mode=failed
rc=0
run_worker || rc=$?
test "$rc" = 42
python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); assert s["sync_status"]=="error" and s["last_error"]=="download failed"' "$status"
