#!/bin/bash
# Tests xcode_slot.sh in a private slot directory with sleep holders: two holders take both slots (home slot 2
# first), a third waits, a killed holder's slot is taken over, and the command's exit code comes back.
set -u
S="$(dirname "$0")/xcode_slot.sh"
export XCODE_BUILD_SLOT_DIR="$(mktemp -d)/slots" XCODE_BUILD_SLOT_POLL=1
trap 'kill $A $B $C 2>/dev/null; rm -rf "$(dirname "$XCODE_BUILD_SLOT_DIR")"' EXIT
fail() { echo "FAIL: $*"; exit 1; }
"$S" sleep 30 & A=$!; sleep 0.5
[ "$(cut -d' ' -f1 "$XCODE_BUILD_SLOT_DIR/slot-2/pid")" = "$A" ] || fail "first holder not in home slot 2"
"$S" sleep 30 & B=$!; sleep 0.5
[ "$(cut -d' ' -f1 "$XCODE_BUILD_SLOT_DIR/slot-1/pid")" = "$B" ] || fail "second holder not in slot 1"
"$S" sh -c 'exit 7' & C=$!; sleep 2
kill -0 $C 2>/dev/null || fail "third did not wait"
kill -9 $A; sleep 3          # holder dies without cleanup: its slot is stale
kill -0 $C 2>/dev/null && fail "third did not take over the stale slot"
wait $C; [ $? = 7 ] || fail "exit code not passed through"
[ -d "$XCODE_BUILD_SLOT_DIR/slot-2" ] && fail "slot-2 not freed after the third ended"
kill -TERM $B; sleep 0.5
[ -d "$XCODE_BUILD_SLOT_DIR/slot-1" ] && fail "slot-1 not freed on TERM"
echo "PASS: two hold, third waits, stale takeover, exit code 7 back, slots freed (also on TERM)"
