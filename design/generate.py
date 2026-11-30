#!/usr/bin/env python3
"""Generate platform token files from design/tokens.json (the single source of truth).

    python3 design/generate.py            writes the files below
    python3 design/generate.py --check    exits 1 if any generated file is out of date

Outputs:
    ios/Offload/Offload/Generated/Tokens.swift   SwiftUI: colours (sRGB, P3 noted), fonts, radii, spacing, shadows,
                                                 springs (exact physical parameters), state → style recipes
    ios/Offload/Offload/Generated/Worlds.swift   the worlds (design/worlds.json, design/gen_worlds.py): World, WorldID, the
                                                 stops, World.world(_:fullness:); pure values, Tokens.* untouched
    design/generated/tokens.css                  the same tokens as CSS custom properties (--o-*), not wired in
    design/generated/tokens.js                   the same tokens as an ES module object, not wired in

Spring maths (core.js springOf, confirmed against Apple's Spring documentation, see docs/design_spec.md §Motion):
    mass m = 1, stiffness k = (2π / duration)², damping c = 4π (1 − bounce) / duration
    SwiftUI: Spring(duration: d, bounce: b) has exactly these mass/stiffness/damping (Apple's example:
    Spring(duration: 0.5, bounce: 0.3) → (1.0, 157.9, 17.6)); equivalently
    Spring(mass: 1, stiffness: k, damping: c) or Animation.interpolatingSpring(mass: 1, stiffness: k, damping: c).
    dampingFraction ζ = c / (2 √(k m)) = 1 − b; response = 2π / √(k / m) = d.

Stdlib only. Deterministic: same tokens.json → byte-identical output.
"""
import json
import math
import re
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOKENS = ROOT / 'design' / 'tokens.json'
SWIFT = ROOT / 'ios' / 'Offload' / 'Offload' / 'Generated' / 'Tokens.swift'
CSS = ROOT / 'design' / 'generated' / 'tokens.css'
JS = ROOT / 'design' / 'generated' / 'tokens.js'
EMIT = ROOT / 'design' / 'generated' / 'emitted.json'  # what Tokens.swift carries per part (for completeness.py)

# CSS font weight → (nearest SwiftUI Font.Weight, UIFont.Weight raw value by piecewise-linear interpolation between
# Apple's named weights). SF Pro is a variable font, so the raw value is honoured; the named one is the fallback.
UI_WEIGHTS = [(100, -0.8, 'ultraLight'), (200, -0.6, 'thin'), (300, -0.4, 'light'), (400, 0.0, 'regular'), (500, 0.23, 'medium'),
              (600, 0.3, 'semibold'), (700, 0.4, 'bold'), (800, 0.56, 'heavy'), (900, 0.62, 'black')]


def ui_weight(w):
    for (a, ra, _), (b, rb, _) in zip(UI_WEIGHTS, UI_WEIGHTS[1:]):
        if a <= w <= b:
            return round(ra + (rb - ra) * (w - a) / (b - a), 4)
    return UI_WEIGHTS[-1][1]


def named_weight(w):
    return min(UI_WEIGHTS, key=lambda x: (abs(x[0] - w), -x[0]))[2]


def ident(s):
    out, up = '', False
    for ch in s:
        if ch.isalnum():
            out += ch.upper() if up and out else ch
            up = False
        else:
            up = True
    out = out if not out[0].isdigit() else '_' + out
    return '`%s`' % out if out in SWIFT_KEYWORDS else out


SWIFT_KEYWORDS = {'is', 'in', 'as', 'do', 'if', 'for', 'var', 'let', 'case', 'default', 'func', 'init', 'self', 'Type', 'repeat', 'return', 'where', 'while', 'switch', 'struct', 'enum', 'class', 'protocol', 'static', 'import', 'operator', 'true', 'false', 'nil', 'try', 'throw', 'super', 'extension', 'subscript', 'deinit', 'break', 'continue', 'fallthrough', 'guard', 'defer', 'else', 'catch', 'rethrows', 'throws', 'inout', 'internal', 'private', 'public', 'fileprivate', 'open', 'any', 'some'}


def f(x, nd=4):
    v = round(float(x), nd)
    return ('%.*f' % (nd, v)).rstrip('0').rstrip('.') if v != int(v) else '%d' % v


