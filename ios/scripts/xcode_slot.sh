#!/bin/bash
# Runs one command while holding a machine-wide build slot: at most two xcodebuild runs at once on this Mac, shared
# with the other projects on it (docs/playbook/10_shared_brain.md). Every script here runs xcodebuild through it:
#
#   ios/scripts/xcode_slot.sh xcodebuild -project ... build      (exit code is the command's)
#
# A slot is the directory $XCODE_BUILD_SLOT_DIR/slot-<i> (i = 1..XCODE_BUILD_SLOTS, default 2), taken with an atomic
# mkdir; its file "pid" holds "<pid> <ps -o lstart= of that pid>" of this wrapper, and the directory goes when the
# command ends. A slot whose holder is gone, or whose pid now names another process, is stale and is taken over under
# the lock directory "takeover". Offload tries its home slot (2) first and borrows another only if it is free right
# then. Waiters poll every 5 s and say so once a minute on stderr.
set -u
DIR="${XCODE_BUILD_SLOT_DIR:-/tmp/xcode-build-slots}"
N="${XCODE_BUILD_SLOTS:-2}"
HOME_SLOT="${XCODE_BUILD_SLOT_HOME:-2}"
POLL="${XCODE_BUILD_SLOT_POLL:-5}"
[ $# -gt 0 ] || { echo "usage: $0 command [args...]" >&2; exit 2; }

started() { ps -o lstart= -p "$1" 2>/dev/null | awk '{$1=$1; print}'; }
ME=$$; ME_START="$(started $$)"

alive() {  # $1 = slot dir: true while its holder still runs
  local pid="" start=""
  [ -f "$1/pid" ] && read -r pid start < "$1/pid" 2>/dev/null
  if [ -z "$pid" ]; then  # just made, pid not written yet; stale only once a minute old
    [ -z "$(find "$1" -maxdepth 0 -mmin +1 2>/dev/null)" ]; return
  fi
  [ -n "$start" ] && [ "$(started "$pid")" = "$start" ]
}

HELD=""
take() { echo "$ME $ME_START" > "$1/pid.$ME" && mv "$1/pid.$ME" "$1/pid"; HELD="$1"; }

release() {  # only a slot that is still mine
  local pid=""
  [ -n "$HELD" ] || return 0
  [ -f "$HELD/pid" ] && read -r pid _ < "$HELD/pid" 2>/dev/null
  [ "$pid" = "$ME" ] && rm -rf "$HELD"
  HELD=""
}

order="$HOME_SLOT"; i=1
while [ "$i" -le "$N" ]; do [ "$i" = "$HOME_SLOT" ] || order="$order $i"; i=$((i + 1)); done

mkdir -p "$DIR" 2>/dev/null; chmod 1777 "$DIR" 2>/dev/null
LOCK="$DIR/takeover"; t0=$SECONDS; said=-60
while [ -z "$HELD" ]; do
  holders=""
  for i in $order; do
    d="$DIR/slot-$i"
    if mkdir "$d" 2>/dev/null; then take "$d"; break; fi
    if ! alive "$d"; then
      [ -n "$(find "$LOCK" -maxdepth 0 -mmin +1 2>/dev/null)" ] && rmdir "$LOCK" 2>/dev/null
      if mkdir "$LOCK" 2>/dev/null; then
        if ! alive "$d" && rm -rf "$d" && mkdir "$d" 2>/dev/null; then take "$d"; fi
        rmdir "$LOCK"
        [ -n "$HELD" ] && break
      fi
    fi
    holders="$holders $(cut -d' ' -f1 "$d/pid" 2>/dev/null || echo '?')"
  done
  [ -n "$HELD" ] && break
  if [ $((SECONDS - t0 - said)) -ge 60 ]; then
    said=$((SECONDS - t0)); echo "waiting for a build slot (held by pid$holders, $said s)" >&2
  fi
  sleep "$POLL"
done

child=""
stop() { [ -n "$child" ] && kill "-$1" "$child" 2>/dev/null && wait "$child" 2>/dev/null; release; exit "$2"; }
trap release EXIT
trap 'stop INT 130' INT
trap 'stop TERM 143' TERM
"$@" &
child=$!
wait "$child"; rc=$?
child=""
release
exit "$rc"
