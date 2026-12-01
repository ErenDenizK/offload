#!/usr/bin/env node
/* Writes design/worlds_wood_proposal.json: the recommended wood passage of round 6 in the exact shape of a
   design/worlds.json world entry. It is a PROPOSAL (ledger T72#2): worlds.json and the generated Swift are not
   touched. Nothing is copied by hand: design/extract_worlds.js itself is run, with five asserted edits (the round 6
   worlds file and how a stop is written there, the wood family as the only world, the light id of uMode 5, and its
   writes caught here).
     node sketches/worlds/extract_wood_proposal.js [family-id]     default: the family marked rec in round6_src/worlds.js */
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..', '..'), EX = path.join(ROOT, 'design', 'extract_worlds.js');
const LIGHT = 'sketches/worlds/round6_src/light.glsl', OUT = 'design/worlds_wood_proposal.json';
let src = fs.readFileSync(EX, 'utf8').replace(/^#!.*\n/, '');
const edit = (a, b) => { if (src.split(a).length !== 2) throw new Error('extract_worlds.js changed: ' + a.slice(0, 60)); src = src.replace(a, b); };

// which family: the one round6_src/worlds.js marks as the lead's pick, unless named
const box = {}; box.window = box; require('vm').createContext(box);
require('vm').runInContext(fs.readFileSync(path.join(ROOT, 'sketches/worlds/gallery_src/color.js'), 'utf8') + fs.readFileSync(path.join(ROOT, 'sketches/worlds/round6_src/worlds.js'), 'utf8'), box);
const fam = box.FAMILIES.find(f => f.id === process.argv[2]) || box.FAMILIES.find(f => f.rec);

edit("worlds: 'sketches/worlds/round5_src/worlds.js'", "worlds: 'sketches/worlds/round6_src/worlds.js'");
edit(/const APPROVED = \[[\s\S]*?\n\];/.exec(src)[0],
  `const APPROVED = [{id: 'wood', family: ${JSON.stringify(fam.id)}, stops: ${JSON.stringify(fam.stops)}, ruling: 'PROPOSAL, not approved: sketches/worlds/round6.html (ledger T72#2-3); waits for his verdict'}];`);
edit(`lineOf(S.worlds, "{id: '" + w.id + "'")`, `lineOf(S.worlds, "stop('" + w.id + "'")`);   // round 6 writes a stop as stop('id', …)
edit("const LIGHTS = {0: 'seafloor', 3: 'curved'};", "const LIGHTS = {0: 'seafloor', 3: 'curved', 5: 'dapple'};");

const written = {};
const fakeFs = Object.assign({}, fs, {writeFileSync: (p, s) => { written[path.relative(ROOT, p)] = s; }});
const req = n => n === 'fs' ? fakeFs : require(n);
new Function('require', '__dirname', 'process', 'console', src)(req, path.dirname(EX), {argv: [], exit: c => { throw new Error('extract_worlds exit ' + c); }}, {log: () => {}, error: console.error});

const W = JSON.parse(written['design/worlds.json']);
if (written['design/reference/assets/light_curved.glsl'] !== fs.readFileSync(path.join(ROOT, 'design/reference/assets/light_curved.glsl'), 'utf8'))
  throw new Error('the curved light would change: build_gallery.py no longer matches the handed-over light');
const wood = W.worlds.wood;
wood.name = 'Orman';
const body = fs.readFileSync(path.join(ROOT, LIGHT), 'utf8'), count = re => (body.match(re) || []).length;
const out = {
  $about: 'PROPOSAL for the third world (wood), not approved. Same schema as one entry of design/worlds.json (worlds.wood) plus its light. Written by sketches/worlds/extract_wood_proposal.js, which runs design/extract_worlds.js on sketches/worlds/round6_src/worlds.js. At his verdict: add the wood family to APPROVED in design/extract_worlds.js, point it at round 6, add the dapple light, regenerate.',
  source: {sketch: 'sketches/worlds/round6.html', files: W.source.files.concat(LIGHT, 'sketches/worlds/extract_wood_proposal.js')},
  areas: W.areas, interpolation: W.interpolation,
  lights: {dapple: {mode: 5, glsl: LIGHT, form: 'the body of the light pass\'s uMode 5 branch (build_gallery.py patches it into the skeleton\'s light, after the h2() hash the round 3 patch adds); a standalone pass, as light_curved.glsl, is generated at the handoff',
    mask: {floor: .5, falloff: .6}, reads: ['uT', 'uSw', 'uSc', 'uThink'],
    costPerPixel: {loops: '1 of 4, constant bound (unrolled)', textureReads: 0, vnoise: count(/vnoise\(/g), h2: 4, sin: count(/sin\(/g) + 4 * 2, exp: count(/exp\(/g), smoothstep: count(/smoothstep\(/g) + 3, note: 'counted from the source, h2 has 2 sin; inside the loop: 1 h2, 1 sin, 2 smoothstep, 1 length per cell; not measured on a device'}}},
  recipes: W.recipes, legend: W.legend,
  worlds: {wood}
};
const json = JSON.stringify(out, (k, v) => Array.isArray(v) && v.every(x => typeof x === 'number') ? '\u0001' + JSON.stringify(v).replace(/,/g, ', ') + '\u0001' : v, 1).replace(/"\\u0001(.*?)\\u0001"/g, '$1') + '\n';
fs.writeFileSync(path.join(ROOT, OUT), json);
console.log('wrote ' + OUT + ': ' + fam.id + ' (' + fam.stops.join(' → ') + '), ' + wood.stops.length + ' stops, ' + Object.keys(wood.stops[0].values).length + ' groups');
