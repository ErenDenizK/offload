#!/bin/bash
# Checks that the usage meter (calls, spend), his snapshot, evidence, request facts and the developer log survive a
# sample day being loaded, reset and removed, and a reinstall over the existing app (simulator, Debug build, canned
# AI: no network); then that "Bütün verileri sil" (-eraseAll, the same erase as Settings) removes all of them and the
# app starts clean.
#
#   ios/scripts/meter_check.sh [-d udid]
#
# Every step makes one canned turn of one request (-cannedAI: an add and a say in one round, -cannedUsage 1000,200), so
# the meter must grow by exactly one call per step and the developer log by one request and one turn file.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="8D39622F-F582-4B30-9416-1C68395EC3E5"
while getopts "d:" o; do case $o in d) UDID="$OPTARG";; *) exit 2;; esac; done
BID="com.example.offload"
APP="$ROOT/ios/.build-sim/sim/Build/Products/Debug-iphonesimulator/Offload.app"
CANNED='[[{"type":"tool_use","name":"add","input":{"title":"Süt al","allow_similar":true,"span":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Sütü ekledim."}}]]'

dir() { echo "$(xcrun simctl get_app_container "$UDID" "$BID" data)/Library/Application Support/Offload"; }
meter() { python3 -c "import json,sys; u=json.load(open(sys.argv[1]))['usage']; print(u['calls'], round(u['totalCostUSD'],6))" "$(dir)/meter.json"; }
calls() { meter | cut -d' ' -f1; }
devlog() { ls "$(dir)/devlog" 2>/dev/null | grep -c '\.json$' || true; }
files() { local d; d="$(dir)"; for f in snapshot.json evidence.json requests.json meter.json; do
  [ -s "$d/$f" ] && printf "%s " "$f" || printf "(no %s) " "$f"; done; echo; }
run() {   # run <label> [launch args...]: one canned call, then the meter and the files
  local label="$1"; shift
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  local c0 l0; c0=$( [ -s "$(dir)/meter.json" ] && calls || echo 0 ); l0=$(devlog)
  xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR \
    -cannedAI "$CANNED" -cannedUsage 1000,200 -cannedDelay 0.3 -autoSay "Süt al" "$@" >/dev/null
  sleep 9
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  printf "%-28s meter: %s   devlog: %s files   files: %s\n" "$label" "$(meter)" "$(devlog)" "$(files)"
  [ "$(calls)" -eq $((c0 + 1)) ] || { echo "$label: meter did not grow by one call ($c0 → $(calls)): FAIL"; exit 1; }
  [ "$(devlog)" -eq $((l0 + 2)) ] || { echo "$label: devlog did not grow by one request and one turn ($l0 → $(devlog)): FAIL"; exit 1; }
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

# Erase all: his things, the developer log, evidence, request facts, the meter and the sample day all go. The app
# saves a fresh empty snapshot and meter as it opens, so "gone" is checked by content: no things, no calls, no
# evidence, and no devlog, request facts or sample file at all. The next plain launch must start the same way.
clean() {   # clean <label>: everything erased, or exit 1
  local d; d="$(dir)"; local left=""
  for f in requests.json devlog sample/sample_snapshot.json; do [ -e "$d/$f" ] && left="$left $f"; done
  local n c e
  n=$( [ -e "$d/snapshot.json" ] && python3 -c "import json,sys; print(len(json.load(open(sys.argv[1]))['state']['things']))" "$d/snapshot.json" || echo 0)
  c=$( [ -e "$d/meter.json" ] && calls || echo 0 )
  e=$( [ -e "$d/evidence.json" ] && python3 -c "import json,sys; print(len(json.load(open(sys.argv[1]))))" "$d/evidence.json" || echo 0)
  echo "$1: left:${left:- nothing}; $n things, meter $c calls, $e evidence entries"
  [ -z "$left" ] && [ "$n" = 0 ] && [ "$c" = 0 ] && [ "$e" = 0 ] || { echo "$1: FAIL"; exit 1; }
}
xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR -eraseAll >/dev/null; sleep 4
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
clean "erase all"
xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR >/dev/null; sleep 5
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
clean "next launch"
echo "erase all: PASS"
