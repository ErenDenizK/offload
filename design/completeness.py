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
