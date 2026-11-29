const D = require('./dilate');
D({w: 390}, async ({page, shot, waitV}) => {
  await page.evaluate(() => window.oli.setLoad('packed')); await new Promise(r => setTimeout(r, 1500));
  await page.evaluate(() => { const e = document.querySelector('.oli [data-k="pin:donem#b"]'); const h = document.querySelector('.o-home'); h.scrollTop = 0; });
  await shot('work-slow-0');
  await page.evaluate(() => window.__Q.tap(['[data-k="pin:donem#b"]']));
  for (const [i, ms] of [[1, 8], [2, 25], [3, 60], [4, 120], [5, 400]]) { await waitV(ms); const t = await page.evaluate(() => Math.round(performance.now())); await shot('work-slow-' + i); console.log('shot', i, 'virtual +' + ms); }
});
