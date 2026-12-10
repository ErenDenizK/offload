#!/bin/bash
# W1: his data survives an update. On the simulator: a clean install of an older build (default: the build on the
# phone when this was written), one canned turn that adds a thing, then the current build installed over it and
# launched with no canned answer: the thing must still be in his snapshot, and the new build must have read it
# (it rewrites the snapshot on launch only if it loaded it; the check reads the file the new build leaves).
#
#   ios/scripts/update_check.sh [-b <older ref>] [-d udid]
#
# Builds the older ref in a scratch worktree (through xcode_slot.sh) and the current tree as it is. Uninstalls the app
# from the simulator first: its data there is lost (own simulator only).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UDID="4EB3200C-9BCD-483B-AA05-29CC0E62FB3D"
BASE="61190ec"
while getopts "b:d:" o; do case $o in b) BASE="$OPTARG";; d) UDID="$OPTARG";; *) exit 2;; esac; done
BID="com.example.offload"
TITLE="Güncelleme denemesi"
CANNED='[[{"type":"tool_use","name":"add","input":{"title":"'"$TITLE"'","allow_similar":true,"span":"güncelleme denemesi"}},{"type":"tool_use","name":"say","input":{"text":"Ekledim."}}]]'
SLOT="$ROOT/ios/scripts/xcode_slot.sh"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/update_check.XXXXXX")"
trap 'git -C "$ROOT" worktree remove --force "$TMP/base" 2>/dev/null || true; rm -rf "$TMP"' EXIT

build() {   # build <source root> <derived data>
  "$SLOT" xcodebuild -project "$1/ios/Offload/Offload.xcodeproj" -scheme Offload -configuration Debug \
    -destination "id=$UDID" -derivedDataPath "$2" build 2>&1 | grep -E "error:|\*\* BUILD" | tail -3
}
snap() { echo "$(xcrun simctl get_app_container "$UDID" "$BID" data)/Library/Application Support/Offload/snapshot.json"; }
has() { [ -s "$(snap)" ] && grep -q "$TITLE" "$(snap)"; }

echo "older build: $BASE"
git -C "$ROOT" worktree add --detach "$TMP/base" "$BASE" -q
build "$TMP/base" "$ROOT/ios/.build-sim/update-base"
echo "current build: $(git -C "$ROOT" rev-parse --short HEAD) plus the working tree"
build "$ROOT" "$ROOT/ios/.build-sim/update-head"
OLD="$ROOT/ios/.build-sim/update-base/Build/Products/Debug-iphonesimulator/Offload.app"
NEW="$ROOT/ios/.build-sim/update-head/Build/Products/Debug-iphonesimulator/Offload.app"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl uninstall "$UDID" "$BID" 2>/dev/null || true
xcrun simctl install "$UDID" "$OLD"
xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR -firstRun done \
  -cannedAI "$CANNED" -cannedDelay 0.3 -autoSay "güncelleme denemesi" >/dev/null
sleep 10
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
has || { echo "the older build did not save the thing: FAIL"; exit 1; }
BEFORE=$(stat -f %m "$(snap)")
echo "older build saved \"$TITLE\""

xcrun simctl install "$UDID" "$NEW"
xcrun simctl launch "$UDID" "$BID" -AppleLanguages "(tr)" -AppleLocale tr_TR -firstRun done >/dev/null
sleep 8
xcrun simctl io "$UDID" screenshot "$TMP/after.png" >/dev/null 2>&1 && cp "$TMP/after.png" "$ROOT/ios/.build-sim/update_check_after.png"
xcrun simctl terminate "$UDID" "$BID" 2>/dev/null || true
has || { echo "after the update the thing is gone: FAIL"; exit 1; }
echo "after the update \"$TITLE\" is still in his snapshot (file $( [ "$(stat -f %m "$(snap)")" != "$BEFORE" ] && echo "rewritten by the new build" || echo "untouched by the new build" ))"
echo "screenshot: ios/.build-sim/update_check_after.png"
echo "PASS"
