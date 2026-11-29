const R = require('./runner');
(async () => {
  const {browser, page} = await R.launch({w: 390});
  const stacks = []; page.on('pageerror', e => stacks.push(e.message));
  const add = async n => { await page.evaluate(n => window.oli._add('Ev', Array.from({length: n}, (_, i) => 'Ek şey ' + (i + 1))), n); };
  const series = sel => page.evaluate(async sel => { const out = [], t0 = performance.now(); window.__Q.tap([sel]); while (performance.now() - t0 < 900) { const b = document.querySelector('.oli .o-day').getBoundingClientRect(); out.push(Math.round(performance.now() - t0) + ':' + Math.round(b.height)); await new Promise(r => requestAnimationFrame(r)); } return out.join(' '); }, sel);
  for (let a = 0; a < 6 && !stacks.length; a++) {
    await R.reset(page, 'packed', async p => add(7)); await R.prep(page, '[data-k="stack:g:Ev"] .o-stack-title');
    await page.evaluate(async () => { const Q = window.__Q; Q.tap(['[data-k="stack:g:Ev"] .o-stack-title']); await new Promise(r => setTimeout(r, 650)); Q.tap(['[data-k="stack:g:Ev"] .o-stack-title']); await new Promise(r => setTimeout(r, 1800)); });
  }
  console.log('errors', stacks.length, stacks[0]);
  await page.evaluate(() => { document.querySelector('.o-home').scrollTop = 0; });
  console.log('FX.raf state:', await page.evaluate(() => 'n/a'));
  console.log('day open after the error:', await series('.o-day'));
  await page.screenshot({path: 'shots/after-forEach-error.png'});
  await browser.close();
})();
