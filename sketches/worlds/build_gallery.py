#!/usr/bin/env python3
"""Builds sketches/worlds/gallery.html (round 2 of the worlds test) from files in the repo.

Inputs (read only):
  sketches/worlds/index.html        round 1: the skeleton's core CSS, the Kil theme CSS with per-world vars,
                                    and the home DOM snapshot (the real home, as the skeleton drew it)
  sketches/iskelet/themes/kil.js    the real light shader (two passes) and the floor tile generator
  sketches/worlds/gallery_src/*     worlds, colour helpers, page script, page CSS, notes

The shader is copied, then patched here with small uniform-driven additions (asserted string edits, so a
change in kil.js fails loudly instead of silently). With the new uniforms at their defaults the light is the
skeleton's own. Run: python3 sketches/worlds/build_gallery.py            -> gallery.html (round 2, sources gallery_src/)
     python3 sketches/worlds/build_gallery.py round3     -> round3.html (worlds.js and notes.html from round3_src/,
                                                            page, CSS and colour code shared from gallery_src/)
     A round's folder may also hold live.js (appended), page.js (replaces the gallery's), page.css (appended),
     light.glsl (a light of its own, uMode 5), leaves.js (prepended to the page script) and build.json
     ({"slim": true}: only what the round's phones show, see SLIM below).
"""
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(HERE, 'gallery_src')
ROUND = sys.argv[1] if len(sys.argv) > 1 else ''
OWN = os.path.join(HERE, ROUND + '_src') if ROUND else SRC   # the round's own worlds and notes
rd = lambda p: open(p, encoding='utf-8').read()

r1 = rd(os.path.join(HERE, 'index.html'))
kil = rd(os.path.join(ROOT, 'sketches', 'iskelet', 'themes', 'kil.js'))

# ---------- round 1: the two skeleton style blocks and the home DOM ----------
styles = re.findall(r'<style>(.*?)</style>', r1, re.S)
assert len(styles) == 3, 'index.html: expected three style blocks'
core_css, theme_css = styles[0], styles[1]
assert '.oli[data-theme="kil"]' in theme_css
# container knobs (round 4): the boxes behind things mix the plate with --w-box (default: the room's deep),
# the top rim has its own colour and strength, the quiet plate its own fill and rim, the strip window takes
# the world's highlight. Defaults (page.css) reproduce the theme exactly.
theme_css = theme_css.replace('&{background:var(--w-deep);', '&{background:var(--w-room-deep);', 1)
assert theme_css.count('var(--w-deep)') == 5
theme_css = theme_css.replace('var(--w-deep)', 'var(--w-box)').replace('&{background:var(--w-room-deep);', '&{background:var(--w-deep);', 1)
assert theme_css.count('inset 0 1px 0 rgba(var(--w-hi),.065)') == 7
theme_css = theme_css.replace('inset 0 1px 0 rgba(var(--w-hi),.065)', 'inset 0 1px 0 rgba(var(--w-rimc),var(--w-rim-a))')
q = '.o-thing.is-quiet{background:transparent;box-shadow:inset 0 0 0 1.25px rgba(var(--w-hi),.11)}'
assert q in theme_css
theme_css = theme_css.replace(q, '.o-thing.is-quiet{background:var(--w-quiet-bg);box-shadow:inset 0 0 0 1.25px var(--w-quiet-rim)}')

def element(html, start):
    """outer HTML of the <div> starting at index start (balanced div count)"""
    depth, i = 0, start
    for m in re.compile(r'<(/?)div\b[^>]*>').finditer(html, start):
        depth += -1 if m.group(1) else 1
        if depth == 0:
            return html[start:m.end()]
    raise ValueError('unbalanced div')

i = r1.find('<div class="oli" id="oli"')
assert i > 0
oli = element(r1, i)
# the snapshot's inline token style had unescaped double quotes (font name): fix them so the tokens apply
oli = oli.replace('"SF Pro Rounded"', "'SF Pro Rounded'")
oli = oli.replace(' id="oli"', '')
oli = oli.replace('<canvas class="o-bg-gl" id="gl"></canvas>', '<canvas class="o-bg-gl"></canvas>')
assert '<canvas class="o-bg-gl"></canvas>' in oli
# per-tile ids: the bot rig gradients and the mark gradients get a suffix, so each tile keeps its own colours
oli = re.sub(r'(id="|url\(#)(oli-rig-1-[a-z]+)', r'\1\2__K__', oli)
oli = re.sub(r'url\(#(mk-[a-z]+)\)', r'url(#\1__K__)', oli)
defs = re.search(r'<svg id="kil-mk-defs".*?</svg>', r1, re.S).group(0)
defs = defs.replace('id="kil-mk-defs"', 'class="mk-defs"')
defs = re.sub(r'id="(mk-[a-z]+)"', r'id="\1__K__"', defs)
# the press gradient keeps the plum shade literal in round 1: give it the world's shade
defs = defs.replace('stop-color="#08040e"', 'style="stop-color:rgb(var(--w-shade))"')
home = oli.replace('<div class="o-bg"', defs + '<div class="o-bg"', 1)

