const R = require('./runner'); const fs = require('fs');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390, file: 'snapshot.html'});
  const stacks = []; page.on('pageerror', e => stacks.push(e.stack.split('\n').slice(0, 5).join('\n')));
  const add = async n => { await page.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  let hits = 0;
  for (let attempt = 0; attempt < 8 && hits < 2; attempt++) {
    for (const frac of [.5, .75, .6, .4]) {
      await R.reset(page, 'packed', async p => add(7)); await R.prep(page, '[data-k="stack:g:Ev"] .o-stack-title');
      const e0 = stacks.length;
      const T = 1080;
      await page.evaluate(async T => { const Q = window.__Q; Q.start(); Q.tap(['[data-k="stack:g:Ev"] .o-stack-title']); const t0 = performance.now(); while (performance.now() - t0 < T * 0.5) await new Promise(r => requestAnimationFrame(r)); Q.tap(['[data-k="stack:g:Ev"] .o-stack-title']); await new Promise(r => setTimeout(r, 1800)); Q.stop(); }, T * frac * 2);
      if (stacks.length > e0) { hits++; console.log('HIT frac', frac, '\n' + stacks[stacks.length - 1]); const st = await page.evaluate(() => { const b = document.querySelector('[data-k="stack:g:Ev"] .o-stack-body'); return {cls: document.querySelector('[data-k="stack:g:Ev"]').className, style: b.getAttribute('style'), busy: window.oli.state.busy}; }); console.log(JSON.stringify(st)); await page.screenshot({path: 'shots/g9-stuck-' + hits + '.png'}); }
    }
  }
  console.log('hits', hits); await browser.close();
})();
