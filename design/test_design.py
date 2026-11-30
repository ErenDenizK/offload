#!/usr/bin/env python3
"""Checks for the design pipeline. Stdlib only (Swift is optional: /opt/swift/usr/bin/swiftc).

    python3 design/test_design.py

1. The generator is deterministic: two runs give byte-identical outputs, and the files on disk are current.
2. Every token the Kil theme uses (its own token keys and every var(--o-*) it reads) exists in tokens.json with a value,
   or is one of the properties core sets per element at run time (listed below, with why).
3. The OKLab colour mix in generate.py reproduces the browser's own resolution of every derived state colour (±1/255).
4. Tokens.swift type-checks and its RGBA.mix reproduces the same table, compiled with Swift 6 against a minimal
   stand-in for the few SwiftUI types it names (SwiftUI does not exist on Linux; Xcode compiles the real thing).
5. The Gallery fixtures (design/fixtures.js) and the Referans state driver (design/build_driver.js) are current;
   the layout tokens (frame, named gaps, small leaf type) are present.
6. The stage: design/fixtures/stage.json is current and equals the page's DOM in every stage.* state (design/stage.js
   --verify, needs Playwright and its chromium); the stage tokens (ring, text, hint, sound rules) are in tokens.json,
   agree with the hand-kept sound rules and the measured text roles, and compile (below).
7. The worlds (design/worlds.json, design/gen_worlds.py): the export from the sketch is current; every world field is
   present at every stop; stone at fullness 0 equals design/tokens.json, field by field and for the final colour of every
   plate state; contrast at fullness 0, 0.5 and 1 (text on every plate state, marks on plates, the six marks apart), failing
   with the names of the offenders; Worlds.swift compiles, its World.stone(0) equals Tokens, and its interpolation
   gives the same colours as the Python the contrast is measured with. A known item (KNOWN_ITEMS) is printed, never hidden.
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
import gen_worlds  # noqa: E402

FAILS = []
KNOWN = []


def check(ok, what):
    print(('ok   ' if ok else 'FAIL ') + what)
    if not ok:
        FAILS.append(what)


def known(ok, what, why):
    """A failure the owner knows about and has not ruled on: shown every run, not counted, and loud if it stops failing."""
    if ok:
        check(False, 'known item no longer fails, remove it from KNOWN_ITEMS: ' + what)
    else:
        print('KNOWN ' + what + ' (' + why + ')')
        KNOWN.append(what)


# set per element by core.js at run time (not theme tokens): the thing's area colour, the group colours, the plates'
# spring channel, the glow's age, the header share (prototype stepper), the grain tile (Gren switch)
RUNTIME_SET = {'c', 'c0', 'c1', 'c2', 'c3', 'cs', 'pl', 'glow-age', 'top-k', 'grain-tile', 'hl-c', 'bot-rig', 'tag-', 'h', 'w', 'lyric-x', 'n'}

t = generate.load()
a, b = generate.outputs(), generate.outputs()
check(all(a[k] == b[k] for k in a), 'generator: two runs are byte-identical')
check(all(p.exists() and p.read_text(encoding='utf-8') == s for p, s in a.items()), 'generator: files on disk are current (run design/generate.py)')

html = (ROOT / t['source']['build']).read_text(encoding='utf-8')
kil = re.search(r'<script>/\* themes/kil\.js \*/\n([\s\S]*?)\n</script>', html).group(1)
theme_keys = set(t['themeTokens']['values'])
used = set(re.findall(r'--o-([a-z0-9-]+)', kil)) | theme_keys
vals = t['cssTokens']['values']
missing = sorted(k for k in used if k not in RUNTIME_SET and not vals.get(k) and k not in theme_keys)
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

# 5. The Gallery fixtures and the Referans state driver are current with the prototype and capture.js (Node, no browser)
node = shutil.which('node')
if node:
    import os
    env = dict(os.environ)
    try:
        env['NODE_PATH'] = subprocess.run(['npm', 'root', '-g'], capture_output=True, text=True).stdout.strip()
    except OSError:
        pass
    for script, what in (('fixtures.js', 'design/fixtures/*.json are current (node design/fixtures.js)'), ('build_driver.js', 'design/reference/state_driver.js is current (node design/build_driver.js)'),
                         ('extract_worlds.js', 'design/worlds.json and light_curved.glsl are current with the sketch (node design/extract_worlds.js)')):
        r = subprocess.run([node, str(ROOT / 'design' / script), '--check'], capture_output=True, text=True, env=env)
        check(r.returncode == 0, what + ('' if r.returncode == 0 else ': ' + (r.stdout + r.stderr).strip()[-400:]))
    # the stage: fixtures against the page (a browser: skipped without Playwright), then the stage tokens
    r = subprocess.run([node, str(ROOT / 'design' / 'stage.js'), '--verify'], capture_output=True, text=True, env=env, timeout=1500)
    out = (r.stdout + r.stderr).strip()
    if r.returncode != 0 and re.search(r"Cannot find module 'playwright'|Executable doesn't exist", out):
        print('skip  stage fixtures: Playwright or its chromium is not available')
    else:
        check(r.returncode == 0, 'design/fixtures/stage.json is current and equals the DOM of every stage.* state: ' + out[-400:].replace('\n', ' '))
else:
    print('skip  fixtures / driver: node not found')
st = t.get('stage', {})
R_, X_ = st.get('sound', {}).get('rules', {}), t['sound']['rules']
check(bool(st) and len(st.get('sound', {}).get('synth', {})) == 5 and len(st.get('ring', {}).get('colours', {})) == 8
      and st['text']['steps'] and st['hint']['animation']['keyframes'], 'tokens.json: stage section (ring colours, lyric steps, hint breath, five synth graphs)')
check(R_.get('minRepeatMs') == X_['minRepeatMs'] and R_.get('duck', {}).get('db') == -X_['duckDb'] and R_.get('jitter') == {'pitch': X_['jitterPitch'], 'db': X_['jitterDb']} and R_.get('night', {}).get('gainDb') == -6,
      'the sound rules parsed from the build equal the hand-kept ones (repeat, duck, jitter, night)')
check(all(m['haptic'] in t['haptics']['map'] for m in R_.get('moments', [])),
      'every sound moment names a haptic that exists in Tokens.Haptic; ' + ', '.join(sorted({m['sound'] for m in R_.get('moments', []) if m['sound']})))
lay = t.get('layout', {})
check(lay.get('frame') == [390, 780] and all(v and v['measured'] is not None for v in lay.get('gaps', {}).values()) and t['leaf']['small'].get('bandFont') == 7.5 and t['leaf']['small'].get('dayFont') == 14,
      'layout tokens: frame 390 × 780, every named gap measured, small leaf type 7.5 / 14 pt')

# 7. The worlds
W = gen_worlds.load()
gaps = gen_worlds.schema_gaps(W)
n_fields = len(generate.WORLDS_EMITTED['fields'])
check(not gaps, 'worlds: every field is present at every stop (%d fields × %d stops)%s' % (n_fields, sum(len(x['stops']) for x in W['worlds'].values()), ''.join('\n     ' + g for g in gaps)))
diff, compared, alone = gen_worlds.stone0_differences(W, t)
pins = W['worlds']['stone']['stops'][0]['pins']
check(not diff and len(compared) > 150, 'worlds: stone at fullness 0 equals design/tokens.json: %d values compared (%d fields, the light, the floor, %d plate finals), %d differ%s' % (
    len(compared), len([c for c in compared if not c.startswith('derived.')]) - 2, len([c for c in compared if c.startswith('derived.')]), len(diff),
    ''.join('\n     %s: worlds.json %s, tokens.json %s (%s)' % d for d in diff)))
print('     not in tokens.json, so not compared: %s (the sand floor\'s specks: a literal of the composite GLSL, not drawn on stone\'s clay floor)' % ', '.join(alone))
print('     kept at today\'s value where the sketch\'s Erik differs (%d): %s' % (len(pins), '; '.join('%s sketch %s today %s' % (p['field'], p['sketch'], p['today']) for p in pins)))
# The owner's own palette for today's world fails the sketch's distance rule. His call: not fixed here, not hidden.
KNOWN_ITEMS = {('stone', 0.0, 'distinct'): 'today\'s own palette (Erik); mark calibration is open, ledger T72#1'}
for wid in W['worlds']:
    for f_ in (0.0, 0.5, 1.0):
        rows = gen_worlds.contrast(W, t, wid, f_)
        for kind, label in (('text', 'body text on every plate state ≥ 4.5'), ('detail', 'detail text (fg3) on the resting plate ≥ 3'), ('mark', 'marks on plates ≥ 3'), ('distinct', 'the six marks ≥ 0.07 apart (OKLab)')):
            mine = [r for r in rows if r[3] == kind]
            bad = [r for r in mine if r[1] < r[2]]
            low = min(mine, key=lambda r: r[1] / r[2])
            fmt = '%.3f' if kind == 'distinct' else '%.2f'
            what = 'worlds: %s at %s: %s (%d pairs, lowest %s: %s)%s' % (wid, generate.f(f_), label, len(mine), fmt % low[1], low[0], ''.join(('\n     offender: %s = ' + fmt + ' < %s') % (r[0], r[1], generate.f(r[2])) for r in bad))
            if (wid, f_, kind) in KNOWN_ITEMS:
                known(not bad, what, KNOWN_ITEMS[(wid, f_, kind)])
            else:
                check(not bad, what)
        q = min((r for r in rows if r[3] == 'info'), key=lambda r: r[1])
        print('     info %s at %s: quiet mark on its plate, lowest %.2f (%s)' % (wid, generate.f(f_), q[1], q[0].split(' (')[0]))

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
        (d / 'Worlds.swift').write_text(gen_worlds.SWIFT.read_text(encoding='utf-8'))
        (d / 'main.swift').write_text('''import Foundation
var bad = 0, n = 0
let areas: [String: RGBA] = Dictionary(uniqueKeysWithValues: Tokens.AreaKey.allCases.map { ($0.rawValue, Tokens.areaColor($0)) })
let fns: [String: (RGBA) -> RGBA] = Dictionary(uniqueKeysWithValues: Tokens.Role.allCases.map { r in (r.key, { (a: RGBA) in r.apply(a) }) })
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
// the light's clock: uT at time 0 is the offset; a second of thinking (eased) runs the clock slower than a second at rest
var tt = 0.0, tk = 1.0; for _ in 0..<60 { Tokens.Background.Time.step(time: &tt, rate: &tk, dt: 1.0 / 60, think: 1) }
let bgOK = Tokens.Background.lightT(0) == 14 && tt < 1 && tt > 0.08 && Tokens.Background.quality.count == 4 && Tokens.Background.uniformSource.count >= 18
let rowOK = Tokens.Surfaces.row.ground == .role(.plateGround) && Tokens.Surfaces.rowQuiet.shadows.first?.spread == 1.25 && Tokens.Marks.states["done"]?.isEmpty == false && Tokens.Surfaces.leaf.shadows.count == 3
// the stage: the ring, the lyric's steps and the hint's breath, the sound gate and its moments
let ring = Tokens.Marks.Ring.diameter == __RING_D__ && Tokens.Marks.Ring.stroke == __RING_S__ && Tokens.Marks.Ring.color.count == 6 && Tokens.Marks.Ring.slotColor.count == 8
let lyric = Tokens.Stage.lyricOpacity(distance: 1) == __STEP1__ && Tokens.Stage.lyricOpacity(distance: 40) == __FLOOR__ && Tokens.Stage.Hint.minOpacity < Tokens.Stage.Hint.maxOpacity && Tokens.Stage.Hint.period == __PERIOD__ && Tokens.Stage.Hint.text == "__HINT__"
let R = Tokens.Sound.Rules.self
let gate = R.skip(soundOn: true, micOn: true, unlocked: true, sinceLastSame: 10) == .speech && R.skip(soundOn: true, micOn: false, unlocked: true, sinceLastSame: 10) == nil
  && R.skip(soundOn: true, micOn: false, unlocked: true, sinceLastSame: 0.1) == .repeatedSoon && R.skip(soundOn: true, micOn: false, unlocked: false, sinceLastSame: 10) == .locked && R.skip(soundOn: false, micOn: false, unlocked: true, sinceLastSame: 10) == .muted
  && R.isNight(hour: 23.5) && R.isNight(hour: 4.9) && !R.isNight(hour: 12) && R.neverWhileMic
let sounds = Tokens.Sound.voices.count == 5 && Tokens.Sound.voices.values.allSatisfy { $0.nodes.indices.contains($0.output) && $0.length > 0.05 } && Tokens.Sound.moments.contains { $0.sound == "held" && $0.nightSound == "tick" && !$0.haptic.isEmpty }
// the worlds: stone(0) is today's Tokens, value for value; then every colour at five fullness values, for the Python to compare
let s0 = World.stone(0), TP = Tokens.Palette.self, TB = Tokens.Background.self
func stoneParity() -> (off: [String], roles: Int) {
var off: [String] = []
func eq(_ a: RGBA, _ b: RGBA, _ name: String) { if a != b { off.append(name) } }
eq(s0.palette.ink, TP.ink, "ink"); eq(s0.palette.surface, TP.surface, "surface"); eq(s0.palette.surface2, TP.surface2, "surface2"); eq(s0.palette.surface3, TP.surface3, "surface3")
eq(s0.palette.fg, TP.fg, "fg"); eq(s0.palette.fg2, TP.fg2, "fg2"); eq(s0.palette.fg3, TP.fg3, "fg3"); eq(s0.palette.fg4, TP.fg4, "fg4"); eq(s0.palette.accent, TP.accent, "accent")
eq(s0.palette.control, TP.kilCtl, "control"); eq(s0.palette.line, TP.line, "line"); eq(s0.palette.line2, TP.line2, "line2"); eq(s0.palette.scrim, TP.scrim, "scrim"); eq(s0.palette.stageVeil, TP.stageVeil, "stageVeil")
eq(s0.room.top, TB.Colors.top, "room.top"); eq(s0.room.mid, TB.Colors.mid, "room.mid"); eq(s0.room.deep, TB.Colors.deep, "room.deep"); eq(s0.room.light, TB.Colors.light, "room.light"); eq(s0.room.glow, TB.Colors.glow, "room.glow")
eq(s0.material.highlight, TP.kilRimLight, "highlight"); eq(s0.material.shade, TP.kilShadowInk, "shade"); eq(s0.material.rim, Tokens.Shadow.lift[0].color, "rim")
eq(s0.cream.top, TP.kilCreamHi, "cream.top"); eq(s0.cream.bottom, TP.kilLeafBottom, "cream.bottom"); eq(s0.cream.mid, TP.kilCream, "cream.mid"); eq(s0.cream.low, TP.kilCreamLo, "cream.low")
eq(s0.cream.menuChosen, TP.kilMenuChosen, "menuChosen"); eq(s0.cream.menuHead, TP.kilMenuHead, "menuHead"); eq(s0.cream.menuHeadText, TP.kilMenuHeadText, "menuHeadText")
// the box mixes are computed (as Tokens.Derive computes): the same 8-bit colour as the browser's literal in Tokens.Surfaces
func eq8(_ a: RGBA, _ b: RGBA, _ name: String) { if a.bytes != b.bytes || a.a != b.a { off.append(name) } }
eq8(s0.stackGround, Tokens.Surfaces.group.ground!.resolve(TP.fg), "stackGround"); eq8(s0.workBack, Tokens.Surfaces.workBack.ground!.resolve(TP.fg), "workBack"); eq8(s0.stripBox, Tokens.Surfaces.stripBox.ground!.resolve(TP.fg), "stripBox")
eq8(s0.stackLayer1, Tokens.Surfaces.group.shadows[0].paint.resolve(TP.fg), "stackLayer1"); eq8(s0.stackLayer2, Tokens.Surfaces.group.shadows[1].paint.resolve(TP.fg), "stackLayer2")
eq(s0.plates.quietRim, Tokens.Surfaces.rowQuiet.shadows[0].paint.resolve(TP.fg), "quietRim"); eq(s0.plates.dayBarWindow, Tokens.Surfaces.stripWindow.ground!.resolve(TP.fg), "dayBarWindow")
var roles = 0
for a in Tokens.AreaKey.allCases {
  eq(s0.marks[a], Tokens.areaColor(a), "marks.\\(a.rawValue)")
  for r in Tokens.Role.allCases { roles += 1; eq(s0.derive(r, area: a), r.apply(Tokens.areaColor(a)), "\\(r.key).\\(a.rawValue)"); eq(s0.resolve(.role(r), area: Tokens.areaColor(a)), Paint.role(r).resolve(Tokens.areaColor(a)), "resolve \\(r.key)") }
}
// repaint: nothing changes in stone(0); in water today's surface, shadow ink and accent become water's, the clay's white shine stays
for c in Array(Tokens.derivedCheck.values) + s0.colors.map({ $0.value }) + [RGBA(8, 4, 14, 0.45), RGBA(255, 240, 228, 0.067), RGBA(255, 253, 248, 0.5)] { eq(s0.repaint(c), c, "repaint"); eq(s0.repaintBot(c), c, "repaintBot") }
return (off, roles) }
let (off, roles) = stoneParity()
let w1 = World.water(1), shine = RGBA(255, 253, 248, 0.5)
let painted = w1.repaint(TP.surface) == w1.palette.surface && w1.repaint(RGBA(8, 4, 14, 0.45)).bytes == w1.material.shade.bytes && w1.repaint(RGBA(8, 4, 14, 0.45)).a == 0.45
  && w1.repaint(TP.accent) == w1.palette.accent && w1.repaintBot(TP.accent) == w1.bot.body && w1.repaint(shine) == shine && w1.resolve(.fixed(TP.fg), area: TP.fg) == w1.palette.fg
let lightOK = Float(s0.light.swell) == TB.swell && Float(s0.light.scale) == TB.scale && s0.light.speed == TB.speed && s0.light.lightT(3) == TB.lightT(3) && s0.light.warm == Double(TB.Composite.warmDefault)
  && s0.light.function == .seafloor && s0.light.floor.material == TB.Composite.defaultMaterial && w1.light.function == .curved && World.water(0.3).light.function == .curved && World.stone(0.7).light.function == .seafloor
let ends = WorldID.allCases.allSatisfy { id in let s = World.stops(id); return s.first!.at == 0 && s.last!.at == 1 && World.world(id, fullness: -1) == s.first!.world && World.world(id, fullness: 2) == s.last!.world && s.allSatisfy { World.world(id, fullness: $0.at) == $0.world } }
let worldsOK = off.isEmpty && roles == 90 && painted && lightOK && ends
for id in WorldID.allCases { for f in [0, 0.25, 0.5, 0.75, 1.0] { let w = World.world(id, fullness: f)
  var all = w.colors; for k in [("stackGround", w.stackGround), ("stackLayer1", w.stackLayer1), ("stackLayer2", w.stackLayer2), ("workBack", w.workBack), ("stripBox", w.stripBox)] { all.append((name: k.0, value: k.1)) }
  for a in Tokens.AreaKey.allCases { for r in Tokens.Role.allCases { all.append((name: "\\(r.key).\\(a.rawValue)", value: w.derive(r, area: a))) } }
  print("W \\(id.rawValue) \\(f) " + all.map { "\\($0.name)=\\($0.value.r),\\($0.value.g),\\($0.value.b),\\($0.value.a)" }.joined(separator: ";") + ";swell=\\(w.light.swell);scale=\\(w.light.scale);speed=\\(w.light.speed);warm=\\(w.light.warm)") } }
print("worlds: stone(0) = Tokens \\(off.isEmpty) \\(off.prefix(8)), \\(roles) derived, repaint \\(painted), light \\(lightOK), stops and clamping \\(ends)")
print("stage: ring \\(ring), lyric and hint \\(lyric), sound gate \\(gate), voices and moments \\(sounds)")
print("background \\(bgOK); surfaces \\(rowOK); derived \\(n) checked, \\(bad) off; apple example \\(doc); pop spring = Spring(duration:bounce:) \\(same); pop settles in \\(Int(t * 1000)) ms")
exit(bad == 0 && n > 40 && doc && same && rowOK && bgOK && ring && lyric && gate && sounds && worldsOK ? 0 : 1)
''')
        main_ = (d / 'main.swift').read_text()
        stg = t.get('stage', {})
        steps = {x['distance']: x['opacity'] for x in stg.get('text', {}).get('steps', [])}
        for k, v in (('__RING_D__', stg['ring']['diameter']), ('__RING_S__', stg['ring']['stroke']), ('__STEP1__', steps[1]), ('__FLOOR__', steps[max(steps)]), ('__PERIOD__', stg['hint']['animation']['duration']), ('__HINT__', stg['hint']['text'])):
            main_ = main_.replace(k, str(v))
        (d / 'main.swift').write_text(main_)
        r = subprocess.run([swiftc, '-swift-version', '6', str(d / 'Stub.swift'), str(d / 'Tokens.swift'), str(d / 'Worlds.swift'), str(d / 'main.swift'), '-o', str(d / 'chk')], capture_output=True, text=True)
        check(r.returncode == 0, 'Tokens.swift and Worlds.swift compile with Swift 6 (strict concurrency) against the stand-in' + ('' if r.returncode == 0 else ':\n' + r.stderr[-2000:]))
        if r.returncode == 0:
            r = subprocess.run([str(d / 'chk')], capture_output=True, text=True)
            lines = r.stdout.strip().split('\n')
            check(r.returncode == 0, 'Swift RGBA.mix reproduces the browser table; springs match; World.stone(0) equals Tokens: ' + '\n'.join(x for x in lines if not x.startswith('W ')))
            # the Swift's worlds against the Python the contrast was measured with: every colour within 1/255
            worst, count, far = 0.0, 0, []
            for line in (x for x in lines if x.startswith('W ')):
                _, wid, f_, body = line.split(' ', 3)
                x = gen_worlds.at(W, wid, float(f_))
                dv = gen_worlds.derived(W, t, x)
                py = {'%s.%s' % (g, k): v for g in [s_[0] for s_ in gen_worlds.SCHEMA] for k, v in x[g].items()}
                py.update({k: v for k, v in dv.items() if not isinstance(v, dict)})
                py.update({'%s.%s' % (role, a): c for role, v in dv.items() if isinstance(v, dict) for a, c in v.items()})
                for item in body.split(';'):
                    name, val = item.split('=')
                    if name in x['uniforms']:
                        e = abs(float(val) - x['uniforms'][name]) * 255
                    else:
                        e = max(abs(a_ - b_) for a_, b_ in zip([float(v) for v in val.split(',')], py[name])) * 255
                    count += 1
                    worst = max(worst, e)
                    if e > 1:
                        far.append('%s %s %s' % (wid, f_, name))
            check(count > 1000 and not far, 'worlds: Swift World.world(_:fullness:) and the Python agree at 0, 0.25, 0.5, 0.75, 1 (%d values, worst %.4f/255)%s' % (count, worst, ''.join('\n     ' + x for x in far[:12])))
else:
    print('skip  Swift: swiftc not found')

print(('\n%d failed' % len(FAILS) if FAILS else '\nall passed') + ('; %d known item%s, shown above as KNOWN (the owner\'s call)' % (len(KNOWN), '' if len(KNOWN) == 1 else 's') if KNOWN else ''))
sys.exit(1 if FAILS else 0)
