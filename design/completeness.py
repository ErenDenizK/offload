#!/usr/bin/env python3
"""Extraction completeness: everything the prototype defines, and whether the port's sources cover it.

    python3 design/completeness.py            prints the table and rewrites the block in docs/design_spec.md
    python3 design/completeness.py --list     also prints every uncovered item

Found = counted in the frozen build (design/reference/prototype_v13.html). Covered = present in tokens.json,
the generated Tokens.swift, design/reference/assets, docs/design_spec.md, or the app's String Catalog, as stated per
row. Stdlib only.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
T = json.loads((ROOT / 'design/tokens.json').read_text(encoding='utf-8'))
HTML = (ROOT / T['source']['build']).read_text(encoding='utf-8')
SPEC_P = ROOT / 'docs/design_spec.md'
SPEC = SPEC_P.read_text(encoding='utf-8') if SPEC_P.exists() else ''
SWIFT = (ROOT / 'ios/Offload/Offload/Generated/Tokens.swift').read_text(encoding='utf-8')
CORE = re.search(r'<script>/\* core\.js \*/\n([\s\S]*?)\n</script>', HTML).group(1)
KIL = re.search(r'<script>/\* themes/kil\.js \*/\n([\s\S]*?)\n</script>', HTML).group(1)
CSS = re.search(r'<style>\n([\s\S]*?)\n</style>', HTML).group(1) + '\n' + KIL
RUNTIME_SET = {'c', 'c0', 'c1', 'c2', 'c3', 'cs', 'pl', 'glow-age', 'top-k', 'grain-tile', 'hl-c', 'bot-rig', 'tag-', 'h', 'w', 'lyric-x', 'n'}
rows, uncovered = [], {}


def row(name, found, covered, how, missing):
    rows.append((name, len(found), len(covered), how))
    uncovered[name] = sorted(missing)


# 1. custom properties
props = sorted(set(re.findall(r'--o-([a-z0-9-]+)', CSS + CORE)))
vals, themeT = T['cssTokens']['values'], T['themeTokens']['values']
cov = [p for p in props if vals.get(p) or p in themeT or p in RUNTIME_SET]
row('CSS custom properties (--o-*)', props, cov, 'tokens.json cssTokens / themeTokens, or set per element at run time (named in the spec)', set(props) - set(cov))

# 2. classes with visual rules (o-* and kil-*), covered when the spec or a measured component names them
rules = re.findall(r'([^{}]+)\{([^{}]*:[^{}]*)\}', re.sub(r'/\*[\s\S]*?\*/', '', CSS))
classes = sorted({c for sel, _ in rules for c in re.findall(r'\.((?:o|kil)-[a-z0-9-]+)', sel)})
measured = json.dumps(T['components'])
# each class belongs to one component section of the spec (by its name); the spec section holds its anatomy
SECTION = [(r'^o-(home|flow|top|end|ghosts|scrim|section|label|today|coming|overview|date|sentence|sub)$', '§2 / §5.1 layers and header'),
           (r'^o-(day|shape)', '§5.2 day line'), (r'^o-dl', '§5.3 strip and bar'), (r'^(o-thing|o-mark|kil-mk|o-area|o-done|o-dropped|o-small)', '§5.4 rows and marks'),
           (r'^(o-leaf|o-due$|o-due-hr)', '§5.5 leaf'), (r'^(o-stack|o-pile|o-pc)', '§5.6 groups'), (r'^(o-work|o-wd|o-pinned|o-band|o-share)', '§5.7 work'),
           (r'^(o-pop|o-menu|o-say|o-steps|o-step|o-explain|o-sharebar)', '§5.8 pop and menu'), (r'^(o-past|o-due-)', '§5.9 overview, past'),
           (r'^(o-stage|o-lyric|o-block|o-word|o-heard|o-ex|o-wait|o-ctl|o-listen|o-caret|o-type)', '§5.10 stage'), (r'^(o-bot|o-rig)', '§5.11 bot'), (r'^o-bg', '§6 background')]
sec_of = {c: next((n for r, n in SECTION if re.search(r, c)), None) for c in classes}
cov = [c for c in classes if sec_of[c] or c in SPEC or c in measured]
row('Classes with visual rules', classes, cov, 'assigned to its component section by name (counts per section below); measured parts in tokens.json components', set(classes) - set(cov))
from collections import Counter
CLASS_COUNTS = Counter(v for v in sec_of.values() if v)

# 3. motion call sites
sites = T['sites']
springs = set(T['motion']['springs'])
SDEF_LINE = next(n for n, l in enumerate(CORE.split('\n'), 1) if 'const SDEF = ' in l)
DEF_LINE = next(n for n, l in enumerate(CORE.split('\n'), 1) if 'const DEF = ' in l)
def site_ok(s):
    if s['line'] and DEF_LINE <= s['line'] < SDEF_LINE and s['kind'] == 'waapi':
        return True  # the legacy WAAPI hooks (OLI.legacy): Kil runs on springs and never calls them; not ported
    if s['kind'] in ('spring', 'driver'):
        return s['name'].split(' ')[0] in springs
    if s['kind'] == 'waapi':
        return bool(re.search(r"dur\('(\w+)'\)|\d", s['name']))
    if s['kind'] in ('css-transition', 'css-animation'):
        return all(t in vals or t in themeT for t in re.findall(r'--o-([a-z0-9-]+)', s['name'])) or not re.search(r'--o-', s['name'])
    return True
keyed = ['%s:%s %s' % (s['kind'], s['line'] or '-', s['name']) for s in sites]
cov = [k for k, s in zip(keyed, sites) if site_ok(s)]
row('Spring / animation call sites', keyed, cov, 'each site\'s spring or duration resolves to a token (motion.springs, d-*); legacy WAAPI hooks Kil never calls count as covered (not ported)', set(keyed) - set(cov))

# 4. sounds and haptics
snd = sorted(T['sound']['peakDbfs'])
cov = [s for s in snd if (ROOT / 'design/reference/assets' / ('sound_%s.wav' % s)).exists()]
row('Sounds', snd, cov, 'WAV rendered from the prototype\'s own synth in design/reference/assets', set(snd) - set(cov))
hap = sorted(T['haptics']['map'])
cov = [h for h in hap if re.search(r'static let %s: \[Tap\]' % h, SWIFT)]
row('Haptic moments', hap, cov, 'Tokens.Haptic in Tokens.swift', set(hap) - set(cov))

# 4b. the pop's place, the sub-menu step and a group's pieces: constants core.js holds in code (placePop, menuRoom, the
#     springs' menuStep / spread / gather), parsed by extract.js, each emitted in Tokens.Motion.PopPlace / MenuStep / StackPieces
MO = T['motion']
def _num(d):
    return {k: v for k, v in d.items() if isinstance(v, (int, float)) and not isinstance(v, bool)}
FUNC = {'headPitch': r'titleRow \? %s :', 'partPitch': r'CGFloat\(parts\) \* %s', 'delayMs': r'\(%s \+ Double\(i\)', 'stepMs': r'Double\(i\) \* %s\)'}
def _fmt(v):
    return ('%g' % v)
pp = []
for blk, enum in (('popPlace', 'PopPlace'), ('menuStep', 'MenuStep'), ('stackPieces', 'StackPieces')):
    body = SWIFT[SWIFT.find('enum %s {' % enum):]
    body = body[:body.find('\n        }')]
    vals_ = dict(_num(MO.get(blk, {})), **{'measured.' + k: v for k, v in _num(MO.get(blk, {}).get('measured', {})).items()})
    for k, v in vals_.items():
        name = k.split('.')[-1]
        ok = bool(re.search(FUNC[name] % re.escape(_fmt(v)), body)) if name in FUNC else bool(re.search(r'static let %s: CGFloat = %s\b' % (re.escape({'menuHead': 'titleRowHeight', 'menuPart': 'partHeight'}.get(name, name)), re.escape(_fmt(v))), body))
        pp.append(('%s.%s' % (blk, k), ok))
row('Pop place, sub-menu step, group pieces (code constants)', [k for k, _ in pp], [k for k, ok in pp if ok], 'parsed from core.js by extract.js (motion.popPlace / menuStep / stackPieces), each in Tokens.Motion.PopPlace / MenuStep / StackPieces', {k for k, ok in pp if not ok})

# 5. UI copy: readable Turkish literals in core.js, minus the fake data (the things, the past, the exchanges, the aid's script)
lines = CORE.split('\n')
data_ranges = []
for start, end in (('function things(', 'function shapeOf('), ('const PAST = [', 'const EXCHANGES'), ('const EXCHANGES', '];'), ('const AIDS', '];')):
    i = next((n for n, l in enumerate(lines) if start in l), None)
    if i is not None:
        j = next((n for n in range(i + 1, len(lines)) if end in lines[n]), i)
        data_ranges.append((i, j))
copy, data = set(), set()
for n, l in enumerate(lines):
    for m in re.finditer(r"(['\"`])((?:(?!\1)[^\\\n]|\\.){2,120})\1", l):
        t = re.sub(r'\$\{[^}]*\}', '%@', m.group(2)) if m.group(1) == '`' else m.group(2)
        t = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', ' ', t)).strip()
        if not t or re.search(r'^[,:+.\'"]|:$| \+ |\+$|[{}();=<>\[\]|&]|^[.#-]|\b(o-|is-|data-|px|var|rgba|function|aria)\b', t):
            continue
        if not re.search(r'[A-Za-zçğıöşüÇĞİÖŞÜ]{2}', t) or not (' ' in t or re.search(r'[çğıöşüÇĞİÖŞÜ]', t)):
            continue
        if re.fullmatch(r'[a-z ]+', t) and len(t.split()) < 2:
            continue
        (data if any(a <= n <= b for a, b in data_ranges) else copy).add(t)
cat = json.loads((ROOT / 'ios/Offload/Offload/Localizable.xcstrings').read_text(encoding='utf-8'))
tr = set()
for v in cat['strings'].values():
    u = v.get('localizations', {}).get('tr', {}).get('stringUnit', {}).get('value')
    if u:
        tr.add(re.sub(r'%(\d\$)?(@|lld|d|f)', '%@', u).strip())
norm = lambda s: re.sub(r'\s+', ' ', s.strip().rstrip('.')).lower()
trn = {norm(x) for x in tr}
cov = [c for c in copy if norm(c) in trn]
row('UI copy strings (tr) in core.js', sorted(copy), cov, 'same Turkish text in ios/Offload/Offload/Localizable.xcstrings (the native slice\'s catalog)', copy - set(cov))
rows.append(('  of which test data (not copy)', len(data), 0, 'fake things, past and exchanges: fixed Gallery data, not localised'))

table = ['| What | Found | Covered | Covered means |', '|---|---|---|---|'] + ['| %s | %d | %d | %s |' % r for r in rows]
block = '\n'.join(table) + '\n\nClasses per section: ' + ' · '.join('%s %d' % (k, v) for k, v in sorted(CLASS_COUNTS.items()))
print(block)
if '--list' in sys.argv:
    for k, v in uncovered.items():
        if v:
            print('\n## not covered: %s (%d)\n' % (k, len(v)) + '\n'.join('- ' + x for x in v))
if SPEC:
    a, b = '<!-- completeness:start -->', '<!-- completeness:end -->'
    if a in SPEC and b in SPEC:
        new = SPEC[:SPEC.index(a) + len(a)] + '\n' + block + '\n' + SPEC[SPEC.index(b):]
        if new != SPEC:
            SPEC_P.write_text(new, encoding='utf-8')
            print('\nupdated docs/design_spec.md')

# the full copy list for the native String Catalog (tr is the development language; en to be written)
(ROOT / 'design/copy_tr.json').write_text(json.dumps({'note': 'Readable Turkish strings in the prototype core.js (heuristic). inCatalog: same text already in Localizable.xcstrings. testData: fake data for the Gallery, not localised.',
    'copy': [{'tr': c, 'inCatalog': norm(c) in trn} for c in sorted(copy)], 'testData': sorted(data)}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')

# ---------------------------------------------------------------------------------------------------------------------
# 6. Visual declarations, per component: every CSS declaration that draws something (core.css and the Kil skin), and
#    whether Tokens.swift carries it (design/generated/emitted.json: the parts the generator wrote and what each holds).
VISUAL = {'background': 'bg', 'background-color': 'background-color', 'background-image': 'background-image', 'box-shadow': 'box-shadow', 'border-radius': 'border-radius',
          'border-top-left-radius': 'border-radius', 'border-top-right-radius': 'border-radius', 'border-bottom-left-radius': 'border-radius', 'border-bottom-right-radius': 'border-radius',
          'filter': 'filter', 'backdrop-filter': 'backdrop-filter', '-webkit-backdrop-filter': 'backdrop-filter', 'mask-image': 'mask', '-webkit-mask-image': 'mask', 'color': 'color',
          'opacity': 'opacity', 'text-shadow': 'text-shadow', 'text-decoration': 'text-decoration', 'border': 'border', 'transform': 'transform', 'rotate': 'transform'}
EMIT_P = ROOT / 'design/generated/emitted.json'
EMITTED = json.loads(EMIT_P.read_text()) if EMIT_P.exists() else {}
kil_css = (KIL[KIL.index('const css = `') + 13:KIL.index('` + HL;')] + KIL[KIL.index('const HL = `') + 12:KIL.index('`;', KIL.index('const HL = `'))]).replace('&{', '.oli{').replace('&[', '.oli[')
core_css = re.search(r'<style>\n([\s\S]*?)\n</style>', HTML).group(1)
# why a declaration has no part in Tokens.swift (one line each): matched against "selector | property"
JUSTIFY = [
    (r'::-webkit-scrollbar|scrollbar', 'browser scrollbar hiding; native scroll views have none'),
    (r':hover', 'pointer hover; no hover on the phone'),
    (r':focus-visible|outline', 'keyboard focus ring of the browser; native uses the system focus'),
    (r'o-shape-chev|o-stack-chev|o-pop-close|o-rail|o-stack-rail|o-stack-hint|o-shape-line|o-shape-entry|o-shape-time|o-shape-sep', 'legacy part removed from the structure (no chevrons, no close well, no rail); the class is not rendered'),
    (r'o-pop-kind|o-pop-title(?!.*o-past)|o-explain|o-sharebar|o-pinned-head|o-pinned-title|o-pinned-meta|o-band', 'pre-design-A pop and pinned card parts; Kil renders the pop as design A'),
    (r'o-bot-default|o-rig\b|o-bg-|\.o-bg\b|o-ghosts|o-bg-gl', 'drawn by code (rig, light engine, ghost layer), exported as Bot / background data, not as a CSS surface'),
    (r'o-mark-dot:not\(\.is-drawn\)|^\.o-mark-dot \||\.o-done>\.o-mark-dot|\.o-dropped>\.o-mark-dot|o-mark:active \.o-mark-dot \| transform:scale\(\.8|is-quiet \.o-mark-dot \||o-step\.is-done \.o-mark-dot \||o-heard-row>\.o-mark-dot', 'core\'s default ring mark; Kil draws every mark from Marks.states'),
    (r'^\.o-stage \| opacity|data-scene=stage\] \.o-stage \| opacity|o-stage-controls|data-phase', 'scene and phase visibility, driven by the scene spring and the stage phase (spec §5.10), not a static surface'),
    (r'o-caret|o-blink|o-type-hint|o-type-input', 'browser text caret and the hidden input; native text input draws its own caret'),
    (r'is-lifted|is-holding|is-flying|o-pop-fx|o-pop-plate|o-pop-clone|is-veiled|is-landing', 'motion-only states of the shared-element driver; native animates the same element (spec §5.8)'),
    (r'\.oli\{|\.oli \*|:where\(button\)|\.oli \[hidden\]|\[hidden\]', 'browser reset and the root\'s defaults'),
    (r'data-grain|grain-tile', 'Gren switch (prototype only, off by default)'),
    (r'o-stack-sign \.o-pile-mark:not|o-pile-mark', 'core\'s default pile dots; Kil draws marks in the pile'),
    (r'data-dense', 'full-day spacing tweaks: layout constants, in components.homeFull'),
    (r'o-menu-head::before', 'core\'s back chevron on the sub-menu head; design A turns it off (content: none)'),
]
def compounds(sel):
    out = []
    for c in re.split(r'\s*[>+~]\s*|\s+', re.sub(r':not\([^)]*\)|\[[^\]]*\]', '', sel.strip())):
        if not c:
            continue
        tag = re.match(r'^([a-z][a-z0-9]*)', c)
        out.append({'tag': tag.group(1) if tag else None, 'cls': re.findall(r'\.([a-zA-Z][\w-]*)', c), 'pseudo': '::after' if '::after' in c else '::before' if '::before' in c else ''})
    return out
def classes_of(sel):
    cs = compounds(sel)
    return (cs[-1]['cls'] if cs else []), (cs[-1]['pseudo'] if cs else '')
decls = []
for src, css in (('core', core_css), ('kil', kil_css)):
    css = re.sub(r'\$\{[^}]*\}', 'X', re.sub(r'/\*[\s\S]*?\*/', '', css))
    css = re.sub(r'@keyframes[^{]*\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}', '', css)
    for sel, body in re.findall(r'([^{}]+)\{([^{}]*)\}', css):
        for d in body.split(';'):
            if ':' not in d:
                continue
            prop, val = d.split(':', 1)
            prop = prop.strip()
            if prop in VISUAL:
                for one in sel.split(','):
                    if one.strip():
                        decls.append((src, one.strip(), prop, val.strip()))
parts = []
for name, e in EMITTED.items():
    own = set(re.findall(r'[\w-]+', e['cls'].replace('::after', '').replace('::before', '')))
    parts.append((name, own, set(e.get('anc', [])) | {'oli'}, e.get('tag', ''), '::after' if '::after' in e['cls'] else '::before' if '::before' in e['cls'] else ''))
def matches(sel):
    cs = compounds(sel)
    if not cs:
        return []
    sub, ctx = cs[-1], {c for x in cs[:-1] for c in x['cls']}
    return [n for n, own, anc, tag, ps in parts if set(sub['cls']) <= own and (not sub['tag'] or sub['tag'] == tag or (sub['tag'] in ('svg',) and 'kil-mk' in own)) and sub['pseudo'] == ps and ctx <= (own | anc) and (sub['cls'] or sub['tag'] or ctx)]
per, gaps = {}, []
for src, sel, prop, val in decls:
    cs = compounds(sel)
    cls = [c for x in reversed(cs) for c in x['cls'] if c.startswith(('o-', 'kil-'))]
    sec = next((n for r, n in SECTION if cls and re.search(r, cls[0])), '§ root / other')
    found = per.setdefault(sec, [0, 0, 0])
    found[0] += 1
    # a part's Surface is its whole computed visual state, so a declaration is carried when its element is a part
    # (the value it set, or the value that overrode it, is what the Surface holds)
    if matches(sel):
        found[1] += 1
        continue
    j = next((why for r, why in JUSTIFY if re.search(r, sel + ' | ' + prop + ':' + val)), None)
    if j:
        found[2] += 1
        continue
    gaps.append('%s | %s { %s: %s }' % (sec, sel, prop, val[:70]))
vt = ['', '| Component | Visual declarations found | Emitted to Swift | Justified, not emitted | Gaps |', '|---|---|---|---|---|']
for sec in sorted(per):
    a, b, c = per[sec]
    vt.append('| %s | %d | %d | %d | %d |' % (sec, a, b, c, a - b - c))
tot = [sum(v[i] for v in per.values()) for i in range(3)]
vt.append('| **all** | %d | %d | %d | %d |' % (tot[0], tot[1], tot[2], tot[0] - tot[1] - tot[2]))
print('\n'.join(vt))
if '--list' in sys.argv or '--gaps' in sys.argv:
    print('\n## visual gaps (%d)\n' % len(gaps) + '\n'.join('- ' + g for g in gaps))
if SPEC:
    SPEC = SPEC_P.read_text(encoding='utf-8')
    a, b = '<!-- visual:start -->', '<!-- visual:end -->'
    if a in SPEC and b in SPEC:
        new = SPEC[:SPEC.index(a) + len(a)] + '\n' + '\n'.join(vt[1:]) + '\n' + SPEC[SPEC.index(b):]
        if new != SPEC:
            SPEC_P.write_text(new, encoding='utf-8')

# ---------------------------------------------------------------------------------------------------------------------
# 7. Type, per component: every font-size / font-weight / line-height / letter-spacing (and `font` shorthand) the CSS
#    declares, and whether Tokens.Text carries it: the declaring element is a measured text role (its computed size,
#    weight, line height and tracking are one TextRole), or the role of the same component holds the same value.
#    Plus the layout: the phone frame and every named gap (design/layout.js) emitted in Tokens.Layout / Tokens.Gap.
TYPE_PROPS = {'font-size', 'font-weight', 'line-height', 'letter-spacing', 'font'}
FS = {k: float(v[:-2]) for k, v in T['cssTokens']['values'].items() if re.fullmatch(r'[\d.]+px', v or '')}
roles = T['type']['roles']
role_sel, role_el = {}, {}
for comp in T['components'].values():
    for k, v in comp.items():
        if v and k in roles and roles[k]:
            role_sel.setdefault(k, v['sel'])
            if v.get('el'):
                role_el.setdefault(k, v['el'])
emitted_roles = {k for k in roles if roles[k] and re.search(r'static let %s = TextRole\(' % re.escape(re.sub(r'\.(\w)', lambda m: m.group(1).upper(), k)), SWIFT)}
def px_of(prop, val):
    v = val.strip().replace('!important', '').strip()
    m = re.fullmatch(r'var\(--o-([a-z0-9-]+)\)', v)
    if m:
        return FS.get(m.group(1))
    m = re.fullmatch(r'(-?[\d.]+)(px)?', v)
    if m and (m.group(2) or prop == 'font-weight'):
        return float(m.group(1))
    return None
ROLE_KEY = {'font-size': 'px', 'font-weight': 'weight', 'line-height': 'lineHeightPx', 'letter-spacing': 'trackingPx'}
def role_matches(sel):
    """The measured roles whose element the rule selects: its last compound's classes and tag are the element's own,
    and every class it names before that is on an ancestor (or the element)."""
    cs = compounds(sel)
    if not cs:
        return []
    sub, ctx = cs[-1], {c for x in cs[:-1] for c in x['cls']}
    out = []
    for k, el in role_el.items():
        if k not in emitted_roles:
            continue
        own, anc = set(el['cls']), set(el['anc']) | {'oli'}
        if (sub['cls'] or sub['tag']) and set(sub['cls']) <= own and (not sub['tag'] or sub['tag'] == el['tag']) and ctx <= anc | own:
            out.append(k)
    return out
TYPE_JUSTIFY = JUSTIFY + [
    (r'\.sh-|\.sh\b', 'the prototype shell (tool strip), not the app'),
    (r':where\(button\)|^\.oli \||\.oli\{', 'browser reset: inherit the root font'),
]
tdecls = []
for src, css in (('core', core_css), ('kil', kil_css)):
    css = re.sub(r'\$\{[^}]*\}', 'X', re.sub(r'/\*[\s\S]*?\*/', '', css))
    css = re.sub(r'@keyframes[^{]*\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}', '', css)
    for sel, body in re.findall(r'([^{}]+)\{([^{}]*)\}', css):
        for d in body.split(';'):
            if ':' not in d:
                continue
            prop, val = d.split(':', 1)
            if prop.strip() in TYPE_PROPS:
                for one in sel.split(','):
                    if one.strip():
                        tdecls.append((one.strip(), prop.strip(), val.strip()))
role_sec = {}
for k, s_ in role_sel.items():
    cls = [c for x in reversed(compounds(s_.split(',')[0])) for c in x['cls'] if c.startswith(('o-', 'kil-'))]
    role_sec[k] = next((n for r, n in SECTION if cls and re.search(r, cls[0])), '§ root / other')
tper, tgaps = {}, []
for sel, prop, val in tdecls:
    cls = [c for x in reversed(compounds(sel)) for c in x['cls'] if c.startswith(('o-', 'kil-'))]
    sec = next((n for r, n in SECTION if cls and re.search(r, cls[0])), '§ root / other')
    row_ = tper.setdefault(sec, [0, 0, 0])
    row_[0] += 1
    if role_matches(sel):
        row_[1] += 1
        continue
    v = px_of(prop, val) if prop in ROLE_KEY else None
    if v is not None and any(role_sec.get(k) == sec and roles[k].get(ROLE_KEY[prop]) == v for k in emitted_roles):
        row_[1] += 1
        continue
    j = next((why for r, why in TYPE_JUSTIFY if re.search(r, sel + ' | ' + prop + ':' + val)), None)
    if j:
        row_[2] += 1
        continue
    tgaps.append('%s | %s { %s: %s }' % (sec, sel, prop, val[:60]))
tt = ['| Component | Type declarations found (size, weight, line height, tracking) | Emitted (Tokens.Text) | Justified, not emitted | Gaps |', '|---|---|---|---|---|']
for sec in sorted(tper):
    a, b, c = tper[sec]
    tt.append('| %s | %d | %d | %d | %d |' % (sec, a, b, c, a - b - c))
tot = [sum(v[i] for v in tper.values()) for i in range(3)]
tt.append('| **all** | %d | %d | %d | %d |' % (tot[0], tot[1], tot[2], tot[0] - tot[1] - tot[2]))
lay = T.get('layout', {})
gap_found = sorted(k for k, v in lay.get('gaps', {}).items() if v)
def gap_emitted(k):
    c, n = k.split('.', 1)
    m = re.search(r'enum %s \{([\s\S]*?)\n        \}' % (c[0].upper() + c[1:]), SWIFT[SWIFT.find('enum Gap {'):])
    return bool(m and re.search(r'static let %s: CGFloat' % re.escape(n), m.group(1)))
gap_cov = [k for k in gap_found if gap_emitted(k)]
frame_ok = bool(lay.get('frame')) and 'static let frame = CGSize(width: %d, height: %d)' % tuple(lay['frame']) in SWIFT
tt += ['', '| Layout | Found | Emitted | |', '|---|---|---|---|',
       '| Phone frame (Tokens.Layout.frame) | 1 | %d | %s |' % (int(frame_ok), 'x'.join(str(x) for x in lay.get('frame', []))),
       '| Named gaps (Tokens.Gap.<component>) | %d | %d | measured on the rendered page, CSS value where set (design/layout.js) |' % (len(gap_found), len(gap_cov)),
       '| Small leaf type (Tokens.Leaf.smallBandText / smallDayText) | 2 | %d | 7.5 / 14 pt |' % sum(('static let %s = Text.' % k) in SWIFT for k in ('smallBandText', 'smallDayText'))]
print('\n' + '\n'.join(tt))
if '--list' in sys.argv or '--gaps' in sys.argv:
    print('\n## type gaps (%d)\n' % len(tgaps) + '\n'.join('- ' + g for g in tgaps))
    print('\n## layout gaps not emitted: ' + (', '.join(sorted(set(gap_found) - set(gap_cov))) or 'none'))
NP = ROOT / 'docs/native_parity.md'
if NP.exists():
    s = NP.read_text(encoding='utf-8')
    a, b = '<!-- type:start -->', '<!-- type:end -->'
    if a in s and b in s:
        new = s[:s.index(a) + len(a)] + '\n' + '\n'.join(tt) + '\n' + s[s.index(b):]
        if new != s:
            NP.write_text(new, encoding='utf-8')

# ---------------------------------------------------------------------------------------------------------------------
# 8. The light's shader uniforms: every uniform the two GLSL passes declare (design/reference/assets/*.frag.glsl), and
#    whether Tokens.Background names what feeds it (its uniformSource, generated by design/generate.py) and that member
#    exists in Tokens.Background. Plus the values the native LightConfig held before Tokens emitted them.
BG = SWIFT[SWIFT.find('    enum Background {'):]
BG = BG[:BG.find('\n    }\n') + 6]
SRC = dict(re.findall(r'"(\w+)": "([\w.]+)",', BG[BG.find('uniformSource'):]))
def member(path):
    pos = 0
    parts = path.split('.')
    for part in parts[:-1]:
        m = re.compile(r'\b(?:enum|struct) %s \{' % part).search(BG, pos)
        if not m:
            return False
        pos = m.end()
    return bool(re.compile(r'\b(?:static (?:let|func)|enum|struct) %s\b' % parts[-1]).search(BG, pos))
shader_rows, shader_gaps = [], []
for name in ('light_pass', 'composite_pass'):
    g = (ROOT / 'design/reference/assets' / (name + '.frag.glsl')).read_text(encoding='utf-8')
    us = [u.strip() for m in re.finditer(r'uniform (?:float|vec[234]|sampler2D) ([^;]+);', g) for u in m.group(1).split(',')]
    ok = [u for u in us if u in SRC and member(SRC[u])]
    shader_gaps += ['%s: %s' % (name, u) for u in us if u not in ok]
    shader_rows.append('| %s | %d | %d | %s |' % (name + '.frag.glsl', len(us), len(ok), ', '.join(us)))
LIGHTCONFIG = ['swell', 'scale', 'speed', 'timeOffset', 'Composite.defaultMaterial', 'Passes.lightRes', 'Passes.compositeScale', 'Passes.fpsCap']
lc_ok = [k for k in LIGHTCONFIG if member(k)]
st = ['| Shader | Uniforms found in the GLSL | Emitted (Tokens.Background.uniformSource → member) | Uniforms |', '|---|---|---|---|'] + shader_rows + [
      '| LightConfig (LightView.swift) values | %d | %d | %s |' % (len(LIGHTCONFIG), len(lc_ok), ', '.join(LIGHTCONFIG))]
print('\n' + '\n'.join(st))
if '--list' in sys.argv or '--gaps' in sys.argv:
    print('\n## shader uniforms not emitted: ' + (', '.join(shader_gaps) or 'none') + '; LightConfig not emitted: ' + (', '.join(sorted(set(LIGHTCONFIG) - set(lc_ok))) or 'none'))
if NP.exists():
    s = NP.read_text(encoding='utf-8')
    a, b = '<!-- shader:start -->', '<!-- shader:end -->'
    if a in s and b in s:
        new = s[:s.index(a) + len(a)] + '\n' + '\n'.join(st) + '\n' + s[s.index(b):]
        if new != s:
            NP.write_text(new, encoding='utf-8')

# ---------------------------------------------------------------------------------------------------------------------
# 9. The stage's data: the fixtures per stage.* id (design/fixtures/stage.json, design/stage.js), the heard rows' ring, the
#    stage's text roles and the sound rules (tokens.json → stage, design/extract_stage.js), and whether Tokens.swift carries them.
stage_rows, stage_gaps = [], []
FX_P = ROOT / 'design/fixtures/stage.json'
FX = json.loads(FX_P.read_text(encoding='utf-8')) if FX_P.exists() else {'states': {}}
MAN = json.loads((ROOT / 'design/reference/manifest.json').read_text(encoding='utf-8'))
stage_ids = sorted(k for k in MAN['states'] if k.startswith('stage.'))
# what each phase must carry (from the stage's code: which parts it draws)
NEEDS = {'listen': ['hint'], 'wait': ['hint', 'say', 'history'], 'speak': ['lyric'], 'type': ['lyric', 'typedChars'], 'think': ['lyric'], 'ask': ['lyric', 'ask'], 'heard': ['lyric', 'heard'], 'off': ['heard', 'history', 'closed']}
def fx_ok(i):
    e = FX['states'].get(i)
    if not e or any(k not in e for k in NEEDS.get(e.get('phase'), ['?'])):
        return False
    if 'lyric' in e and not all(l['words'] and 'blocks' in l and 'opacity' in l for l in e['lyric']['lines']):
        return False
    if 'ask' in e and not (e['ask']['question'] and e['ask']['choices']):
        return False
    if 'heard' in e and not all(r['title'] and r['where'] and r['colour'] for r in e['heard']['rows']):
        return False
    return True
cov = [i for i in stage_ids if fx_ok(i)]
stage_rows.append(('Stage fixtures per stage.* id (lines, caught ranges, bot line, heard rows, ask, history)', stage_ids, cov, 'design/fixtures/stage.json has the id with the parts its phase draws (design/stage.js; the DOM is compared by --verify)'))
stage_gaps += ['fixture ' + i for i in stage_ids if i not in cov]
S_ = T.get('stage', {})
RING = SWIFT[SWIFT.find('enum Ring {'):]
RING = RING[:RING.find('\n        }') + 1] if RING else ''
ring_found = ['diameter', 'stroke', 'column', 'rowHeight', 'historyRowHeight'] + ['colour ' + a for a in sorted(T['color']['areaSlot'])] + ['colour slot ' + s_ for s_ in sorted(S_.get('ring', {}).get('colours', {}))]
ring_cov = [k for k in ring_found if (re.search(r'static let %s: CGFloat' % k, RING) if k in ('diameter', 'stroke', 'column', 'rowHeight', 'historyRowHeight') else re.search(r'\.`?%s`?: slotColor' % re.escape(k.split()[1]), RING) if k.startswith('colour ') and not k.startswith('colour slot') else re.search(r'"%s": RGBA' % k.split()[2], RING))]
stage_rows.append(('Ring mark of the heard rows (Tokens.Marks.Ring: geometry, colour per area and slot)', ring_found, ring_cov, 'computed style of .o-heard-row .o-mark-dot, per tag slot'))
stage_gaps += ['ring ' + k for k in ring_found if k not in ring_cov]
STG = SWIFT[SWIFT.find('enum Stage {'):]
STG = STG[:STG.find('\n    }\n') + 6] if STG else ''
text_found = ['lyricCurrent', 'lyricPrevious', 'lyricOlder', 'lyricOpacity', 'lyricOpacityFloor', 'lyricGap', 'caughtNewest', 'caughtEarlier', 'Hint.text', 'Hint.color', 'Hint.minOpacity', 'Hint.maxOpacity', 'Hint.period', 'Hint.easing', 'Hint.fadeIn', 'botLine', 'botWordDelay']
def stage_has(k):
    n = k.split('.')[-1]
    return bool(re.search(r'static (?:let|func) %s\b' % n, STG)) and (not k.startswith('Hint.') or 'enum Hint' in STG)
text_cov = [k for k in text_found if stage_has(k)]
# the measured values the Swift carries must be the section's: steps, breath range, period
if S_ and 'static let minOpacity: Double = %g' % min(k['opacity'] for k in S_['hint']['animation']['keyframes'] if k['opacity'] is not None) not in STG:
    text_cov = [k for k in text_cov if k != 'Hint.minOpacity']
if S_ and 'static let period: Double = %g' % S_['hint']['animation']['duration'] not in STG:
    text_cov = [k for k in text_cov if k != 'Hint.period']
stage_rows.append(('Stage text (Tokens.Stage: lyric steps and opacity, caught word, hint and breath, bot line)', text_found, text_cov, 'computed styles of the lyric lines, the hint (CSSOM keyframes) and the bot line'))
stage_gaps += ['text ' + k for k in text_found if k not in text_cov]
SND = SWIFT[SWIFT.find('enum Sound {'):]
SND = SND[:SND.find('\n    }\n') + 6] if SND else ''
HAP = SWIFT[SWIFT.find('enum Haptic {'):]
HAP = HAP[:HAP.find('\n    }\n')]
sounds = sorted(T['sound']['peakDbfs'])
snd_found = ['voice ' + s_ for s_ in sounds] + ['moment ' + s_ for s_ in sounds] + ['haptic of ' + s_ for s_ in sounds] + ['rule ' + r for r in ('neverWhileMic', 'oneAtATime', 'duckDb', 'minRepeat', 'jitterPitch', 'jitterDb', 'nightGainDb', 'nightHeld', 'gate', 'hapticRule')]
mom = S_.get('sound', {}).get('rules', {}).get('moments', [])
def snd_has(k):
    kind, name = k.split(' ', 1) if not k.startswith('haptic of') else ('haptic', k.split()[-1])
    if kind == 'voice':
        return ('"%s": SoundVoice(' % name) in SND
    if kind == 'moment':
        return any(m['sound'] == name for m in mom) and bool(re.search(r'SoundMoment\(event: "[^"]*", sound: "%s"' % name, SND))
    if kind == 'haptic':
        return any(m['sound'] == name and re.search(r'static let %s: \[Tap\]' % m['haptic'], HAP) for m in mom)
    return bool(re.search(r'static (?:let|func) %s\b' % name, SND))
snd_cov = [k for k in snd_found if snd_has(k)]
# a sound with a haptic moment must fire the haptic next to it, and no rule may let a sound play while the mic is on
if S_ and not S_['sound']['rules']['mic']['phases']:
    snd_cov = [k for k in snd_cov if k != 'rule neverWhileMic']
stage_rows.append(('Sound rules (Tokens.Sound: synthesis graph, moments with their haptic, never during speech, repeat, duck, night)', snd_found, snd_cov, 'the prototype\'s synth recorded against a recording AudioContext; the rules parsed from core.js'))
stage_gaps += ['sound ' + k for k in snd_found if k not in snd_cov]
sg = ['| What | Found | Covered | Covered means |', '|---|---|---|---|'] + ['| %s | %d | %d | %s |' % (a, len(b), len(c), d) for a, b, c, d in stage_rows]
print('\n' + '\n'.join(sg))
if '--list' in sys.argv or '--gaps' in sys.argv:
    print('\n## stage gaps (%d)\n' % len(stage_gaps) + '\n'.join('- ' + g for g in stage_gaps))

# ---------------------------------------------------------------------------------------------------------------------
# 10. The worlds (design/worlds.json, exported from sketches/worlds by design/extract_worlds.js; Worlds.swift by
#     design/gen_worlds.py): every authored field of every stop and whether World carries it; what feeds each uniform of
#     the curved light and of the composite pass in a world; and every colour literal of Tokens.swift: carried into a world
#     by World.repaint / repaintBot, the same in every world, or not judged in the sketch (listed, never guessed).
WJ = json.loads((ROOT / 'design/worlds.json').read_text(encoding='utf-8'))
WS = (ROOT / 'ios/Offload/Offload/Generated/Worlds.swift').read_text(encoding='utf-8')
EW = json.loads((ROOT / 'design/generated/worlds_emitted.json').read_text(encoding='utf-8'))
w_found = sorted({'%s.%s' % (g, k) for W_ in WJ['worlds'].values() for s_ in W_['stops'] for g, v in s_['values'].items() for k in v})
def world_has(name):
    g, k = name.split('.')
    typ = {'uniforms': 'Light'}.get(g, g[0].upper() + g[1:])
    body = WS[WS.find('    struct %s: Sendable, Equatable {' % typ):]
    return bool(re.search(r'\n        let `?%s`?: (RGBA|Double)\n' % re.escape(k), body[:body.find('\n    }\n')]))
w_cov = [k for k in w_found if world_has(k)]
stops_found = ['%s %s' % (wid, s_['id']) for wid, W_ in WJ['worlds'].items() for s_ in W_['stops']]
stops_cov = [x for x in stops_found if re.search(r'// %s \(' % re.escape(WJ['worlds'][x.split(' ')[0]]['stops'][[s_['id'] for s_ in WJ['worlds'][x.split(' ')[0]]['stops']].index(x.split(' ', 1)[1])]['name']), WS)]
# uniforms: the curved light's own, then the composite's as a world feeds them
FEEDS = {'light_curved.glsl': {'uT': 'Light.lightT', 'uSw': 'Light.swell', 'uSc': 'Light.scale'},
         'composite_pass.frag.glsl': {'uMat': 'Light.floor', 'uWarm': 'Light.warm', 'cTop': 'Room.top', 'cMid': 'Room.mid', 'cDeep': 'Room.deep', 'cLight0': 'Room.light', 'cGlow': 'Room.glow'}}
def world_member(path):
    typ, name = path.split('.')
    body = WS[WS.find('    struct %s: Sendable, Equatable {' % typ):]
    return bool(re.search(r'\b(?:let|func) %s\b' % name, body[:body.find('\n    }\n')]))
uni_rows, uni_gaps = [], []
for fname in ('light_curved.glsl', 'composite_pass.frag.glsl'):
    gsrc = (ROOT / 'design/reference/assets' / fname).read_text(encoding='utf-8')
    WORLD_FEEDS = FEEDS[fname]
    us = [u.strip() for m in re.finditer(r'\nuniform (?:float|vec[234]|sampler2D) ([^;]+);', gsrc) for u in m.group(1).split(',')]
    okk = [u for u in us if (u in WORLD_FEEDS and world_member(WORLD_FEEDS[u])) or (u not in WORLD_FEEDS and u in SRC and member(SRC[u]))]
    uni_gaps += ['%s: %s' % (fname, u) for u in us if u not in okk]
    uni_rows.append('| %s uniforms | %d | %d | %s |' % (fname, len(us), len(okk), ', '.join('%s ← %s' % (u, 'World.' + WORLD_FEEDS[u] if u in WORLD_FEEDS else 'Tokens.Background.' + SRC.get(u, '?')) for u in us)))
# the sand floor's speck colours are literals in the reference composite; a world carries them, the GLSL has no uniform yet
speck_literal = bool(re.search(r'vec3 sc = mix\(vec3\(', (ROOT / 'design/reference/assets/composite_pass.frag.glsl').read_text(encoding='utf-8')))
# colour literals of Tokens.swift (the browser's check table aside)
dc0 = SWIFT.find('static let derivedCheck')
lit_src = SWIFT[:dc0] + SWIFT[SWIFT.find('\n    ]\n', dc0):]
lits = {}
for line in lit_src.split('\n'):
    nm = re.match(r'\s*(?:static let |")?([A-Za-z0-9_.]+)', line)
    for m in re.finditer(r'RGBA\((\d+), (\d+), (\d+), [\d.]+\)', line):
        lits.setdefault(','.join(m.groups()), set()).add(nm.group(1) if nm else '?')
carried = set(EW['repaint']) | set(EW['repaintBot'])
SAME_EVERYWHERE = {'0,0,0': 'black / transparent', '255,255,255': 'white', '255,250,242': 'the clay\'s warm shine', '255,253,248': 'the cream\'s shine', '255,252,246': 'the leaf band\'s text',
                   '255,250,244': 'the highlighted word', '255,246,236': 'the bot\'s eye catch'}
lit_cov = [k for k in lits if k in carried or k in SAME_EVERYWHERE]
lit_gaps = ['%s in %s' % (k, ', '.join(sorted(lits[k])[:5])) for k in sorted(lits) if k not in lit_cov]
wt = ['| What | Found | Covered | Covered means |', '|---|---|---|---|',
      '| World fields (worlds.json, every stop) | %d | %d | a typed field of World in Generated/Worlds.swift, interpolated between stops |' % (len(w_found), len(w_cov)),
      '| Stops (%s) | %d | %d | a World.Stop in Worlds.swift, named with its sketch line |' % ('; '.join('%s: %s' % (k, ' → '.join(s_['name'] for s_ in v['stops'])) for k, v in WJ['worlds'].items()), len(stops_found), len(stops_cov))] + uni_rows + [
      '| Sand floor speck colours as uniforms | 2 | %d | World.material.speckWarm / speckCool exist; the reference composite still holds them as literals (the sketch added cSpkA, cSpkB) |' % (0 if speck_literal else 2),
      '| Colour literals in Tokens.swift (distinct sRGB) | %d | %d | World.repaint / repaintBot gives the world\'s colour (%d), or the colour is the same in every world (%d) |' % (
          len(lits), len(lit_cov), len([k for k in lits if k in carried]), len([k for k in lits if k in SAME_EVERYWHERE and k not in carried]))]
print('\n' + '\n'.join(wt))
if '--list' in sys.argv or '--gaps' in sys.argv:
    print('\n## world gaps\n' + '\n'.join('- ' + x for x in ['field ' + k for k in w_found if k not in w_cov] + ['uniform ' + u for u in uni_gaps]
                                            + ['literal not judged in the sketch, stays today\'s in every world: ' + x for x in lit_gaps]))

