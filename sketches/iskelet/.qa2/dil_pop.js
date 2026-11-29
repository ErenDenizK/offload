const D = require('./dilate');
D({w: 390}, async ({page, shot, waitV}) => {
  await page.evaluate(() => window.oli.setLoad('packed')); await new Promise(r => setTimeout(r, 1500));
  await page.evaluate(() => { const e = document.querySelector('.oli [data-k="burs"] .o-thing-body'), h = document.querySelector('.o-home'), b = e.getBoundingClientRect(); h.scrollTop = Math.max(0, h.scrollTop + b.top - 312); });
  await new Promise(r => setTimeout(r, 400));
  await page.evaluate(() => window.__Q.tap(['[data-k="burs"] .o-thing-body']));
  await waitV(170);
  const h = await page.evaluate(() => { const c = document.querySelector('.oli .o-pop-close'), b = c.getBoundingClientRect(), e = document.elementFromPoint(b.left + b.width / 2, b.top + b.height / 2); let o = 1; for (let x = c; x && x.nodeType === 1; x = x.parentElement) o *= +getComputedStyle(x).opacity; return {t: Math.round(performance.now()), x: Math.round(b.left + b.width / 2), y: Math.round(b.top + b.height / 2), opacity: +o.toFixed(2), hit: e && e.className.toString().split(' ')[0]}; });
  await shot('pop-x-deadzone'); console.log(JSON.stringify(h));
});
