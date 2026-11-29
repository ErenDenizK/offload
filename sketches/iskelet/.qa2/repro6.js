const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 430, h: 900});
  const add = n => async p => { await p.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  const T = await R.calibrate(page, errs, 'group', 'open', 'packed', add(2));
  console.log('T', T);
  for (let i = 0; i < 6; i++) { const r = await R.trial(page, errs, {motion: 'group', dir: 'open', pct: .5, T, setup: add(2), shot: i === 0 ? 'shots/g2-430.png' : undefined});
    console.log(i, 'taps', r.taps.map(t => t.real + ':' + t.hit).join(','), 'exp/got', r.expect, r.got, 'drift', r.driftN, r.drift[0] || '', 'errs', r.errs.length, 'maxDt', r.maxDt); }
  await browser.close();
})();
