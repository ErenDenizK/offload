// Board screenshots into shots/ and the measure pass (every layout at five times, each text element alone, 2x).
// Usage: node sketches/empty/shoot.js   then   python3 sketches/empty/measure.py
const {chromium} = require('playwright');
const path = require('path');
const fs = require('fs');
const URL = 'file://' + path.join(__dirname, 'index.html');
const DIR = path.join(__dirname, 'shots');
const MDIR = path.join(DIR, 'm');
fs.mkdirSync(MDIR, {recursive: true});
const W = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const b = await chromium.launch(); const errs = [];
  const page = async (vp, q = '', dpr = 1) => {
    const p = await b.newPage({viewport: vp, deviceScaleFactor: dpr});
    p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); p.on('pageerror', e => errs.push(e.message));
    await p.goto(URL + q); await p.waitForFunction(() => window.__ready); await W(300); return p;
  };
  const jpg = (p, n, o = {}) => p.screenshot(Object.assign({path: path.join(DIR, n + '.jpg'), type: 'jpeg', quality: 85}, o));

  // laptop
  let p = await page({width: 1440, height: 900});
  await jpg(p, 'L00_first_screen');
  await jpg(p, 'L01_board_full', {fullPage: true});
  const rows = await p.$$('.row');
  for (let i = 0; i < rows.length; i++) await rows[i].screenshot({path: path.join(DIR, `L1${i}_row.jpg`), type: 'jpeg', quality: 85});
  const boxes = await p.$$('.row:nth-of-type(2) .box');
  for (let i = 0; i < boxes.length; i++) { await boxes[i].click(); await W(200); await jpg(p, `L2${i}_big_${'ABCDE'[i]}`); await p.keyboard.press('Escape'); }
  await p.click('#gB'); await W(100); await rows[1].screenshot({path: path.join(DIR, 'L30_five_clean.jpg'), type: 'jpeg', quality: 85}); await p.click('#gB');
  await p.click('#notesB'); await W(200); await jpg(p, 'L40_notes');
  await p.close();

  // phone
  p = await page({width: 390, height: 844}, '', 2);
  await jpg(p, 'P00_first_screen');
  await jpg(p, 'P01_board_full', {fullPage: true});
  const pb = await p.$$('.row:nth-of-type(2) .box');
  await pb[1].click(); await W(200); await jpg(p, 'P10_big_B'); await p.keyboard.press('Escape');
  await p.click('#notesB'); await W(200); await jpg(p, 'P20_notes');
  await p.close();

  // measure pass: each text element alone on black, 2x
  p = await page({width: 390, height: 844}, '?m', 2);
  const frames = await p.$$eval('#mHost .ph', fs => fs.map(f => f.dataset.id));
  const out = [];
  for (const id of frames) {
    const ph = await p.$(`#mHost .ph[data-id="${id}"]`);
    const els = await ph.$$eval('[data-m]', es => es.map((e, i) => Object.assign({i, F: parseFloat(e.style.fontSize)}, e.dataset)));
    for (const e of els) {
      await ph.evaluate((f, i) => { const all = [...f.querySelectorAll('[data-m]')]; f.querySelectorAll('.tx').forEach(x => { x.style.visibility = x === all[i] ? 'visible' : 'hidden'; }); }, e.i);
      const file = path.join(MDIR, `${id}_${e.m}.png`);
      await ph.screenshot({path: file});
      out.push(Object.assign({frame: id, file}, e));
    }
  }
  fs.writeFileSync(path.join(MDIR, 'expected.json'), JSON.stringify(out, null, 1));
  await b.close();
  console.log(errs.length ? 'ERRORS:\n' + errs.join('\n') : 'zero console errors');
})();