# round 7: a round may ask for a slim page (OWN/build.json {"slim": true}): only what its phones show. The home keeps
# the overview, the day strip and today's plates; the groups below the fold, the coming section and the past line go
# (never on screen at the phone's resting scroll). The light keeps only the round's own branch (below).
import json
SLIM = os.path.exists(os.path.join(OWN, 'build.json')) and json.loads(rd(os.path.join(OWN, 'build.json'))).get('slim')
if SLIM:
    n0 = len(home)
    while '<div class="o-stack ' in home:
        i = home.find('<div class="o-stack ')
        home = home[:i] + home[i + len(element(home, i)):]
    i = home.find('<section class="o-section o-coming"'); j = home.find('</section>', i)
    assert i > 0 and '<section' not in home[i + 1:j]
    home = home[:i] + home[j + len('</section>'):]
    home, k = re.subn(r'<button class="o-past-line".*?</button>', '', home, flags=re.S)
    assert k == 1 and 'o-today' in home and 'o-overview' in home
    print('slim home:', n0, '->', len(home), 'chars')

# ---------- kil.js: the real shader and tile generator ----------
def tpl(name):
    m = re.search(r'const ' + name + r' = (?:HEAD \+ )?`(.*?)`;', kil, re.S)
    assert m, name
    return m.group(1)

HEAD, LIGHT, COMP = tpl('HEAD'), tpl('LIGHT'), tpl('COMPOSITE')
m = re.search(r'\n  function makeTile\(\) \{.*?\n    return out;\n  \}\n', kil, re.S)
assert m
make_tile = m.group(0)

def patch(src, old, new):
    assert src.count(old) == 1, 'shader anchor not found once: ' + old[:60]
    return src.replace(old, new)

