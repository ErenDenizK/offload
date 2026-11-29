const R = require('./runner');
(async () => {
  const {browser, page} = await R.launch({w: 390});
  await R.reset(page, 'packed'); await R.prep(page, '[data-k="burs"] .o-thing-body');
  await page.evaluate(() => { window.__tapAt = performance.now(); window.__Q.tap(['[data-k="burs"] .o-thing-body']); });
  await R.sleep(120); const a = await page.evaluate(() => { const c = document.querySelector('.oli .o-pop-close'), b = c.getBoundingClientRect(), e = document.elementFromPoint(b.left + b.width / 2, b.top + b.height / 2); return {ms: Math.round(performance.now() - window.__tapAt), hit: e.className.toString().split(' ')[0]}; });
  await page.screenshot({path: 'shots/pop-x-early.png'}); console.log(JSON.stringify(a));
  await browser.close();
})();
