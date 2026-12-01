// Round 8 shots into shots_round8/: the passage at 0 / 25 / 50 / 75 / 100 as a 390 x 844 phone (the live phone
// alone, ?solo), the contact sheet (sheet.jpg), the motion sheet (sheet_motion.jpg: one position at four moments
// 3 s apart), the text contrast on the bare ground measured on pixels (home hidden) at the worst spot of each text
// run, at four moments per position; the page at phone and laptop size and the notes; then 20 end-to-end drags of
// the slider with a frame count, and the console. Run: node sketches/worlds/shoot_round8.js [quick]
const {chromium} = require('playwright'), path = require('path'), fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'round8.html'), OUT = path.join(__dirname, 'shots_round8');
const quick = process.argv.includes('quick');
(async () => {
  fs.mkdirSync(OUT, {recursive: true});
  const b = await chromium.launch(), errs = [];
  const watch = p => { p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push('pageerror: ' + e.message)); p.on('requestfailed', r => errs.push('requestfailed: ' + r.url())); };
  const open = async (vp, q = '', dsf = 2) => { const p = await b.newPage({viewport: vp, deviceScaleFactor: dsf}); watch(p);
    await p.goto(URL + q); await p.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000}); await p.waitForTimeout(900); return p; };
  const s = await open({width: 390, height: 844}, '?solo');
  const POS = [0, 25, 50, 75, 100], shots = [], rows = [];
  // the worst spot behind each text run: ground luminance p99.5 inside the run's box (the home hidden), contrast to the text colour
  const measure = async () => {
    const boxes = await s.evaluate(() => {
      const o = document.querySelector('#lph .oli'), O = o.getBoundingClientRect(), out = {};
      for (const [k, sel] of [['date', '.o-date'], ['sentence', '.o-sentence'], ['sub', '.o-sub']]) {
        const el = o.querySelector(sel), rg = document.createRange(); rg.selectNodeContents(el); const r = rg.getBoundingClientRect();
        out[k] = {x: r.left - O.left, y: r.top - O.top, w: r.width, h: r.height, col: getComputedStyle(el).color};
      }
      document.querySelector('#lph .o-home').style.visibility = 'hidden'; document.querySelector('#lph .o-bot').style.visibility = 'hidden';
      return out;
    });
    await s.waitForTimeout(60);
    const png = await s.screenshot({type: 'png'});
    await s.evaluate(() => { document.querySelector('#lph .o-home').style.visibility = ''; document.querySelector('#lph .o-bot').style.visibility = ''; });
    return s.evaluate(async ([b64, boxes]) => {
      const im = new Image(); im.src = 'data:image/png;base64,' + b64; await im.decode();
      const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const x = c.getContext('2d'); x.drawImage(im, 0, 0);
      const d = window.devicePixelRatio, lin = v => { v /= 255; return v <= .04045 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4); };
      const Y = (r, g, b) => .2126 * lin(r) + .7152 * lin(g) + .0722 * lin(b), res = {};
      for (const k in boxes) {
        const B = boxes[k], px = x.getImageData(Math.round(B.x * d), Math.round(B.y * d), Math.round(B.w * d), Math.round(B.h * d)).data, L = [];
        for (let i = 0; i < px.length; i += 4) L.push(Y(px[i], px[i + 1], px[i + 2]));
        L.sort((a, b) => a - b); const p = L[Math.floor(.995 * (L.length - 1))];
        const t = B.col.match(/[\d.]+/g).map(Number), ty = Y(t[0], t[1], t[2]);
        res[k] = {y: p, cr: (ty + .05) / (p + .05)};
      }
      return res;
    }, [png.toString('base64'), boxes]);
  };
  for (const v of POS) {
    await s.evaluate(v => window.__live.set(v / 100), v); await s.waitForTimeout(700);
    const f = `${OUT}/pos_${String(v).padStart(3, '0')}.jpg`;
    await s.screenshot({path: f, quality: 90}); shots.push(f);
    const worst = {date: 99, sentence: 99, sub: 99};
    for (let m = 0; m < 4; m++) { const r = await measure(); for (const k in worst) worst[k] = Math.min(worst[k], r[k].cr); await s.waitForTimeout(2300); }
    rows.push({v, ...worst});
  }
  // motion: position 100 at four moments 3 s apart
  await s.evaluate(() => window.__live.set(1)); await s.waitForTimeout(800);
  const mo = [];
  for (let i = 0; i < 4; i++) { const f = `${OUT}/motion_${i}.jpg`; await s.screenshot({path: f, quality: 90}); mo.push(f); if (i < 3) await s.waitForTimeout(3000); }
  // a crop at full size: how the leaves read behind the header at 0 and 100
  for (const v of [0, 100]) { await s.evaluate(v => window.__live.set(v), v / 100); await s.waitForTimeout(700); await s.screenshot({path: `${OUT}/crop_top_${v}.jpg`, quality: 90, clip: {x: 0, y: 0, width: 390, height: 300}}); }
  await s.close();
  const sheet = async (files, out, labels) => {
    const sh = await b.newPage({viewport: {width: 2030, height: 900}, deviceScaleFactor: 1});
    await sh.setContent(`<body style="margin:0;background:#000;display:flex;gap:10px;font:14px ui-monospace,monospace;color:#9aa">${files.map((f, i) => `<div><img src="data:image/jpeg;base64,${fs.readFileSync(f).toString('base64')}" style="display:block;width:398px;height:861px"><div style="padding:8px 4px">${labels[i]}</div></div>`).join('')}</body>`);
    await sh.waitForTimeout(200); await sh.screenshot({path: `${OUT}/${out}`, quality: 86, clip: {x: 0, y: 0, width: 2030, height: 896}}); await sh.close();
  };
  await sheet(shots, 'sheet.jpg', POS.map(v => `dolgunluk ${v}`));
  await sheet(mo, 'sheet_motion.jpg', ['t', 't + 3 s', 't + 6 s', 't + 9 s']);
  console.log('worst-spot contrast on the bare ground (p99.5 of the ground inside each text run, four moments):');
  rows.forEach(r => console.log(`  ${String(r.v).padStart(3)}: date ${r.date.toFixed(2)}  sentence ${r.sentence.toFixed(2)}  sub ${r.sub.toFixed(2)}`));
  fs.writeFileSync(`${OUT}/contrast.json`, JSON.stringify(rows, null, 1));
  if (!quick) {
    const m = await open({width: 390, height: 844});
    await m.screenshot({path: `${OUT}/page_phone_0.jpg`, quality: 85});
    console.log('phone page width', await m.evaluate(() => document.documentElement.scrollWidth));
    await m.evaluate(() => scrollTo(0, 1000)); await m.waitForFunction(() => window.__stillsDone(), null, {timeout: 60000}); await m.waitForTimeout(300);
    await m.screenshot({path: `${OUT}/page_phone_1.jpg`, quality: 85});
    await m.evaluate(() => { scrollTo(0, 0); document.getElementById('nb').click(); }); await m.waitForTimeout(200);
    await m.screenshot({path: `${OUT}/notes_phone.jpg`, quality: 85, fullPage: false});
    await m.close();
    const l = await open({width: 1440, height: 900}, '', 1);
    await l.screenshot({path: `${OUT}/page_laptop_0.jpg`, quality: 85});
    await l.evaluate(() => scrollTo(0, 900)); await l.waitForFunction(() => window.__stillsDone(), null, {timeout: 60000}); await l.waitForTimeout(300);
    await l.screenshot({path: `${OUT}/page_laptop_1.jpg`, quality: 85});
    await l.evaluate(() => scrollTo(0, 0)); await l.waitForTimeout(300);
    // the light stops when the live phone is out of view
    const lp = await b.newPage({viewport: {width: 1440, height: 300}, deviceScaleFactor: 1}); watch(lp); await lp.goto(URL); await lp.waitForFunction(() => window.__ready && window.__ready(), null, {timeout: 120000});
    await lp.evaluate(() => { const d = document.createElement('div'); d.style.height = '1500px'; document.body.appendChild(d); scrollTo(0, document.body.scrollHeight); });   // test-only spacer: the page is short await lp.waitForFunction(() => window.__stillsDone(), null, {timeout: 60000}); await lp.waitForTimeout(1500);
    const so = await lp.evaluate(() => Object.assign(window.__live.state(), {phoneBottom: document.getElementById('lph').getBoundingClientRect().bottom}));
    const m0 = so.frames; await lp.waitForTimeout(1000); const m1 = (await lp.evaluate(() => window.__live.state())).frames;
    console.log(`live phone out of view (bottom ${so.phoneBottom.toFixed(0)} px): loop running ${so.running}, frames in the next 1 s: ${m1 - m0}`); await lp.close();
    await l.evaluate(() => scrollTo(0, 0)); await l.waitForTimeout(500);
    // 20 end-to-end drags
    const r = await l.$eval('#lsl', e => { const b = e.getBoundingClientRect(); return {x0: b.left + 6, x1: b.right - 6, y: b.top + b.height / 2}; });
    const t0 = Date.now(), f0 = (await l.evaluate(() => window.__live.state())).frames; let stuck = 0;
    for (let i = 0; i < 20; i++) {
      const a = (await l.evaluate(() => window.__live.state())).frames;
      await l.mouse.move(i % 2 ? r.x1 : r.x0, r.y); await l.mouse.down();
      await l.mouse.move(i % 2 ? r.x0 : r.x1, r.y, {steps: 30}); await l.mouse.up();
      const z = (await l.evaluate(() => window.__live.state())).frames; if (z <= a) stuck++;
    }
    const st = await l.evaluate(() => window.__live.state()); const dt = (Date.now() - t0) / 1000;
    await l.waitForTimeout(1000); const after = (await l.evaluate(() => window.__live.state())).frames;
    console.log(`20 drags: ${st.frames - f0} frames in ${dt.toFixed(1)} s (${((st.frames - f0) / dt).toFixed(1)}/s), drags without a new frame: ${stuck}, frames 1 s later: +${after - st.frames}, slider at ${st.shown.toFixed(3)}`);
    await l.close();
  }
  console.log('console errors:', errs.length ? errs.join('\n') : 'none');
  await b.close();
})();
