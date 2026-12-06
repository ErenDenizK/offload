#!/bin/bash
# Records the main flows of the current simulator build into a dated folder outside the repo (media_log.md lists
# them per install): home, pop, work, group, strip, the stage with canned AI, a change of world, water.
#
#   ios/scripts/record_flows.sh [-o out_root]      (default ~/OffloadMedia)
#
# Every flow is a launch with Debug arguments only (no taps), so it repeats. The open stack with squares needs a tap
# on the Ev title (-resetSample stack9): record it by hand into the same folder.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="4EB3200C-9BCD-483B-AA05-29CC0E62FB3D"; BID="com.example.offload"
OUTROOT="$HOME/OffloadMedia"
while getopts "o:" o; do case $o in o) OUTROOT="$OPTARG";; *) exit 2;; esac; done
C=$(git -C "$ROOT" rev-parse --short HEAD)
OUT="$OUTROOT/$(date +%Y-%m-%d_%H%M)_$C"; mkdir -p "$OUT"
APP="$ROOT/ios/.build-sim/sim/Build/Products/Debug-iphonesimulator/Offload.app"
xcrun simctl install "$UDID" "$APP"
CANNED='[[{"type":"tool_use","name":"add","input":{"title":"Süt al","allow_similar":true,"span":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Sütü ekledim."}}]]'

flow() {   # flow <name> <seconds> <launch args...>
  local name="$1" secs="$2"; shift 2
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  xcrun simctl io "$UDID" recordVideo --codec h264 --force "$OUT/$name.mp4" >/dev/null 2>&1 &
  local rec=$!; sleep 1
  xcrun simctl launch "$UDID" "$BID" "$@" >/dev/null
  sleep "$secs"
  kill -INT "$rec"; wait "$rec" 2>/dev/null || true
  echo "$name.mp4"
}

flow 01_home 7 -resetSample light
flow 02_pop 5 -gallery motion.pop.open
flow 03_work 5 -gallery motion.work.open
flow 04_group 5 -gallery motion.group.open
flow 05_strip 5 -gallery motion.strip.slide
flow 06_stage_canned 22 -resetSample light -cannedAI "$CANNED" -cannedDelay 0.8 -autoSay "Yarın süt almam lazım"
flow 07_stage_wait 30 -resetSample light -cannedAI "$CANNED" -cannedDelay 0.8 -autoSay "Yarın süt almam lazım" -waitPhase
flow 08_world_change 14 -resetSample light -worldFlip
flow 09_water_lagun 7 -resetSample light -world water -worldFullness 0
flow 10_water_derin 7 -resetSample light -world water -worldFullness 1
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
echo "recorded into $OUT"
