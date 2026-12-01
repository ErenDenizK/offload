// Round 7 shots into shots_round7/: each reading at 0 / 25 / 50 / 75 / 100 as a 390 x 844 phone (the live phone
// alone, ?solo), one contact sheet per reading (sheet_A.jpg, sheet_B.jpg), the page at phone and laptop size, the
// notes; the brightest bare earth behind the text (the home hidden) for the contrast; then 20 end-to-end drags of
// the slider with a frame count, and the console. Run: node sketches/worlds/shoot_round7.js [quick]
const {chromium} = require('playwright'), path = require('path'), fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'round7.html'), OUT = path.join(__dirname, 'shots_round7');
const quick = process.argv.includes('quick');
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch(), errs = [];
  const watch = p => { p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('pageerror: ' + e.message)); };
  const open = async (vp, q = '', dsf = 2) => { const p = await b.newPage({viewport: vp, deviceScaleFactor: dsf}); watch(p);
    await p.goto(URL + q); await p.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await p.waitForTimeout(500); return p; };
  // the readings, phone size, and the bare earth behind the header (home hidden) for the text contrast
  const s = await open({width: 390, height: 844}, '?solo');
  const fams = await s.evaluate(() => FAMILIES.map(f => f.key));
  const shots = {}, ground = [];
  for (let i = 0; i < fams.length; i++) {
    await s.evaluate(i => window.__live.setFamily(i), i); await s.waitForTimeout(1200);
    shots[fams[i]] = [];
    for (const v of [0, 25, 50, 75, 100]) {
      await s.evaluate(v => window.__live.set(v / 100), v); await s.waitForTimeout(500);
      const f = `${OUT}/${fams[i]}_${String(v).padStart(3, '0')}.jpg`;
      await s.screenshot({path: f, quality: 88}); shots[fams[i]].push(f);
      // brightest earth under the header text (0..230 pt), measured on pixels with the home hidden
      await s.evaluate(() => { document.querySelector('#lph .o-home').style.visibility = 'hidden'; document.querySelector('#lph .o-bot').style.visibility = 'hidden'; });
      await s.waitForTimeout(80);
      const png = await s.screenshot({type: 'png', clip: {x: 0, y: 40, width: 390, height: 190}});
      await s.evaluate(() => { document.querySelector('#lph .o-home').style.visibility = ''; document.querySelector('#lph .o-bot').style.visibility = ''; });
      const g = await s.evaluate(async (b64) => {
        const im = new Image(); im.src = 'data:image/png;base64,' + b64; await im.decode();
        const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const x = c.getContext('2d'); x.drawImage(im, 0, 0);
        const d = x.getImageData(0, 0, c.width, c.height).data, L = [];
        const lin = v => { v /= 255; return v <= .04045 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4); };
        for (let i = 0; i < d.length; i += 4) L.push(.2126 * lin(d[i]) + .7152 * lin(d[i + 1]) + .0722 * lin(d[i + 2]));
        L.sort((a, b) => a - b); const q = k => L[Math.floor(k * (L.length - 1))];
        const w = window.__live.state(), cur = at(FAMILIES[w.fi], w.shown).col, lf = h => { const r = OKC.hexRgb(h).map(v => v <= .04045 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4)); return .2126 * r[0] + .7152 * r[1] + .0722 * r[2]; };
        const cr = (h, y) => (lf(h) + .05) / (y + .05);
        return {p50: q(.5), p99: q(.99), max: q(1), fg: cr(cur.fg, q(.99)), fg2: cr(cur.fg2, q(.99)), fg3: cr(cur.fg3, q(.99)), shadeL: q(.05)};
      }, png.toString('base64'));
      ground.push(`${fams[i]} ${v}: bare earth luminance p50 ${g.p50.toFixed(3)} p99 ${g.p99.toFixed(3)} · on the p99 spot: fg ${g.fg.toFixed(1)} fg2 ${g.fg2.toFixed(1)} fg3 ${g.fg3.toFixed(1)}`);
    }
  }
  // the light is moving: two shots of B at 100, 3 s apart
  await s.evaluate(() => window.__live.set(1)); await s.waitForTimeout(3000); await s.screenshot({path: `${OUT}/motion_t3.jpg`, quality: 85});
  await s.close();
  // contact sheets: five frames side by side (~2000 px wide)
  const sh = await b.newPage({viewport: {width: 2030, height: 844}, deviceScaleFactor: 1});
  for (const k of Object.keys(shots)) {
    await sh.setContent(`<body style="margin:0;background:#000;display:flex;gap:10px">${shots[k].map(f => `<img src="data:image/jpeg;base64,${fs.readFileSync(f).toString('base64')}" style="width:398px;height:861px">`).join('')}</body>`);
    await sh.waitForTimeout(200); await sh.screenshot({path: `${OUT}/sheet_${k}.jpg`, quality: 85, clip: {x: 0, y: 0, width: 2030, height: 861}});
  }
  await sh.close();
  console.log(ground.join('\n'));
  if (!quick) {
    const m = await open({width: 390, height: 844});
    await m.screenshot({path: `${OUT}/page_phone_00.jpg`, quality: 85});
    console.log('phone page width', await m.evaluate(() => document.documentElement.scrollWidth));
    for (let k = 1; k < 4; k++) { await m.evaluate(k => scrollTo(0, k * 800), k); await m.waitForTimeout(900); await m.screenshot({path: `${OUT}/page_phone_0${k}.jpg`, quality: 85}); }
    await m.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await m.waitForTimeout(200);
    await m.screenshot({path: `${OUT}/notes_phone.jpg`, quality: 85});
    await m.close();
    const l = await open({width: 1440, height: 900});
    await l.screenshot({path: `${OUT}/page_laptop_00.jpg`, quality: 85});
    for (let k = 1; k < 3; k++) { await l.evaluate(k => scrollTo(0, k * 820), k); await l.waitForTimeout(900); await l.screenshot({path: `${OUT}/page_laptop_0${k}.jpg`, quality: 85}); }
    // off-screen: the loop stops itself
    await l.waitForTimeout(500); console.log('scrolled away, loop running:', (await l.evaluate(() => window.__live.state())).running);
    await l.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await l.waitForTimeout(200);
    const n = await l.evaluate(() => document.getElementById('nt').scrollHeight); let j = 0;
    for (let y = 0; y < n; y += 780) { await l.evaluate(y => document.getElementById('nt').scrollTop = y, y); await l.waitForTimeout(120); await l.screenshot({path: `${OUT}/notes_laptop_${j++}.jpg`, quality: 85}); }
    await l.close();
    // the hang test: 20 end-to-end drags with the mouse, frames must keep coming
    for (const dsf of [2, 1]) {
      const l = await open({width: 1440, height: 900}, '', dsf);
      const bx = await l.locator('#lsl').boundingBox(), y = bx.y + bx.height / 2;
      const f0 = await l.evaluate(() => window.__live.state()); const t0 = Date.now(); let worst = 0, stuck = 0, prev = f0.frames;
      for (let k = 0; k < 20; k++) {
        const a = k % 2 ? bx.x + bx.width - 2 : bx.x + 2, z = k % 2 ? bx.x + 2 : bx.x + bx.width - 2;
        await l.mouse.move(a, y); await l.mouse.down();
        for (let i = 1; i <= 24; i++) { const t = Date.now(); await l.mouse.move(a + (z - a) * i / 24, y); worst = Math.max(worst, Date.now() - t); }
        await l.mouse.up();
        const fr = (await l.evaluate(() => window.__live.state())).frames; if (fr <= prev) stuck++; prev = fr;
      }
      const f1 = await l.evaluate(() => window.__live.state()), ms = Date.now() - t0;
      await l.waitForTimeout(1500); const f2 = await l.evaluate(() => window.__live.state());
      console.log(`${dsf}x · drags: 20 in ${ms} ms · frames ${f1.frames - f0.frames} (${((f1.frames - f0.frames) / ms * 1000).toFixed(1)}/s), drags without a new frame ${stuck} · earth paints ${f1.paints - f0.paints} · light moves ${f1.moves - f0.moves} · worst input wait ${worst} ms · after: frames +${f2.frames - f1.frames} in 1.5 s, slider ${f2.shown.toFixed(3)}`);
      console.log('chk', JSON.stringify(await l.evaluate(() => window.__chk)), 'dmin', await l.evaluate(() => window.__dmin));
      await l.close();
    }
  }
  await b.close();
  console.log(errs.length ? 'ERRORS:\n' + errs.join('\n') : 'console clean');
})();
