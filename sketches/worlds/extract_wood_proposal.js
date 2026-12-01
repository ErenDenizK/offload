#!/usr/bin/env node
/* Writes design/worlds_wood_proposal.json: the wood passage of round 8 in the exact shape of a
   design/worlds.json world entry, plus its light (the leaf shadow layers). It is a PROPOSAL (ledger T92, T93):
   worlds.json and the generated Swift are not touched. Nothing is copied by hand: design/extract_worlds.js itself is
   run, with asserted edits (the round 7 worlds file and where a stop is written there, the wood family as the only
   world, the light id of uMode 5, and its writes caught here); the light's layers and motion are read from
   round8_src/page.js (LAYERS, GUST, BREATH), the per-stop light numbers from round8_src/worlds.js, the texture
   files' sizes from sketches/worlds/textures/.
     node sketches/worlds/extract_wood_proposal.js [family-id]     default: the family marked rec in round8_src/worlds.js */
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..', '..'), EX = path.join(ROOT, 'design', 'extract_worlds.js');
const R7 = 'sketches/worlds/round8_src/', OUT = 'design/worlds_wood_proposal.json';
let src = fs.readFileSync(EX, 'utf8').replace(/^#!.*\n/, '');
const edit = (a, b) => { if (src.split(a).length !== 2) throw new Error('extract_worlds.js changed: ' + a.slice(0, 60)); src = src.replace(a, b); };

// which family: the one round8_src/worlds.js marks as the lead's pick, unless named
const box = {}; box.window = box; require('vm').createContext(box);
require('vm').runInContext(fs.readFileSync(path.join(ROOT, 'sketches/worlds/gallery_src/color.js'), 'utf8') + fs.readFileSync(path.join(ROOT, R7 + 'worlds.js'), 'utf8'), box);
const fam = box.FAMILIES.find(f => f.id === process.argv[2]) || box.FAMILIES.find(f => f.rec);

edit("worlds: 'sketches/worlds/round5_src/worlds.js'", "worlds: 'sketches/worlds/round8_src/worlds.js'");
edit(/const APPROVED = \[[\s\S]*?\n\];/.exec(src)[0],
  `const APPROVED = [{id: 'wood', family: ${JSON.stringify(fam.id)}, stops: ${JSON.stringify(fam.stops)}, ruling: 'PROPOSAL, not approved: sketches/worlds/round7.html (ledger T92, T93); waits for his verdict'}];`);
edit(`lineOf(S.worlds, "{id: '" + w.id + "'")`, `lineOf(S.worlds, w.id + ': {name')`);   // round 8: a stop is STOPS.<id>
edit("const LIGHTS = {0: 'seafloor', 3: 'curved'};", "const LIGHTS = {0: 'seafloor', 3: 'curved', 5: 'leafshade'};");

const written = {};
const fakeFs = Object.assign({}, fs, {writeFileSync: (p, s) => { written[path.relative(ROOT, p)] = s; }});
const req = n => n === 'fs' ? fakeFs : require(n);
new Function('require', '__dirname', 'process', 'console', src)(req, path.dirname(EX), {argv: [], exit: c => { throw new Error('extract_worlds exit ' + c); }}, {log: () => {}, error: console.error});

const W = JSON.parse(written['design/worlds.json']);
if (written['design/reference/assets/light_curved.glsl'] !== fs.readFileSync(path.join(ROOT, 'design/reference/assets/light_curved.glsl'), 'utf8'))
  throw new Error('the curved light would change: build_gallery.py no longer matches the handed-over light');
const wood = W.worlds.wood;
wood.name = 'Ağaç';
// the light: layers, motion and breath from page.js; per stop the numbers that move along the slider
const psrc = fs.readFileSync(path.join(ROOT, R7 + 'page.js'), 'utf8');
const grab = re => { const m = re.exec(psrc); if (!m) throw new Error('page.js changed: ' + re); return m; };
const REG = new Function('return ' + grab(/const REG = (\{[^}]*\});/)[1])();
const LAYERS = new Function('return ' + grab(/const LAYERS = (\{[\s\S]*?\n\});/)[1])();
const GUST = +grab(/const GUST = (\d+);/)[1];
const BREATH = new Function('return ' + grab(/const BREATH = (\{[^}]*\});/)[1])();
const TEX = 'sketches/worlds/textures/';
const img = n => { const b = fs.readFileSync(path.join(ROOT, TEX + n)); let w, h;
  if (n.endsWith('.png')) { w = b.readUInt32BE(16); h = b.readUInt32BE(20); }
  else { let i = 2; while (i < b.length) { const mk = b[i + 1], len = b.readUInt16BE(i + 2); if (mk >= 0xc0 && mk <= 0xc2) { h = b.readUInt16BE(i + 5); w = b.readUInt16BE(i + 7); break; } i += 2 + len; } }
  return {file: TEX + n, px: [w, h], bytes: b.length}; };
