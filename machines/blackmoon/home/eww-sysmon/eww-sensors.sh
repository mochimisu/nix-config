#!/usr/bin/env bash
# Emits: {"gpu_temp":44,"flow_rate":382,"fan_speed":937,"pump_speed":2725}

LC_ALL=C
gpu_refresh_loops=4   # refresh GPU temp roughly every ~24s (4 * sleep interval)
gpu_counter=0
gpu_temp=null
sensors_timeout=0.4
nvidia_timeout=0.4

normalize() {
  local value="$1"
  value="${value#+}"
  if [[ $value =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    printf '%s' "$value"
  else
    printf 'null'
  fi
}

while true; do
  if raw=$(timeout "$sensors_timeout" sensors 2>/dev/null); then
    :
  else
    raw=""
  fi

  mapfile -t sensor_vals < <(awk '
    BEGIN {
      flow = ""; fan = ""; pump = "";
      in_high = 0; in_nct = 0;
    }
    /highflownext-hid-3-/ { in_high = 1; next }
    in_high && NF == 0 { in_high = 0 }
    in_high && /Flow \[dL\/h]/ {
      if (match($0, /:[[:space:]]+([0-9]+(\.[0-9]+)?)/, m)) flow = m[1]
    }
    /nct6798-isa-0290/ { in_nct = 1; next }
    in_nct && NF == 0 { in_nct = 0 }
    in_nct && /fan3/ {
      if (match($0, /:[[:space:]]+([0-9]+(\.[0-9]+)?)/, m)) fan = m[1]
    }
    in_nct && /fan6/ {
      if (match($0, /:[[:space:]]+([0-9]+(\.[0-9]+)?)/, m)) pump = m[1]
    }
    END { printf "%s\n%s\n%s\n", flow, fan, pump }
  ' <<< "$raw")

  flow_rate="${sensor_vals[0]}"
  fan_speed="${sensor_vals[1]}"
  pump_speed="${sensor_vals[2]}"

  flow_rate=$(normalize "$flow_rate")
  fan_speed=$(normalize "$fan_speed")
  pump_speed=$(normalize "$pump_speed")

  if (( gpu_counter <= 0 )); then
    if command -v nvidia-smi >/dev/null 2>&1; then
      gpu_readout=$(timeout "$nvidia_timeout" nvidia-smi --query-gpu=temperature.gpu \
                                --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d '[:space:]')
      gpu_temp=$(normalize "$gpu_readout")
    else
      gpu_temp=null
    fi
    gpu_counter=$gpu_refresh_loops
  fi
  ((gpu_counter--))

  printf '{"gpu_temp":%s,"flow_rate":%s,"fan_speed":%s,"pump_speed":%s}\n' \
         "$gpu_temp" "$flow_rate" "$fan_speed" "$pump_speed"

  sleep 6
done
