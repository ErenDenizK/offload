"""Swift for the visual layers (called by design/generate.py): Tokens.Surfaces, Tokens.Marks, Tokens.Leaf, Tokens.Bot,
Tokens.Highlight, Tokens.Press. Every colour that follows the area is emitted as a role (Tokens.Role), never as the
probe area's value; tokens.json → surfaces.areaDependent says which ones, and each must match a derived recipe or the
generator stops (no silent per-area constant). Also returns what it emitted, for design/completeness.py."""
import math
import re

ROLE_ORDER = None


def ident(s, generate):
    return generate.ident(s)


def f(x, nd=4):
    v = round(float(x), nd)
    return ('%.*f' % (nd, v)).rstrip('0').rstrip('.') if v != int(v) else '%d' % v


def rgba_lit(c):
    return 'RGBA(%d, %d, %d, %s)' % (round(c[0]), round(c[1]), round(c[2]), f(c[3] if len(c) > 3 else 1, 3))


def parse_css_color(s):
    s = s.strip()
    m = re.fullmatch(r'#([0-9a-fA-F]{6})', s)
    if m:
        h = m.group(1)
        return [int(h[i:i + 2], 16) for i in (0, 2, 4)] + [1]
    m = re.fullmatch(r'rgba?\(([^)]*)\)', s)
    if m:
        p = [float(x) for x in re.split(r'[,\s/]+', m.group(1).strip()) if x]
        return p[:3] + [p[3] if len(p) > 3 else 1]
    return None


