#!/bin/bash
# One step when Eren's iPhone is plugged in by cable and he is at the Mac (signing may ask for the keychain):
# build signed with his Personal Team, install, launch. No secrets here; the team id is public in the profile.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEVICE="${DEVICE:-00008150-00185D811EC0C01C}"
DD="${DERIVED_DATA:-$ROOT/ios/.build-sim/device}"   # under the ignored build folder
COMMIT="$(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet HEAD -- ios || echo +local)"
BUILT="$(date '+%Y-%m-%d %H:%M')"
"$ROOT/ios/scripts/xcode_slot.sh" xcodebuild -project "$ROOT/ios/Offload/Offload.xcodeproj" -scheme Offload -configuration Debug \
  -destination "id=$DEVICE" -derivedDataPath "$DD" \
  DEVELOPMENT_TEAM=GHN938MQW4 PRODUCT_BUNDLE_IDENTIFIER=com.erendenizk.offload CODE_SIGN_STYLE=Automatic \
  OFFLOAD_COMMIT="$COMMIT" OFFLOAD_BUILT="$BUILT" \
  -allowProvisioningUpdates build -quiet
echo "Build stamp: $COMMIT · $BUILT"
APP="$DD/Build/Products/Debug-iphoneos/Offload.app"
xcrun devicectl device install app --device "$DEVICE" "$APP"
# NO_LAUNCH=1 installs without opening the app (Eren may be using the phone).
[ -n "${NO_LAUNCH:-}" ] || xcrun devicectl device process launch --terminate-existing --device "$DEVICE" com.erendenizk.offload
