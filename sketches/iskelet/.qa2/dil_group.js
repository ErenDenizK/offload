const D = require('./dilate');
D({w: 360}, async ({page, shot, waitV}) => {
  await page.evaluate(() => { window.oli.setLoad('packed'); window.oli._add('Ev', ['Ek şey 1', 'Ek şey 2']); }); await new Promise(r => setTimeout(r, 1500));
  const S = '[data-k="stack:g:Ev"] .o-stack-title';
  await page.evaluate(s => { const e = document.querySelector('.oli ' + s), h = document.querySelector('.o-home'), b = e.getBoundingClientRect(); h.scrollTop = Math.max(0, h.scrollTop + b.top - 300); }, S);
  await page.evaluate(s => window.__Q.tap([s]), S); await waitV(1500);
  await shot('g4-open-360');
  // rapid: five taps in 400 virtual ms, then slow shots
  await page.evaluate(async s => { window.__T0 = performance.now(); window.__done = (async () => { for (const at of [0, 100, 200, 300, 400]) { while (performance.now() - window.__T0 < at) await new Promise(r => requestAnimationFrame(r)); window.__Q.tap([s]); } })(); }, S);
  for (const ms of [140, 250, 330, 400, 470, 560]) { await page.waitForFunction(ms => performance.now() - window.__T0 >= ms, ms, {polling: 'raf', timeout: 90000}); await shot('g4-rapid-' + ms); console.log('shot', ms); }
});
