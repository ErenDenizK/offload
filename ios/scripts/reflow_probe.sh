#!/bin/bash
# Probes the list re-lay after a pop outcome that moves a row (Burs formu → Yeni tarih → Yarın, home scrolled to its
# end): runs ReflowProbeUITests with the app probing itself, copies Documents/motion_reflow.json out, then checks it
# with reflow_check.py.
#
#   ios/scripts/reflow_probe.sh [-s slow] [-o out.json]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="8D39622F-F582-4B30-9416-1C68395EC3E5"; BID="com.example.offload"; SLOW=1; OUT="$ROOT/ios/.shots/motion/reflow.json"
while getopts "s:o:" o; do case $o in s) SLOW="$OPTARG";; o) OUT="$OPTARG";; *) exit 2;; esac; done
mkdir -p "$(dirname "$OUT")"
DOCS="$(xcrun simctl get_app_container "$UDID" "$BID" data)/Documents"
rm -f "$DOCS/motion_reflow.json"
TEST_RUNNER_OFFLOAD_PROBE_RUN=1 TEST_RUNNER_OFFLOAD_SLOW="$SLOW" \
  "$ROOT/ios/scripts/xcode_slot.sh" xcodebuild -project "$ROOT/ios/Offload/Offload.xcodeproj" -scheme Offload -configuration Debug \
  -destination "id=$UDID" -derivedDataPath "$ROOT/ios/.build-sim/sim" test \
  -only-testing:OffloadUITests/ReflowProbeUITests 2>&1 | grep -E "error:|passed|failed|skipped" | tail -3
DOCS="$(xcrun simctl get_app_container "$UDID" "$BID" data)/Documents"
cp "$DOCS/motion_reflow.json" "$OUT" && echo "$OUT"
python3 "$ROOT/ios/scripts/reflow_check.py" "$OUT"
