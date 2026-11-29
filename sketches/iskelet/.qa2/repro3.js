const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390});
  const add = n => async p => { await p.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  let found = 0;
  for (const [n, dir, pct, T] of [[12, 'open', .5, 1500], [9, 'close', .75, 1095], [12, 'open', .5, 1419], [9, 'open', .5, 1077], [12, 'open', .6, 1500], [9, 'close', .6, 1095], [12, 'close', .75, 1500], [12, 'open', .75, 1500]]) for (let k = 0; k < 3 && found < 2; k++) {
    const r = await R.trial(page, errs, {motion: 'group', dir, pct, T, setup: add(n), shot: `shots/stuck-try.png`});
    const stuck = (r.left || []).some(x => /o-stack-body => height/.test(x));
    console.log(n, dir, pct, 'errs', r.errs.length, 'stuck', stuck, 'drift', r.driftN, r.drift[0] || '', 'exp/got', r.expect, r.got);
    if (stuck || r.driftN) { found++; require('fs').copyFileSync('shots/stuck-try.png', `shots/group-stuck-g${n}-${dir}-${pct}.png`); console.log(JSON.stringify(r.left), r.drift.slice(0, 3)); }
  }
  await browser.close();
})();
