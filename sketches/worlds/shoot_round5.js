// Round 5 shots into shots5/: the live phone at dolgunluk 0 / 50 / 100 in each world, a world change caught
// half way, the comparison rows (laptop and phone) and the notes. Run: node sketches/worlds/shoot_round5.js
const {chromium} = require('playwright'), path = require('path'), fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'round5.html'), OUT = path.join(__dirname, 'shots5');
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch(), errs = [];
  const page = async vp => { const p = await b.newPage({viewport: vp, deviceScaleFactor: 2});
    p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('pageerror: ' + e.message));
    await p.goto(URL); await p.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await p.waitForTimeout(600); return p; };
  const p = await page({width: 1280, height: 920});
  const fams = await p.evaluate(() => FAMILIES.map(f => f.id));
  for (let i = 0; i < fams.length; i++) {
    await p.evaluate(i => window.__live.setFamily(i), i); await p.waitForTimeout(1400);
    for (const v of [0, 50, 100]) {
      await p.evaluate(v => window.__live.set(v / 100), v); await p.waitForTimeout(700);
      await p.locator('.live').screenshot({path: `${OUT}/live_${fams[i]}_${String(v).padStart(3, '0')}.jpg`, quality: 85});
    }
  }
  await p.evaluate(() => { window.__live.set(.5); window.__live.setFamily(0); }); await p.waitForTimeout(190);
  await p.locator('.live').screenshot({path: `${OUT}/live_morph_orman_to_tas.jpg`, quality: 85});
  await p.waitForTimeout(1200);
  const H = await p.evaluate(() => document.documentElement.scrollHeight); let k = 0;
  for (let y = 0; y < H; y += 860) { await p.evaluate(y => scrollTo(0, y), y); await p.waitForTimeout(500); await p.screenshot({path: `${OUT}/page_laptop_${String(k++).padStart(2, '0')}.jpg`, quality: 85}); }
  await p.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await p.waitForTimeout(300);
  const n = await p.evaluate(() => document.getElementById('nt').scrollHeight); let j = 0;
  for (let y = 0; y < n; y += 780) { await p.evaluate(y => document.getElementById('nt').scrollTop = y, y); await p.waitForTimeout(150); await p.screenshot({path: `${OUT}/notes_${j++}.jpg`, quality: 85}); }
  await p.close();
  const m = await page({width: 390, height: 844});
  await m.screenshot({path: `${OUT}/phone_00.jpg`, quality: 85});
  console.log('hscroll', await m.evaluate(() => document.documentElement.scrollWidth));
  await m.evaluate(() => scrollTo(0, 1500)); await m.waitForTimeout(500); await m.screenshot({path: `${OUT}/phone_01.jpg`, quality: 85});
  await m.close(); await b.close();
  console.log(errs.length ? 'ERRORS:\n' + errs.join('\n') : 'console clean');
})();
