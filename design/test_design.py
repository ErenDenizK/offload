#!/usr/bin/env python3
"""Checks for the design pipeline. Stdlib only (Swift is optional: /opt/swift/usr/bin/swiftc).

    python3 design/test_design.py

1. The generator is deterministic: two runs give byte-identical outputs, and the files on disk are current.
2. Every token the Kil theme uses (its own token keys and every var(--o-*) it reads) exists in tokens.json with a value,
   or is one of the properties core sets per element at run time (listed below, with why).
3. The OKLab colour mix in generate.py reproduces the browser's own resolution of every derived state colour (±1/255).
4. Tokens.swift type-checks and its RGBA.mix reproduces the same table, compiled with Swift 6 against a minimal
   stand-in for the few SwiftUI types it names (SwiftUI does not exist on Linux; Xcode compiles the real thing).
"""
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'design'))
import generate  # noqa: E402

FAILS = []


def check(ok, what):
    print(('ok   ' if ok else 'FAIL ') + what)
    if not ok:
        FAILS.append(what)


# set per element by core.js at run time (not theme tokens): the thing's area colour, the group colours, the plates'
# spring channel, the glow's age, the header share (prototype stepper), the grain tile (Gren switch)
RUNTIME_SET = {'c', 'c0', 'c1', 'c2', 'c3', 'cs', 'pl', 'glow-age', 'top-k', 'grain-tile', 'hl-c', 'bot-rig', 'tag-', 'h', 'w', 'lyric-x', 'n'}

t = generate.load()
a, b = generate.outputs(), generate.outputs()
check(all(a[k] == b[k] for k in a), 'generator: two runs are byte-identical')
check(all(p.exists() and p.read_text(encoding='utf-8') == s for p, s in a.items()), 'generator: files on disk are current (run design/generate.py)')

html = (ROOT / t['source']['build']).read_text(encoding='utf-8')
kil = re.search(r'<script>/\* themes/kil\.js \*/\n([\s\S]*?)\n</script>', html).group(1)
keys = re.search(r'const tokens = \{([\s\S]*?)\n  \};', kil).group(1)
theme_keys = set(re.findall(r"'([a-z0-9-]+)':|\b([a-z][a-z0-9]*):", keys))
theme_keys = {x or y for x, y in theme_keys}
used = set(re.findall(r'--o-([a-z0-9-]+)', kil)) | theme_keys
vals = t['cssTokens']['values']
missing = sorted(k for k in used if k not in RUNTIME_SET and not vals.get(k))
check(not missing, 'every token kil.js defines or reads is in tokens.json (%d checked; missing: %s)' % (len(used), ', '.join(missing) or 'none'))
check(all(t['color']['tokens'].get(k, {}).get('srgb8') for k in theme_keys if re.match(r'(fg|ink|surface|accent|tag-)', k)), 'every colour token of the theme has a resolved sRGB value')

worst, n = 0, 0
for k, v in t['color']['derived'].items():
    css = v['css']
    m = re.fullmatch(r'color-mix\(in oklab, (#\w{6}) (\d+)%, (#\w{6})\)', css)
    if not m:
        continue
    h = lambda s: [int(s[i:i + 2], 16) for i in (1, 3, 5)]
    got = generate.mix(h(m.group(1)), h(m.group(3)), int(m.group(2)) / 100)
    worst = max(worst, max(abs(x - y) for x, y in zip(got, v['srgb8'][:3])))
    n += 1
check(n > 30 and worst <= 1, 'OKLab mix matches the browser for %d single-step derived colours (worst %d/255)' % (n, worst))

