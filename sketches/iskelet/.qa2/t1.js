const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390});
  for (const m of ['day', 'work', 'group', 'pop', 'overview', 'stage']) for (const d of ['open', 'close']) {
    const T = await R.calibrate(page, errs, m, d, 'packed');
    const r = await R.trial(page, errs, {motion: m, dir: d, pct: .5, T});
    console.log(m, d, 'T', T, 'taps', JSON.stringify(r.taps.map(t => t.hit + '@' + t.real)), 'exp/got', r.expect, r.got, 'spikes', r.spikes.length, 'flick', r.flicker.length, 'ovl', r.overlaps.length, 'ofl', r.overflow.length, 'drift', r.driftN, 'anims', r.anims.length, 'errs', r.errs.length, 'maxDt', r.maxDt);
  }
  await browser.close();
})();
