#!/bin/bash
# World.stone(0) is today's app (docs/handoff/WORLDS.md §5 step 1): every role × area derived in the world equals
# Tokens' own recipe, bit for bit (90 pairs), and repaint / repaintBot give every literal back unchanged.
# The app has no unit test target yet, so this compiles the two generated files with a small main on the Mac.
#
#   ios/scripts/world_parity.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GEN="$ROOT/ios/Offload/Offload/Generated"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/main.swift" <<'SWIFT'
import Foundation
var pairs = 0, bad = 0
let w = World.stone(0)
for r in Tokens.Role.allCases {
    for a in Tokens.AreaKey.allCases {
        pairs += 1
        let got = w.derive(r, area: a), want = r.apply(Tokens.areaColor(a))
        if got != want { bad += 1; print("DIFFERS \(r.rawValue) × \(a.rawValue): \(got) vs \(want)") }
    }
}
print("derive: \(pairs) role × area pairs, \(bad) differ")
// Every colour of the world (the values the literals stand for) and the mark and bot gradient stops come back as they went in.
let lits: [RGBA] = Tokens.Marks.gradients.values.flatMap { $0.stops.map(\.color) } + w.colors.map(\.value)
let botLits: [RGBA] = Tokens.Bot.gradients.values.flatMap { $0.stops.map(\.color) }
var rbad = 0
for c in lits where w.repaint(c) != c { rbad += 1; print("repaint changes \(c)") }
for c in botLits + lits where w.repaintBot(c) != c { rbad += 1; print("repaintBot changes \(c)") }
print("repaint: \(lits.count + botLits.count + lits.count) literals, \(rbad) changed")
exit(bad == 0 && rbad == 0 ? 0 : 1)
SWIFT
xcrun swiftc -swift-version 6 "$GEN/Tokens.swift" "$GEN/Worlds.swift" "$TMP/main.swift" -o "$TMP/chk" 2>&1 | grep -v warning || true
"$TMP/chk"