class Emitter:
    def __init__(self, t, generate):
        self.t, self.g = t, generate
        self.derived = t['color']['derived']
        self.area = {'lilac': 'okul', 'sky': 'is'}[t['surfaces']['area']]
        self.dep = set(t['surfaces']['areaDependent'])
        self.roles = sorted(t['color']['derivedRecipes'])
        self.emitted = {}
        self.gaps = []

    def role_for(self, c, where):
        best = None
        for r in self.roles:
            v = self.derived.get('%s.%s' % (r, self.area), {}).get('srgb8')
            if not v:
                continue
            d = max(abs(a - b) for a, b in zip(v[:3], c[:3]))
            da = abs((v[3] if len(v) > 3 else 1) - (c[3] if len(c) > 3 else 1))
            if (c[3] if len(c) > 3 else 1) < 0.02 and da < 0.01:
                d = 0
            if d <= 1 and da <= 0.01 and (best is None or d < best[0]):
                best = (d, r)
        if not best:
            self.gaps.append('area colour without a recipe: %s = %s' % (where, c))
            return None
        return best[1]

    def paint(self, c, where):
        if c is None:
            return 'nil'
        if where in self.dep:
            r = self.role_for(c, where)
            if r:
                return '.role(.%s)' % self.g.ident(r)
        return '.fixed(%s)' % rgba_lit(c)

    def length(self, L):
        if 'kw' in L:
            return 'Length(keyword: "%s")' % L['kw']
        return 'Length(pt: %s, percent: %s, em: %s)' % (f(L['pt']), f(L['pct']), f(L['em']))

    def lengths(self, ls):
        return '[%s]' % ', '.join(self.length(x) for x in ls)

    def shadow(self, s, where):
        return 'LayerShadow(inset: %s, x: %s, y: %s, blur: %s, spread: %s, paint: %s)' % ('true' if s['inset'] else 'false', f(s['x']), f(s['y']), f(s['blur']), f(s['spread']), self.paint(s['color'], where))

    def fill(self, l, where):
        if 'raw' in l:
            self.gaps.append('unparsed background layer: %s = %s' % (where, l['raw'][:60]))
            return None
        stops = ', '.join('GradientStop(paint: %s, at: %s)' % (self.paint(s['color'], '%s.stops.%d.color' % (where, i)), self.lengths(s['at'])) for i, s in enumerate(l['stops']))
        common = 'stops: [%s], layerSize: %s, layerPosition: %s, repeats: %s' % (stops, self.lengths(l.get('layerSize', [])), self.lengths(l.get('layerPosition', [])), 'true' if l.get('repeat') else 'false')
        if l['kind'] == 'linear':
            return 'Fill(linearAngle: %s, %s)' % (f(l['angleDeg']) if isinstance(l['angleDeg'], (int, float)) else '180', common)
        return 'Fill(radialExtent: %s, circle: %s, size: %s, center: %s, %s)' % ('"%s"' % l['extent'] if l.get('extent') else 'nil', 'true' if 'circle' in (l.get('shape') or '') else 'false', self.lengths(l['size']), self.lengths(l['at']), common)

    def filt(self, x, where):
        if x['op'] == 'dropShadow':
            return '.dropShadow(%s)' % self.shadow(x, where)
        if x['op'] in ('brightness', 'saturate', 'blur', 'contrast', 'grayscale'):
            return '.%s(%s)' % (x['op'], f(x['v']))
        self.gaps.append('filter %s at %s' % (x['op'], where))
        return None

    def surface(self, name, p):
        args, kinds = [], set()
        if p['ground'] and p['ground'][3] > 0:
            args.append('ground: %s' % self.paint(p['ground'], name + '.ground'))
            kinds.add('background-color')
        fills = [self.fill(l, '%s.fills.%d' % (name, i)) for i, l in enumerate(p['fills'])]
        fills = [x for x in fills if x]
        if fills:
            args.append('fills: [%s]' % ', '.join(fills))
            kinds.add('background-image')
        if p['shadows']:
            args.append('shadows: [%s]' % ', '.join(self.shadow(s, '%s.shadows.%d.color' % (name, i)) for i, s in enumerate(p['shadows'])))
            kinds.add('box-shadow')
        if any(p['corners']):
            args.append('corners: Corners(%s)' % ', '.join(f(c) for c in p['corners']))
            kinds.add('border-radius')
        fl = [x for x in (self.filt(x, '%s.filters.%d.color' % (name, i)) for i, x in enumerate(p['filters'])) if x]
        if fl:
            args.append('filters: [%s]' % ', '.join(fl))
            kinds.add('filter')
        bd = [x for x in (self.filt(x, name + '.backdrop') for x in p['backdrop']) if x]
        if bd:
            args.append('backdrop: [%s]' % ', '.join(bd))
            kinds.add('backdrop-filter')
        mk = [x for x in (self.fill(l, '%s.mask.%d' % (name, i)) for i, l in enumerate(p['mask'])) if x]
        if mk:
            args.append('mask: [%s]' % ', '.join(mk))
            kinds.add('mask')
        if p['opacity'] != 1:
            args.append('opacity: %s' % f(p['opacity']))
            kinds.add('opacity')
        if p['text'] and p['text'][3] > 0:
            args.append('text: %s' % self.paint(p['text'], name + '.text'))
            kinds.add('color')
        if p['textShadow']:
            args.append('textShadow: [%s]' % ', '.join(self.shadow(s, '%s.textShadow.%d.color' % (name, i)) for i, s in enumerate(p['textShadow'])))
            kinds.add('text-shadow')
        if p.get('decoration'):
            d = p['decoration']
            args.append('strike: %s' % ('Strike(paint: %s, thickness: %s)' % (self.paint(d['color'], name + '.decoration.color'), f(float(re.sub('[^0-9.]', '', d['thickness']) or 1)))))
            kinds.add('text-decoration')
        if p.get('border'):
            args.append('border: Border(width: %s, paint: %s)' % (f(p['border']['width']), self.paint(p['border']['color'], name + '.border.color')))
            kinds.add('border')
        if p.get('origin') and any(p['origin']):
            args.append('origin: CGPoint(x: %s, y: %s)' % (f(p['origin'][0]), f(p['origin'][1])))
        gp = re.match(r'^([\d.]+)px', str(p.get('gap') or ''))
        if gp and float(gp.group(1)):
            args.append('gap: %s' % f(float(gp.group(1))))
        if any(p['padding']):
            args.append('padding: [%s]' % ', '.join(f(x) for x in p['padding']))
        sz = p['size']
        if any('kw' not in x for x in sz):
            args.append('size: %s' % self.lengths(sz))
        tf = p.get('transform')
        m = re.match(r'matrix\(([^)]*)\)', tf or '')
        if m:
            a, b, c, d, e, ff = [float(x) for x in m.group(1).split(',')]
            args.append('rotation: %s, scale: %s, offset: CGSize(width: %s, height: %s)' % (f(math.degrees(math.atan2(b, a)), 3), f(math.hypot(a, b)), f(e), f(ff)))
            kinds.add('transform')
        elif tf:
            self.gaps.append('transform not a matrix: %s = %s' % (name, tf))
        self.emitted[name] = {'cls': p.get('cls', ''), 'tag': p.get('tag', ''), 'anc': p.get('anc', []), 'kinds': sorted(kinds)}
        return 'static let %s = Surface(%s)' % (self.g.ident(name), ', '.join(args))

    def mark_paint(self, v, slot):
        if v is None:
            return 'nil'
        v = v.strip()
        m = re.match(r'url\(#([\w-]+)\)', v)
        if m:
            return '.gradient("%s")' % m.group(1)
        norm = v.replace('var(--o-tag-%s)' % slot, '{area}').replace('var(--o-ink)', '{ink}').replace('var(--o-fg-3)', '{fg3}').replace('#2e2531', '{surface}').replace('#fff)', '#ffffff)')
        key = re.sub(r'\s+', '', norm)
        for r, rec in self.t['color']['derivedRecipes'].items():
            if re.sub(r'\s+', '', rec) == key:
                return '.role(.%s)' % self.g.ident(r)
        c = parse_css_color(v)
        if c:
            return '.fixed(%s)' % rgba_lit(c)
        if v == 'none':
            return 'nil'
        self.gaps.append('mark paint not expressible: %s' % v)
        return 'nil'

    @staticmethod
    def affine(tf):
        a, b, c, d, e, ff = 1, 0, 0, 1, 0, 0
        for op, args in re.findall(r'(translate|scale)\(([^)]*)\)', tf or ''):
            n = [float(x) for x in re.split(r'[\s,]+', args.strip())]
            if op == 'translate':
                tx, ty = n[0], n[1] if len(n) > 1 else 0
                e, ff = a * tx + c * ty + e, b * tx + d * ty + ff
            else:
                sx, sy = n[0], n[1] if len(n) > 1 else n[0]
                a, b, c, d = a * sx, b * sx, c * sy, d * sy
        return 'MarkElement.Affine(a: %s, d: %s, tx: %s, ty: %s)' % (f(a), f(d), f(e), f(ff))