def oklab_from_srgb8(c):
    lin = lambda v: v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(x / 255) for x in c[:3])
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (math.copysign(abs(v) ** (1 / 3), v) for v in (l, m, s))
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def srgb8_from_oklab(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    bb = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    enc = lambda v: 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055
    return [max(0, min(255, round(enc(max(0.0, v)) * 255))) for v in (r, g, bb)]


def mix(c1, c2, p1):
    """CSS color-mix(in oklab, c1 p1, c2), opaque colours."""
    a, b = oklab_from_srgb8(c1), oklab_from_srgb8(c2)
    return srgb8_from_oklab(*[x * p1 + y * (1 - p1) for x, y in zip(a, b)])


def hex8(c):
    return '#%02x%02x%02x' % tuple(c[:3])


def load():
    return json.loads(TOKENS.read_text(encoding='utf-8'))


def swift(t):
    L = []
    w = L.append
    w('// Generated by design/generate.py from design/tokens.json. Do not edit: change the prototype, re-extract, regenerate.')
    w('// Source build: %s (%s).' % (t['source']['build'], t['source'].get('stamp') or 'no stamp'))
    w('// Colour space: every value is authored in sRGB and declared as sRGB, so it renders the same on a P3 screen as in the')
    w('// prototype. The P3 numbers in the comments are the same colour in Display P3 (for an asset catalog), never a re-reading.')
    w('// Units: points. 1 prototype CSS px = 1 pt.')
    w('')
    w('import SwiftUI')
    w('')
    w('enum Tokens {')
    # ---- colours
    w('    /// Palette tokens (themes/kil.js, resolved by the browser).')
    w('    enum Palette {')
    for k in sorted(t['color']['tokens']):
        v = t['color']['tokens'][k]
        c = v.get('srgb8')
        if not c:
            continue
        p3 = v.get('p3') or [0, 0, 0]
        w('        /// %s · sRGB %s · P3 %s' % (v['css'], hex8(c), ', '.join(f(x) for x in p3)))
        w('        static let %s = RGBA(%d, %d, %d, %s)' % (ident(k), c[0], c[1], c[2], f(c[3] if len(c) > 3 else 1, 3)))
    w('    }')
    w('')
    w('    /// An area gives a thing its mark shape and colour (OLI.AREAS → kil.js tag-*).')
    w('    enum AreaKey: String, CaseIterable, Sendable { %s }' % '; '.join('case %s' % ident(a) for a in sorted(t['color']['areaSlot'])))
    w('    static func areaColor(_ a: AreaKey) -> RGBA {')
    w('        switch a {')
    for a, slot in sorted(t['color']['areaSlot'].items()):
        w('        case .%s: return Palette.%s' % (ident(a), ident('tag-' + slot)))
    w('        }')
    w('    }')
    w('    static let areaName: [AreaKey: String] = [%s]' % ', '.join('.%s: "%s"' % (ident(a), n) for a, n in sorted(t['color']['areaName'].items())))
    w('')
    # ---- derived: recipes as data, never per-case constants
    w('    /// State → colour. One recipe per role; the area (or a palette token) goes in, the colour comes out.')
    w('    /// Mixing is CSS color-mix in OKLab, the same maths the prototype uses (RGBA.mix). The table in DerivedCheck')
    w('    /// holds the browser\'s own result for every area, for a unit test of the native mix.')
    w('    enum Derive {')
    base = {'surface': 'Palette.surface', 'fg': 'Palette.fg', 'fg3': 'Palette.fg3', 'ink': 'Palette.ink', '#ffffff': 'RGBA(255, 255, 255, 1)', '#2a1f2c': 'RGBA(42, 31, 44, 1)'}
    import re
    for role in sorted(t['color']['derivedRecipes']):
        r = t['color']['derivedRecipes'][role]
        expr = r

        def conv(s):
            s = s.strip()
            m = re.match(r'color-mix\(in (oklab|srgb), (.*)\)$', s)
            if not m:
                if s == '{area}':
                    return 'area'
                if s == 'transparent':
                    return 'RGBA(0, 0, 0, 0)'
                k = s.strip('{}')
                return base.get(k, base.get(s, s))
            space, inner, depth, parts, cur = m.group(1), m.group(2), 0, [], ''
            fn = 'mix' if space == 'oklab' else 'mixSRGB'
            for ch in inner:
                depth += ch == '('
                depth -= ch == ')'
                if ch == ',' and depth == 0:
                    parts.append(cur)
                    cur = ''
                else:
                    cur += ch
            parts.append(cur)
            a, b = parts[0].strip(), parts[1].strip()
            am = re.match(r'(.*) (\d+)%$', a)
            bm = re.match(r'(.*) (\d+)%$', b)
            if am:
                return '%s.%s(%s, %s)' % (conv(am.group(1)), fn, conv(b), f(int(am.group(2)) / 100))
            return '%s.%s(%s, %s)' % (conv(b if not bm else bm.group(1)), fn, conv(a), f(int(bm.group(2)) / 100))
        w('        /// %s' % expr)
        w('        static func %s(_ area: RGBA) -> RGBA { %s }' % (ident(role), conv(expr)))
    w('    }')
    w('')
    w('    /// The browser\'s resolution of each recipe for each area (sRGB 8-bit), for tests of Derive.')
    w('    static let derivedCheck: [String: RGBA] = [')
    for k in sorted(t['color']['derived']):
        c = t['color']['derived'][k]['srgb8']
        w('        "%s": RGBA(%d, %d, %d, %s),' % (k, c[0], c[1], c[2], f(c[3], 3)))
    w('    ]')
    w('')
    # ---- type
    ty = t['type']
    w('    /// Type. One family role: SF Pro Rounded (the prototype asks for ui-rounded first). Two sizes on rows (body, small).')
    w('    enum TypeScale {')
    for k in sorted(ty['sizes']):
        w('        static let %s: CGFloat = %s' % (ident(k), f(ty['sizes'][k])))
    w('        static let displayTrackingEm: CGFloat = %s' % f(ty['trackDisplayEm']))
    w('        static let rootTrackingEm: CGFloat = %s' % f(ty['rootTrackingEm']))
    w('    }')
    w('    /// Measured text roles: size, CSS weight, line height and tracking in points (computed styles of the prototype).')
    w('    struct TextRole: Sendable { let size: CGFloat; let cssWeight: Int; let lineHeight: CGFloat?; let tracking: CGFloat')
    w('        /// The variable-font weight (UIFont.Weight raw value), interpolated between Apple\'s named weights.')
    w('        var uiWeight: CGFloat { Tokens.uiWeight(cssWeight) }')
    w('        var font: Font { Tokens.font(size: size, cssWeight: cssWeight) } }')
    w('    enum Text {')
    for k in sorted(ty['roles']):
        r = ty['roles'][k]
        if not r:
            continue
        w('        static let %s = TextRole(size: %s, cssWeight: %d, lineHeight: %s, tracking: %s)' % (ident(k), f(r['px']), r['weight'], 'nil' if r['lineHeightPx'] is None else f(r['lineHeightPx']), f(r['trackingPx'])))
    w('    }')
    w('    static func uiWeight(_ css: Int) -> CGFloat {')
    w('        let table: [(Int, CGFloat)] = [%s]' % ', '.join('(%d, %s)' % (a, f(r)) for a, r, _ in UI_WEIGHTS))
    w('        for (lo, hi) in zip(table, table.dropFirst()) where css >= lo.0 && css <= hi.0 {')
    w('            return lo.1 + (hi.1 - lo.1) * CGFloat(css - lo.0) / CGFloat(hi.0 - lo.0) }')
    w('        return table.last!.1')
    w('    }')
    w('    /// Nearest named weight, for places that only take Font.Weight.')
    w('    static func namedWeight(_ css: Int) -> Font.Weight {')
    w('        switch css { case ..<450: return .regular; case ..<550: return .medium; case ..<650: return .semibold; case ..<750: return .bold; case ..<850: return .heavy; default: return .black }')
    w('    }')
    w('    static func font(size: CGFloat, cssWeight: Int) -> Font { .system(size: size, weight: namedWeight(cssWeight), design: .rounded) }')
    w('')
    # ---- space, radius, hit, z, blur, opacity
    sp = t['space']
    w('    enum Space {')
    w('        static let u: CGFloat = %s' % f(sp['u']))
    w('        static let gutter: CGFloat = %s' % f(sp['gutter']))
    w('        static let scale: [CGFloat] = [%s]' % ', '.join(f(x) for x in sp['scale']))
    w('        static let pop: [CGFloat] = [%s]' % ', '.join(f(x) for x in sp['popScale']))
    w('    }')
    for name, key in (('Radius', 'radius'), ('Hit', 'hit'), ('Layer', 'z')):
        w('    enum %s {' % name)
        for k in sorted(t[key]):
            v = t[key][k]
            if isinstance(v, (int, float)) and not isinstance(v, bool):
                w('        static let %s: CGFloat = %s' % (ident(k), f(v)))
            elif isinstance(v, list) and all(isinstance(x, (int, float)) for x in v):
                w('        static let %s = CGSize(width: %s, height: %s)' % (ident(k), f(v[0]), f(v[1])))
        w('    }')
    # ---- layout: the phone frame and the named gaps (design/layout.js), by component
    lay = t['layout']
    w('    /// The prototype\'s phone frame (the Gallery canvas and the goldens) and the header\'s fixed share of the height.')
    w('    enum Layout {')
    w('        static let frame = CGSize(width: %s, height: %s)' % (f(lay['frame'][0]), f(lay['frame'][1])))
    w('        static let headerTopShare: CGFloat = %s' % f(lay['headerTopShare']))
    w('    }')
    w('    /// Named gaps, each named by the two things it separates (measured on the rendered prototype; the CSS value where')
    w('    /// the CSS sets it). y: space below a, above b; x: space after a, before b; inset: from the container edge. Negative: overlap.')
    w('    enum Gap {')
    comps = {}
    for k in sorted(lay['gaps']):
        g = lay['gaps'][k]
        if g is None:
            continue
        c, n = k.split('.', 1)
        comps.setdefault(c, []).append((n, g))
    for c in sorted(comps):
        w('        enum %s {' % (c[0].upper() + c[1:]))
        for n, g in comps[c]:
            v = g['set'] if g['set'] is not None else g['measured']
            w('            static let %s: CGFloat = %s  // %s %s; %s' % (ident(n), f(v), g['axis'], 'set by ' + g['by'] if g['set'] is not None else 'measured', ('%s → %s' % (g['a'], g['b']))[:110]))
        w('        }')
    w('    }')
    w('    enum Blur {')
    for k in sorted(t['blur']):
        if isinstance(t['blur'][k], (int, float)):
            w('        static let %s: CGFloat = %s' % (ident(k), f(t['blur'][k])))
    w('    }')
    w('')
    # ---- shadows
    w('    /// Shadow layers as the prototype writes them. CSS blur B ≈ SwiftUI shadow radius B / 2 (σ); spread has no SwiftUI')
    w('    /// parameter: draw the shape grown (or shrunk, negative) by `spread` under the content. Verify with design/compare.py.')
    w('    struct ShadowLayer: Sendable { let inset: Bool; let x: CGFloat; let y: CGFloat; let blur: CGFloat; let spread: CGFloat; let color: RGBA }')
    w('    enum Shadow {')
    res = t['color']['resolved']
    for k in sorted(k for k in t['shadow'] if isinstance(t['shadow'][k], list)):
        layers = []
        for s in t['shadow'][k]:
            c = (res.get(s['color']) or {}).get('srgb8') or [0, 0, 0, 1]
            layers.append('ShadowLayer(inset: %s, x: %s, y: %s, blur: %s, spread: %s, color: RGBA(%d, %d, %d, %s))' % ('true' if s['inset'] else 'false', f(s['x']), f(s['y']), f(s['blur']), f(s['spread']), c[0], c[1], c[2], f(c[3], 3)))
        w('        static let %s: [ShadowLayer] = [%s]' % (ident(k), ', '.join(layers)))
    w('    }')
    w('')
    # ---- motion
    mo = t['motion']
    w('    /// Springs: mass 1, stiffness (2π/d)², damping 4π(1−b)/d (core.js springOf) = SwiftUI Spring(duration:bounce:).')
    w('    /// `animation` keeps velocity when retargeted, as the prototype\'s channels do; use it for every motion in space or size.')
    w('    enum Motion {')
    for k in sorted(mo['springs']):
        s = mo['springs'][k]
        w('        /// %s: duration %s s, bounce %s → stiffness %s, damping %s, dampingFraction %s' % (k, f(s['duration']), f(s['bounce']), f(s['stiffness'], 3), f(s['damping'], 3), f(1 - s['bounce'])))
        w('        static let %s = Spring(mass: 1, stiffness: %s, damping: %s)' % (ident(k), f(s['stiffness']), f(s['damping'])))
    w('        static func animation(_ s: Spring) -> Animation { .spring(s) }')
    st = mo['stagger']
    w('        /// Stagger: item i starts min(cap, i × step) ms later; a gather runs farthest first at %s × that.' % f(st['gatherFactor']))
    w('        static func stagger(_ i: Int) -> Double { min(%s, Double(i) * %s * (%s * 2)) / 1000 }' % (f(st['capMs']), f(st['stepMs']), f(st['kilCharacterStagger'])))
    w('        static let gatherFactor = %s' % f(st['gatherFactor']))
    w('        static func dayLineDelay(row: Int) -> Double { min(%s, Double(row) * %s) / 1000 }' % (f(st['dayLineCapMs']), f(st['dayLineStepMs'])))
    w('        static let reducedMotionFade: Double = %s' % f(mo['fades']['reducedMotionFadeS']))
    p = mo['pop']
    w('        /// The pop is one progress p on the pop spring; every part reads its value from p (core.js apply).')
    w('        enum Pop {')
    for k in ('plateSkinFade', 'cloneFade', 'cardContentIn', 'talkIn'):
        w('            static let %s: ClosedRange<Double> = %s...%s' % (k, f(p[k][0]), f(p[k][1])))
    w('            /// ramp(p, a, b): 0 below a, 1 above b, linear between.')
    w('            static func ramp(_ p: Double, _ r: ClosedRange<Double>) -> Double { max(0, min(1, (p - r.lowerBound) / (r.upperBound - r.lowerBound))) }')
    w('        }')
    pp = mo['popPlace']
    w('        /// Where the pop sits (core.js placePop): at the source lifted by `lift`, never above `topMin`, raised only as far as')
    w('        /// card + cardToTalk + sentence + sayToMenu + room(tallest menu level) + menuToOr + orBox + bottomRoom need.')
    w('        enum PopPlace {')
    for k in ('lift', 'topMin', 'bottomRoom', 'cardToTalk', 'sayToMenu', 'menuToOr', 'orBox'):
        w('            static let %s: CGFloat = %s' % (k, f(pp[k])))
    w('            /// A menu level\'s room: its title row (sub-menus) and parts, each with the joint after it, less the last joint.')
    w('            static func menuRoom(parts: Int, titleRow: Bool) -> CGFloat { (titleRow ? %s : 0) + CGFloat(parts) * %s - %s }' % (f(pp['headPitch']), f(pp['partPitch']), f(pp['partGap'])))
    m = pp['measured']
    w('            /// Measured on the open pop, from the talk column\'s left edge: the sentence, the menu parts\' text, "ya da söyle".')
    w('            static let sayIndent: CGFloat = %s' % f(m['sayIndent']))
    w('            static let partTextInset: CGFloat = %s' % f(m['partTextInset']))
    w('            static let orIndent: CGFloat = %s' % f(m['orIndent']))
    w('            static let menuInset: CGFloat = %s' % f(m['menuInset']))
    w('            static let titleRowHeight: CGFloat = %s' % f(m['menuHead']))
    w('            static let partHeight: CGFloat = %s' % f(m['menuPart']))
    w('            static let partGap: CGFloat = %s' % f(pp['partGap']))
    w('        }')
    ms = mo['menuStep']
    w('        /// A sub-menu step: the height follows on `menu`; part i fades in on `%s` after delay(i), rising from `rise` pt (back: `riseBack`).' % ms['fade'])
    w('        enum MenuStep {')
    w('            static func delay(_ i: Int) -> Double { (%s + Double(i) * %s) / 1000 }' % (f(ms['delayMs']), f(ms['stepMs'])))
    w('            static let rise: CGFloat = %s' % f(ms['rise']))
    w('            static let riseBack: CGFloat = %s' % f(ms['riseBack']))
    w('        }')
    sk = mo['stackPieces']
    w('        /// A group\'s pieces on `%s`: spread from the title (its top + titleOffset) at spreadScale, gather back into it at gatherScale.' % sk['spring'])
    w('        enum StackPieces {')
    for k in ('spreadScale', 'gatherScale', 'titleOffset'):
        w('            static let %s: CGFloat = %s' % (k, f(sk[k])))
    w('        }')
    s2 = mo['strip']
    w('        enum Strip { static let cardPitch: CGFloat = %s; static let peekScale: CGFloat = %s; static let peekDim: CGFloat = %s; static let momentum: Double = %s; static let rubberBand: CGFloat = %s; static let barDays = %d }' % (f(s2['cardPitch']), f(s2['peekScale']), f(s2['peekDim']), f(s2['momentumS']), f(s2['rubberBand']), s2['barDays']))
    w('    }')
    w('')
    # ---- haptics
    w('    /// Haptics: contact moments only (OLI.HAPTICS). i = intensity, s = sharpness, at = ms offset.')
    w('    struct Tap: Sendable { let intensity: Float; let sharpness: Float; let at: Double }')
    w('    enum Haptic {')
    for k in sorted(t['haptics']['map']):
        taps = [x for x in t['haptics']['map'][k] if not x.get('sel')]
        if not taps:
            w('        static let %s: [Tap] = []  // UISelectionFeedbackGenerator' % ident(k))
        else:
            w('        static let %s: [Tap] = [%s]' % (ident(k), ', '.join('Tap(intensity: %s, sharpness: %s, at: %s)' % (f(x['i']), f(x['s']), f(x.get('at', 0) / 1000)) for x in taps)))
    w('    }')
    import gen_stage
    types, sound_body = gen_stage.sound_lines(t, sys.modules[__name__])
    for line in types:
        w(line)
    w('    /// Sounds: the prototype\'s own WAVs (peak levels), their synthesis graphs, when each plays and when it must not (design/extract_stage.js).')
    w('    enum Sound {')
    w('        %s' % ' '.join('static let %s = "sound_%s"; static let %sPeakDbfs: Double = %s;' % (k, k, k, f(v)) for k, v in sorted(t['sound']['peakDbfs'].items())))
    for line in sound_body:
        w(line)
    w('    }')
    for line in gen_stage.stage_lines(t, sys.modules[__name__]):
        w(line)
    background(t, w)
    w('}')
    w('')
    # ---- RGBA
    w('/// An sRGB colour with straight alpha, as the prototype resolves it, plus CSS color-mix in OKLab.')
    w('struct RGBA: Sendable, Equatable {')
    w('    let r: Double, g: Double, b: Double, a: Double')
    w('    init(_ r: Int, _ g: Int, _ b: Int, _ a: Double) { self.r = Double(r) / 255; self.g = Double(g) / 255; self.b = Double(b) / 255; self.a = a }')
    w('    init(unit r: Double, _ g: Double, _ b: Double, _ a: Double) { self.r = r; self.g = g; self.b = b; self.a = a }')
    w('    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }')
    w('    var bytes: [Int] { [r, g, b].map { Int(($0 * 255).rounded()) } }')
    w('    /// color-mix(in oklab, self p, other) (premultiplied by alpha, as CSS does).')
    w('    func mix(_ other: RGBA, _ p: Double) -> RGBA {')
    w('        let a1 = a * p, a2 = other.a * (1 - p), a = a1 + a2')
    w('        guard a > 0 else { return RGBA(unit: 0, 0, 0, 0) }')
    w('        let x = oklab, y = other.oklab')
    w('        let L = (x.0 * a1 + y.0 * a2) / a, A = (x.1 * a1 + y.1 * a2) / a, B = (x.2 * a1 + y.2 * a2) / a')
    w('        return RGBA.fromOklab(L, A, B, a)')
    w('    }')
    w('    /// color-mix(in srgb, self p, other) (premultiplied by alpha, as CSS does).')
    w('    func mixSRGB(_ other: RGBA, _ p: Double) -> RGBA {')
    w('        let a1 = a * p, a2 = other.a * (1 - p), a = a1 + a2')
    w('        guard a > 0 else { return RGBA(unit: 0, 0, 0, 0) }')
    w('        return RGBA(unit: (r * a1 + other.r * a2) / a, (g * a1 + other.g * a2) / a, (b * a1 + other.b * a2) / a, a)')
    w('    }')
    w('    var oklab: (Double, Double, Double) {')
    w('        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }')
    w('        let R = lin(r), G = lin(g), B = lin(b)')
    w('        let l = cbrt(0.4122214708 * R + 0.5363325363 * G + 0.0514459929 * B)')
    w('        let m = cbrt(0.2119034982 * R + 0.6806995451 * G + 0.1073969566 * B)')
    w('        let s = cbrt(0.0883024619 * R + 0.2817188376 * G + 0.6299787005 * B)')
    w('        return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)')
    w('    }')
    w('    static func fromOklab(_ L: Double, _ A: Double, _ B: Double, _ alpha: Double) -> RGBA {')
    w('        let l = pow(L + 0.3963377774 * A + 0.2158037573 * B, 3), m = pow(L - 0.1055613458 * A - 0.0638541728 * B, 3), s = pow(L - 0.0894841775 * A - 1.2914855480 * B, 3)')
    w('        func enc(_ v: Double) -> Double { let c = max(0, v); return min(1, c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1 / 2.4) - 0.055) }')
    w('        return RGBA(unit: enc(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s), enc(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s), enc(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s), alpha)')
    w('    }')
    w('}')
    w('')
    # ---- integrator: the prototype's own stepping, for custom drivers (pop progress, strip position, day line)
    ig = mo['integrator']
    w('/// The prototype\'s spring channel, for drivers SwiftUI does not animate for us (the pop\'s progress p, the strip\'s shared')
    w('/// position, a drag released with velocity): semi-implicit Euler at %s s sub-steps, frame dt capped at %s s.' % (f(ig['subStepS'], 6), f(ig['maxFrameS'])))
    w('struct SpringChannel: Sendable {')
    w('    var value: Double, velocity: Double = 0, target: Double')
    w('    let stiffness: Double, damping: Double')
    w('    init(_ s: Spring, value: Double) { self.value = value; self.target = value; stiffness = s.stiffness; damping = s.damping }')
    w('    /// A new target keeps value and velocity (the prototype\'s retargeting rule: interruptible, never restarting).')
    w('    mutating func step(_ dt: Double) {')
    w('        var t = min(%s, max(0, dt))' % f(ig['maxFrameS']))
    w('        while t > 1e-6 { let h = min(%s, t); let a = -stiffness * (value - target) - damping * velocity; velocity += a * h; value += velocity * h; t -= h }' % f(ig['subStepS'], 8))
    w('    }')
    w('    func isResting(_ eps: Double = 0.0015) -> Bool { abs(value - target) < eps && abs(velocity) < 0.01 }')
    w('}')
    import gen_surfaces
    text, emitted, gaps = gen_surfaces.emit(t, sys.modules[__name__])
    if gaps:
        sys.exit('generate: cannot express as tokens:\n  ' + '\n  '.join(gaps))
    EMITTED.update(emitted)
    return '\n'.join(L) + '\n' + text


EMITTED = {}
WORLDS_EMITTED = {}  # what Worlds.swift carries (fields, repaint table), for completeness.py

# What feeds each uniform of the two light passes (GLSL name → the Tokens.Background member that sets it, or the rule
# for a per-frame input). design/completeness.py checks every uniform the GLSL declares is here and that the member exists.
UNIFORM_SOURCE = {
    'uRes': 'Passes.lightRes', 'uOrig': 'Span.origin', 'uSpan': 'Span.span', 'uT': 'lightT', 'uSw': 'swell', 'uSc': 'scale',
    'uListen': 'Listen', 'uThink': 'Think', 'uSet': 'Settle', 'uL': 'Encoding', 'uTile': 'Tile',
    'uMat': 'Composite.material', 'uWarm': 'Composite.warmDefault', 'cTop': 'Colors.top', 'cMid': 'Colors.mid', 'cDeep': 'Colors.deep',
    'cLight0': 'Colors.light', 'cGlow': 'Colors.glow',
}
UNIFORM_NOTE = {
    'uRes': 'light pass: points × Passes.lightRes; composite: drawable px (Passes.compositeScale)', 'uOrig': 'design units, (0, 0)',
    'uSpan': '(390, 390 × h / w) design units', 'uT': 'light pass lightT(time); composite compositeT(time)', 'uListen': 'listening 0/1, eased over Time.listenSmooth',
    'uThink': 'thinking 0/1, eased over Time.thinkSmooth', 'uSw': 'Listen.swell, Think.swell scale it in the shader', 'uSet': 'the last settle impulse (x, y design units, age s; age < 0: none), Settle.kinds',
    'uL': 'pass 1 output (rg = L × Encoding.scale + Encoding.bias)', 'uTile': 'Tile.name, nearest, repeat, at device px / Tile.texelPx',
}


def background(t, w):
    bg = t['background']
    sh = bg['shader']
    tm, co = sh['time'], sh['composite']
    hexrgb = lambda h: [int(h[i:i + 2], 16) for i in (1, 3, 5)]
    v2 = lambda a: 'SIMD2<Float>(%s, %s)' % (f(a[0]), f(a[1]))
    w('')
    w('    /// The background light (design_spec §6): the fixed numbers of the two passes (light_pass / composite_pass .frag.glsl,')
    w('    /// kil.js passes.uniforms) and the engine that drives them (core.js makeEngine). Design units: the screen is 390 wide.')
    w('    enum Background {')
    w('        /// uSw: the swell (wave strength).')
    w('        static let swell: Float = %s' % f(sh['swell']))
    w('        /// uSc: the waves\' length scale.')
    w('        static let scale: Float = %s' % f(sh['scale']))
    w('        /// The light pass runs on uT = time × speed + timeOffset; the composite on time × compositeSpeed.')
    w('        static let speed: Double = %s' % f(tm['speed']))
    w('        static let timeOffset: Double = %s' % f(tm['offset']))
    w('        static let compositeSpeed: Double = %s' % f(tm['compositeSpeed']))
    w('        static func lightT(_ time: Double) -> Float { Float(time * speed + timeOffset) }')
    w('        static func compositeT(_ time: Double) -> Float { Float(time * compositeSpeed) }')
    w('        /// How the light\'s clock advances (%s): %s.' % (tm['at'], tm['rule']))
    w('        /// Listening and thinking are eased 0/1 inputs; thinking slows the clock to %s ×, calm to %s ×, night to %s ×.' % (f(1 - tm['thinkSlow']), f(tm['calm']), f(tm['night'])))
    w('        enum Time {')
    w('            static let thinkSlow: Double = %s, night: Double = %s, calm: Double = %s' % (f(tm['thinkSlow']), f(tm['night']), f(tm['calm'])))
    w('            /// Seconds: calm after no touch or event; the rate\'s easing; the listen, think and scene smoothing; the longest frame step.')
    w('            static let calmAfter: Double = %s, rateEase: Double = %s, listenSmooth: Double = %s, thinkSmooth: Double = %s, sceneSmooth: Double = %s, maxFrame: Double = %s' % (
        f(tm['calmAfterS']), f(tm['easeS']), f(tm['listenSmoothS']), f(tm['thinkSmoothS']), f(tm['sceneSmoothS']), f(tm['maxFrameS'])))
    w('            /// The rate the clock eases toward.')
    w('            static func rate(think: Double, night isNight: Bool = false, calm isCalm: Bool = false) -> Double { (1 - thinkSlow * think) * (isNight ? night : 1) * (isCalm ? calm : 1) }')
    w('            /// value eased toward target over `seconds` (the engine\'s first-order smoothing).')
    w('            static func smooth(_ value: Double, toward target: Double, dt: Double, over seconds: Double) -> Double { value + (target - value) * min(1, dt / seconds) }')
    w('            /// One frame of the clock: the rate eases, then time advances by dt × rate (dt capped at maxFrame).')
    w('            static func step(time: inout Double, rate k: inout Double, dt: Double, think: Double, night isNight: Bool = false, calm isCalm: Bool = false) {')
    w('                let dt = min(maxFrame, max(0, dt)); k = smooth(k, toward: rate(think: think, night: isNight, calm: isCalm), dt: dt, over: rateEase); time += dt * k }')
    w('        }')
    li, th, se = sh['listen'], sh['think'], sh['settle']
    w('        /// Listening lifts the swell and the light a little.')
    w('        enum Listen { static let swell: Float = %s; static let light: Float = %s }' % (f(li['swell']), f(li['light'])))
    w('        /// Thinking calms the waves and gathers the light into one broad pool.')
    w('        enum Think { static let swell: Float = %s; static let light: Float = %s; static let pool = %s; static let poolCenter = %s; static let poolRadius = %s }' % (f(th['swell']), f(th['light']), v2(th['pool']), v2(th['poolCenter']), v2(th['poolRadius'])))
    w('        /// A thing settling: the light gathers where it happened (uSet), then calms; no ring.')
    w('        enum Settle { static let rise: Float = %s; static let decay: Float = %s; static let radius: Float = %s; static let growth: Float = %s; static let gain: Float = %s; static let life: Double = %s; static let kinds = [%s] }' % (
        f(se['rise']), f(se['decay']), f(se['radius']), f(se['growth']), f(se['gain']), f(se['lifeS']), ', '.join('"%s"' % k for k in se['kinds'])))
    di, en = sh['dispersion'], sh['encoding']
    w('        /// The caustic\'s second (cool) channel: the same waves, refracted a little less far and a little longer.')
    w('        enum Dispersion { static let shift: Float = %s; static let scale: Float = %s; static let amplitude: Float = %s; static let gains = %s }' % (f(di['shift']), f(di['scale']), f(di['amplitude']), v2(di['gains'])))
    w('        /// The light texture: rg = L × scale + bias (pass 1), L = (rg − bias) / scale (composite).')
    w('        enum Encoding { static let scale: Float = %s; static let bias: Float = %s }' % (f(en['scale']), f(en['bias'])))
    w('        enum Span { static let width: CGFloat = 390; static let origin = SIMD2<Float>(0, 0); static func span(_ size: CGSize) -> SIMD2<Float> { [390, Float(390 * size.height / size.width)] } }')
    pa, sc = bg['passes'], co['scale']
    w('        enum Passes {')
    w('            /// Pass 1 renders at points × lightRes (capped by the quality\'s scale).')
    w('            static let lightRes: CGFloat = %s' % f(pa['lightRes']))
    w('            static let fpsCap = %d' % pa['fpsCap'])
    w('            /// Pass 2: min(%s, dpr) × (Q3 ? %s : %s) pixels per point.' % (f(sc['dprCap']), f(sc['q3']), f(sc['other'])))
    w('            static func compositeScale(dpr: CGFloat, quality: Int) -> CGFloat { min(%s, dpr) * (quality >= 3 ? %s : %s) }' % (f(sc['dprCap']), f(sc['q3']), f(sc['other'])))
    w('        }')
    w('        /// The quality ladder (core.js QUALITY): light-pass scale, fps (0: still), impulse slots.')
    w('        struct Quality: Sendable { let scale: CGFloat; let fps: Int; let impulses: Int }')
    w('        static let quality: [Quality] = [%s]' % ', '.join('Quality(scale: %s, fps: %d, impulses: %d)' % (f(q['scale']), q['fps'], q['imp']) for q in bg['quality']))
    qr = bg['qualityRules']
    w('        /// Down a level when the frame median exceeds downAbove ms, up after upAfter s below upBelow ms, steps ≥ minStep s apart.')
    w('        enum QualityRules { static let start = %d; static let downAbove: Double = %s; static let upBelow: Double = %s; static let upAfter: Double = %s; static let minStep: Double = %s; static let sampleFrames = %d }' % (
        qr['startLevel'], f(qr['downAboveMedianMs']), f(qr['upBelowMedianMs']), f(qr['upAfterS']), f(qr['minStepS']), qr['sampleFrames']))
    w('        /// The room\'s colours (cTop, cMid, cDeep; cLight0 the light, cGlow the cool glow).')
    w('        enum Colors {')
    for k in ('top', 'mid', 'deep', 'light', 'glow'):
        c = hexrgb(bg['colors'][k])
        w('            static let %s = RGBA(%d, %d, %d, 1)  // %s' % (k, c[0], c[1], c[2], bg['colors'][k]))
    w('        }')
    gr, gl, gc = co['gradient'], co['glowLight'], co['glowCool']
    w('        /// Pass 2: the room gradient, two soft glows, the light on the floor, the clay tooth, the downward darkening, dither.')
    w('        enum Composite {')
    w('            static let material: [String: Float] = [%s]' % ', '.join('"%s": %s' % (k, f(v)) for k, v in sorted(bg['uniforms']['uMat'].items())))
    w('            static let defaultMaterial: Float = %s' % f(co['defaultMaterial']))
    w('            static let warmDefault: Float = 0')
    w('            static let warmTarget = SIMD3<Float>(%s)' % ', '.join(f(x) for x in co['warmTarget']))
    w('            static let warmMix: Float = %s' % f(co['warmMix']))
    w('            static let gradientMidTop: Float = %s' % f(gr['midTop']))
    w('            /// The room gradient: top → mix(mid, top, gradientMidTop) over smoothstep(0, s0), → mid over (s1, s2), → deep over (s3, 1) of the height.')
    w('            static let gradientStops: [Float] = [%s]' % ', '.join(f(x) for x in gr['stops']))
    for n, g in (('glowLight', gl), ('glowCool', gc)):
        w('            static let %sCenter = %s; static let %sRadius = %s; static let %sGain: Float = %s' % (n, v2(g['center']), n, v2(g['radius']), n, f(g['gain'])))
    w('            static let lightAlpha: Float = %s' % f(co['lightAlpha']))
    w('            static let lightOnRoom: Float = %s' % f(co['lightOnRoom']))
    w('            static let toothBase: Float = %s; static let toothLit: Float = %s' % (f(co['tooth']['base']), f(co['tooth']['lit'])))
    w('            static let darkenFrom: Float = %s; static let darkenAmount: Float = %s' % (f(co['darken']['from']), f(co['darken']['amount'])))
    assert abs(co['dither'] * 255 - 1) < 1e-9
    w('            static let dither: Float = 1 / 255')
    w('        }')
    ti = bg['tile']
    w('        /// The surface tile (%s): %s.' % (ti['file'], '; '.join('%s: %s' % kv for kv in sorted(ti['channels'].items()))))
    w('        enum Tile { static let name = "%s"; static let size = %d; static let texelPx: CGFloat = %s; static let sampling = "%s" }' % (pathlib.Path(ti['file']).stem, ti['size'], f(co['tileTexelPx']), ti['sampling']))
    w('        /// What feeds each uniform of the GLSL (design/completeness.py checks it against the shaders).')
    w('        static let uniformSource: [String: String] = [')
    for k in sorted(UNIFORM_SOURCE):
        w('            "%s": "%s",%s' % (k, UNIFORM_SOURCE[k], ('  // ' + UNIFORM_NOTE[k]) if k in UNIFORM_NOTE else ''))
    w('        ]')
    w('    }')


def css_js(t):
    vals = t['cssTokens']['values']
    css = ['/* Generated by design/generate.py from design/tokens.json; not wired into the skeleton. */', '.oli[data-theme="kil"]{']
    for k in sorted(vals):
        if vals[k]:
            css.append('  --o-%s:%s;' % (k, vals[k]))
    css.append('}')
    springs = {k: {'duration': v['duration'], 'bounce': v['bounce'], 'stiffness': v['stiffness'], 'damping': v['damping']} for k, v in t['motion']['springs'].items()}
    obj = {'css': {k: v for k, v in sorted(vals.items()) if v}, 'springs': springs, 'radius': t['radius'], 'space': t['space'], 'hit': t['hit'], 'z': t['z'],
           'haptics': t['haptics']['map'], 'derivedRecipes': t['color']['derivedRecipes'], 'stagger': t['motion']['stagger']}
    js = '/* Generated by design/generate.py from design/tokens.json; not wired into the skeleton. */\nexport const TOKENS = ' + json.dumps(obj, sort_keys=True, indent=1, ensure_ascii=False) + ';\nexport default TOKENS;\n'
    return '\n'.join(css) + '\n', js


def outputs():
    t = load()
    c, j = css_js(t)
    sw = swift(t)
    import gen_worlds
    w = gen_worlds.load()
    # worlds: refuse to write a World that is incomplete, or whose stone(0) is not today's tokens
    gaps = gen_worlds.schema_gaps(w)
    diff = gen_worlds.stone0_differences(w, t)[0]
    if gaps or diff:
        sys.exit('generate: design/worlds.json is not usable:\n  ' + '\n  '.join(gaps + ['stone(0) %s = %s, tokens.json %s = %s' % (k, a, where, b) for k, a, b, where in diff]))
    ws, emitted = gen_worlds.swift(w, t, sys.modules[__name__])
    WORLDS_EMITTED.clear()
    WORLDS_EMITTED.update(emitted)
    return {SWIFT: sw, gen_worlds.SWIFT: ws, CSS: c, JS: j, EMIT: json.dumps(EMITTED, sort_keys=True, indent=1) + '\n',
            EMIT.with_name('worlds_emitted.json'): json.dumps(emitted, sort_keys=True, indent=1) + '\n'}


def main():
    outs = outputs()
    if '--check' in sys.argv:
        stale = [str(p.relative_to(ROOT)) for p, s in outs.items() if not p.exists() or p.read_text(encoding='utf-8') != s]
        if stale:
            print('out of date: ' + ', '.join(stale))
            sys.exit(1)
        print('generated files are current')
        return
    for p, s in outs.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(s, encoding='utf-8')
        print('wrote %s (%d lines)' % (p.relative_to(ROOT), s.count('\n')))


if __name__ == '__main__':
    main()