# LIGHT: + uMode (0 skeleton caustics, 1 diffuse banks, 2 caustic net), uDap (bank sharpness)
LIGHT = patch(LIGHT, 'uniform vec3 uSet;\n', '''uniform vec3 uSet;
uniform float uMode, uDap;   // gallery copy only
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// one layer of the caustic net: the gap between the nearest and second nearest of jittered, drifting cell
// centres is small only near a cell border, so it draws thin curved filaments with soft dark cells between
// (9 cells per layer; two layers = 18 loop steps per pixel, at half resolution)
float cnet(vec2 x, float t) {
  vec2 n = floor(x), f = fract(x); float F1 = 8., F2 = 8.;
  for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
    vec2 g = vec2(float(i), float(j)), o = h2(n + g); o = .5 + .42 * sin(t * (.7 + .6 * o.yx) + TAU * o);
    vec2 r = g + o - f; float d = dot(r, r);
    if (d < F1) { F2 = F1; F1 = d; } else if (d < F2) { F2 = d; } }
  return sqrt(F2) - sqrt(F1); }
''')
LIGHT = patch(LIGHT, '''  vec2 I = .25 * (caus2(p + o, uT, uSc, m, .2) + caus2(p - o, uT, uSc, m, .2) + caus2(p + o2, uT, uSc, m, .2) + caus2(p - o2, uT, uSc, m, .2));
  vec2 L = vec2(.9 * (I.x - 1.), .45 * (I.y - 1.)) * mask * (1. + .12 * uListen);
''', '''  vec2 L = vec2(0.);
  if (uMode < .5) {
  vec2 I = .25 * (caus2(p + o, uT, uSc, m, .2) + caus2(p - o, uT, uSc, m, .2) + caus2(p + o2, uT, uSc, m, .2) + caus2(p - o2, uT, uSc, m, .2));
  L = vec2(.9 * (I.x - 1.), .45 * (I.y - 1.)) * mask * (1. + .12 * uListen);
  } else if (uMode < 1.5) {
    // diffuse banks: two slow noise fields drifting at different angles; no lines, no axis
    float f1 = vnoise(p / (vec2(300., 170.) * uSc) + vec2(uT * .05, uT * .017));
    float f2 = vnoise(p / (vec2(190., 130.) * uSc) + vec2(-uT * .034, 3.1 + uT * .022));
    float bk = f1 * .62 + f2 * .48; bk = mix(bk, smoothstep(.42, .78, bk), uDap);
    L = vec2(1.1 * (bk - .42), .5 * (f2 - .5)) * uSw * mix(.35, 1., exp(-ty / .45));
  } else if (uMode < 2.5) {
    // caustic net: a warped domain (no grid, no axis), two rotated layers of drifting cells; where the
    // two meet the filament brightens, so lines merge and split; the width breathes slowly
    float t = uT * .3;
    vec2 q = p / (112. * uSc);
    // two octaves of warp bend the straight cell borders into curves and mix big cells with small ones
    q += .75 * vec2(vnoise(q * .38 + vec2(t * .22, 1.7)), vnoise(q * .38 + vec2(4.3, -t * .2))) - .375;
    q += .3 * vec2(vnoise(q * 1.1 + vec2(-t * .3, 7.1)), vnoise(q * 1.1 + vec2(2.9, t * .26))) - .15;
    vec2 q2 = mat2(.8, -.6, .6, .8) * q * 1.62 + 3.1;
    float e1 = cnet(q, t), e2 = cnet(q2, t * 1.17 + 2.);
    float w = mix(.045, .11, vnoise(q * .5 + t * .08));
    float along = .45 + .55 * vnoise(q * 1.7 - t * .15);   // brightness varies along a filament
    float n1 = exp(-e1 / w) * along, n2 = exp(-e2 / (w * .85));
    float net = n1 * .8 + n2 * .22 + n1 * n2 * .7 + .18 * exp(-e1 / (w * 4.));   // + a soft halo
    float br = .86 + .14 * sin(uT * .21 + vnoise(q * .2) * 4.);   // slow breathing
    // broad, slow patches: the net is bright in some places and nearly gone in others, as on a real floor
    float patch = smoothstep(.15, .85, vnoise(p / 250. + vec2(uT * .018, -uT * .011)) * .7 + vnoise(p / 140. - vec2(uT * .014, 2.)) * .45);
    L = vec2(1.1 * (net * (.25 + .95 * patch) - .2), .4 * (n2 - .15) + .25 * (patch - .5)) * uSw * br * mix(.45, 1., exp(-ty / .5));
  } else if (uMode < 3.5) {
    // curved net (round 3): the filaments are level lines of smooth noise, so they meander and close into
    // round, uneven cells with no straight piece; two rotated fields cross, and where they meet it brightens
    float t = uT * .3;
    vec2 q = mat2(.83, -.56, .56, .83) * p / (100. * uSc);
    q += .55 * vec2(vnoise(q * .5 + vec2(t * .2, 1.7)), vnoise(q * .5 + vec2(4.3, -t * .18))) - .275;
    float a = vnoise(q + vec2(t * .25, -t * .1)) * .66 + vnoise(q * 2.03 + vec2(-t * .2, t * .3) + 5.) * .34;
    float b = vnoise(mat2(.6, -.8, .8, .6) * q * 1.3 + vec2(t * .15, 2.)) * .66 + vnoise(q * 2.6 - t * .25 + 9.) * .34;
    float w = mix(.014, .03, vnoise(q * .6 + t * .1));
    float r1 = exp(-abs(a - .5) / w), r2 = exp(-abs(b - .5) / (w * 1.2));
    float net = r1 * .75 + r2 * .5 + r1 * r2 * .8 + .14 * exp(-abs(a - .5) / (w * 5.));
    float br = .86 + .14 * sin(uT * .21 + vnoise(q * .2) * 4.);
    float patch = smoothstep(.15, .85, vnoise(p / 250. + vec2(uT * .018, -uT * .011)) * .7 + vnoise(p / 140. - vec2(uT * .014, 2.)) * .45);
    L = vec2(1.1 * (net * (.25 + .95 * patch) - .2), .4 * (r2 - .15) + .25 * (patch - .5)) * uSw * br * mix(.45, 1., exp(-ty / .5));
  } else {
    // leaf shade (round 5): many small soft openings in a drifting canopy, gathered in broad soft patches
    // of open sky; no single gap is bright or sharp enough to read as a stain; a slow sway
    float t = uT * .2;
    vec2 q = mat2(.8, -.6, .6, .8) * p / (30. * uSc) + vec2(sin(t * .7) * .12, cos(t * .53) * .1);
    float c1 = vnoise(q + vec2(t * .04, 0.)) * .6 + vnoise(q * 1.93 + vec2(3., -t * .05)) * .4;
    float open = smoothstep(.25, .75, vnoise(p / 190. + vec2(t * .025, -t * .018)) * .65 + vnoise(p / 110. - vec2(t * .02, 4.)) * .35);
    float gap = smoothstep(.52, .82, c1) * open;
    L = vec2(.85 * (gap - .08) + .28 * (open - .5), .3 * (open - .5)) * uSw * mix(.55, 1., exp(-ty / .6));
  }
''')
# round 6: a round may bring its own light as uMode 5 (OWN/light.glsl), inserted before the leaf shade
if os.path.exists(os.path.join(OWN, 'light.glsl')) and not SLIM:
    LIGHT = patch(LIGHT, '  } else {\n    // leaf shade', '  } else if (uMode > 4.5) {\n' + rd(os.path.join(OWN, 'light.glsl')).rstrip() + '\n  } else {\n    // leaf shade')