swiftc = shutil.which('swiftc') or '/opt/swift/usr/bin/swiftc'
if pathlib.Path(swiftc).exists():
    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        (d / 'Stub.swift').write_text('''import Foundation
// a minimal stand-in for the SwiftUI names Tokens.swift uses, so the file type-checks and runs on Linux
struct Color { enum RGBColorSpace { case sRGB, displayP3 }; init(_ s: RGBColorSpace, red: Double, green: Double, blue: Double, opacity: Double) {} }
struct Font { struct Weight { static let regular = Weight(), medium = Weight(), semibold = Weight(), bold = Weight(), heavy = Weight(), black = Weight() }
  enum Design { case rounded, `default` }; static func system(size: CGFloat, weight: Weight, design: Design) -> Font { Font() } }
struct Spring: Sendable { let mass: Double, stiffness: Double, damping: Double
  init(mass: Double = 1, stiffness: Double, damping: Double) { self.mass = mass; self.stiffness = stiffness; self.damping = damping }
  // Apple's documented relation (Spring overview): duration 0.5, bounce 0.3 → stiffness 157.9, damping 17.6
  init(duration: Double, bounce: Double) { self.init(stiffness: pow(2 * .pi / duration, 2), damping: 4 * .pi * (1 - bounce) / duration) } }
struct Animation { static func spring(_ s: Spring) -> Animation { Animation() } }
''')
        (d / 'Tokens.swift').write_text(generate.SWIFT.read_text(encoding='utf-8').replace('import SwiftUI', 'import Foundation'))
        (d / 'main.swift').write_text('''import Foundation
var bad = 0, n = 0
let areas: [String: RGBA] = Dictionary(uniqueKeysWithValues: Tokens.AreaKey.allCases.map { ($0.rawValue, Tokens.areaColor($0)) })
let fns: [String: (RGBA) -> RGBA] = ["plate.ground": Tokens.Derive.plateGround, "stripCard.ground": Tokens.Derive.stripCardGround, "piece.ground": Tokens.Derive.pieceGround,
  "areaName.text": Tokens.Derive.areaNameText, "mark.done.fill": Tokens.Derive.markDoneFill, "mark.done.check": Tokens.Derive.markDoneCheck, "mark.undated.fill": Tokens.Derive.markUndatedFill,
  "work.dayDone": Tokens.Derive.workDayDone, "highlight.ground": Tokens.Derive.highlightGround, "mark.open.fill": Tokens.Derive.markOpenFill, "leaf.band": Tokens.Derive.leafBand]
for (key, want) in Tokens.derivedCheck {
  let parts = key.split(separator: "."), area = String(parts.last!), role = parts.dropLast().joined(separator: ".")
  guard let f = fns[role], let a = areas[area] else { continue }
  n += 1; let got = f(a).bytes, w = want.bytes
  if zip(got, w).contains(where: { abs($0 - $1) > 1 }) { bad += 1; print("mismatch", key, got, w) }
}
let s = Spring(duration: 0.5, bounce: 0.3)
let doc = abs(s.stiffness - 157.9) < 0.05 && abs(s.damping - 17.6) < 0.05
let pop = Spring(duration: 0.38, bounce: 0.06)
let same = abs(pop.stiffness - Tokens.Motion.pop.stiffness) < 0.001 && abs(pop.damping - Tokens.Motion.pop.damping) < 0.001
var ch = SpringChannel(Tokens.Motion.pop, value: 0); ch.target = 1
var t = 0.0; while !ch.isResting() && t < 3 { ch.step(1.0 / 60); t += 1.0 / 60 }
print("derived \\(n) checked, \\(bad) off; apple example \\(doc); pop spring = Spring(duration:bounce:) \\(same); pop settles in \\(Int(t * 1000)) ms")
exit(bad == 0 && n > 40 && doc && same ? 0 : 1)
''')
        r = subprocess.run([swiftc, '-swift-version', '6', str(d / 'Stub.swift'), str(d / 'Tokens.swift'), str(d / 'main.swift'), '-o', str(d / 'chk')], capture_output=True, text=True)
        check(r.returncode == 0, 'Tokens.swift compiles with Swift 6 (strict concurrency) against the stand-in' + ('' if r.returncode == 0 else ':\n' + r.stderr[-2000:]))
        if r.returncode == 0:
            r = subprocess.run([str(d / 'chk')], capture_output=True, text=True)
            check(r.returncode == 0, 'Swift RGBA.mix reproduces the browser table; springs match: ' + r.stdout.strip())
else:
    print('skip  Swift: swiftc not found')

print('\n%d failed' % len(FAILS) if FAILS else '\nall passed')
sys.exit(1 if FAILS else 0)
