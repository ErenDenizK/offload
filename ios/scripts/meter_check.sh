#!/bin/bash
# Checks that the usage meter (calls, spend), his snapshot, evidence and request facts survive a sample day being
# loaded, reset and removed, and a reinstall over the existing app (simulator, Debug build, canned AI: no network).
#
#   ios/scripts/meter_check.sh [-d udid]
#
# Every step makes one canned call (-cannedAI, -cannedUsage 1000,200), so the meter must grow by exactly one call
# per step; a reset meter shows as a count that falls back.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="8D39622F-F582-4B30-9416-1C68395EC3E5"
while getopts "d:" o; do case $o in d) UDID="$OPTARG";; *) exit 2;; esac; done
BID="com.example.offload"
APP="$ROOT/ios/.build-sim/sim/Build/Products/Debug-iphonesimulator/Offload.app"
CANNED='{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"},{"op":"say","text":"Sütü ekledim."}]}'

dir() { echo "$(xcrun simctl get_app_container "$UDID" "$BID" data)/Library/Application Support/Offload"; }
meter() { python3 -c "import json,sys; u=json.load(open(sys.argv[1]))['usage']; print(u['calls'], round(u['totalCostUSD'],6))" "$(dir)/meter.json"; }
files() { local d; d="$(dir)"; for f in snapshot.json evidence.json requests.json meter.json; do
  [ -s "$d/$f" ] && printf "%s " "$f" || printf "(no %s) " "$f"; done; echo; }
run() {   # run <label> [launch args...]: one canned call, then the meter and the files
  local label="$1"; shift
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR \
    -cannedAI "$CANNED" -cannedUsage 1000,200 -cannedDelay 0.3 -autoSay "Süt al" "$@" >/dev/null
  sleep 9
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  printf "%-28s meter: %s   files: %s\n" "$label" "$(meter)" "$(files)"
}

xcrun simctl install "$UDID" "$APP"
run "his data (-removeSample)" -removeSample
H1=$(shasum "$(dir)/snapshot.json" | cut -c1-12)
run "sample load (-resetSample)" -resetSample light
H2=$(shasum "$(dir)/snapshot.json" | cut -c1-12)
xcrun simctl install "$UDID" "$APP"
run "reinstall, sample restored"
run "sample reset" -resetSample full
H3=$(shasum "$(dir)/snapshot.json" | cut -c1-12)
run "sample removed" -removeSample
echo "his snapshot: before sample $H1, after load $H2, after reinstall+reset $H3 (equal = untouched)"

# Legacy layout: the sample back at the Application Support root, no sample folder, no meter.json. One plain launch
# must move the sample into Offload/sample/ and rebuild the meter from the larger snapshot meter.
things() { python3 -c "import json,sys; print(sorted(t['title'] for t in json.load(open(sys.argv[1]))['state']['things']))" "$1" | shasum | cut -c1-12; }
D="$(dir)"; BEFORE="$(meter)"; T1=$(things "$D/snapshot.json")
mv "$D/sample/sample_snapshot.json" "$D/../sample_snapshot.json"; rm -rf "$D/sample" "$D/meter.json"
xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR >/dev/null; sleep 5
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
AFTER="$(meter)"; T2=$(things "$D/snapshot.json")
[ -s "$D/sample/sample_snapshot.json" ] && [ ! -e "$D/../sample_snapshot.json" ] && S=moved || S="NOT moved"
echo "legacy layout: sample $S; meter before $BEFORE, after $AFTER; files: $(files)his things $T1 → $T2"
[ "$S" = moved ] && [ "$BEFORE" = "$AFTER" ] && [ "$T1" = "$T2" ] && echo "legacy layout: PASS" || { echo "legacy layout: FAIL"; exit 1; }
