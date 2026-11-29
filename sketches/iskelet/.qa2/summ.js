const fs = require('fs'); const files = fs.readdirSync('results2').filter(f => f.endsWith('.jsonl'));
const rows = []; for (const f of files) for (const l of fs.readFileSync('results2/' + f, 'utf8').split('\n')) if (l.trim()) rows.push(JSON.parse(l));
const lab = r => `${r.name}/${r.w}${r.spec.tag ? '/' + r.spec.tag : ''} ${r.spec.motion} ${r.spec.dir} @${r.spec.pct}`;
const agg = {};
const add = (k, r, extra) => { (agg[k] = agg[k] || []).push(lab(r) + (extra ? ' ' + extra : '')); };
console.log('trials', rows.length, 'crashed', rows.filter(r => r.crash).length);
for (const r of rows) {
  if (r.crash) { add('CRASH', r, r.crash); continue; }
  if (r.error) { add('ERROR', r, r.error); continue; }
  for (const s of r.spikes || []) add(`SPIKE ${r.spec.motion} ${s.id} ${s.axis}`, r, `d=${s.d} nb=${s.nb} @${s.at}ms dt=${s.rawDt}`);
  for (const f of r.flicker || []) add(`FLICKER ${r.spec.motion} ${f.id}`, r, f.pattern);
  for (const o of r.overlaps || []) add(`OVERLAP ${r.spec.motion} ${o.pair}`, r, `${o.from}-${o.to}ms frac${o.maxFrac}`);
  for (const o of r.overflow || []) add(`OVERFLOW ${r.spec.motion} ${o.id}`, r, `max ${o.max.toFixed(0)}px n${o.n}`);
  if (r.pageOverflow && (r.pageOverflow.doc > 0 || r.pageOverflow.home > 0 || r.pageOverflow.flow > 0)) add('PAGEOVERFLOW', r, JSON.stringify(r.pageOverflow));
  if (r.expect !== r.got) add(`STATE ${r.spec.motion} ${r.spec.dir}`, r, `exp ${r.expect} got ${r.got} taps ${r.taps.map(t => (t.hit || '-') + (t.ok === false ? '(miss)' : '') + '@' + t.real).join(',')}`);
  if ((r.anims || []).length) add('ANIMS-left', r, r.anims.join(';'));
  if ((r.left || []).filter(x => !/^shape =>/.test(x)).length) add('LEFTOVER-inline', r, r.left.filter(x => !/^shape =>/.test(x))[0]);
  if (r.driftN) add(`DRIFT ${r.spec.motion}`, r, `${r.driftN}: ${r.drift[0]}`);
  if (r.scene !== 'home' && !(r.got && r.spec.motion !== 'day' && r.spec.motion !== 'work' && r.spec.motion !== 'group')) add('SCENE-not-home-after', r, r.scene);
  if ((r.errs || []).length) add('CONSOLE', r, r.errs[0]);
  if ((r.replaced || []).length) add(`REPLACED ${r.spec.motion}`, r, r.replaced.slice(0, 3).join(','));
  if (r.fast && r.fast.max > 60) add(`FASTSTEP ${r.spec.motion}`, r, `max ${r.fast.max.toFixed(0)}`);
}
for (const [k, v] of Object.entries(agg).sort()) console.log(`\n## ${k} (${v.length})\n  ` + v.slice(0, +process.argv[2] || 4).join('\n  '));
