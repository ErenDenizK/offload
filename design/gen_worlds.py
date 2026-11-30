#!/usr/bin/env python3
"""Worlds (ortam): design/worlds.json → ios/Offload/Offload/Generated/Worlds.swift, and the same maths in Python for
the checks (design/test_design.py, design/completeness.py). Called by design/generate.py; stdlib only.

worlds.json is exported from the sketch by design/extract_worlds.js. A world is a row of stops on one 0…1 value
(fullness); between stops every colour is mixed in OKLab (alpha-weighted, as CSS color-mix does) and every number
linearly. The light function and the floor belong to the world and never change inside it.

    stone0_differences(t)   stone at fullness 0 against design/tokens.json: the list must be empty (generate.py refuses
                            to write Worlds.swift otherwise)
    at(worlds, id, f)       the world at a fullness, as plain dicts of float colours (the Swift's World.world(_:fullness:))
    contrast(worlds, t, id, f)   every text / plate and mark / plate pair with its threshold, and the marks' distance
"""
import json
import math
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORLDS = ROOT / 'design' / 'worlds.json'
SWIFT = ROOT / 'ios' / 'Offload' / 'Offload' / 'Generated' / 'Worlds.swift'

# group → (Swift type, doc, [(field, doc)]). The order is the Swift's; every stop must hold exactly these fields.
SCHEMA = [
    ('palette', 'Palette', 'Text, surfaces and lines (today: Tokens.Palette).', [
        ('ink', 'the darkest ground; done marks sink toward it'), ('surface', 'the plate everything is mixed from'), ('surface2', 'the pop card, the bot\'s words'),
        ('surface3', 'a lifted surface'), ('fg', 'body text'), ('fg2', 'second text'), ('fg3', 'detail text'), ('fg4', 'faint text'),
        ('on', 'text on cream parts'), ('accent', 'today, the one accent'), ('control', 'the stage\'s round controls'),
        ('line', 'hairline'), ('line2', 'stronger hairline'), ('scrim', 'behind the pop'), ('stageVeil', 'over the home when the stage is up')]),
    ('room', 'Room', 'The room the light falls in: the shader\'s cTop, cMid, cDeep, cLight0, cGlow (today: Tokens.Background.Colors).', [
        ('top', ''), ('mid', ''), ('deep', ''), ('light', 'the warm light'), ('glow', 'the cool glow')]),
    ('material', 'Material', 'The clay\'s own inks: every highlight, shadow and rim is one of these at some alpha.', [
        ('highlight', 'the light catching an edge (today #fff0e4)'), ('shade', 'the shadow ink (today #08040e)'),
        ('rim', 'the plates\' top rim, colour and strength (today the highlight at .065)'), ('markLow', 'the marks\' low shade (gradients mk-lo, mk-rim)'),
        ('speckWarm', 'sand floor: warm speck (composite pass, today a literal)'), ('speckCool', 'sand floor: cool speck')]),
    ('plates', 'Plates', 'Containers: what the plates are mixed toward, and the quiet plate.', [
        ('box', 'what a group\'s stack, the work\'s backing and the strip\'s box mix toward (today the room\'s deep)'),
        ('quietGround', 'a waiting thing\'s plate (today none: transparent)'), ('quietRim', 'its 1.25 pt rim'),
        ('dayBarWindow', 'the day bar\'s window'), ('highlightBase', 'what the highlight ground mixes toward'), ('workTodayInset', 'the inner shadow of today\'s pill')]),
    ('cream', 'Cream', 'The cream clay parts: the leaf, the menu, the lit controls.', [
        ('top', 'leaf top, menu highlight'), ('bottom', 'leaf bottom'), ('mid', 'menu body'), ('low', 'menu low'), ('shade', 'the cream\'s shadow ink'),
        ('shadeSoft', 'its softer second ink (menu gradients)'), ('menuChosen', ''), ('menuHead', ''), ('menuHeadText', '')]),
    ('marks', 'Marks', 'The six area marks (today: Tokens.areaColor).', None),
    ('bot', 'Bot', 'The bot\'s body (today the literals in Tokens.Bot.gradients and elements).', [
        ('body', ''), ('highlight', 'gradient f, first stop'), ('highlight2', 'gradient c, first stop'), ('low', 'gradient c, last stop'), ('shadow', 'gradient s'),
        ('eye', ''), ('blush', 'with its alpha'), ('glow', 'gradient g, first stop')]),
]
UNIFORMS = [('swell', 'uSw'), ('scale', 'uSc'), ('speed', 'the light\'s clock: uT = time × speed + Tokens.Background.timeOffset'), ('warm', 'uWarm')]


def load():
    return json.loads(WORLDS.read_text(encoding='utf-8'))


