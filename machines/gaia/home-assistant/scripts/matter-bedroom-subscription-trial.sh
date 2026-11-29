set -euo pipefail
unit=podman-matter-server.service
override="/run/systemd/system/$unit.d/85-gaia-bedroom-subscription.conf"
state=/run/gaia-bedroom-subscription
mode=${1:---check}
case "$mode" in --check|start|rollback) ;; *) echo "Use --check, start, or rollback." >&2; exit 2 ;; esac
[[ "$(hostname)" == gaia ]] || { echo "Gaia only." >&2; exit 1; }
fragment=$(systemctl show -P FragmentPath "$unit")
cmp -s "$fragment" @baseline@/"$unit" || { echo "Base controller unit changed. Rebuild the trial." >&2; exit 1; }
if [[ -L "$override" || -e "$override" ]]; then
  [[ "$(readlink "$override")" == @dropin@ ]] || { echo "Unrecognized override. Leaving it in place." >&2; exit 1; }
fi
if [[ "$mode" != rollback && ! -L "$override" && -n "$(systemctl show -P DropInPaths "$unit")" ]]; then
  echo "Controller has other overrides. Leaving it in place." >&2; exit 1
fi
if [[ "$mode" == --check ]]; then
  if [[ -L "$override" ]]; then echo "Bedroom trial override present."; else echo "Stock controller unit matches the trial baseline."; fi
  exit 0
fi
[[ "$(id -u)" == 0 ]] || { echo "Run start or rollback with sudo." >&2; exit 1; }
install -d -m 0755 "$state"
exec 9>"$state/lock"
flock -n 9 || { echo "Another trial operation is running." >&2; exit 1; }
ready() {
  for _ in {1..45}; do
    if @health@; then return 0; fi
    sleep 2
  done
  return 1
}
rollback() {
  if [[ "$(readlink "$override" || true)" != @dropin@ ]]; then
    echo "No matching trial override to roll back."; return 0
  fi
  rm -- "$override"
  if ! systemctl daemon-reload || ! systemctl restart "$unit" || ! ready; then
    echo "Stock configuration restored. Controller readiness unconfirmed." >&2; return 1;
  fi
  rm -f -- "$state/helper"
  echo "Stock controller restored and responding."
}
if [[ "$mode" == rollback ]]; then rollback; exit $?; fi
if [[ -L "$override" ]]; then echo "Trial override already present."; exit 0; fi
@health@ || { echo "Controller or paired bedroom sensor identity could not be verified." >&2; exit 1; }
helper=$(dirname "$(dirname "$(readlink -f "$0")")")
nix-store --add-root "$state/helper" --realise "$helper" >/dev/null
install -d -m 0755 "$(dirname "$override")"
ln -s @dropin@ "$override"
if systemctl daemon-reload && systemctl restart "$unit" && ready; then
  echo "Trial controller responding. Bedroom subscription and presence delivery still need verification."
else
  echo "Trial controller did not become ready. Restoring stock service." >&2
  rollback
  exit 1
fi
