// Screenshots of gallery.html into shots2/ (Playwright). Run: node sketches/worlds/shoot_gallery.js [only-full|only-grid]
// Rounds 3 and 4: ROUND=round3 (or round4) node sketches/worlds/shoot_gallery.js  -> round3.html into shots3/
const {chromium} = require('playwright'), path = require('path'), fs = require('fs');
const RD = process.env.ROUND || '', R3 = !!RD;   // ROUND=round3 | round4
const URL = 'file://' + path.join(__dirname, RD ? RD + '.html' : 'gallery.html'), OUT = path.join(__dirname, RD ? 'shots' + RD.slice(5) : 'shots2');
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const mode = process.argv[2] || '';
  const b = await chromium.launch(), errs = [];
  const page = async (vp, q = '') => { const p = await b.newPage({viewport: vp, deviceScaleFactor: 2});
    p.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errs.push(m.type() + ': ' + m.text()); }); p.on('pageerror', e => errs.push('pageerror: ' + e.message));
    await p.goto(URL + q); await p.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await p.waitForTimeout(700); return p; };
  if (mode !== 'only-full') {
    const p = await page({width: 1280, height: 900});
    const H = await p.evaluate(() => document.documentElement.scrollHeight); let k = 0;
    for (let y = 0; y < H; y += 840) { await p.evaluate(y => scrollTo(0, y), y); await p.waitForTimeout(500); await p.screenshot({path: `${OUT}/grid_laptop_${String(k++).padStart(2, '0')}.jpg`, quality: 85}); }
    await p.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await p.waitForTimeout(300);
    await p.screenshot({path: `${OUT}/notes_laptop.jpg`, quality: 85});
    const n = await p.evaluate(() => document.getElementById('nt').scrollHeight); let j = 1;
    for (let y = 800; y < n; y += 780) { await p.evaluate(y => document.getElementById('nt').scrollTop = y, y); await p.waitForTimeout(150); await p.screenshot({path: `${OUT}/notes_laptop_${j++}.jpg`, quality: 85}); }
    console.log('contrast', JSON.stringify(await p.evaluate(() => window.__worlds.map(w => [w.id, w.chk.fail]))));
    await p.close();
    const m = await page({width: 390, height: 844});
    await m.screenshot({path: `${OUT}/grid_phone_00.jpg`, quality: 85});
    await m.evaluate(() => scrollTo(0, 2400)); await m.waitForTimeout(500); await m.screenshot({path: `${OUT}/grid_phone_01.jpg`, quality: 85});
    await m.close();
  }
  if (mode !== 'only-grid') {
    const p = await page({width: 1280, height: 900});
    const ids = await p.evaluate(() => WORLDS.map(w => w.id));
    const only = (process.env.ONLY || '').split(',').filter(Boolean);
    for (let i = 0; i < ids.length; i++) { if (only.length && !only.includes(ids[i])) continue;
      await p.evaluate(i => window.__openFull(i), i); await p.waitForTimeout(900);
      await p.locator('#ovph').screenshot({path: `${OUT}/full_${String(i).padStart(2, '0')}_${ids[i]}.jpg`, quality: 85});
      if (R3 && (ids[i] === 'lagun-tas' || ids[i] === 'lagun-cam')) {   // the hold-to-compare: the same phone showing its bar
        await p.evaluate(() => window.__showBar(true)); await p.waitForTimeout(700);
        await p.locator('#ov').screenshot({path: `${OUT}/full_${String(i).padStart(2, '0')}_${ids[i]}_hold_bar.jpg`, quality: 85});
        await p.evaluate(() => window.__showBar(false)); await p.waitForTimeout(300);
      }
      await p.evaluate(() => window.__closeFull()); await p.waitForTimeout(450);
    }
    await p.close();
  }
  await b.close();
  console.log(errs.length ? 'CONSOLE:\n' + errs.join('\n') : 'console clean');
})();