def fields(w, group):
    return w['areas'] if group == 'marks' else [k for k, _ in next(s for s in SCHEMA if s[0] == group)[3]]


def schema_gaps(w):
    """Every world field present at every stop (and nothing else)."""
    out = []
    for wid, W in w['worlds'].items():
        for s in W['stops']:
            v = s['values']
            for g in [x[0] for x in SCHEMA] + ['uniforms']:
                want = [k for k, _ in UNIFORMS] if g == 'uniforms' else fields(w, g)
                have = list(v.get(g, {}))
                out += ['%s %s: %s.%s missing' % (wid, s['id'], g, k) for k in want if k not in have]
                out += ['%s %s: %s.%s not in the schema (design/gen_worlds.py)' % (wid, s['id'], g, k) for k in have if k not in want]
                out += ['%s %s: %s.%s is not a colour' % (wid, s['id'], g, k) for k in have if g != 'uniforms' and not (isinstance(v[g][k], list) and len(v[g][k]) == 4)]
            out += ['%s %s: group %s not in the schema' % (wid, s['id'], g) for g in v if g != 'uniforms' and g not in [x[0] for x in SCHEMA]]
        if W['stops'][0]['at'] != 0 or W['stops'][-1]['at'] != 1 or any(a['at'] >= b['at'] for a, b in zip(W['stops'], W['stops'][1:])):
            out.append('%s: stops must run from 0 to 1, rising' % wid)
    return out


# ---------------------------------------------------------------------------------------------------------------------
# colour maths on floats (0…1, straight alpha): the same as RGBA in Tokens.swift