# slim: the light pass is the skeleton's head and tail around the round's own light alone (no caustics, no other modes)
if SLIM:
    t0 = LIGHT.find('void main() {'); t1 = LIGHT.find('  // thinking:')
    assert t0 > 0 and t1 > t0 and os.path.exists(os.path.join(OWN, 'light.glsl'))
    LIGHT = ('uniform float uT, uSw, uSc, uListen, uThink;\nuniform vec3 uSet;\nuniform float uMode, uDap;   // gallery copy only\n'
             'void main() {\n  vec2 p = ptOf(gl_FragCoord.xy); float ty = p.y / H;\n  vec2 L = vec2(0.);\n'
             + rd(os.path.join(OWN, 'light.glsl')).rstrip() + '\n' + LIGHT[t1:])
# COMPOSITE: + uBelow (a low glow from below), cSpkA/cSpkB (sand speck colours; defaults are the skeleton's)
COMP = patch(COMP, 'uniform vec3 cTop, cMid, cDeep, cLight0, cGlow;\n',
             'uniform vec3 cTop, cMid, cDeep, cLight0, cGlow;\nuniform float uBelow;   // gallery copy only\nuniform vec3 cSpkA, cSpkB;\n')
COMP = patch(COMP, 'vec3 sc = mix(vec3(1., .82, .64), vec3(.8, .72, 1.), step(.5, T.a));', 'vec3 sc = mix(cSpkA, cSpkB, step(.5, T.a));')
COMP = patch(COMP, 'float e = smoothstep(.26, 1., ty); col = mix(col, cDeep, .62 * e * e * (3. - 2. * e));', '''float e = smoothstep(.26, 1., ty); col = mix(col, cDeep, .62 * (1. - .6 * uBelow) * e * e * (3. - 2. * e));
  // glow from below: a broad warm bank under the bottom edge, breathing very slowly (no flicker)
  vec2 s3 = (p - vec2(195., H * 1.05)) / vec2(330., H * .38);
  float brt = .9 + .1 * sin(uT * .45) * sin(uT * .29 + 1.3);
  col += mix(cGlow, cLight, .3) * uBelow * .42 * brt * exp(-dot(s3, s3)) * (1. + tooth * .4);''')

js_str = lambda s: '`' + s.replace('\\', '\\\\').replace('`', '\\`').replace('${', '\\${') + '`'
shader_js = ('/* the skeleton light (sketches/iskelet/themes/kil.js), copied at build time and patched in build_gallery.py */\n'
             'const SH_HEAD = ' + js_str(HEAD) + ';\nconst SH_LIGHT = SH_HEAD + ' + js_str(LIGHT) + ';\nconst SH_COMP = SH_HEAD + ' + js_str(COMP) + ';\n'
             + make_tile.strip() + '\n')

page = rd(os.path.join(SRC, 'page.html'))
# round 6: a round may bring its own page script (instead of the gallery's) and extra page CSS
own = lambda n: os.path.join(OWN, n) if os.path.exists(os.path.join(OWN, n)) else None
page_js = own('page.js') or os.path.join(SRC, 'page.js')
pre_js = rd(own('leaves.js')) if own('leaves.js') else ''   # round 7: the leaf shadow layers, before the page script
page_css = rd(os.path.join(SRC, 'page.css')) + (rd(own('page.css')) if own('page.css') else '')
out = (page
       .replace('/*CORE_CSS*/', core_css)
       .replace('/*THEME_CSS*/', theme_css)
       .replace('/*PAGE_CSS*/', page_css)
       .replace('<!--NOTES-->', rd(os.path.join(OWN, 'notes.html')))
       .replace('<!--HOME-->', home)
       .replace('/*COLOR_JS*/', rd(os.path.join(SRC, 'color.js')))
       .replace('/*WORLDS_JS*/', rd(os.path.join(OWN, 'worlds.js')))
       .replace('/*SHADER_JS*/', shader_js)
       .replace('/*PAGE_JS*/', pre_js + rd(page_js) + (rd(os.path.join(OWN, 'live.js')) if os.path.exists(os.path.join(OWN, 'live.js')) else '')))
assert not re.search(r'/\*[A-Z_]+_(CSS|JS)\*/|<!--(NOTES|HOME)-->', out)
assert not re.search(r'(src|href)="https?:', out), 'no external requests'
dst = os.path.join(HERE, (ROUND or 'gallery') + '.html')
open(dst, 'w', encoding='utf-8').write(out)
print('wrote', dst, len(out.encode('utf-8')), 'bytes')
