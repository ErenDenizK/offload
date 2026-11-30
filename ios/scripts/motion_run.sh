#!/bin/bash
# Run Gallery motion runs on the simulator and copy their probe logs out (docs/native_parity.md §4 "Motion").
#
#   ios/scripts/motion_run.sh [-d udid] [-n runs] [-o out_dir] [-a "extra launch args"] id [id ...]
#
# Each run: launch `-gallery motion.<id>`, wait for the run to write Documents/motion_<id>.json, copy it to
# <out_dir>/<id>.<run>.json. The app must be installed (capture_sim.sh -b, or xcrun simctl install).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="8D39622F-F582-4B30-9416-1C68395EC3E5"; RUNS=2; OUT="$ROOT/ios/.shots/motion"; EXTRA=""
BID="com.example.offload"
while getopts "d:n:o:a:" o; do case $o in d) UDID="$OPTARG";; n) RUNS="$OPTARG";; o) OUT="$OPTARG";; a) EXTRA="$OPTARG";; *) exit 2;; esac; done
shift $((OPTIND - 1))
mkdir -p "$OUT"
DOCS="$(xcrun simctl get_app_container "$UDID" "$BID" data)/Documents"
for id in "$@"; do
  for n in $(seq 1 "$RUNS"); do
    rm -f "$DOCS/motion_$id.json"
    xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
    # shellcheck disable=SC2086
    xcrun simctl launch "$UDID" "$BID" -gallery "motion.$id" -AppleLanguages "(tr)" -AppleLocale tr_TR $EXTRA >/dev/null
    for _ in $(seq 1 120); do [ -s "$DOCS/motion_$id.json" ] && break; sleep 0.25; done
    sleep 0.3
    if [ -s "$DOCS/motion_$id.json" ]; then cp "$DOCS/motion_$id.json" "$OUT/$id.$n.json"; echo "$OUT/$id.$n.json"
    else echo "no log for $id (run $n)" >&2; fi
  done
done
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
