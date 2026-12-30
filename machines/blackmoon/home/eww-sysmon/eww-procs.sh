#!/usr/bin/env bash
# Emits: {"total":618,"running":2,"top1":{"name":"foo","cpu":"17.0"}, ...}

normalize_top() {
  local label="$1"
  local cpu="$2"
  @jq@/bin/jq -cn --arg name "$label" --arg cpu "$cpu" '{name: $name, cpu: $cpu}'
}

cpu_capacity=$(( $(@coreutils@/bin/nproc --all) * 100 ))
while true; do
  ps_output=$(ps -eo stat=,pcpu=,comm= --sort=-pcpu | awk '
    {
      stat = $1
      cpu = $2
      sub(/^[^[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+/, "")
      printf "%s|%s|%s\n", stat, cpu, $0
    }')
  total=$(printf '%s\n' "$ps_output" | wc -l)
  running=$(printf '%s\n' "$ps_output" | awk -F'|' '{ if ($1 ~ /^R/) run++ } END { printf "%d", run + 0 }')

  top_json=""
  idx=1
  while IFS= read -r line && [ "$idx" -le 7 ]; do
    IFS='|' read -r stat cpu comm <<< "$line"
    [ -z "$stat" ] && continue
    top_json="$top_json,\"top$idx\":$(normalize_top "$comm" "$cpu")"
    idx=$((idx + 1))
  done <<EOF_TOP
$ps_output
EOF_TOP

  while [ "$idx" -le 7 ]; do
    top_json="$top_json,\"top$idx\":{\"name\":\"\",\"cpu\":\"\"}"
    idx=$((idx + 1))
  done

  printf '{"total":%d,"running":%d,"capacity":%d%s}\n' "$total" "$running" "$cpu_capacity" "$top_json"

  sleep 5
done