const LKEYS = ['sunA', 'textK', 'canF', 'nearF', 'farF', 'farA', 'sway', 'glowA'];
wood.stops.forEach(st => { const w = box.WORLDS.find(x => x.id === st.id); st.values.leafLight = Object.fromEntries(LKEYS.map(k => [k, w.u[k]])); });
const layer = (n, what) => { const L = LAYERS[n]; return {what, mask: img(L.mask), rank: img(L.rank), softness: L.soft, pivotPt: L.pivot, motion: {tx: L.tx, ty: L.ty, rot: L.rot}}; };
const textures = [...new Set(Object.values(LAYERS).flatMap(L => [L.mask, L.rank]).concat('w8_grain.jpg'))].map(img);
const out = {
  $about: 'PROPOSAL for the third world (wood), not approved. Same schema as one entry of design/worlds.json (worlds.wood) plus its light (lights.leaftexture) and the texture files it needs (textures), and one added group per stop: values.leafLight (the light\'s numbers that move along the slider). Written by sketches/worlds/extract_wood_proposal.js, which runs design/extract_worlds.js on sketches/worlds/round8_src/worlds.js. At his verdict: add the wood family to APPROVED in design/extract_worlds.js, point it at round 8, add the leaftexture light, leafLight and the textures to the schema, ship the texture files as app assets, regenerate.',
  source: {sketch: 'sketches/worlds/round8.html', files: W.source.files.concat(R7 + 'page.js', 'sketches/worlds/textures/compose_round8.py', 'sketches/worlds/extract_wood_proposal.js')},
  areas: W.areas, interpolation: W.interpolation + '; leafLight numbers linearly, as the rest',
  textures: {files: textures, totalBytes: textures.reduce((a, t) => a + t.bytes, 0), madeBy: 'sketches/worlds/textures/compose_round8.py from the three photographs leaf_sparse_src.png, leaf_medium_src.png, leaf_full_src.png (deterministic, seeded)',
    format: 'all 8-bit greyscale: masks (white = sun reaches the ground, dark = leaf shadow, colourless) and rank maps (when each leaf cell appears along fullness, 0 first; sample bilinear). Memory as R8 textures about ' + (textures.reduce((a, t) => a + t.px[0] * t.px[1], 0) / 1048576).toFixed(1) + ' MB'},
  lights: {leaftexture: {mode: 5,
    form: 'No shader light: the light pass is empty (uMode 5, ' + R7 + 'light.glsl) and the composite draws only the ground (gradient, glow x leafLight.glowA, clay grain). Over the ground and under the plates, one group composited with SCREEN: inside it the sun (room.light x leafLight.sunA, opaque; breathing x (1 + ' + BREATH.sunA + ' sin(2 pi t / ' + BREATH.sunP + '))), then MULTIPLIED into it, in order: the far, canopy and near layers, the breath field, the grain tile and the text shade. A shadow only removes sun: the ground colour is the shade.',
    reveal: 'each depth layer = its mask SCREENED with R = clamp((rank - F) / softness + .5), F = leafLight.farF / canF / nearF: cells with rank below F show their leaves, cells above show sun; F only grows with fullness, so the leaves already there never move (nested). The page does it with CSS brightness(1 / 2F) contrast(2F / softness) on the rank image; natively it is one line in the layer shader: m = 1 - (1 - mask) * (1 - clamp((rank - F) / s + .5, 0, 1)).',
    region: {points: [REG.w, REG.h], origin: [REG.x, REG.y], note: 'every depth layer covers this rectangle of the 390 x 844 pt scene (20 pt margin: the sway never shows an edge)'},
    layers: {far: layer('far', 'far crown: soft, larger (1.35 x), blurred 7 pt; opacity leafLight.farA'),
      canopy: layer('can', 'the dense photograph, rotated 90 deg and mirrored; leaves 45-65 pt'),
      near: layer('near', 'crisp sprays from the sparse and medium photographs, mirrored')},
    breath: {what: 'a multiply field (radial gradients, 1 at the centre, .86 at the edge) translated on a circle', radiusPt: BREATH.r, periodS: BREATH.p},
    grain: {file: TEX + 'w8_grain.jpg', tilePt: 128, blend: 'multiply, fixed (does not sway)'},
    textShade: 'behind each text run on the ground (date, sentence, sub, the shape line, section labels): a rounded box padded 14 x 10 pt, filled grey leafLight.textK, blurred 14 pt; over the header block a full-width band of grey sqrt(textK) blurred 34 pt; multiplied into the sun; it scrolls with the content',
    motion: {form: 'per layer tx, ty (pt) and rot (deg, about pivotPt) are sums of [amplitude, period s, phase rad]: a sin(2 pi t / period + phase); every amplitude x leafLight.sway x (.875 + .125 sin(2 pi t / ' + GUST + ')); t is the integrated clock, so the slider never jumps it; reduced motion: t stands still; paused off screen', gustPeriodS: GUST},
    costPerFrame: 'three layer transforms, one breath transform, one opacity; no per-pixel work on the CPU; GPU: about 9 full-screen texture reads per pixel in one blend group (fits one Metal pass). The ground is redrawn only when the slider moves. Not measured on a device.'}},
  recipes: W.recipes, legend: Object.assign({}, W.legend, {leafLight: 'the light\'s numbers per stop, from ' + R7 + 'worlds.js STOPS.<id>.u (see lights.leaftexture)'}),
  worlds: {wood}
};
wood.light = 'leaftexture';
const json = JSON.stringify(out, (k, v) => Array.isArray(v) && v.every(x => typeof x === 'number') ? '\u0001' + JSON.stringify(v).replace(/,/g, ', ') + '\u0001' : v, 1).replace(/"\\u0001(.*?)\\u0001"/g, '$1') + '\n';
fs.writeFileSync(path.join(ROOT, OUT), json);
console.log('wrote ' + OUT + ': ' + fam.id + ' (' + fam.stops.join(' → ') + '), ' + wood.stops.length + ' stops, ' + Object.keys(wood.stops[0].values).length + ' groups');
