const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390, file: 'snapshot_probe.html'});
  const st = []; page.on('pageerror', e => st.push(e.stack.split('\n').slice(0, 4).join('\n')));
  const setup1 = async p => { await p.evaluate(() => { const S = window.oli._S(); S.things.forEach(t => { t.due = null; }); S.things.find(t => t.id === 'fizik').due = {d: 0, at: '23:59'}; window.oli._render(); }); };
  let hit = 0;
  for (let i = 0; i < 10 && hit < 1; i++) {
    const r = await R.trial(page, errs, {motion: 'overview', dir: 'open', pct: 'rapid', T: 864, setup: setup1, shot: 'shots/ov-dl1-rapid.png'});
    console.log(i, 'errs', r.errs.length, r.errs.map(e => e.slice(0, 80)).join('|'), 'taps', r.taps.map(t => t.hit).join(','), 'state', r.expect, r.got);
    if (r.errs.length) hit++;
  }
  console.log(st.join('\n--\n'));
  await browser.close();
})();
