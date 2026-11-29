const R = require('./runner');
(async () => {
  const {browser, page} = await R.launch({w: 390});
  await R.reset(page, 'packed'); await R.prep(page, '[data-k="stack:g:Ev"] .o-stack-title');
  const st0 = await page.evaluate(() => ({sc: document.querySelector('.o-home').scrollTop, tr: document.querySelector('.o-dl-track').style.transform, strip: JSON.stringify(document.querySelector('.o-dl-view').getBoundingClientRect())}));
  const c = await page.evaluate(() => { const b = document.querySelector('.o-dl-view').getBoundingClientRect(); return {x: b.left + b.width / 2, y: b.top + b.height / 2}; });
  console.log('strip centre', c, 'visible y?', c.y > 0 && c.y < 820, st0);
  await page.evaluate(() => { window.__Q.start(); window.__Q.tap(['[data-k="stack:g:Ev"] .o-stack-title']); });
  await R.sleep(70);
  // group sits where? drag strip
  await page.mouse.move(c.x + 60, c.y); await page.mouse.down(); const trs = [];
  for (let i = 1; i <= 8; i++) { await page.mouse.move(c.x + 60 - i * 22, c.y); await R.sleep(30); trs.push(await page.evaluate(() => document.querySelector('.o-dl-track').style.transform)); }
  await page.mouse.up(); await R.sleep(1200);
  const out = await page.evaluate(() => window.__Q.stop());
  console.log('track during drag', trs.join(' | ')); console.log('after', await page.evaluate(() => ({tr: document.querySelector('.o-dl-track').style.transform, grp: document.querySelector('[data-k="stack:g:Ev"]').className, scene: window.oli.state.scene})));
  console.log('spikes', out.spikes.length, 'overlaps', out.overlaps.length, 'maxDt', Math.round(out.maxDt));
  // wheel check
  await R.reset(page, 'packed'); const s0 = await page.evaluate(() => document.querySelector('.o-home').scrollTop); await page.mouse.move(195, 420); for (let i = 0; i < 8; i++) { await page.mouse.wheel(0, 50); await R.sleep(45); } await R.sleep(300);
  console.log('wheel scrollTop', s0, '->', await page.evaluate(() => document.querySelector('.o-home').scrollTop));
  await browser.close();
})();
