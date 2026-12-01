#!/usr/bin/env node
/* Writes design/worlds_wood_proposal.json: the recommended wood passage of round 7 in the exact shape of a
   design/worlds.json world entry, plus its light (the leaf shadow layers). It is a PROPOSAL (ledger T90#3):
   worlds.json and the generated Swift are not touched. Nothing is copied by hand: design/extract_worlds.js itself is
   run, with asserted edits (the round 7 worlds file and where a stop is written there, the wood family as the only
   world, the light id of uMode 5, and its writes caught here); the light's layers and motion are read from
   round7_src/leaves.js and round7_src/page.js, the per-stop light numbers from round7_src/worlds.js.
     node sketches/worlds/extract_wood_proposal.js [family-id]     default: the family marked rec in round7_src/worlds.js */
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..', '..'), EX = path.join(ROOT, 'design', 'extract_worlds.js');
const R7 = 'sketches/worlds/round7_src/', OUT = 'design/worlds_wood_proposal.json';
let src = fs.readFileSync(EX, 'utf8').replace(/^#!.*\n/, '');
const edit = (a, b) => { if (src.split(a).length !== 2) throw new Error('extract_worlds.js changed: ' + a.slice(0, 60)); src = src.replace(a, b); };

// which family: the one round6_src/worlds.js marks as the lead's pick, unless named
const box = {}; box.window = box; require('vm').createContext(box);
require('vm').runInContext(fs.readFileSync(path.join(ROOT, 'sketches/worlds/gallery_src/color.js'), 'utf8') + fs.readFileSync(path.join(ROOT, R7 + 'worlds.js'), 'utf8'), box);
const fam = box.FAMILIES.find(f => f.id === process.argv[2]) || box.FAMILIES.find(f => f.rec);

edit("worlds: 'sketches/worlds/round5_src/worlds.js'", "worlds: 'sketches/worlds/round7_src/worlds.js'");
edit(/const APPROVED = \[[\s\S]*?\n\];/.exec(src)[0],
  `const APPROVED = [{id: 'wood', family: ${JSON.stringify(fam.id)}, stops: ${JSON.stringify(fam.stops)}, ruling: 'PROPOSAL, not approved: sketches/worlds/round7.html (ledger T90#3); waits for his verdict'}];`);
edit(`lineOf(S.worlds, "{id: '" + w.id + "'")`, `lineOf(S.worlds, w.id.split('-')[0] + ': {top')`);   // round 7: a stop's room is ROOM.<name>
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
// the light: the layers (leaves.js), their motion (page.js MOTION, GUST) and, per stop, the numbers that move along the slider
const lsrc = fs.readFileSync(path.join(ROOT, R7 + 'leaves.js'), 'utf8'), psrc = fs.readFileSync(path.join(ROOT, R7 + 'page.js'), 'utf8');
const lb = {}; require('vm').createContext(lb); require('vm').runInContext(lsrc + '\nthis.LEAF = LEAF;', lb);
const L = lb.LEAF, mm = /const MOTION = (\{[\s\S]*?\n\});\nconst GUST = (\d+);/.exec(psrc);
if (!mm) throw new Error('page.js: MOTION / GUST not found');
const MOTION = new Function('return ' + mm[1])(), kind = fam.kind, blur = /(near|leaves|far|sun): \[c => [\s\S]*?, ([\d.]+)\]/g;
const kindSrc = lsrc.slice(lsrc.indexOf('    ' + kind + ': {'), lsrc.indexOf('\n    }', lsrc.indexOf('    ' + kind + ': {')));
const soft = {}; let b; while ((b = blur.exec(kindSrc))) soft[b[1]] = +b[2];
const LKEYS = ['sunA', 'nearA', 'leavesA', 'farA', 'sway', 'ptx', 'pty', 'prot', 'pskew', 'psx', 'psy'];
wood.stops.forEach(st => { const w = box.WORLDS.find(x => x.id === st.id); st.values.leafLight = Object.fromEntries(LKEYS.map(k => [k, w.u[k]])); });
const out = {
  $about: 'PROPOSAL for the third world (wood), not approved. Same schema as one entry of design/worlds.json (worlds.wood) plus its light, and one added group per stop: values.leafLight (the light\'s numbers that move along the slider). Written by sketches/worlds/extract_wood_proposal.js, which runs design/extract_worlds.js on sketches/worlds/round7_src/worlds.js. At his verdict: add the wood family to APPROVED in design/extract_worlds.js, point it at round 7, add the leafshade light and leafLight to the schema, regenerate.',
  source: {sketch: 'sketches/worlds/round7.html', files: W.source.files.concat(R7 + 'leaves.js', R7 + 'page.js', 'sketches/worlds/extract_wood_proposal.js')},
  areas: W.areas, interpolation: W.interpolation + '; leafLight numbers linearly, as the rest',
  lights: {leafshade: {mode: 5, reading: kind,
    form: 'No shader light: the light pass is empty (uMode 5, ' + R7 + 'light.glsl) and the composite draws only the earth. The light is a group of four pre-rendered images over the earth and under the plates. The group is composited with SCREEN onto the earth; inside it, the sun layer (the stop\'s room.light at alpha leafLight.sunA, masked by the sun image) and the three shadow images composited with MULTIPLY into it, so a shadow only removes sun. Native: one CALayer group (compositingFilter screenBlendMode) with four image sublayers (the shadows multiplyBlendMode), or the same in one Metal pass with four texture reads.',
    region: {points: [L.RW, L.RH], origin: [L.OX, L.OY], pixelsPerPoint: L.PX, note: 'every layer is this rectangle in the 390-point scene; images are drawn once at load (black, alpha = shadow), deterministic (seeded)'},
    layers: {
      sun: {image: 'where the sun falls' + (kind === 'duvar' ? ': a window of 2 x 2 panes, bars 7 pt' : ': the open sky, the whole floor'), penumbraPt: soft.sun, transform: 'translate(ptx, pty) rotate(prot) skewX(pskew) scale(psx, psy) about the region centre (leafLight)', opacity: 'leafLight.sunA (as the colour\'s alpha)'},
      far: {image: 'a farther branch / canopy', penumbraPt: soft.far, pivot: L.KINDS[kind].pivots.far, opacity: 'leafLight.farA', motion: MOTION[kind].far},
      near: {image: 'the near branches, their twigs and the first 15 % of their leaves', penumbraPt: soft.near, pivot: L.KINDS[kind].pivots.near, opacity: 'leafLight.nearA', motion: MOTION[kind].near},
      leaves: {image: 'the other leaves of the same branches (they come in with fullness)', penumbraPt: soft.leaves, pivot: L.KINDS[kind].pivots.near, opacity: 'leafLight.leavesA', motion: 'near\'s, plus ' + JSON.stringify(MOTION[kind].leaves)}},
    motion: {form: 'each of tx, ty (points) and rot (degrees) is a sum of [amplitude, period s, phase rad] sines: a * sin(2 pi t / period + phase); every amplitude x leafLight.sway x (.875 + .125 sin(2 pi t / ' + mm[2] + ')); t is the integrated clock (time x speed), so the slider never jumps it; reduced motion: t stands still', gustPeriodS: +mm[2]},
    costPerFrame: 'three layer transforms; no per-pixel light work. The earth (gradient and grain) is drawn again only when the slider moves. Not measured on a device.'}},
  recipes: W.recipes, legend: Object.assign({}, W.legend, {leafLight: 'the light\'s numbers per stop, from ' + R7 + 'worlds.js LIGHT (see lights.leafshade)'}),
  worlds: {wood}
};
const json = JSON.stringify(out, (k, v) => Array.isArray(v) && v.every(x => typeof x === 'number') ? '\u0001' + JSON.stringify(v).replace(/,/g, ', ') + '\u0001' : v, 1).replace(/"\\u0001(.*?)\\u0001"/g, '$1') + '\n';
fs.writeFileSync(path.join(ROOT, OUT), json);
console.log('wrote ' + OUT + ': ' + fam.id + ' (' + fam.stops.join(' → ') + '), ' + wood.stops.length + ' stops, ' + Object.keys(wood.stops[0].values).length + ' groups');
