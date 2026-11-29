const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390});
  const add = n => async p => { await p.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  let found = 0, tries = 0, errTrials = 0;
  const cfg = [[12, 'open', .5, 1500], [9, 'close', .75, 1095], [12, 'open', .5, 1419]];
  while (found < 1 && tries < 36) { const [n, dir, pct, T] = cfg[tries % 3]; tries++;
    const r = await R.trial(page, errs, {motion: 'group', dir, pct, T, setup: add(n), shot: 'shots/stuck-try.png'});
    if (r.errs.length) errTrials++;
    const stuck = (r.left || []).some(x => /o-stack-body => height/.test(x)) || r.driftN > 0;
    if (stuck) { found++; require('fs').copyFileSync('shots/stuck-try.png', `shots/group-stuck-g${n}-${dir}.png`); console.log('STUCK', n, dir, pct, JSON.stringify(r.left), r.drift.slice(0, 3), 'errs', r.errs.length); }
  }
  console.log('tries', tries, 'trials with error', errTrials, 'found', found);
  await browser.close();
})();
