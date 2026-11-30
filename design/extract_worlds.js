#!/usr/bin/env node
/* Exports the approved worlds from the browser sketch (sketches/worlds/round5.html) into design/worlds.json, and the
   curved caustic light into design/reference/assets/light_curved.glsl.

     node design/extract_worlds.js            writes both files
     node design/extract_worlds.js --check    exits 1 if either is out of date

   Nothing here is a copied number. The sketch's own sources are run or parsed:
     sketches/worlds/gallery_src/color.js      OKLCH helpers and the derivation of a world (run)
     sketches/worlds/round5_src/worlds.js      the authored worlds (run)
     sketches/worlds/gallery_src/page.js       the per-world defaults and dress(): world -> CSS properties (run)
     sketches/worlds/gallery_src/page.css      the container defaults and the day bar window (parsed)
     sketches/worlds/index.html                the theme CSS the sketch page is built from: plate recipes, cream (parsed)
     sketches/worlds/build_gallery.py          the curved light, patched into the skeleton's light there (parsed)
     design/reference/assets/light_pass.frag.glsl   the skeleton's light: the head and the tail the curved light shares
   What is approved (decision log §57, ledger T72) is the one thing written by hand: APPROVED below.

   Stone at fullness 0 is today's app. Where round 1 of the sketch replaced a plum literal of the skeleton by a world
   variable whose Erik value is not that literal, the stop keeps today's value from design/tokens.json and names the
   sketch's own in `pins` (so World.stone(0) is today, exactly). design/test_design.py proves the equality. */
'use strict';
const fs = require('fs'), path = require('path'), vm = require('vm');
const ROOT = path.resolve(__dirname, '..'), W = path.join(ROOT, 'sketches', 'worlds');
const rd = p => fs.readFileSync(path.join(ROOT, p), 'utf8');
const need = (ok, what) => { if (!ok) { console.error('extract_worlds: ' + what); process.exit(2); } };
const lineOf = (src, needle) => { const i = src.indexOf(needle); need(i >= 0, 'anchor not found: ' + needle); return src.slice(0, i).split('\n').length; };

/* the owner's ruling: which sketch family is which world, and its stops in slider order (0 … 1, evenly spaced as the
   sketch's at() does). Wood ('orman') is not approved: add it here when it is. */
const APPROVED = [
  {id: 'stone', family: 'tas', stops: ['erik', 'erik-lamba', 'erik-mucevher'], ruling: 'decision log §57; ledger D70#1, T72'},
  {id: 'water', family: 'su', stops: ['lagun', 'derin'], ruling: 'decision log §57; ledger D70#3-4, D59#26'}
];
const LIGHTS = {0: 'seafloor', 3: 'curved'};   // the sketch's uMode -> the light function id
const F = {color: 'sketches/worlds/gallery_src/color.js', worlds: 'sketches/worlds/round5_src/worlds.js', page: 'sketches/worlds/gallery_src/page.js',
  css: 'sketches/worlds/gallery_src/page.css', theme: 'sketches/worlds/index.html', build: 'sketches/worlds/build_gallery.py',
  light: 'design/reference/assets/light_pass.frag.glsl'};
const S = Object.fromEntries(Object.entries(F).map(([k, p]) => [k, rd(p)]));
const TOK = JSON.parse(rd('design/tokens.json'));

/* ---------- run the sketch: worlds, their defaults, and dress() ---------- */
const a0 = S.page.indexOf('/* worlds: full token set'), a1 = S.page.indexOf('/* one phone:');
need(a0 > 0 && a1 > a0 && S.page.slice(a0, a1).includes('function dress(oli, w)'), 'page.js: the worlds block and dress() not found');
const box = {NEW_LIGHT: {}}; box.window = box; vm.createContext(box);
vm.runInContext(S.color + '\n' + S.worlds + '\n' + S.page.slice(a0, a1) + '\nthis.__dress = dress;', box);
const OKC = box.OKC, byId = id => box.WORLDS.find(w => w.id === id);
function dressed(w) { const p = {}; box.__dress({style: {setProperty: (k, v) => { p[k] = String(v); }}}, w); return p; }

/* ---------- parse the sketch's CSS ---------- */
const theme = S.theme.match(/<style>([\s\S]*?)<\/style>/g)[1];
const cssRule = (src, sel, must) => { const re = new RegExp(sel.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '\\{([^}]*)\\}', 'g'); let m;
  while ((m = re.exec(src))) if (!must || m[1].includes(must)) return m[1]; need(false, 'CSS rule not found: ' + sel + (must ? ' with ' + must : '')); };
