const R = require('./runner');
// time series of chosen selectors during a motion with taps at given ms
(async () => {
  const [motion, dirArg, W, tapsArg, ...sels] = process.argv.slice(2);
  const {browser, page, errs} = await R.launch({w: +W || 390});
  const M = R.MOTIONS[motion];
  await R.reset(page, 'packed');
  if (dirArg === 'close') { await page.evaluate(s => window.__Q.tap([s]), M.open[0]); await R.sleep(2300); }
  await R.prep(page, M[dirArg][0]);
  const taps = tapsArg.split(',').map(Number), sec = (M.second && M.second[dirArg]) || M[dirArg];
  const res = await page.evaluate(async ({taps, first, sec, sels}) => {
    const out = [], t0 = performance.now(); let k = 0, pt = null; const tapLog = [];
    const snap = () => out.push([Math.round(performance.now() - t0), ...sels.map(s => { const e = document.querySelector('.oli ' + s); if (!e) return '-'; const b = e.getBoundingClientRect(); const cs = getComputedStyle(e); return Math.round(b.top) + '/' + Math.round(b.height) + '/' + (+cs.opacity).toFixed(2); })]);
    while (performance.now() - t0 < 2200) {
      if (k < taps.length && performance.now() - t0 >= taps[k]) { const r = window.__Q.tap(k ? sec : first, pt); if (!pt) pt = window.__Q.center(first[0]); tapLog.push([k, Math.round(performance.now() - t0), r && r.hit]); k++; }
      snap(); await new Promise(r => requestAnimationFrame(r));
    }
    return {out, tapLog};
  }, {taps, first: M[dirArg], sec, sels});
  console.log('taps', JSON.stringify(res.tapLog)); console.log('t ' + sels.join(' '));
  let prev = null; for (const r of res.out) { if (r[0] < 1500) console.log(r.join(' ')); }
  await browser.close();
})();
