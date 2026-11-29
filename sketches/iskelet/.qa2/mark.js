const R = require('./runner');
(async () => {
  const {browser, page} = await R.launch({w: 390, file: 'snapshot_probe.html'});
  await R.reset(page, 'packed'); await R.prep(page, '.o-dl-label');
  const lab = await page.evaluate(() => window.__Q.center('.o-dl-label'));
  await page.evaluate(() => window.__Q.tap(['.o-dl-label'])); await R.sleep(1800);
  const before = await page.evaluate(() => window.oli._S().things.filter(t => t.state !== 'open').map(t => t.id));
  const hits = await page.evaluate(async lab => { const Q = window.__Q, out = []; Q.start(); Q.tap(['.o-pop-close']); const t0 = performance.now();
    for (const at of [120, 200, 280, 360, 440]) { while (performance.now() - t0 < at) await new Promise(r => requestAnimationFrame(r)); const el = document.elementFromPoint(lab.x, lab.y); const r = Q.tapAt(lab.x, lab.y); out.push([at, r.hit, document.querySelector('.oli').dataset.scene, window.oli.state.scene]); }
    await new Promise(r => setTimeout(r, 1800)); return out; }, lab);
  const after = await page.evaluate(() => window.oli._S().things.filter(t => t.state !== 'open').map(t => t.id));
  console.log('label at', JSON.stringify(lab), 'taps', JSON.stringify(hits), 'done before', before, 'after', after);
  await browser.close();
})();