def _lin(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def oklab(c):
    r, g, b = (_lin(x) for x in c[:3])
    l, m, s = (math.copysign(abs(v) ** (1 / 3), v) for v in (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
               0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b))
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def from_oklab(L, A, B, alpha):
    l, m, s = (L + 0.3963377774 * A + 0.2158037573 * B) ** 3, (L - 0.1055613458 * A - 0.0638541728 * B) ** 3, (L - 0.0894841775 * A - 1.2914855480 * B) ** 3
    enc = lambda v: min(1.0, 12.92 * max(0.0, v) if max(0.0, v) <= 0.0031308 else 1.055 * max(0.0, v) ** (1 / 2.4) - 0.055)
    return (enc(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s), enc(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
            enc(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s), alpha)


def mix(c1, c2, p):
    """color-mix(in oklab, c1 p, c2), premultiplied by alpha (RGBA.mix)."""
    a1, a2 = c1[3] * p, c2[3] * (1 - p)
    a = a1 + a2
    if a <= 0:
        return (0.0, 0.0, 0.0, 0.0)
    x, y = oklab(c1), oklab(c2)
    return from_oklab(*[(u * a1 + v * a2) / a for u, v in zip(x, y)], a)


def mix_srgb(c1, c2, p):
    a1, a2 = c1[3] * p, c2[3] * (1 - p)
    a = a1 + a2
    return (0.0, 0.0, 0.0, 0.0) if a <= 0 else tuple((u * a1 + v * a2) / a for u, v in zip(c1[:3], c2[:3])) + (a,)


def unit(c):
    return (c[0] / 255, c[1] / 255, c[2] / 255, float(c[3]))


def bytes8(c):
    return [int(round(x * 255)) for x in c[:3]] + [round(c[3], 4)]


def over(c, ground):
    """c drawn over an opaque ground (plain source-over in sRGB, as the browser composites)."""
    return tuple(c[i] * c[3] + ground[i] * (1 - c[3]) for i in range(3)) + (1.0,)


def luminance(c):
    r, g, b = (_lin(x) for x in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    x, y = luminance(a), luminance(b)
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)


def distance(a, b):
    return math.dist(oklab(a), oklab(b))


# ---------------------------------------------------------------------------------------------------------------------
# a world at a fullness

def at(w, wid, f):
    W = w['worlds'][wid]
    f = max(0.0, min(1.0, f))
    stops = W['stops']
    i = max(k for k, s in enumerate(stops) if s['at'] <= f)
    a = stops[i]
    b = stops[min(i + 1, len(stops) - 1)]
    t = 0.0 if a is b else (f - a['at']) / (b['at'] - a['at'])
    out = {'id': wid, 'fullness': f, 'light': W['light'], 'floor': W['floor']}
    for g in [x[0] for x in SCHEMA]:
        out[g] = {k: unit(a['values'][g][k]) if t == 0 else mix(unit(a['values'][g][k]), unit(b['values'][g][k]), 1 - t) for k in fields(w, g)}
    out['uniforms'] = {k: a['values']['uniforms'][k] + (b['values']['uniforms'][k] - a['values']['uniforms'][k]) * t for k, _ in UNIFORMS}
    return out


def _split(inner):
    depth = 0
    for i, ch in enumerate(inner):
        depth += ch == '('
        depth -= ch == ')'
        if ch == ',' and depth == 0:
            return inner[:i].strip(), inner[i + 1:].strip()
    raise ValueError(inner)


def _recipe(expr, env):
    expr = expr.strip()
    m = re.match(r'color-mix\(in (oklab|srgb), (.*)\)$', expr)
    if not m:
        return (0.0, 0.0, 0.0, 0.0) if expr == 'transparent' else env[expr.strip('{}') if expr.startswith('{') else expr]
    a, b = _split(m.group(2))
    am = re.match(r'(.*) (\d+)%$', a)
    return (mix if m.group(1) == 'oklab' else mix_srgb)(_recipe(am.group(1), env), _recipe(b, env), int(am.group(2)) / 100)


HIGHLIGHT_LITERAL = '#2a1f2c'   # the one literal in tokens.json's recipes that is a world value (plates.highlightBase)


def derived(w, t, world):
    """The finals of every plate state for a world from at(): {role: {area: colour}} and the box mixes."""
    p = world['palette']
    d = {k: mix(p['surface'], world['plates']['box'], share / 100) for k, share in w['recipes']['boxShare'].items()}
    for role, expr in t['color']['derivedRecipes'].items():
        d[role] = {a: _recipe(expr, {'area': world['marks'][a], 'surface': p['surface'], 'fg': p['fg'], 'fg3': p['fg3'], 'ink': p['ink'],
                                     '#ffffff': (1.0, 1.0, 1.0, 1.0), HIGHLIGHT_LITERAL: world['plates']['highlightBase']}) for a in w['areas']}
    return d


# ---------------------------------------------------------------------------------------------------------------------
# stone at fullness 0 is today

def stone0_differences(w, t):
    """[(field, worlds.json value, tokens.json value, where in tokens.json)] for every difference; plus the fields compared
    and the fields that have no counterpart in tokens.json (returned as the 2nd and 3rd value)."""
    s = w['worlds']['stone']['stops'][0]
    v, tok, parts = s['values'], t['color']['tokens'], t['surfaces']['parts']
    T = lambda k: (tok[k]['srgb8'][:3] + [tok[k]['srgb8'][3] if len(tok[k]['srgb8']) > 3 else 1], 'color.tokens.' + k)
    hexc = lambda h: [int(h[i:i + 2], 16) for i in (1, 3, 5)] + [1]
    css = lambda c: [int(x) for x in re.findall(r'[\d.]+', c)[:3]] + [float(re.findall(r'[\d.]+', c)[3])]
    rgb1 = lambda c: list(c[:3]) + [1]
    bd = {d['id']: d for d in t['botDrawing']['drawing']['defs']}
    el = {e['cls']: e['attrs'] for e in t['botDrawing']['drawing']['elements']}
    blush = next(e['attrs']['fill'] for e in t['botDrawing']['drawing']['elements'] if e['cls'] == '' and e['tag'] == 'ellipse')
    mk = {d['id']: d for d in t['markDefs']}
    want = {
        'palette': {'ink': T('ink'), 'surface': T('surface'), 'surface2': T('surface-2'), 'surface3': T('surface-3'), 'fg': T('fg'), 'fg2': T('fg-2'), 'fg3': T('fg-3'),
                    'fg4': T('fg-4'), 'on': (parts['menu.part']['text'], 'surfaces.parts.menu.part text'), 'accent': T('accent'), 'control': T('kil.ctl'), 'line': T('line'),
                    'line2': T('line-2'), 'scrim': T('scrim'), 'stageVeil': T('stage-veil')},
        'room': {k: (hexc(t['background']['colors'][k]), 'background.colors.' + k) for k in ('top', 'mid', 'deep', 'light', 'glow')},
        'material': {'highlight': T('kil.rimLight'), 'shade': T('kil.shadowInk'), 'rim': (t['color']['resolved'][t['shadow']['lift'][0]['color']]['srgb8'], 'shadow.lift[0], as the browser resolves it (the inset rim)'),
                     'markLow': (hexc(mk['mk-lo']['stops'][0]['color']), 'markDefs mk-lo')},
        'plates': {'box': T('kil.deep'), 'quietGround': (parts['row.quiet']['ground'], 'surfaces.parts.row.quiet ground'),
                   'quietRim': (parts['row.quiet']['shadows'][0]['color'], 'surfaces.parts.row.quiet rim'), 'dayBarWindow': (parts['strip.window']['ground'], 'surfaces.parts.strip.window ground'),
                   'highlightBase': (hexc(re.search(r'(#\w{6})\)$', t['color']['derivedRecipes']['highlight.ground']).group(1)), 'color.derivedRecipes.highlight.ground literal'),
                   'workTodayInset': (rgb1(next(x for x in parts['work.day.today']['shadows'] if x['inset'])['color']), 'surfaces.parts.work.day.today inset')},
        'cream': {'top': T('kil.creamHi'), 'bottom': T('kil.leafBottom'), 'mid': T('kil.cream'), 'low': T('kil.creamLo'),
                  'shade': (rgb1(parts['leaf']['shadows'][0]['color']), 'surfaces.parts.leaf inset'), 'shadeSoft': (rgb1(parts['menu.part']['fills'][0]['stops'][3]['color']), 'surfaces.parts.menu.part gradient'),
                  'menuChosen': T('kil.menuChosen'), 'menuHead': T('kil.menuHead'), 'menuHeadText': T('kil.menuHeadText')},
        'marks': {a: T('tag-' + slot) for a, slot in t['color']['areaSlot'].items()},
        'bot': {'body': (bd['f']['stops'][1]['color'], 'botDrawing gradient f'), 'highlight': (bd['f']['stops'][0]['color'], 'botDrawing gradient f'),
                'highlight2': (bd['c']['stops'][0]['color'], 'botDrawing gradient c'), 'low': (bd['c']['stops'][2]['color'], 'botDrawing gradient c'),
                'shadow': (bd['s']['stops'][0]['color'], 'botDrawing gradient s'), 'eye': (hexc(el['el']['fill']), 'botDrawing eye'), 'blush': (css(blush), 'botDrawing blush'),
                'glow': (bd['g']['stops'][0]['color'], 'botDrawing gradient g')},
    }
    sh = t['background']['shader']
    nums = {'swell': (sh['swell'], 'background.shader.swell'), 'scale': (sh['scale'], 'background.shader.scale'), 'speed': (sh['time']['speed'], 'background.shader.time.speed'),
            'warm': (0, 'background.uniforms.uWarm (default 0)')}
    diff, compared, alone = [], [], []
    eq = lambda a, b: list(a[:3]) == list(b[:3]) and abs(float(a[3] if len(a) > 3 else 1) - float(b[3] if len(b) > 3 else 1)) < 1e-9
    for g in [x[0] for x in SCHEMA]:
        for k in fields(w, g):
            if k not in want[g]:
                alone.append('%s.%s' % (g, k))
                continue
            compared.append('%s.%s' % (g, k))
            if not eq(v[g][k], want[g][k][0]):
                diff.append(('%s.%s' % (g, k), v[g][k], want[g][k][0], want[g][k][1]))
    # one more place holds the same value: the two must agree with each other too
    for k, other in (('cream.top', T('kil.leafTop')), ('room.top', T('kil.top')), ('room.mid', T('kil.mid')), ('room.light', T('kil.light')), ('room.glow', T('kil.glow')),
                     ('palette.surface2', T('kil.popCard')), ('material.markLow', (hexc(mk['mk-rim']['stops'][2]['color']), 'markDefs mk-rim'))):
        g, n = k.split('.')
        if not eq(v[g][n], other[0]):
            diff.append((k, v[g][n], other[0], other[1]))
    for k, (val, where) in nums.items():
        compared.append('uniforms.' + k)
        if v['uniforms'][k] != val:
            diff.append(('uniforms.' + k, v['uniforms'][k], val, where))
    W = w['worlds']['stone']
    compared += ['light', 'floor']
    if w['lights'][W['light']]['glsl'] != t['background']['passes']['light']:
        diff.append(('light', w['lights'][W['light']]['glsl'], t['background']['passes']['light'], 'background.passes.light'))
    if W['floorMaterial'] != sh['composite']['defaultMaterial']:
        diff.append(('floor', W['floorMaterial'], sh['composite']['defaultMaterial'], 'background.shader.composite.defaultMaterial'))
    # the finals of every plate state: the browser's own resolution of the skeleton
    d = s['derived']
    for key, val in t['color']['derived'].items():
        role, area = key.rsplit('.', 1)
        compared.append('derived.' + key)
        if not eq(d[role][area], val['srgb8']):
            diff.append(('derived.' + key, d[role][area], val['srgb8'], 'color.derived.' + key))
    box = {'stackGround': (parts['group']['ground'], 'surfaces.parts.group ground'), 'stackLayer1': (parts['group']['shadows'][0]['color'], 'surfaces.parts.group back layer 1'),
           'stackLayer2': (parts['group']['shadows'][1]['color'], 'surfaces.parts.group back layer 2'), 'workBack': (parts['work.back']['ground'], 'surfaces.parts.work.back ground'),
           'stripBox': (parts['strip.box']['ground'], 'surfaces.parts.strip.box ground')}
    for k, (val, where) in box.items():
        compared.append('derived.' + k)
        if not eq(d[k], val):
            diff.append(('derived.' + k, d[k], val, where))
    return diff, compared, alone


# ---------------------------------------------------------------------------------------------------------------------
# contrast

AREA_NAME = None
MIN_TEXT, MIN_MARK, MIN_DETAIL, MIN_DISTANCE = 4.5, 3.0, 3.0, 0.07   # the sketch's own (gallery_src/color.js check, states)


def contrast(w, t, wid, f):
    """Every pair that must hold, as (what, value, threshold, kind); kind 'info' is reported and never fails.
    Plates are the finals of every state; the quiet plate is its ground over the room's mid (the sketch's rule)."""
    x = at(w, wid, f)
    d = derived(w, t, x)
    p, name = x['palette'], t['color']['areaName']
    out = []
    quiet = over(x['plates']['quietGround'], x['room']['mid'])
    shared = {'grup yığını (stack)': d['stackGround'], 'iş arkası (work back)': d['workBack'], 'şerit kutusu (strip box)': d['stripBox'], 'sessiz (quiet)': quiet,
              'pop kartı (surface2)': p['surface2']}
    for plate, c in shared.items():
        out.append(('fg on %s' % plate, ratio(p['fg'], c), MIN_TEXT, 'text'))
    for a in w['areas']:
        A, n = x['marks'][a], name[a]
        per = {'dinlenen (resting)': d['plate.ground'][a], 'grup içi (piece)': d['piece.ground'][a], 'şerit kartı (strip card)': d['stripCard.ground'][a], 'duyulan (heard row)': d['heardRow.ground'][a]}
        for plate, c in per.items():
            out.append(('fg on %s, %s' % (plate, n), ratio(p['fg'], c), MIN_TEXT, 'text'))
        rest = d['plate.ground'][a]
        out.append(('fg2 on dinlenen, %s' % n, ratio(p['fg2'], rest), MIN_TEXT, 'text'))
        out.append(('area name on dinlenen, %s' % n, ratio(d['areaName.text'][a], rest), MIN_TEXT, 'text'))
        out.append(('fg3 (detail) on dinlenen, %s' % n, ratio(p['fg3'], rest), MIN_DETAIL, 'detail'))
        out.append(('mark on dinlenen at its tint, %s' % n, ratio(A, mix(A, rest, 0.13)), MIN_MARK, 'mark'))
        for plate, c in list(per.items())[1:3] + list(shared.items())[:3]:
            out.append(('mark on %s, %s' % (plate, n), ratio(A, c), MIN_MARK, 'mark'))
        out.append(('quiet mark on sessiz, %s (muted by design; the sketch reports it and does not fail it)' % n, ratio(d['mark.undated.fill'][a], quiet), MIN_MARK, 'info'))
    c = x['cream']
    for k in ('top', 'mid', 'low', 'bottom', 'menuChosen'):
        out.append(('text on cream %s' % k, ratio(p['on'], c[k]), MIN_TEXT, 'text'))
    out.append(('menu head text on its ground', ratio(c['menuHeadText'], c['menuHead']), MIN_TEXT, 'text'))
    pairs = [(distance(x['marks'][a], x['marks'][b]), '%s/%s' % (name[a], name[b])) for i, a in enumerate(w['areas']) for b in w['areas'][i + 1:]]
    for dist, pair in sorted(pairs):
        out.append(('marks apart, %s' % pair, dist, MIN_DISTANCE, 'distinct'))
    return out


# ---------------------------------------------------------------------------------------------------------------------
# Swift

def swift(w, t, g):
    """g: the generate module (ident, f)."""
    f, ident = g.f, g.ident
    lit = lambda c: 'RGBA(%d, %d, %d, %s)' % (c[0], c[1], c[2], f(c[3], 4))
    L = []
    o = L.append
    o('// Generated by design/generate.py (design/gen_worlds.py) from design/worlds.json. Do not edit: change the sketch')
    o('// (%s), run design/extract_worlds.js, regenerate.' % w['source']['sketch'])
    o('// Pure values: no SwiftUI, no Environment. Where the current world and its fullness live is the app\'s (docs/handoff/WORLDS.md).')
    o('// World.stone(0) is today\'s Tokens, value for value (design/test_design.py proves it against design/tokens.json and in Swift).')
    o('')
    o('import Foundation')
    o('')
    o('/// The worlds the owner has approved. A third (wood) is a new case here and a new entry in design/worlds.json.')
    o('enum WorldID: String, CaseIterable, Sendable { %s }' % '; '.join('case %s' % ident(k) for k in w['worlds']))
    o('/// The light pass a world runs. It belongs to the world: it never changes inside one (a change of world cross-fades two pictures).')
    o('enum LightFunction: String, CaseIterable, Sendable {')
    for k, v in w['lights'].items():
        o('    /// %s; reads %s.' % (v['glsl'], ', '.join(v['reads'])))
        o('    case %s' % ident(k))
    o('    /// The downward mask inside the function: mix(floor, 1, exp(−y / falloff)), y = 0 top … 1 bottom. Data for the port; the GLSL holds it.')
    o('    var mask: (floor: Double, falloff: Double) { switch self { %s } }' % ' '.join('case .%s: return (%s, %s)' % (ident(k), f(v['mask']['floor']), f(v['mask']['falloff'])) for k, v in w['lights'].items()))
    o('}')
    floors = sorted({(W['floor'], W['floorMaterial']) for W in w['worlds'].values()}, key=lambda x: x[1])
    o('/// The floor: the composite pass\'s uMat (Tokens.Background.Composite.material).')
    o('enum FloorID: String, CaseIterable, Sendable { %s' % '; '.join('case %s' % ident(k) for k, _ in floors))
    o('    var material: Float { switch self { %s } } }' % ' '.join('case .%s: return %s' % (ident(k), f(m)) for k, m in floors))
    o('')
    o('/// One world at one fullness: every colour and light value a view or the light renderer reads.')
    o('struct World: Sendable, Equatable {')
    for grp, typ, doc, flds in SCHEMA:
        names = [(k, '') for k in w['areas']] if flds is None else flds
        o('    /// %s' % doc)
        o('    struct %s: Sendable, Equatable {' % typ)
        for k, d in names:
            if d:
                o('        /// %s' % d)
            o('        let %s: RGBA' % ident(k))
        if flds is None:
            o('        subscript(_ area: Tokens.AreaKey) -> RGBA { switch area { %s } }' % ' '.join('case .%s: return %s' % (ident(k), ident(k)) for k in w['areas']))
        o('        static func lerp(_ a: %s, _ b: %s, _ t: Double) -> %s {' % (typ, typ, typ))
        o('            %s(%s)' % (typ, ', '.join('%s: World.lerp(a.%s, b.%s, t)' % (k, ident(k), ident(k)) for k, _ in names)))
        o('        }')
        o('    }')
    o('    /// The light: which function draws it, the floor it falls on, and the numbers that drive it.')
    o('    struct Light: Sendable, Equatable {')
    o('        let function: LightFunction')
    o('        let floor: FloorID')
    for k, d in UNIFORMS:
        o('        /// %s' % d)
        o('        let %s: Double' % k)
    o('        /// The light pass\'s uT for the engine\'s time (Tokens.Background.lightT with this world\'s speed).')
    o('        func lightT(_ time: Double) -> Float { Float(time * speed + Tokens.Background.timeOffset) }')
    o('    }')
    o('')
    o('    let id: WorldID')
    o('    /// 0…1 inside the world (the "dolgunluk" slider).')
    o('    let fullness: Double')
    for grp, typ, _, _ in SCHEMA:
        o('    let %s: %s' % (grp, typ))
    o('    let light: Light')
    o('')
    o('    /// A named stop of a world: the owner\'s approved looks. Everything between two stops is mixed.')
    o('    struct Stop: Sendable { let at: Double; let name: String; let world: World }')
    o('    static func stops(_ id: WorldID) -> [Stop] { switch id { %s } }' % ' '.join('case .%s: return %sStops' % (ident(k), ident(k)) for k in w['worlds']))
    o('    /// The world at a fullness (clamped to 0…1). At a stop: the stop itself, bit for bit. Between: colours in OKLab')
    o('    /// (alpha-weighted, as CSS color-mix), numbers linearly; the light function and the floor are the world\'s.')
    o('    static func world(_ id: WorldID, fullness: Double) -> World {')
    o('        let s = stops(id), f = min(1, max(0, fullness))')
    o('        let i = s.lastIndex { $0.at <= f } ?? 0, a = s[i], b = s[min(i + 1, s.count - 1)]')
    o('        guard f > a.at, b.at > a.at else { return a.world.at(f) }')
    o('        let t = (f - a.at) / (b.at - a.at), x = a.world, y = b.world')
    o('        return World(id: id, fullness: f, %s,' % ', '.join('%s: .lerp(x.%s, y.%s, t)' % (grp, grp, grp) for grp, _, _, _ in SCHEMA))
    o('                     light: Light(function: x.light.function, floor: x.light.floor, %s))' % ', '.join('%s: x.light.%s + (y.light.%s - x.light.%s) * t' % (k, k, k, k) for k, _ in UNIFORMS))
    o('    }')
    for k in w['worlds']:
        o('    static func %s(_ fullness: Double = 0) -> World { world(.%s, fullness: fullness) }' % (ident(k), ident(k)))
    o('    /// b\'s share t of the way from a, in OKLab (RGBA.mix: CSS color-mix, premultiplied by alpha).')
    o('    static func lerp(_ a: RGBA, _ b: RGBA, _ t: Double) -> RGBA { t <= 0 ? a : t >= 1 ? b : a.mix(b, 1 - t) }')
    o('    private func at(_ f: Double) -> World { World(id: id, fullness: f, %s, light: light) }' % ', '.join('%s: %s' % (grp, grp) for grp, _, _, _ in SCHEMA))
    o('')
    # ---- derived
    o('    // MARK: Plates. The finals of every state, mixed from this world as the theme mixes them.')
    docs = {'stackGround': 'A closed group\'s front plate.', 'stackLayer1': 'Its first back layer.', 'stackLayer2': 'Its second back layer.', 'workBack': 'The work\'s backing.', 'stripBox': 'The deadline strip\'s box.'}
    for k, share in w['recipes']['boxShare'].items():
        o('    /// %s %s' % (docs[k], w['recipes']['box'][k]))
        o('    var %s: RGBA { palette.surface.mix(plates.box, %s) }' % (k, f(share / 100)))
    o('    /// The pop card\'s plain ground (design A draws the row\'s own ground: derive(.plateGround, …)).')
    o('    var popCard: RGBA { palette.surface2 }')
    o('    /// A state colour from the thing\'s area colour: Tokens.Derive\'s recipes (tokens.json color.derivedRecipes), read with this world.')
    o('    func derive(_ role: Tokens.Role, _ area: RGBA) -> RGBA {')
    o('        switch role {')
    base = {'surface': 'palette.surface', 'fg': 'palette.fg', 'fg3': 'palette.fg3', 'ink': 'palette.ink', '#ffffff': 'RGBA(255, 255, 255, 1)', HIGHLIGHT_LITERAL: 'plates.highlightBase'}

    def conv(s):
        s = s.strip()
        m = re.match(r'color-mix\(in (oklab|srgb), (.*)\)$', s)
        if not m:
            return 'area' if s == '{area}' else 'RGBA(0, 0, 0, 0)' if s == 'transparent' else base[s.strip('{}') if s.startswith('{') else s]
        a, b = _split(m.group(2))
        am = re.match(r'(.*) (\d+)%$', a)
        return '%s.%s(%s, %s)' % (conv(am.group(1)), 'mix' if m.group(1) == 'oklab' else 'mixSRGB', conv(b), f(int(am.group(2)) / 100))
    for role in sorted(t['color']['derivedRecipes']):
        o('        case .%s: return %s' % (ident(role), conv(t['color']['derivedRecipes'][role])))
    o('        }')
    o('    }')
    o('    func derive(_ role: Tokens.Role, area: Tokens.AreaKey) -> RGBA { derive(role, marks[area]) }')
    o('    /// A Tokens.Surfaces paint in this world: a role is derived here, a fixed colour is repainted.')
    o('    func resolve(_ paint: Paint, area: RGBA) -> RGBA { switch paint { case .fixed(let c): return repaint(c); case .role(let r): return derive(r, area) } }')
    o('')
    # ---- repaint
    s0 = w['worlds']['stone']['stops'][0]
    v0, d0 = s0['values'], s0['derived']
    table, seen = [], {}

    def add(c, expr, what):
        key = tuple(c[:3])
        if key in seen:
            assert seen[key][0] == expr or what in REPAINT_SHARED, 'repaint: %s is both %s and %s' % (key, seen[key][1], what)
            return
        seen[key] = (expr, what)
        table.append((key, expr, what))
    for grp, k in REPAINT_ORDER:
        if grp == 'derived':
            add(d0[k], k, k)
        elif grp == 'marks':
            for a in w['areas']:
                add(v0['marks'][a], 'marks.%s' % ident(a), 'marks.' + a)
        else:
            add(v0[grp][k], '%s.%s' % (grp, ident(k)), '%s.%s' % (grp, k))
    # the highlight's ground where no area is set: the theme falls back to the accent
    add(d0['highlight.ground'][next(a for a in w['areas'] if v0['marks'][a] == v0['palette']['accent'])], 'derive(.highlightGround, palette.accent)', 'highlight.ground of the accent')
    o('    // MARK: Repaint. Tokens.Surfaces, Tokens.Shadow and the mark gradients hold today\'s colours as literals. In another')
    o('    // world the same role has another colour: a literal whose sRGB bytes are a stone(0) value below becomes this')
    o('    // world\'s value of that role, keeping the literal\'s own alpha. Every other colour (the warm whites of the clay\'s')
    o('    // shine, black, transparent) is the same in every world and comes back unchanged. In stone(0) every colour')
    o('    // comes back as it went in, bit for bit.')
    o('    func repaint(_ c: RGBA) -> RGBA {')
    o('        let w: RGBA')
    o('        switch World.key(c) {')
    for key, expr, what in table:
        o('        case 0x%02x%02x%02x: w = %s' % (key + (expr,)))
    o('        default: return c')
    o('        }')
    o('        return w.bytes == c.bytes ? c : RGBA(unit: w.r, w.g, w.b, c.a)')
    o('    }')
    o('    /// The same for the bot\'s drawing (Tokens.Bot.gradients, the fills of Tokens.Bot.elements): there today\'s apricot is')
    o('    /// the body, not the accent.')
    o('    func repaintBot(_ c: RGBA) -> RGBA {')
    o('        let w: RGBA')
    o('        switch World.key(c) {')
    bseen = set()
    for k in fields(w, 'bot'):
        key = tuple(v0['bot'][k][:3])
        assert key not in bseen, 'repaintBot: two bot fields share %s' % (key,)
        bseen.add(key)
        o('        case 0x%02x%02x%02x: w = bot.%s' % (key + (ident(k),)))
    o('        default: return c')
    o('        }')
    o('        return w.bytes == c.bytes ? c : RGBA(unit: w.r, w.g, w.b, c.a)')
    o('    }')
    o('    private static func key(_ c: RGBA) -> Int { let b = c.bytes; return (b[0] << 16) | (b[1] << 8) | b[2] }')
    o('')
    o('    /// Every colour of this world by name (group.field), for tests and the debug Gallery.')
    o('    var colors: [(name: String, value: RGBA)] {')
    o('        [%s]' % ', '.join('("%s.%s", %s.%s)' % (grp, k, grp, ident(k)) for grp, _, _, _ in SCHEMA for k in fields(w, grp)))
    o('    }')
    o('')
    # ---- stops
    o('    // MARK: Stops (design/worlds.json; src: hand, each from the sketch line named)')
    for wid, W in w['worlds'].items():
        o('    /// %s: light %s, floor %s. %s.' % (W['name'], W['light'], W['floor'], W['approved']))
        o('    static let %sStops: [Stop] = [' % ident(wid))
        for s in W['stops']:
            v = s['values']
            o('        // %s (%s)%s' % (s['name'], s['from'], ('; pinned to today: ' + ', '.join(p['field'] for p in s['pins'])) if s['pins'] else ''))
            o('        Stop(at: %s, name: "%s", world: World(id: .%s, fullness: %s,' % (f(s['at']), s['name'], ident(wid), f(s['at'])))
            for grp, typ, _, _ in SCHEMA:
                o('            %s: %s(%s),' % (grp, typ, ', '.join('%s: %s' % (k, lit(v[grp][k])) for k in fields(w, grp))))
            o('            light: Light(function: .%s, floor: .%s, %s))),' % (ident(W['light']), ident(W['floor']), ', '.join('%s: %s' % (k, f(v['uniforms'][k])) for k, _ in UNIFORMS)))
        o('    ]')
    o('}')
    emitted = {'worlds': {wid: {'stops': [s['id'] for s in W['stops']], 'light': W['light'], 'floor': W['floor']} for wid, W in w['worlds'].items()},
               'fields': ['%s.%s' % (grp, k) for grp, _, _, _ in SCHEMA for k in fields(w, grp)] + ['light.' + k for k, _ in UNIFORMS] + ['light.function', 'light.floor'],
               'repaint': {'%d,%d,%d' % key: what for key, _, what in table}, 'repaintBot': ['%d,%d,%d' % tuple(v0['bot'][k][:3]) for k in fields(w, 'bot')]}
    return '\n'.join(L) + '\n', emitted


# The roles a literal of Tokens.swift can be, first match wins. One colour of today is three roles at once (the accent,
# the Sosyal mark and the bot's body are all #f4b08e): as a literal in Tokens.Surfaces it is the accent (areas are
# roles there, never literals); the mark is World.marks, the body World.repaintBot.
REPAINT_ORDER = [('palette', k) for k in ('fg', 'fg2', 'fg3', 'fg4', 'ink', 'surface', 'surface2', 'surface3', 'on', 'accent', 'control')] + [
    ('room', k) for k in ('top', 'mid', 'deep', 'light', 'glow')] + [('material', k) for k in ('highlight', 'shade', 'markLow')] + [
    ('plates', k) for k in ('highlightBase', 'workTodayInset')] + [('cream', k) for k in ('top', 'bottom', 'mid', 'low', 'shade', 'shadeSoft', 'menuChosen', 'menuHead', 'menuHeadText')] + [
    ('marks', None)] + [('derived', k) for k in ('stackGround', 'stackLayer1', 'stackLayer2', 'workBack', 'stripBox')]
REPAINT_SHARED = {'marks.sosyal', 'plates.highlightBase'}
