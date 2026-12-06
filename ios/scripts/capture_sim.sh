#!/bin/bash
# Capture Gallery states from the simulator for design/compare.py (docs/native_parity.md §4.4).
#
#   ios/scripts/capture_sim.sh [-d "Offload Mac 18 Pro"] [-o out_dir] [-b] [state ...]
#
# -b builds the app first. With no states, captures every id the Gallery lists in design/reference/manifest.json
# that the app knows (others render "not ported yet" and are captured too, so the report shows them).
# Each state: launch with `-gallery <id>`, wait for the Gallery to settle, screenshot, terminate.
# Then crop with compare.py: the canvas is the top-left 390 × 780 pt (× the device scale).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEVICE="Offload Mac 18 Pro"; OUT="$ROOT/ios/.shots/gallery"; BUILD=0
DD="${DERIVED_DATA:-$ROOT/ios/.build-sim}"
while getopts "d:o:b" o; do case $o in d) DEVICE="$OPTARG";; o) OUT="$OPTARG";; b) BUILD=1;; *) exit 2;; esac; done
shift $((OPTIND - 1))
mkdir -p "$OUT"

UDID=$(xcrun simctl list devices available -j | python3 -c "
import json,sys; d=json.load(sys.stdin)['devices']
c=[(k,x['udid']) for k,v in d.items() if 'iOS' in k for x in v if x['name']==sys.argv[1]]
c.sort(key=lambda t: [int(n) for n in t[0].split('iOS-')[-1].split('-')]); print(c[-1][1] if c else '')" "$DEVICE")
[ -n "$UDID" ] || { echo "no simulator named $DEVICE" >&2; exit 1; }
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null

APP="$DD/Build/Products/Debug-iphonesimulator/Offload.app"
if [ "$BUILD" = 1 ] || [ ! -d "$APP" ]; then
  "$ROOT/ios/scripts/xcode_slot.sh" xcodebuild -project "$ROOT/ios/Offload/Offload.xcodeproj" -scheme Offload -configuration Debug \
    -destination "id=$UDID" -derivedDataPath "$DD" build -quiet
fi
BID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")
xcrun simctl install "$UDID" "$APP"

if [ $# -eq 0 ]; then
  set -- $(python3 -c "import json; print(' '.join(json.load(open('$ROOT/design/reference/manifest.json'))['states']))")
fi
# Repeatable pictures: a fixed status bar (time, signal, battery) and no Dynamic Island mask in the screenshot; the bot
# is still in every Gallery state (-botStill, OffloadApp) and the light holds its Gallery time.
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode notSupported --batteryState charged --batteryLevel 100 >/dev/null 2>&1 || true
FIRST=1
for id in "$@"; do
  xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BID" -gallery "$id" -botStill -AppleLanguages "(tr)" -AppleLocale tr_TR >/dev/null
  # the Gallery marks itself settled after 1 s; the first launch after an install takes longer
  if [ "$FIRST" = 1 ]; then sleep 6; FIRST=0; else sleep 2.5; fi
  rm -f "$OUT/$id.png"
  if xcrun simctl io "$UDID" screenshot --type=png --mask=ignored "$OUT/$id.png" >/dev/null 2>&1 && [ -s "$OUT/$id.png" ]; then
    echo "captured $id"
  else
    echo "FAILED $id" >&2
  fi
done
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
xcrun simctl status_bar "$UDID" clear >/dev/null 2>&1 || true
# The Gallery centres its 390 × 780 pt canvas horizontally at the top (Debug/Gallery.swift). Crop = that frame.
W=$(sips -g pixelWidth "$OUT/$1.png" | awk '/pixelWidth/{print $2}')
SCALE=3   # every current iPhone simulator renders at ×3
X=$(( (W - 390 * SCALE) / 2 ))
echo "$X,0,$((390*SCALE)),$((780*SCALE))" > "$OUT/crop.txt"
echo "done: $OUT (screen ${W}px wide; crop: $X,0,$((390*SCALE)),$((780*SCALE)), also in crop.txt)"
