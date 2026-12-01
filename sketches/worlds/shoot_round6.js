// Round 6 shots into shots_round6/: each passage at 0 / 25 / 50 / 75 / 100 as a 390 x 844 phone (the live phone
// alone, ?solo), the page at phone and laptop size, the notes; then 20 end-to-end drags of the slider with a frame
// count, and the console. Run: node sketches/worlds/shoot_round6.js [quick]
const {chromium} = require('playwright'), path = require('path'), fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'round6.html'), OUT = path.join(__dirname, 'shots_round6');
const quick = process.argv.includes('quick');
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch(), errs = [];
  const open = async (vp, q = '') => { const p = await b.newPage({viewport: vp, deviceScaleFactor: 2});
    p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('pageerror: ' + e.message));
    await p.goto(URL + q); await p.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await p.waitForTimeout(500); return p; };
  // the passages, phone size
  const s = await open({width: 390, height: 844}, '?solo');
  const fams = await s.evaluate(() => FAMILIES.map(f => f.key));
  for (let i = 0; i < fams.length; i++) {
    await s.evaluate(i => window.__live.setFamily(i), i); await s.waitForTimeout(900);
    for (const v of [0, 25, 50, 75, 100]) {
      await s.evaluate(v => window.__live.set(v / 100), v); await s.waitForTimeout(450);
      await s.screenshot({path: `${OUT}/${fams[i]}_${String(v).padStart(3, '0')}.jpg`, quality: 85});
    }
  }
  await s.close();
  if (!quick) {
    // the page, phone and laptop
    const m = await open({width: 390, height: 844});
    await m.screenshot({path: `${OUT}/page_phone_00.jpg`, quality: 85});
    console.log('phone page width', await m.evaluate(() => document.documentElement.scrollWidth));
    for (let k = 1; k < 4; k++) { await m.evaluate(k => scrollTo(0, k * 800), k); await m.waitForTimeout(900); await m.screenshot({path: `${OUT}/page_phone_0${k}.jpg`, quality: 85}); }
    await m.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await m.waitForTimeout(200);
    await m.screenshot({path: `${OUT}/notes_phone.jpg`, quality: 85});
    await m.close();
    const l = await open({width: 1440, height: 900});
    await l.screenshot({path: `${OUT}/page_laptop_00.jpg`, quality: 85});
    for (let k = 1; k < 4; k++) { await l.evaluate(k => scrollTo(0, k * 820), k); await l.waitForTimeout(900); await l.screenshot({path: `${OUT}/page_laptop_0${k}.jpg`, quality: 85}); }
    await l.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await l.waitForTimeout(200);
    const n = await l.evaluate(() => document.getElementById('nt').scrollHeight); let j = 0;
    for (let y = 0; y < n; y += 780) { await l.evaluate(y => document.getElementById('nt').scrollTop = y, y); await l.waitForTimeout(120); await l.screenshot({path: `${OUT}/notes_laptop_${j++}.jpg`, quality: 85}); }
    await l.evaluate(() => document.getElementById('nx').click());
    // the hang test: 20 end-to-end drags with the mouse, frames must keep coming
    await l.close();
    // twice: at the laptop's 2x and at 1x (this machine renders WebGL in software, so 2x is slow by itself)
    for (const dsf of [2, 1]) {
    const l = await b.newPage({viewport: {width: 1440, height: 900}, deviceScaleFactor: dsf});
    l.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); l.on('pageerror', e => errs.push('pageerror: ' + e.message));
    await l.goto(URL); await l.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await l.waitForTimeout(500);
    const bx = await l.locator('#lsl').boundingBox(), y = bx.y + bx.height / 2;
    const f0 = await l.evaluate(() => window.__live.state()); const t0 = Date.now(); let worst = 0;
    for (let k = 0; k < 20; k++) {
      const a = k % 2 ? bx.x + bx.width - 2 : bx.x + 2, z = k % 2 ? bx.x + 2 : bx.x + bx.width - 2;
      await l.mouse.move(a, y); await l.mouse.down();
      for (let i = 1; i <= 24; i++) { const t = Date.now(); await l.mouse.move(a + (z - a) * i / 24, y); worst = Math.max(worst, Date.now() - t); }
      await l.mouse.up();
    }
    const f1 = await l.evaluate(() => window.__live.state()), ms = Date.now() - t0;
    await l.waitForTimeout(1500); const f2 = await l.evaluate(() => window.__live.state());
    console.log(`${dsf}x · drags: 20 in ${ms} ms · frames ${f1.frames - f0.frames} (${((f1.frames - f0.frames) / ms * 1000).toFixed(1)}/s) · light paints ${f1.paints - f0.paints} · worst input wait ${worst} ms · after: frames +${f2.frames - f1.frames} in 1.5 s, slider ${f2.shown.toFixed(3)}`);
    console.log('chk', JSON.stringify(await l.evaluate(() => window.__chk)), 'dmin', await l.evaluate(() => window.__dmin));
    await l.close();
    }
  }
  await b.close();
  console.log(errs.length ? 'ERRORS:\n' + errs.join('\n') : 'console clean');
})();