const boxMix = (sel, must, n = 0) => { const r = [...cssRule(theme, sel, must).matchAll(/color-mix\(in oklab,var\(--w-surface\) (\d+)%,var\(--w-deep\)\)/g)]; need(r.length > n, sel + ': box mix ' + n); return +r[n][1]; };
// build_gallery.py turns every var(--w-deep) of these five mixes into var(--w-box): the box behind things
const BOX_MIX = {stackGround: boxMix('.o-stack', 'background:linear-gradient'), stackLayer1: boxMix('.o-stack', '--o-pl:1', 0), stackLayer2: boxMix('.o-stack', '--o-pl:1', 1),
  workBack: boxMix('.o-work-back'), stripBox: boxMix('.o-dl-box')};
need(S.build.includes("theme_css.replace('var(--w-deep)', 'var(--w-box)')"), 'build_gallery.py no longer maps the box mixes to --w-box');
const hexIn = (rule, re) => { const m = rule.match(re); need(m, 'cream literal not found: ' + re); return m[1]; };
const part = cssRule(theme, '.o-menu-part', 'radial-gradient');
const CREAM = {mid: hexIn(part, /var\(--w-cream-a\),(#\w{6}) 60%/), low: hexIn(part, /60%,(#\w{6})\)/),
  menuChosen: hexIn(cssRule(theme, '.o-menu-part.is-chosen'), /,(#\w{6});box-shadow/), menuHead: hexIn(cssRule(theme, '.o-menu-head'), /,(#\w{6});box-shadow/),
  menuHeadText: hexIn(cssRule(theme, '.o-menu-head'), /color:(#\w{6})/)};
const dflt = cssRule(S.css, '.oli', '--w-box');   // container defaults: with them a world looks as the theme does
const DEF = {rimA: +hexIn(dflt, /--w-rim-a:([\d.]+)/), quietRimA: +hexIn(dflt, /--w-quiet-rim:rgba\(var\(--w-hi\),([\d.]+)\)/)};
need(/--w-box:var\(--w-deep\)/.test(dflt) && /--w-rimc:var\(--w-hi\)/.test(dflt) && /--w-quiet-bg:transparent/.test(dflt), 'page.css: container defaults changed');
const win = cssRule(S.css, '.oli[data-theme="kil"] .o-dl-win');
const DAYBAR = {a: +hexIn(win, /background:rgba\(var\(--w-hi\),([\d.]+)\)/)};

/* ---------- colours as [r, g, b, a] ---------- */
const hex = h => { need(/^#[0-9a-f]{6}$/i.test(h), 'not a hex colour: ' + h); return [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(1); };
const rgba = s => { const m = String(s).match(/^rgba\((\d+),\s*(\d+),\s*(\d+),\s*([\d.]+)\)$/); need(m, 'not rgba(): ' + s); return [+m[1], +m[2], +m[3], +m[4]]; };
const trip = (s, a) => s.split(',').map(Number).concat(a);
const col = v => v.startsWith('#') ? hex(v) : rgba(v);
const tok = k => TOK.color.tokens[k].srgb8.slice(0, 3).concat(TOK.color.tokens[k].srgb8[3] ?? 1);
const part0 = (name, f) => { const p = TOK.surfaces.parts[name]; need(p, 'tokens.json: surfaces.parts.' + name); return f(p); };
const same = (a, b) => a.length === b.length && a.every((v, i) => v === b[i]);

const SLOT = TOK.color.areaSlot;   // area key -> the theme's tag slot (okul -> lilac …)
function valuesOf(w) {
  const c = w.col, P = dressed(w), hi = P['--w-hi'], shade = P['--w-shade'], cshade = P['--w-cshade'];
  const v = {
    palette: {ink: col(P['--o-ink']), surface: col(P['--o-surface']), surface2: col(P['--o-surface-2']), surface3: col(P['--o-surface-3']),
      fg: col(P['--o-fg']), fg2: col(P['--o-fg-2']), fg3: col(P['--o-fg-3']), fg4: col(P['--o-fg-4']), on: col(P['--o-on']), accent: col(P['--o-accent']),
      control: col(P['--w-ctl']), line: col(P['--o-line']), line2: col(P['--o-line-2']), scrim: col(P['--o-scrim']), stageVeil: col(P['--o-stage-veil'])},
    room: {top: hex(c.top), mid: hex(c.mid), deep: col(P['--w-deep']), light: hex(c.light), glow: hex(c.glow)},
    material: {highlight: trip(hi, 1), shade: trip(shade, 1), rim: P['--w-rimc'] ? trip(P['--w-rimc'], +P['--w-rim-a']) : trip(hi, DEF.rimA), markLow: col(P['--w-mklo']),
      speckWarm: w.spk3[0].map(x => Math.round(x * 255)).concat(1), speckCool: w.spk3[1].map(x => Math.round(x * 255)).concat(1)},
    plates: {box: col(P['--w-box'] || P['--w-deep']), quietGround: P['--w-quiet-bg'] ? col(P['--w-quiet-bg']) : [0, 0, 0, 0],
      quietRim: P['--w-quiet-rim'] ? col(P['--w-quiet-rim']) : trip(hi, DEF.quietRimA), dayBarWindow: trip(hi, DAYBAR.a),
      highlightBase: col(P['--o-surface-2']), workTodayInset: trip(shade, 1)},
    cream: {top: col(P['--w-cream-a']), bottom: col(P['--w-cream-b']), mid: hex(CREAM.mid), low: hex(CREAM.low), shade: trip(cshade, 1), shadeSoft: trip(cshade, 1),
      menuChosen: hex(CREAM.menuChosen), menuHead: hex(CREAM.menuHead), menuHeadText: hex(CREAM.menuHeadText)},
    marks: Object.fromEntries(Object.keys(SLOT).sort().map(a => [a, col(P['--o-tag-' + SLOT[a]])])),
    bot: {body: col(P['--w-bot']), highlight: col(P['--w-bot-hi']), highlight2: col(P['--w-bot-hi2']), low: col(P['--w-bot-lo']), shadow: col(P['--w-bot-sh']),
      eye: col(P['--w-bot-eye']), blush: col(P['--w-bot-blush']), glow: col(P['--w-bot-hi2'])},
    uniforms: {swell: w.u.sw, scale: w.u.sc, speed: w.u.speed, warm: w.u.warm}
  };
  need(w.u.below === 0 && w.u.dap === 0 && w.u.think === 0, w.id + ': uses a light input (below, dap, think) that worlds.json does not carry');
  return v;
}

/* today's values where the sketch's Erik is not the skeleton's literal (see the header) */
function pinsFor(v) {
  const hl = TOK.color.derivedRecipes['highlight.ground'].match(/(#\w{6})\)$/);
  need(hl, 'tokens.json: the highlight ground no longer ends in a literal');
  const P = [
    ['plates.highlightBase', hex(hl[1]), 'tokens.json color.derivedRecipes highlight.ground: the skeleton mixes toward this literal; the sketch toward surface-2'],
    ['material.rim', TOK.color.resolved[TOK.shadow.lift[0].color].srgb8, 'tokens.json shadow.lift[0] as the browser resolves it: .065 becomes 17/255, printed .067; Tokens.swift holds that'],
    ['plates.dayBarWindow', part0('strip.window', p => p.ground), 'tokens.json surfaces.parts strip.window: the skeleton uses fg; the sketch the world\'s highlight'],
    ['plates.workTodayInset', part0('work.day.today', p => p.shadows.find(s => s.inset).color.slice(0, 3).concat(1)), 'tokens.json surfaces.parts work.day.today inset: a plum of its own; the sketch uses the shade'],
    ['cream.shadeSoft', part0('menu.part', p => p.fills[0].stops[3].color.slice(0, 3).concat(1)), 'tokens.json surfaces.parts menu.part gradient: a second cream shade; the sketch has one'],
    ['bot.glow', TOK.botDrawing.drawing.defs.find(d => d.id === 'g').stops[0].color, 'tokens.json botDrawing gradient g: its own tone; the sketch uses the body\'s second highlight']
  ];
  const out = [];
  for (const [key, today, why] of P) { const [g, k] = key.split('.'); if (!same(v[g][k], today)) { out.push({field: key, sketch: v[g][k], today, why}); v[g][k] = today; } }
  return out;
}

/* ---------- derived finals: the plate of every state, as the sketch's CSS mixes it (CSS color-mix in OKLab) ---------- */
// floats until the end: a nested mix is not rounded to 8 bits in between (the browser does not either)
const fl = c => c.slice(0, 3).map(x => x / 255).concat(c[3]), by = c => c.slice(0, 3).map(x => Math.round(x * 255)).concat(c[3]);
const mixF = (a, pa, b) => OKC.okRgb(OKC.okMix(OKC.rgbOk(b.slice(0, 3)), OKC.rgbOk(a.slice(0, 3)), pa / 100)).concat(1);   // color-mix(in oklab, a pa%, b), opaque
const mix = (a, pa, b) => by(mixF(fl(a), pa, fl(b)));
function recipeF(expr, env) {
  expr = expr.trim();
  const m = expr.match(/^color-mix\(in (oklab|srgb), ([\s\S]*)\)$/);
  if (!m) { if (expr === 'transparent') return null; const k = expr.replace(/[{}]/g, ''); need(env[k], 'recipe: unknown colour ' + expr); return fl(env[k]); }
  let depth = 0, cut = -1;
  for (let i = 0; i < m[2].length; i++) { const ch = m[2][i]; depth += ch === '('; depth -= ch === ')'; if (ch === ',' && depth === 0) { cut = i; break; } }
  const A = m[2].slice(0, cut).trim(), B = m[2].slice(cut + 1).trim(), pa = A.match(/^([\s\S]*) (\d+)%$/);
  need(pa, 'recipe: the first colour carries the share: ' + expr);
  const a = recipeF(pa[1], env), b = recipeF(B, env);
  if (b === null) return a.slice(0, 3).concat(+pa[2] / 100);   // toward transparent: the colour at that alpha
  return mixF(a, +pa[2], b);
}
const recipe = (expr, env) => by(recipeF(expr, env));
function derivedOf(v) {
  const p = v.palette, d = {};
  for (const k of Object.keys(BOX_MIX)) d[k] = mix(p.surface, BOX_MIX[k], v.plates.box);
  for (const [role, expr] of Object.entries(TOK.color.derivedRecipes).sort()) {
    d[role] = {};
    for (const a of Object.keys(v.marks)) d[role][a] = recipe(expr.replace(/#2a1f2c/g, '{highlightBase}'),
      {area: v.marks[a], surface: p.surface, fg: p.fg, fg3: p.fg3, ink: p.ink, '#ffffff': [255, 255, 255, 1], highlightBase: v.plates.highlightBase});
  }
  return d;
}

/* ---------- the curved light as a standalone fragment ---------- */
const b0 = S.build.indexOf('  } else if (uMode < 3.5) {\n'), b1 = S.build.indexOf('  } else {\n    // leaf shade');
need(b0 > 0 && b1 > b0, 'build_gallery.py: the curved light branch not found');
const curvedBody = S.build.slice(b0, b1).split('\n').slice(1).filter(l => l.length).map(l => l.replace(/^  /, '')).join('\n').replace(/^  L = /m, '  vec2 L = ');
need(/^  vec2 L = vec2\(/m.test(curvedBody), 'curved light: the line that sets L changed');
const lh = S.light.indexOf('\nuniform float uT'), lm = S.light.indexOf('  // thinking:');
need(lh > 0 && lm > lh && S.light.includes('vec2 p = ptOf(gl_FragCoord.xy); float ty = p.y / H;'), 'light_pass.frag.glsl: head or tail not found');
const maskOf = (src, what) => { const m = src.match(/mix\((\.\d+), 1\., exp\(-ty \/ (\.\d+)\)\)/); need(m, 'mask not found in ' + what); return {floor: +m[1], falloff: +m[2]}; };
const MASK = {seafloor: maskOf(S.light, 'light_pass.frag.glsl'), curved: maskOf(curvedBody, 'the curved light')};
const count = (s, re) => (s.match(re) || []).length;
const COST = {vnoise: count(curvedBody, /vnoise\(/g) + 1, exp: count(curvedBody, /exp\(/g) + 1, sin: count(curvedBody, /sin\(/g), smoothstep: count(curvedBody, /smoothstep\(/g)};
const seafloor = {caus2: count(S.light.slice(lh, lm), /caus2\(p/g)};
const GLSL = `// The curved caustic light ("kıvrık ağ"): water's light, as a standalone light pass.
// Generated by design/extract_worlds.js from sketches/worlds/build_gallery.py (the uMode 3 branch that the sketch
// patches into the skeleton's light) and design/reference/assets/light_pass.frag.glsl (the head, the thinking pool and
// the encoding, unchanged). Do not edit: change the sketch, then run the script.
//
// It replaces light_pass.frag.glsl for a world whose light function is "curved" (design/worlds.json). The composite
// pass is the same one. Output, as the skeleton's light: rg = L * .4 + .35 (warm, cool), b = .5, a = slow noise.
//
// Uniforms
//   uRes    vec2   the pass's size in pixels (points x Tokens.Background.Passes.lightRes: half resolution)
//   uOrig   vec2   design units, (0, 0)
//   uSpan   vec2   (390, 390 x height / width) design units
//   uT      float  the light's clock: time x World.light.speed + Tokens.Background.timeOffset
//   uSw     float  World.light.swell: the filaments' strength (a plain gain here)
//   uSc     float  World.light.scale: the cells' size (100 design units x uSc)
//   uThink  float  thinking 0…1 (eased): only the pool below, as in the skeleton's light
// Not read here, unlike the skeleton's light: uListen and uSet. In the sketch the curved light does not lift while
// listening and does not gather where a thing settles; neither was drawn or judged. Open, not decided.
// The downward mask is inside the function: mix(${MASK.curved.floor}, 1, exp(-ty / ${MASK.curved.falloff})) (the skeleton's: ${MASK.seafloor.floor}, ${MASK.seafloor.falloff}).
//
// Cost per pixel of this pass (counted from the source by the script; not measured on a device)
//   loops 0 · texture reads 0 · branches 0
//   ${COST.vnoise} vnoise (each 4 hash and one quintic fade: ${COST.vnoise * 4} hash, a hash being two fract and one dot) · ${COST.exp} exp · ${COST.sin} sin
//   · ${COST.smoothstep} smoothstep · 2 mat2 products. The pass runs at half resolution, 30 fps (Tokens.Background.Passes).
//   The skeleton's light for comparison: ${seafloor.caus2} caus2, each 3 swell of 5 waves = ${seafloor.caus2 * 15} waves per pixel, each a sin and a cos
//   of its phase and a sqrt (${seafloor.caus2 * 15} sin, ${seafloor.caus2 * 15} cos, ${seafloor.caus2 * 15} sqrt; a wave's direction is another sin and cos unless the compiler
//   folds the constant), then 1 vnoise and a few exp. So this pass trades about ${seafloor.caus2 * 30} trigonometric calls for ${COST.vnoise - 1} more
//   noise lookups. Which is cheaper on a phone GPU is not known until it is measured (Metal System Trace; budget in
//   docs/native_parity.md: light + composite <= 2.0 ms). The hash needs highp (the skeleton's light already asks for
//   it): at mediump the cells band.
${S.light.slice(0, lh).trimEnd()}

uniform float uT, uSw, uSc, uThink;
void main() {
  vec2 p = ptOf(gl_FragCoord.xy); float ty = p.y / H;
  // the filaments are level lines of smooth noise, so they meander and close into round, uneven cells with no
  // straight piece; two rotated fields cross, and where they meet it brightens
${curvedBody.split('\n').filter(l => !l.trim().startsWith('//')).join('\n')}
${S.light.slice(lm).trimEnd()}
`;

/* ---------- assemble ---------- */
const fam = Object.fromEntries(box.FAMILIES.map(f => [f.id, f]));
const worlds = {}, pinned = [];
for (const A of APPROVED) {
  need(fam[A.family] && same(fam[A.family].stops, A.stops), A.id + ': the sketch family ' + A.family + ' no longer has the approved stops ' + A.stops.join(', '));
  const ws = A.stops.map(byId), light = LIGHTS[ws[0].u.mode], floor = Object.entries(TOK.background.uniforms.uMat).find(([, n]) => n === ws[0].mat);
  need(light && floor && ws.every(w => w.u.mode === ws[0].u.mode && w.mat === ws[0].mat), A.id + ': one light and one floor per world');
  const stops = ws.map((w, i) => {
    const values = valuesOf(w), pins = A.id === 'stone' && i === 0 ? pinsFor(values) : [];
    pinned.push(...pins.map(p => A.id + ' ' + w.id + ' ' + p.field));
    return {at: i / (ws.length - 1), id: w.id, name: w.name, src: 'hand', from: F.worlds + ':' + lineOf(S.worlds, "{id: '" + w.id + "'"), values, pins, derived: derivedOf(values)};
  });
  worlds[A.id] = {name: fam[A.family].name, sketchFamily: A.family, approved: A.ruling, light, floor: floor[0], floorMaterial: floor[1], stops};
}
const at = (f, s) => f + ':' + lineOf(S[Object.keys(F).find(k => F[k] === f)], s);
const out = {
  $about: 'The authored worlds (ortam), exported from the sketch by design/extract_worlds.js. Do not edit: change the sketch or the approval list in the script, then run it. Colours are sRGB [r, g, b, a] (8-bit, straight alpha).',
  source: {sketch: 'sketches/worlds/round5.html', files: Object.values(F)},
  areas: Object.keys(SLOT).sort(),
  interpolation: 'between stops: colours in OKLab (alpha-weighted, as CSS color-mix), numbers linearly; the light function and the floor belong to the world and never change inside it',
  lights: {seafloor: {mode: 0, glsl: F.light, mask: MASK.seafloor, reads: ['uT', 'uSw', 'uSc', 'uListen', 'uThink', 'uSet']},
    curved: {mode: 3, glsl: 'design/reference/assets/light_curved.glsl', mask: MASK.curved, reads: ['uT', 'uSw', 'uSc', 'uThink'], costPerPixel: Object.assign({loops: 0, textureReads: 0}, COST)}},
  recipes: {box: Object.fromEntries(Object.entries(BOX_MIX).map(([k, v]) => [k, 'color-mix(in oklab, {surface} ' + v + '%, {box})'])), boxShare: BOX_MIX,
    area: 'design/tokens.json color.derivedRecipes, read with this world\'s surface, fg, fg3, ink and marks; the highlight ground\'s literal is plates.highlightBase'},
  legend: {
    'stop.src': 'hand: the stop is authored in ' + F.worlds + ' at `from`; a stop written there as OKLCH is expanded by OKC.derive (' + at(F.color, 'function derive(w)') + ')',
    'palette, room.deep, material.highlight/shade/markLow, cream.top/bottom/shade, marks, bot': 'the CSS properties dress() sets (' + at(F.page, 'function dress(oli, w)') + ')',
    'palette.line, line2, scrim, stageVeil': 'dress(): the highlight at .08 / .15, the room\'s deep at .42 / .34',
    'room.top/mid/light/glow, material.speckWarm/speckCool, uniforms': 'what R.paint() hands the shader (' + at(F.page, 'paint(w, t, dst, H, w2, f)') + '); defaults at ' + at(F.page, 'w.u = Object.assign('),
    'material.rim, plates.box, quietGround, quietRim': 'the container knobs; when a stop sets none, the defaults of ' + at(F.css, '--w-box:var(--w-deep)') + ' (the theme\'s own look)',
    'plates.dayBarWindow': at(F.css, '.o-dl-win{'),
    'cream.mid/low/menuChosen/menuHead/menuHeadText': 'literals of the theme CSS in ' + F.theme + ' (.o-menu-part, .o-menu-head): the same in every world of the sketch',
    'bot.highlight/highlight2/low': 'authored for Erik and Lagün; otherwise mixed from the body at ' + at(F.page, 'if (!c.botHi)'),
    'pins': 'stone, first stop only: today\'s value from design/tokens.json where the sketch\'s Erik differs from the skeleton (listed per stop)',
    'derived': 'src derived: the finals of every plate state, mixed here as the sketch\'s CSS does; kept for the checks, the app computes them from the World'
  },
  worlds
};
const JSON_P = 'design/worlds.json', GLSL_P = 'design/reference/assets/light_curved.glsl';
const files = {[JSON_P]: JSON.stringify(out, (k, v) => Array.isArray(v) && v.every(x => typeof x === 'number') ? '\u0001' + JSON.stringify(v).replace(/,/g, ', ') + '\u0001' : v, 1)
  .replace(/"\\u0001(.*?)\\u0001"/g, '$1') + '\n', [GLSL_P]: GLSL};
if (process.argv.includes('--check')) {
  const stale = Object.keys(files).filter(p => !fs.existsSync(path.join(ROOT, p)) || rd(p) !== files[p]);
  if (stale.length) { console.log('out of date: ' + stale.join(', ') + ' (node design/extract_worlds.js)'); process.exit(1); }
  console.log('worlds are current');
} else {
  for (const p of Object.keys(files)) { fs.writeFileSync(path.join(ROOT, p), files[p]); console.log('wrote ' + p); }
  console.log('pinned to today: ' + (pinned.join('; ') || 'nothing'));
}