def emit(t, generate):
    E = Emitter(t, generate)
    L = []
    w = L.append
    w('// MARK: Visual layers (design/gen_surfaces.py). Area colours are roles, resolved per thing: Paint.resolve(area).')
    w('')
    w('/// A colour that is either fixed or derived from the thing\'s area by a recipe (Tokens.Role).')
    w('enum Paint: Sendable, Equatable {')
    w('    case fixed(RGBA)')
    w('    case role(Tokens.Role)')
    w('    func resolve(_ area: RGBA) -> RGBA { switch self { case .fixed(let c): return c; case .role(let r): return r.apply(area) } }')
    w('}')
    w('/// A CSS length as pt + percent (of the box) + em (of the font size). keyword: "auto" and the like.')
    w('struct Length: Sendable, Equatable {')
    w('    let pt: Double, percent: Double, em: Double, keyword: String?')
    w('    init(pt: Double, percent: Double, em: Double) { self.pt = pt; self.percent = percent; self.em = em; keyword = nil }')
    w('    init(keyword: String) { pt = 0; percent = 0; em = 0; self.keyword = keyword }')
    w('    func resolve(box: Double, fontSize: Double = 16) -> Double { pt + percent / 100 * box + em * fontSize }')
    w('}')
    w('struct GradientStop: Sendable, Equatable { let paint: Paint; let at: [Length] }')
    w('/// One background layer, CSS order (first = top). Linear angles in CSS degrees (180 = top to bottom).')
    w('struct Fill: Sendable, Equatable {')
    w('    enum Kind: Sendable, Equatable { case linear(angle: Double); case radial(extent: String?, circle: Bool, size: [Length], center: [Length]) }')
    w('    let kind: Kind, stops: [GradientStop], layerSize: [Length], layerPosition: [Length], repeats: Bool')
    w('    init(linearAngle: Double, stops: [GradientStop], layerSize: [Length], layerPosition: [Length], repeats: Bool) { kind = .linear(angle: linearAngle); self.stops = stops; self.layerSize = layerSize; self.layerPosition = layerPosition; self.repeats = repeats }')
    w('    init(radialExtent: String?, circle: Bool, size: [Length], center: [Length], stops: [GradientStop], layerSize: [Length], layerPosition: [Length], repeats: Bool) { kind = .radial(extent: radialExtent, circle: circle, size: size, center: center); self.stops = stops; self.layerSize = layerSize; self.layerPosition = layerPosition; self.repeats = repeats }')
    w('}')
    w('/// CSS box-shadow / drop-shadow layer: blur is the CSS blur (σ = blur / 2); spread grows (or shrinks) the shape.')
    w('struct LayerShadow: Sendable, Equatable { let inset: Bool; let x: Double; let y: Double; let blur: Double; let spread: Double; let paint: Paint }')
    w('enum FilterOp: Sendable, Equatable { case dropShadow(LayerShadow), brightness(Double), saturate(Double), blur(Double), contrast(Double), grayscale(Double) }')
    w('struct Corners: Sendable, Equatable { let topLeft: Double, topRight: Double, bottomRight: Double, bottomLeft: Double')
    w('    init(_ tl: Double, _ tr: Double, _ br: Double, _ bl: Double) { topLeft = tl; topRight = tr; bottomRight = br; bottomLeft = bl } }')
    w('struct Strike: Sendable, Equatable { let paint: Paint; let thickness: Double }')
    w('struct Border: Sendable, Equatable { let width: Double; let paint: Paint }')
    w('/// Every visual layer of one part, as the prototype computes it. padding / size in pt (top, right, bottom, left; width, height, min height).')
    w('struct Surface: Sendable, Equatable {')
    w('    var ground: Paint? = nil; var fills: [Fill] = []; var shadows: [LayerShadow] = []; var corners: Corners? = nil')
    w('    var filters: [FilterOp] = []; var backdrop: [FilterOp] = []; var mask: [Fill] = []; var opacity: Double = 1')
    w('    var text: Paint? = nil; var textShadow: [LayerShadow] = []; var strike: Strike? = nil; var border: Border? = nil')
    w('    var origin: CGPoint? = nil; var gap: Double = 0')
    w('    var padding: [Double] = []; var size: [Length] = []; var rotation: Double = 0; var scale: Double = 1; var offset: CGSize = .zero')
    w('}')
    w('')
    w('extension Tokens {')
    w('    /// The derived-colour recipes as values (the same functions as Tokens.Derive).')
    w('    enum Role: String, Sendable, CaseIterable {')
    w('        %s' % '; '.join('case %s' % generate.ident(r) for r in E.roles))
    w('        /// The recipe\'s name in tokens.json (color.derivedRecipes).')
    w('        var key: String { switch self { %s } }' % ' '.join('case .%s: return "%s";' % (generate.ident(r), r) for r in E.roles))
    w('        func apply(_ area: RGBA) -> RGBA {')
    w('            switch self {')
    for r in E.roles:
        w('            case .%s: return Derive.%s(area)' % (generate.ident(r), generate.ident(r)))
    w('            }')
    w('        }')
    w('    }')
    w('')
    # surfaces
    parts = t['surfaces']['parts']
    w('    /// Every part\'s layers (design/surfaces.js), named as in tokens.json → surfaces.parts. Read with the area "%s".' % t['surfaces']['area'])
    w('    enum Surfaces {')
    for name in sorted(parts):
        w('        ' + E.surface(name, parts[name]))
    w('    }')
    w('')
    # marks
    mk = t['marks']
    w('    /// The Rafine Yıldız marks: one shape per area, five states drawn as element lists in a %s viewBox at %s pt.' % ('×'.join(str(x) for x in mk['viewBox'][2:]), mk['drawnSize']))
    w('    enum Marks {')
    w('        static let viewBox: Double = %s' % f(mk['viewBox'][2]))
    w('        static let drawnSize: Double = %s' % f(mk['drawnSize']))
    w('        static let shape: [AreaKey: String] = [%s]' % ', '.join('.%s: "%s"' % (generate.ident(a), d) for a, d in sorted(mk['shapePath'].items())))
    w('        static let gradients: [String: SVGGradient] = [')
    for d in t['markDefs']:
        a = d['attrs']
        geo = ('%s, cy: %s, r: %s' % (f(a.get('cx', .5)), f(a.get('cy', .5)), f(a.get('r', .5)))) if d['kind'] == 'radial' else ('%s, y1: %s, x2: %s, y2: %s' % (f(a.get('x1', 0)), f(a.get('y1', 0)), f(a.get('x2', 1)), f(a.get('y2', 0))))
        stops = ', '.join('SVGStop(offset: %s, color: %s)' % (f(s['offset']), rgba_lit(parse_css_color(s['color'])[:3] + [s['opacity']])) for s in d['stops'])
        w('            "%s": SVGGradient(%s: %s, stops: [%s]),' % (d['id'], 'radial' if d['kind'] == 'radial' else 'linear', geo, stops))
    w('        ]')
    # state templates: identical across areas except the shape path and the area colour; checked here
    tmpl = {}
    for area, A in sorted(mk['areas'].items()):
        slot, shape = A['slot'], mk['shapePath'][area]
        for st, S in A['states'].items():
            els = []
            for e in S['paths']:
                at = dict(e['attrs'])
                style = dict(x.split(':', 1) for x in at.pop('style', '').split(';') if ':' in x)
                fill = style.get('fill', at.get('fill'))
                stroke = style.get('stroke', at.get('stroke'))
                geom = '.shape' if e['el'] == 'path' and at.get('d') == shape else ('.path("%s")' % at['d'] if e['el'] == 'path' else
                        ('.rect(x: %s, y: %s, width: %s, height: %s, radius: %s)' % tuple(f(float(at.get(k, 0))) for k in ('x', 'y', 'width', 'height', 'rx'))) if e['el'] == 'rect' else
                        ('.circle(cx: %s, cy: %s, r: %s)' % tuple(f(float(at[k])) for k in ('cx', 'cy', 'r'))))
                els.append('MarkElement(geometry: %s, fill: %s, stroke: %s, strokeWidth: %s, opacity: %s, transform: %s)' % (
                    geom, E.mark_paint(fill, slot), E.mark_paint(stroke, slot), f(float(at.get('stroke-width', 0))), f(float(at.get('opacity', 1))), E.affine(e.get('transform')) if e.get('transform') else 'nil'))
            key = (st, S['cls'])
            tmpl.setdefault(key, set()).add(tuple(els))
    for (st, cls), variants in sorted(tmpl.items()):
        if len(variants) != 1:
            E.gaps.append('mark state %s differs between areas beyond shape and colour' % st)
    w('        /// State → elements, back to front. `.shape` is the area\'s shape; `.role` colours follow the area.')
    w('        static let states: [String: [MarkElement]] = [')
    for (st, cls), variants in sorted(tmpl.items()):
        w('            "%s": [%s],' % (st, ', '.join(sorted(variants)[0])))
    w('        ]')
    w('        /// Which drop-shadow recipe a state wears (Surfaces.markRaised / markQuiet).')
    w('        static let shadowClass: [String: String] = [%s]' % ', '.join('"%s": "%s"' % (st, cls) for (st, cls) in sorted(tmpl)))
    pr = t['press']['mark']
    w('        static let pressScale = CGSize(width: %s, height: %s); static let pressShift: Double = %s; static let pressDuration: Double = %s' % (f(pr['sx']), f(pr['sy']), f(pr['dy']), f(pr['ms'] / 1000)))
    import gen_stage
    for line in gen_stage.ring_lines(t, generate):
        w(line)
    w('    }')
    E.emitted['marks'] = {'cls': 'kil-mk', 'tag': 'svg', 'anc': [], 'kinds': ['fill', 'stroke', 'gradients', 'press']}
    # leaf
    lf = t['leaf']
    w('    /// The calendar leaf (geometry; layers in Surfaces.leaf / leafBand / leafSmall*).')
    w('    enum Leaf {')
    w('        static let size = CGSize(width: %s, height: %s); static let radius: Double = %s; static let band: Double = %s' % (f(lf['size'][0]), f(lf['size'][1]), f(lf['radius']), f(lf['band'])))
    w('        static let smallSize = CGSize(width: %s, height: %s); static let smallRadius: Double = %s; static let smallBand: Double = %s' % (f(lf['small']['size'][0]), f(lf['small']['size'][1]), f(lf['small']['radius']), f(lf['small']['band'])))
    # the small leaf's own type (measured roles leaf.smallBand / leaf.smallDay; tokens.json leaf.small bandFont, dayFont)
    for k, role, size in (('smallBandText', 'leaf.smallBand', lf['small']['bandFont']), ('smallDayText', 'leaf.smallDay', lf['small']['dayFont'])):
        r = t['type']['roles'].get(role)
        if not r or r['px'] != size:
            E.gaps.append('leaf.small: role %s missing or not %s pt' % (role, size))
            continue
        w('        static let %s = Text.%s  // %s pt, weight %d' % (k, generate.ident(role), generate.f(size), r['weight']))
    w('        static let path = "%s"' % lf['path'])
    w('        static let bandPath = "%s"' % lf['bandPath'])
    w('    }')
    # highlight
    h = t['highlightGeometry']
    w('    /// "Aydınlık zemin": the ground grows across the caught block (round ends), in em of the lyric size.')
    w('    enum Highlight { static let endCapEm: Double = %s; static let bodyInsetEm: Double = %s; static let radiusEm: Double = %s; static let padXEm: Double = %s; static let marginXEm: Double = %s; static let grow: Double = %s }' % (
        f(h['endCapEm']), f(h['bodyInsetEm']), f(h['radiusEm']), f(h['padXEm']), f(h['marginXEm']), f(h['growS'])))
    w('    enum Press { static let scale: Double = %s }' % f(t['press']['tappable']['scale']))
    dl = t['motion']['dayLine']
    w('    /// The day line\'s laid-out form (core.js mountDay): first row y, row pitch, free-gap row, name column x; host = rows + 22.')
    w('    enum DayLine { static let firstY: Double = %s; static let row: Double = %s; static let gapRow: Double = %s; static let nameX: Double = %s; static let closedHeight: Double = 44; static let tailPad: Double = 22; static let sepWidth: Double = 18; static let nameGap: Double = 5; static let lengthGap: Double = 8 }' % (f(dl['Y']), f(dl['ROW']), f(dl['GAP']), f(dl['NX'])))
    # bot drawing
    bd = t['botDrawing']['drawing']
    w('    /// The bot at rest (viewBox 0 0 100 100): gradients and elements as the rig draws them; the rig moves them per frame.')
    w('    enum Bot {')
    w('        static let gradients: [String: SVGGradient] = [')
    for d in bd['defs']:
        if d['tag'] != 'radialGradient':
            continue
        a = d['attrs']
        pc = lambda k, dflt: f(float(a.get(k, dflt).rstrip('%')) / (100 if str(a.get(k, dflt)).endswith('%') else 1))
        stops = ', '.join('SVGStop(offset: %s, color: %s)' % (f(s['offset']), rgba_lit(s['color'][:3] + [s['color'][3] * s['opacity']])) for s in d['stops'])
        w('            "%s": SVGGradient(radial: %s, cy: %s, r: %s, stops: [%s]),' % (d['id'], pc('cx', '50%'), pc('cy', '50%'), pc('r', '50%'), stops))
    w('        ]')
    blurs = [c for d in bd['defs'] if d['tag'] == 'filter' for c in d['children']]
    w('        static let softBlur: Double = %s  // feGaussianBlur stdDeviation, viewBox units' % f(float(blurs[0]['attrs'].get('stdDeviation', 0)) if blurs else 0))
    w('        static let elements: [[String: String]] = [')
    for e in bd['elements']:
        at = dict(e['attrs'])
        at['tag'] = e['tag']
        at['class'] = e['cls']
        w('            [%s],' % ', '.join('"%s": "%s"' % (k, str(v).replace('"', '\\"')) for k, v in sorted(at.items()) if k != 'transform'))
    w('        ]')
    w('    }')
    E.emitted['botDrawing'] = {'cls': 'o-rig', 'tag': 'svg', 'anc': ['o-bot-body', 'o-bot'], 'kinds': ['gradients', 'elements']}
    w('}')
    w('')
    w('struct SVGStop: Sendable, Equatable { let offset: Double; let color: RGBA }')
    w('/// SVG gradient in objectBoundingBox units.')
    w('struct SVGGradient: Sendable, Equatable {')
    w('    enum Kind: Sendable, Equatable { case radial(cx: Double, cy: Double, r: Double); case linear(x1: Double, y1: Double, x2: Double, y2: Double) }')
    w('    let kind: Kind, stops: [SVGStop]')
    w('    init(radial cx: Double, cy: Double, r: Double, stops: [SVGStop]) { kind = .radial(cx: cx, cy: cy, r: r); self.stops = stops }')
    w('    init(linear x1: Double, y1: Double, x2: Double, y2: Double, stops: [SVGStop]) { kind = .linear(x1: x1, y1: y1, x2: x2, y2: y2); self.stops = stops }')
    w('}')
    w('enum MarkPaint: Sendable, Equatable { case role(Tokens.Role), fixed(RGBA), gradient(String) }')
    w('struct MarkElement: Sendable, Equatable {')
    w('    enum Geometry: Sendable, Equatable { case shape, path(String), rect(x: Double, y: Double, width: Double, height: Double, radius: Double), circle(cx: Double, cy: Double, r: Double) }')
    w('    /// x\' = a·x + tx, y\' = d·y + ty (the share state draws the shape smaller, up-left of its bead).')
    w('    struct Affine: Sendable, Equatable { let a: Double, d: Double, tx: Double, ty: Double }')
    w('    let geometry: Geometry, fill: MarkPaint?, stroke: MarkPaint?, strokeWidth: Double, opacity: Double, transform: Affine?')
    w('}')
    text = '\n'.join(L).replace('.fixed(.', '.fixed(.')
    # mark paints use MarkPaint (a gradient case), surfaces use Paint
    return text + '\n', E.emitted, E.gaps
