// Whiteboard: screenshots into shots_whiteboard/ (JPEG) at phone and laptop size; reports console errors.
// Run: node sketches/flow/shoot_whiteboard.js   (needs playwright)
const {chromium} = require('playwright');
const path = require('path'), fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'whiteboard.html');
const DIR = path.join(__dirname, 'shots_whiteboard'); fs.mkdirSync(DIR, {recursive: true});
const OUT = n => path.join(DIR, n + '.jpg');
const W = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const b = await chromium.launch(); const errs = [];
  const page = async (vp, q = '') => { const p = await b.newPage({viewport: vp}); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push(e.message)); await p.goto(URL + q); await W(500); return p; };
  const shot = (p, n, o = {}) => p.screenshot(Object.assign({path: OUT(n), type: 'jpeg', quality: 82}, o));
  const go = (p, n, top = 0, pad = 140) => p.evaluate(([n, top, pad]) => { const c = document.querySelector('.col[data-n="' + n + '"]'), cv = document.getElementById('cv'); cv.scrollLeft = Math.max(0, c.offsetLeft - pad); cv.scrollTop = top; }, [n, top, pad]);
  // laptop
  let p = await page({width: 1440, height: 900});
  await shot(p, 'L00_start');
  for (let n = 1; n <= 9; n++) { await go(p, n); await W(120); await shot(p, 'L1' + n + '_step' + n); }
  await go(p, 5, 700); await W(120); await shot(p, 'L20_branches');
  await p.evaluate(() => { document.getElementById('cv').scrollTop = 0; __W.setZoom(true); }); await W(200); await shot(p, 'L30_overview');
  await p.evaluate(() => __W.setZoom(false)); await p.click('#notesB'); await W(150); await shot(p, 'L40_notes');
  // the full board as one image, for the record
  const full = await p.evaluate(() => { const wb = document.getElementById('wb'); return {w: wb.offsetWidth, h: wb.offsetHeight}; });
  const pf = await page({width: Math.min(full.w, 8000), height: full.h + 80});
  await shot(pf, 'L99_full_board', {quality: 70});
  // phone
  p = await page({width: 390, height: 844});
  await shot(p, 'P00_start');
  for (const n of [1, 3, 5, 7, 9]) { await go(p, n, 0, 16); await W(120); await shot(p, 'P1' + n + '_step' + n); }
  await go(p, 9, 560, 16); await W(120); await shot(p, 'P20_step9_notes');
  await go(p, 5, 900, 16); await W(120); await shot(p, 'P21_step5_branch');
  await p.evaluate(() => { document.getElementById('cv').scrollTop = 0; __W.setZoom(true); }); await W(200); await shot(p, 'P30_overview');
  await p.evaluate(() => __W.setZoom(false)); await p.click('#notesB'); await W(150); await shot(p, 'P40_notes');
  console.log(JSON.stringify(full));
  console.log(errs.length ? 'ERRORS:\n' + errs.join('\n') : 'no console errors');
  await b.close();
})();
