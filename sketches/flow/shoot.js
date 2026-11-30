// Shoots the flow: one contact sheet per beat (JPEG) into shots/, and logs console errors.
// Run: node sketches/flow/shoot.js [beat letters]   (needs playwright)
const {chromium} = require('playwright');
const path = require('path');
const HERE = __dirname, URL = 'file://' + path.join(HERE, 'index.html');
const only = process.argv[2] || 'ABCDEFG';
(async () => {
  const b = await chromium.launch();
  const ctx = await b.newContext({viewport: {width: 430, height: 960}, deviceScaleFactor: 1});
  const pg = await ctx.newPage(), errs = [];
  pg.on('console', m => { if (m.type() === 'error' || (m.type() === 'warning' && !/GL Driver|GPU stall/.test(m.text()))) errs.push(m.type() + ': ' + m.text()); });
  pg.on('pageerror', e => errs.push('pageerror: ' + e.message));
  await pg.goto(URL); await pg.waitForTimeout(600); await pg.evaluate('window.__paused = true');
  const ph = await pg.$('#ph');
  const shot = async () => ph.screenshot({type: 'png'});
  const frames = {};
  const F = (k, list) => { frames[k] = list; };
  const at = async (fn, label) => { await pg.evaluate(fn); await pg.waitForTimeout(80); return {label, buf: await shot()}; };
  const run = s => `window.__flow.run(${s})`;
  if (only.includes('A')) { const L = []; let t = 0;
    await pg.evaluate('window.__flow.go(0)');
    for (const tt of [.4, 1.2, 1.9, 2.5, 3.0, 3.5, 3.8, 4.6, 5.2, 6.2, 7.0, 7.6, 8.2, 9.2]) { await pg.evaluate(run(tt - t)); t = tt; await pg.waitForTimeout(60); L.push({label: 'A ' + tt + ' s', buf: await shot()}); }
    F('A', L); }
  if (only.includes('B')) { const L = [];
    await pg.evaluate('window.__flow.go(1)'); await pg.evaluate(run(.3)); L.push({label: 'B 0.3 s', buf: await shot()});
    await pg.evaluate(run(1.6)); L.push({label: 'B Taş', buf: await shot()});
    await pg.evaluate('window.__flow.S.wpos.snap(0.5)'); await pg.evaluate(run(.02)); L.push({label: 'B Taş→Su yarıda', buf: await shot()});
    await pg.evaluate('window.__flow.world(1)'); await pg.evaluate(run(1)); L.push({label: 'B Su', buf: await shot()});
    await pg.evaluate('window.__flow.full(1,1)'); await pg.evaluate(run(1)); L.push({label: 'B Su dolgun', buf: await shot()});
    await pg.evaluate('window.__flow.world(2)'); await pg.evaluate(run(1)); L.push({label: 'B Orman', buf: await shot()});
    await pg.evaluate('window.__flow.world(0)'); await pg.evaluate('window.__flow.full(0,1)'); await pg.evaluate(run(1)); L.push({label: 'B Taş dolgun', buf: await shot()});
    await pg.evaluate('window.__flow.full(0,0)'); await pg.evaluate(run(.5));
    await pg.evaluate('window.__flow.pick()'); await pg.evaluate(run(.5)); L.push({label: 'B seçildi', buf: await shot()});
    F('B', L); }
  if (only.includes('C')) { const L = [];
    for (const v of ['a', 'b', 'c']) { await pg.evaluate(`window.__flow.variant('${v}')`); await pg.evaluate('window.__flow.go(2)'); await pg.evaluate(run(1.6)); L.push({label: 'C ' + v, buf: await shot()}); }
    await pg.evaluate(`window.__flow.variant('a')`); await pg.evaluate('window.__flow.go(2)'); await pg.evaluate(run(1.6));
    await pg.evaluate('window.__flow.choose(0)'); await pg.evaluate(run(1.2)); L.push({label: 'C ad: Pamuk', buf: await shot()});
    await pg.evaluate('window.__flow.go(2)'); await pg.evaluate(run(1.6)); await pg.evaluate('window.__flow.choose(2)'); await pg.evaluate(run(2.2)); L.push({label: 'C kendim yazayım', buf: await shot()});
    F('C', L); }
  if (only.includes('D')) { const L = [];
    await pg.evaluate('window.__flow.go(3)'); await pg.evaluate(run(1.2)); L.push({label: 'D söz', buf: await shot()});
    await pg.evaluate(run(1.2)); L.push({label: 'D izin 1', buf: await shot()});
    await pg.evaluate('window.__flow.answer(0,"yes")'); await pg.evaluate(run(1)); L.push({label: 'D izin 2', buf: await shot()});
    await pg.evaluate('window.__flow.answer(1,"yes")'); await pg.evaluate(run(1)); L.push({label: 'D tamam', buf: await shot()});
    await pg.evaluate('window.__flow.go(3)'); await pg.evaluate(run(2.4)); await pg.evaluate('window.__flow.answer(0,"no")'); await pg.evaluate(run(1.6)); L.push({label: 'D izin yok: klavye', buf: await shot()});
    await pg.evaluate('window.__flow.S.perm="yes"');
    F('D', L); }
  if (only.includes('E')) { const L = []; let t = 0;
    await pg.evaluate('window.__flow.S.perm="yes"'); await pg.evaluate('window.__flow.go(4)');
    const seq = [1.6, 'tap', 2.4, 3.6, 4.8, 5.4, 5.9, 6.3, 6.9, 8.4, 10.3, 'tap', 11.6, 13.0, 14.6, 15.3, 15.8, 16.4, 18.2, 20.2];
    for (const s of seq) { if (s === 'tap') { await pg.evaluate('window.__flow.tap()'); continue; } await pg.evaluate(run(s - t)); t = s; await pg.waitForTimeout(60); L.push({label: 'E ' + s + ' s', buf: await shot()}); }
    F('E', L); }
  if (only.includes('F')) { const L = [];
    for (const c of [1, 2]) { await pg.evaluate('window.__flow.go(5)'); await pg.evaluate(`window.__flow.concept(${c})`);
      for (const n of [0, 1, 3, 8]) { await pg.evaluate(`window.__flow.count(${n})`); await pg.evaluate(run(3)); await pg.waitForTimeout(60); L.push({label: `F${c} · ${n}`, buf: await shot()}); } }
    await pg.evaluate('window.__flow.count(0)'); await pg.evaluate(run(3)); await pg.evaluate('window.__flow.concept(1)'); await pg.evaluate('window.__flow.count(3)'); await pg.evaluate(run(.5)); L.push({label: 'F1 0→3 yarıda', buf: await shot()});
    F('F', L); }
  // contact sheets: one page per beat, tiles at phone size
  for (const [k, L] of Object.entries(frames)) {
    const imgs = L.map(x => ({label: x.label, src: 'data:image/png;base64,' + x.buf.toString('base64')}));
    const sp = await ctx.newPage(); const cols = Math.min(5, imgs.length), w = 300;
    await sp.setViewportSize({width: cols * (w + 12) + 12, height: 800});
    await sp.setContent(`<body style="margin:0;background:#0b0c0e;font:12px ui-monospace,monospace;color:#aab"><div style="display:grid;grid-template-columns:repeat(${cols},${w}px);gap:12px;padding:12px">${imgs.map(i => `<div><img src="${i.src}" style="width:${w}px;display:block;border-radius:14px"><div style="padding:4px 2px">${i.label}</div></div>`).join('')}</div></body>`);
    await sp.waitForTimeout(150);
    await sp.screenshot({path: path.join(HERE, 'shots', `sheet_${k}.jpg`), type: 'jpeg', quality: 82, fullPage: true});
    await sp.close();
  }
  // laptop size, notes open
  if (only.includes('G')) { const lp = await b.newPage({viewport: {width: 1440, height: 900}}); lp.on('pageerror', e => errs.push('pageerror(laptop): ' + e.message)); lp.on('console', m => { if (m.type() === 'error') errs.push('laptop: ' + m.text()); });
    await lp.goto(URL); await lp.waitForTimeout(500); await lp.evaluate('window.__flow.go(5)'); await lp.evaluate('window.__flow.count(3)'); await lp.evaluate('window.__flow.run(3)');
    await lp.click('#nb'); await lp.waitForTimeout(200); await lp.screenshot({path: path.join(HERE, 'shots', 'laptop_notes.jpg'), type: 'jpeg', quality: 80}); await lp.close(); }
  console.log(errs.length ? errs.join('\n') : 'no console errors');
  await b.close();
})();
