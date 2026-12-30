#!/usr/bin/env bash
# Isolate the production gate from the live journal, routes, radio and systemd.
set -euo pipefail
src=${1:-$(dirname "$0")/matter-thread-watchdog.sh}
# The fixture loads only the production gate and replaces external commands.
# shellcheck source=matter-thread-watchdog.sh
source <(sed -n '/^# Optional early recovery\|^# Optional early soft recovery/,/^        find_otbr_container()/{ /^        find_otbr_container()/d; p; }' "$src")
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
p=fd00:aa::/64
fixture_inv=0123456789abcdef0123456789abcdef
reset() {
  RUNTIME_DIRECTORY="$root/$1"
  mkdir "$RUNTIME_DIRECTORY"
  last_restart_file="$RUNTIME_DIRECTORY/baseline-last"
  bad_checks_file="$RUNTIME_DIRECTORY/baseline-bad"
  ot_state=''
  otbr_container=otbr
  active_usec=1000000
  now_epoch=10
  now_us=2000000000
  fixture_event=$((now_us - 90000000))
  otbr_age_sec=2000
  settle_sec=900
  recovery_after_checks=10
  ctl=fail
  rest=fail
  route=yes
  hop=yes
  inv_after="$fixture_inv"
  recovery_result=0
  printf '%s\n' "$p" >"$RUNTIME_DIRECTORY/verified-omr"
}
ip() {
 case "$route" in
  yes) printf '[{"dev":"wpan0","dst":"%s"},{"dev":"enp5s0","dst":"%s","protocol":"ra","gateway":"fe80::1","expires":1400}]\n' "$p" "$p" ;;
  wrong) printf '[{"dev":"enp5s0","dst":"fd00:bb::/64","protocol":"ra","gateway":"fe80::1","expires":1200}]\n' ;;
  expiring) printf '[{"dev":"enp5s0","dst":"%s","protocol":"ra","gateway":"fe80::1","expires":9}]\n' "$p" ;;
  absent) printf '[]\n' ;;
 esac
}
journalctl() {
  [[ "$*" == *"_SYSTEMD_INVOCATION_ID=$fixture_inv"* && "$*" == *"CONTAINER_NAME=otbr"* && "$*" == *"HandleRcpTimeout.*RadioSpinelNoResponse"* ]] || return 1
  [ "$fixture_event" != none ] || return 0
  printf '{"__MONOTONIC_TIMESTAMP":"%s"}\n' "$fixture_event"
}
systemctl() {
  if [ ! -f "$RUNTIME_DIRECTORY/first-query" ]; then
    touch "$RUNTIME_DIRECTORY/first-query"
    printf '%s\n' "$fixture_inv"
  else
    printf '%s\n' "$inv_after"
  fi
}
awk() { printf '%s\n' "$now_us"; }
timeout() {
  if [ "$2" = ping ]; then [ "$hop" = yes ]; return; fi
  printf 'probe\n' >>"$RUNTIME_DIRECTORY/probes"
  case "$ctl" in
    fail) return 124 ;;
    attached) printf 'router\nDone\n' ;;
    detached) printf 'detached\nDone\n' ;;
    second) if [ "$(wc -l <"$RUNTIME_DIRECTORY/probes")" -eq 2 ]; then printf 'router\nDone\n'; else return 124; fi ;;
  esac
}
curl() { [ "$rest" = yes ]; }
sleep() { :; }
recover_zbt2() { printf 'recover %s\n' "$*" >>"$RUNTIME_DIRECTORY/actions"; return "$recovery_result"; }
expect_deferred() {
  if thread_fast_recover >/dev/null; then
    echo "Unexpected recovery in $RUNTIME_DIRECTORY" >&2
    return 1
  fi
}
expect_no() {
  expect_deferred
  [ ! -s "$RUNTIME_DIRECTORY/actions" ]
}
expect_one() { thread_fast_recover >/dev/null; [ "$(cat "$RUNTIME_DIRECTORY/actions")" = 'recover ' ]; [ "$(wc -l <"$RUNTIME_DIRECTORY/probes")" -eq 2 ]; }
reset valid; expect_one
reset no_signature; fixture_event=none; expect_no
reset stale; fixture_event=$((now_us - 135000001)); expect_no
reset old_invocation; active_usec=$((fixture_event+1)); expect_no
reset future; fixture_event=$((now_us+1)); expect_no
reset changed_invocation; inv_after=abcdefabcdefabcdefabcdefabcdefab; expect_no
reset no_alternate; route=absent; expect_no
reset unrelated_route; route=wrong; expect_no
reset gateway_unreachable; hop=fail; expect_no
reset expiring; route=expiring; expect_no
reset no_local_witness; rm "$RUNTIME_DIRECTORY/verified-omr"; expect_no
reset healthy; ot_state=router; rm "$RUNTIME_DIRECTORY/verified-omr"; expect_no; [ "$(cat "$RUNTIME_DIRECTORY/verified-omr")" = "$p" ]
reset healthy_topology_changed; ot_state=router; route=wrong; expect_no; [ ! -e "$RUNTIME_DIRECTORY/verified-omr" ]
reset first_control_works; ctl=detached; expect_no
reset second_control_works; ctl=second; expect_no
reset rest_works; rest=yes; expect_no
reset no_container; otbr_container=''; expect_no
reset settle; otbr_age_sec=899; expect_no
reset replay; printf '%s:%s %s\n' "$fixture_inv" "$fixture_event" "$((now_us-901000000))" >"$RUNTIME_DIRECTORY/last-attempt"; expect_no
reset cooldown; printf 'different %s\n' "$((now_us-899000000))" >"$RUNTIME_DIRECTORY/last-attempt"; expect_no
reset next_episode; printf 'different %s\n' "$((now_us-901000000))" >"$RUNTIME_DIRECTORY/last-attempt"; expect_one
reset locked; (flock -n 8; expect_no) 8>"$RUNTIME_DIRECTORY/gate.lock"
reset recovery_refuses; recovery_result=1; expect_one; [ ! -e "$last_restart_file" ]
prime_repeat() {
  reset "$1"
  otbr_age_sec=129
  active_usec=$((now_us - 129000000))
  fixture_event=$((now_us - 23000000))
  printf 'prior-invocation:470 %s\n' "$((now_us - 149000000))" >"$RUNTIME_DIRECTORY/last-attempt"
  expect_no
  [ "$(cat "$RUNTIME_DIRECTORY/pending-rcp")" = "$fixture_inv $fixture_event" ]
  fixture_event=none
  otbr_age_sec=920
  now_us=$((now_us + 791000000))
  echo 12 >"$bad_checks_file"
}
prime_repeat repeat_after_settle
thread_fast_recover | grep -q "deferred targeted ZBT-2 recovery"
[ "$(cat "$RUNTIME_DIRECTORY/actions")" = 'recover ' ]
[ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
expect_deferred
[ "$(wc -l <"$RUNTIME_DIRECTORY/actions")" -eq 1 ]
prime_repeat repeat_short_cooldown
printf 'prior-invocation:470 %s\n' "$((now_us - 899000000))" >"$RUNTIME_DIRECTORY/last-attempt"
expect_no
[ -r "$RUNTIME_DIRECTORY/pending-rcp" ]
prime_repeat repeat_fewer_consecutive_failures
echo 9 >"$bad_checks_file"; expect_no
prime_repeat repeat_unreachable_alternate; hop=fail; expect_no
prime_repeat repeat_missing_alternate; route=absent; expect_no
prime_repeat repeat_restarted_elsewhere
inv_after=abcdefabcdefabcdefabcdefabcdefab; expect_no
[ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
prime_repeat repeat_healthy_control
ctl=detached; expect_no; [ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
ctl=fail; expect_no
prime_repeat repeat_healthy_rest
rest=yes; expect_no; [ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
rest=fail; expect_no
prime_repeat repeat_healthy_router
ot_state=router; expect_no; [ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
ot_state=''; expect_no
prime_repeat repeat_expired
now_us=$((now_us + 360000000)); expect_no; [ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
reset repeat_uncorroborated
otbr_age_sec=100; rest=yes; expect_no; [ ! -e "$RUNTIME_DIRECTORY/pending-rcp" ]
reset same_invocation_different_journal_event
printf '%s:%s %s\n' "$fixture_inv" "$((fixture_event-1))" "$((now_us-901000000))" >"$RUNTIME_DIRECTORY/last-attempt"
expect_no
echo "35 isolated fast/deferred-gate tests passed"
