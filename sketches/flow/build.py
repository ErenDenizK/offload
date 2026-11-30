#!/usr/bin/env python3
"""Builds sketches/flow/index.html (the first-run flow) as one self-contained file.

Copied (read only, never edited):
  sketches/worlds/round5.html      the skeleton's core CSS, the Kil theme CSS with world vars, the material fixes,
                                   the home DOM template (pieces by data-k, area marks), colour helpers (OKC),
                                   the three worlds (round 5), the light shaders, floor tile, dress(), renderer
  sketches/worlds/round5_src/live.js   mix() and at(): a world between two stops
  sketches/iskelet/core.js         the synthesised sounds (tick, whole, drop, listen, held)
Own sources: sketches/flow/src/{page.html, flow.css, flow.js, notes.html}
Run: python3 sketches/flow/build.py
"""
import os, re, json

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
rd = lambda *p: open(os.path.join(ROOT, *p), encoding='utf-8').read()
r5 = rd('sketches', 'worlds', 'round5.html')
live = rd('sketches', 'worlds', 'round5_src', 'live.js')
core = rd('sketches', 'iskelet', 'core.js')
src = lambda n: open(os.path.join(HERE, 'src', n), encoding='utf-8').read()

def cut(s, a, b, inc_b=False):
    i = s.find(a); assert i >= 0, a
    j = s.find(b, i + len(a)); assert j >= 0, b
    return s[i:j + (len(b) if inc_b else 0)]

# ---------- CSS ----------
styles = re.findall(r'<style>(.*?)</style>', r5, re.S)
assert len(styles) == 3
fixes = styles[2].split('/* ---------- the gallery page')[0]
assert '.oli .o-bg-gl.is-on' in fixes

# ---------- template: pieces and marks ----------
tpl = cut(r5, '<template id="tpl">', '</template>')[len('<template id="tpl">'):]
tpl = tpl.replace('__K__', '')

def element(html, start, tag):
    depth = 0
    for m in re.compile(r'<(/?)' + tag + r'\b[^>]*>').finditer(html, start):
        depth += -1 if m.group(1) else 1
        if depth == 0:
            return html[start:m.end()]
    raise ValueError('unbalanced')

pieces = {}
for k in ['over', 'shape', 'dl', 'anne', 'stack:g:Ev', 'coming']:
    i = tpl.find('data-k="%s"' % k); assert i > 0, k
    st = tpl.rfind('<', 0, i)
    tag = re.match(r'<([a-z]+)', tpl[st:]).group(1)
    pieces[k] = element(tpl, st, tag)
marks = {}
for v in re.findall(r'<svg class="kil-mk kil-mk-r".*?</svg>', tpl, re.S):
    m = re.search(r'var\(--o-tag-([a-z]+)\)', v)
    if m and m.group(1) not in marks: marks[m.group(1)] = v
assert len(marks) == 6, marks.keys()
defs = cut(tpl, '<svg class="mk-defs"', '</svg>', True)

# ---------- scripts ----------
scr = cut(r5, '<script>', '</script>')[len('<script>'):]
okc = cut(scr, '/* Colour helpers', '/* Worlds, round 5')
worlds = cut(scr, '/* Worlds, round 5', '/* the skeleton light')
shaders = cut(scr, '/* the skeleton light', '/* ---------- the gallery: one tile')
prep = cut(scr, '/* worlds: full token set', '/* one phone: the real home')
renderer = cut(scr, '/* ---------- the shared light renderer', '/* ---------- the grid')
# the reveal (birth: the room lit from the bot outward) and the live uniforms (listen, think, a thing settling)
a = 'col += (hash(gl_FragCoord.xy) - .5) / 255.;'
assert shaders.count(a) == 1
shaders = shaders.replace(a, '''// flow: the reveal; outside its radius the room is its own deepest dark (never black)
  float rvd = length(p - uRevC), rvr = uRev * 1150.;
  col = mix(cDeep * .32, col, 1. - smoothstep(rvr - 240., rvr + 10., rvd));
  ''' + a)
b = 'uniform vec3 cSpkA, cSpkB;'
assert shaders.count(b) == 1
shaders = shaders.replace(b, b + '\nuniform float uRev; uniform vec2 uRevC;')
c = 'uListen: 0, uThink: u.think, uSet: [0, 0, -1]'
assert renderer.count(c) == 1
renderer = renderer.replace(c, 'uListen: XU.listen, uThink: u.think + XU.think, uSet: XU.set')
d = 'uBelow: u.below,'
assert renderer.count(d) == 1
renderer = renderer.replace(d, 'uBelow: u.below, uRev: XU.rev, uRevC: XU.revc,')
prep = prep.replace("window.__worlds = ", "window.__worldsChk = ")
mixfn = cut(live, '  function mix(A, B, f) {', '  const sameLight')
# sounds: the skeleton's recipes as they are
snd = cut(core, '  const dB = x => Math.pow(10, x / 20);', '  const SOUND = OLI.sound = {')
snd = snd.replace('  OLI.HAPTICS = HAPTICS;\n', '').replace('  OLI.SOUND_NORM = NORM;\n', '')
assert 'OLI' not in snd

page = src('page.html')
out = (page.replace('/*CORE_CSS*/', styles[0]).replace('/*THEME_CSS*/', styles[1]).replace('/*FIX_CSS*/', fixes)
       .replace('/*FLOW_CSS*/', src('flow.css')).replace('<!--DEFS-->', defs).replace('<!--NOTES-->', src('notes.html')))
js = '\n'.join([
    "'use strict';",
    'const FW = 390, NEW_LIGHT = {}, XU = {listen: 0, think: 0, set: [0, 0, -1], rev: 1, revc: [195, 380]};',
    okc, worlds, shaders, prep, renderer,
    'const PIECES = ' + json.dumps(pieces, ensure_ascii=False) + ';',
    'const MARKS = ' + json.dumps(marks, ensure_ascii=False) + ';',
    'const WMIX = (function () { const byId = id => WORLDS.find(w => w.id === id);\n' + mixfn +
    '  function at(fam, s) { const st = fam.stops.map(byId), n = st.length - 1, x = Math.max(0, Math.min(1, s)) * n, i = Math.min(n - 1, Math.floor(x));\n'
    '    return n === 0 ? st[0] : mix(st[i], st[i + 1], x - i); }\n  return {mix, at}; })();',
    'const SYN = (function () {\n' + snd + '\n  return {dB, PEAK, TIMBRE, RECIPES, NORM, noiseBuf, env, MASTER}; })();',
    src('flow.js')])
assert '</script' not in js
out = out.replace('/*FLOW_JS*/', js)
open(os.path.join(HERE, 'index.html'), 'w', encoding='utf-8').write(out)
print('index.html', len(out))
