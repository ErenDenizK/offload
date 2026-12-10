#!/bin/bash
# The app WITH the widget on Eren's iPhone. Not the default install (install_phone.sh stays app-only): run this only
# after Eren has allowed the new App ID (com.erendenizk.offload.widget) on his Apple account. Same signing as
# install_phone.sh, but the bundle id is set through OFFLOAD_BUNDLE_ID so the widget gets its own (…offload.widget).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEVICE="${DEVICE:-00008150-00185D811EC0C01C}"
DD="${DERIVED_DATA:-$ROOT/ios/.build-sim/device-widget}"
COMMIT="$(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet HEAD -- ios || echo +local)"
BUILT="$(date '+%Y-%m-%d %H:%M')"
"$ROOT/ios/scripts/xcode_slot.sh" xcodebuild -project "$ROOT/ios/Offload/Offload.xcodeproj" -scheme OffloadWithWidget -configuration Debug \
  -destination "id=$DEVICE" -derivedDataPath "$DD" \
  DEVELOPMENT_TEAM=GHN938MQW4 OFFLOAD_BUNDLE_ID=com.erendenizk.offload OFFLOAD_WITH_WIDGET=YES CODE_SIGN_STYLE=Automatic \
  OFFLOAD_COMMIT="$COMMIT" OFFLOAD_BUILT="$BUILT" \
  -allowProvisioningUpdates build -quiet
echo "Build stamp: $COMMIT · $BUILT (with the widget)"
APP="$DD/Build/Products/Debug-iphoneos/Offload.app"
xcrun devicectl device install app --device "$DEVICE" "$APP"
[ -n "${NO_LAUNCH:-}" ] || xcrun devicectl device process launch --terminate-existing --device "$DEVICE" com.erendenizk.offload
