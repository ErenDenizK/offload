const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390});
  const add = n => async p => { await p.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  let n = 0, st = 0, mm = 0;
  for (let i = 0; i < 30 && st < 1; i++) {
    const [N, dir, T] = i % 2 ? [9, 'close', 1095] : [12, 'open', 1532];
    const r = await R.trial(page, errs, {motion: 'group', dir, pct: i % 2 ? .75 : .5, T, setup: add(N), shot: 'shots/stuck-try2.png'});
    n++; if (r.expect !== r.got) mm++;
    const stuck = r.left.some(x => /o-stack-body => height/.test(x));
    if (stuck || r.driftN) { st++; require('fs').copyFileSync('shots/stuck-try2.png', `shots/group-stuck-g${N}-${dir}.png`); console.log('STUCK', N, dir, JSON.stringify(r.left), r.drift.slice(0, 2), 'taps', r.taps.map(t => t.real).join(','), 'errs', r.errs.length); }
  }
  console.log('trials', n, 'mismatch', mm, 'stuck', st);
  await browser.close();
})();
