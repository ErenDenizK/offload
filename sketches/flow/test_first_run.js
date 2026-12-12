// Drives sketches/flow/first_run.html: the whole run by real clicks and typing at desktop and at 390 px,
// checks every beat is reached, every line's hold, overlaps and clipping, the console; shoots each beat at rest
// (deviceScaleFactor 2) into shots/first_run_*.png; runs "play by itself" fast and slow and prints the totals.
// Run: node sketches/flow/test_first_run.js [real|shots|auto|all]
const {chromium} = require('playwright');
const path = require('path');
const HERE = __dirname, URL = 'file://' + path.join(HERE, 'first_run.html') + '?t=14:20';
const what = process.argv[2] || 'all';
const fails = [];
const ok = (c, m) => { if (!c) { fails.push(m); console.log('FAIL', m); } };

async function open(b, w, h) {
  const ctx = await b.newContext({viewport: {width: w, height: h}, deviceScaleFactor: 2});
  const pg = await ctx.newPage(), errs = [];
  pg.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errs.push(m.type() + ': ' + m.text()); });
  pg.on('pageerror', e => errs.push('pageerror: ' + e.message));
  await pg.goto(URL); await pg.waitForTimeout(300);
  return {ctx, pg, errs};
}
const st = pg => pg.evaluate(() => { const S = window.__fr.S; return {beat: S.beat, bt: S.T - S.beatT0, T: S.T, line: S.line && {text: S.line.text, age: S.T - S.line.shown, auto: S.line.auto}}; });
async function waitFor(pg, fn, arg, ms = 30000) { await pg.waitForFunction(fn, arg, {timeout: ms, polling: 30}); }
const waitBeat = (pg, id, ms) => waitFor(pg, id => window.__fr.S.beat === id, id, ms);
const waitLineAge = (pg, a) => waitFor(pg, a => { const L = window.__fr.S.line; return L && L.end == null && window.__fr.S.T - L.shown >= a; }, a);
const waitVis = (pg, k) => waitFor(pg, k => window.__fr.val(k) > .95, k);
async function phonePt(pg, x, y) { return pg.evaluate(([x, y]) => { const r = document.getElementById('ph').getBoundingClientRect(), s = r.width / 393; return [r.left + x * s, r.top + y * s]; }, [x, y]); }
async function tapPhone(pg, x, y) { const [X, Y] = await phonePt(pg, x, y); await pg.mouse.click(X, Y); }
async function tapBot(pg) { const [x, y] = await pg.evaluate(() => window.__fr.bot.pos()); await tapPhone(pg, x, y); }
async function tapEmpty(pg) { await tapPhone(pg, 120, 640); }

// overlap + clipping check of what is visible now
async function layoutCheck(pg, label) {
  const r = await pg.evaluate(() => {
    const ph = document.getElementById('ph'), pr = ph.getBoundingClientRect(), s = pr.width / 393;
    const vis = el => { const cs = getComputedStyle(el); return cs.visibility !== 'hidden' && +cs.opacity > .5 && el.offsetWidth > 0; };
    const items = [...ph.querySelectorAll('.ck')].filter(vis).map(el => ({id: el.id, r: el.getBoundingClientRect(), el}));
    const br = window.__fr.botRect(); items.push({id: 'bot', r: {left: pr.left + br.x * s, top: pr.top + br.y * s, right: pr.left + (br.x + br.w) * s, bottom: pr.top + (br.y + br.h) * s}});
    const out = [];
    const sys = items.some(i => i.id === 'sysN' || i.id === 'sysM');
    for (const it of items) {
      const q = it.r; if (q.left < pr.left - 1 || q.right > pr.right + 1 || q.top < pr.top - 1 || q.bottom > pr.bottom + 1) out.push('clipped by phone: ' + it.id);
      if (it.el) { const tx = [it.el, ...it.el.querySelectorAll('.pt,.q')]; for (const t of tx) if (t.scrollWidth > t.clientWidth + 1) out.push('text overflows: ' + it.id); }
    }
    for (let i = 0; i < items.length; i++) for (let j = i + 1; j < items.length; j++) {
      const a = items[i], b = items[j];
      if (sys && /^sys/.test(a.id + b.id) && (/^sys/.test(a.id) || /^sys/.test(b.id))) continue;
      const ov = Math.min(a.r.right, b.r.right) - Math.max(a.r.left, b.r.left), oh = Math.min(a.r.bottom, b.r.bottom) - Math.max(a.r.top, b.r.top);
      if (ov > 1 && oh > 1) out.push(`overlap: ${a.id} × ${b.id}`);
    }
    return {out, ids: items.map(i => i.id), hscroll: document.documentElement.scrollWidth > innerWidth};
  });
  r.out.forEach(m => ok(false, `[${label}] ${m}`));
  ok(!r.hscroll, `[${label}] horizontal scroll`);
  return r;
}

function checkHolds(log, label) {
  let n = 0;
  for (const L of log) {
    if (L.end == null) continue; const d = L.end - L.shown;
    if (L.by === 'time') { n++; ok(d >= .3 + L.rule - .02, `[${label}] "${L.text}" held ${d.toFixed(2)} < ${(.3 + L.rule).toFixed(2)}`); }
    if (L.by === 'tap') { n++; ok(d >= .8 - .02, `[${label}] "${L.text}" tapped away after ${d.toFixed(2)} s`); }
  }
  return n;
}

// the whole run by real clicks and typing
async function realRun(b, w, h, label) {
  const {ctx, pg, errs} = await open(b, w, h);
  await pg.evaluate(() => window.__fr.restart());
  const seen = new Set(), check = async l => { seen.add((await st(pg)).beat); await layoutCheck(pg, label + ' ' + l); };
  await waitFor(pg, () => window.__fr.S.T > 1.7);
  await check('1');
  await tapEmpty(pg);                                   // a stray touch first: answered, never dead
  await pg.waitForTimeout(900); ok((await st(pg)).beat === '1', `[${label}] stray touch woke it at once`);
  ok(await pg.evaluate(() => window.__fr.val('hint') > .5), `[${label}] hint after a stray touch`);
  await tapBot(pg); await waitBeat(pg, '2'); await waitLineAge(pg, .85); await check('2'); await tapEmpty(pg);
  await waitBeat(pg, '3'); await waitLineAge(pg, .85); await check('3'); await tapEmpty(pg);
  await waitBeat(pg, '4'); await waitVis(pg, 'plate'); await pg.click('#name'); await pg.keyboard.type('Pamuk', {delay: 90}); await check('4'); await pg.keyboard.press('Enter');
  await waitBeat(pg, '5'); await waitVis(pg, 'c5'); await check('5'); await pg.click('#degis');
  await waitBeat(pg, '4'); await waitVis(pg, 'plate'); ok(await pg.evaluate(() => document.getElementById('name').value) === 'Pamuk', `[${label}] Değiştir keeps the name`); ok(await pg.evaluate(() => document.activeElement.id) === 'name', `[${label}] caret back in the plate`);
  await pg.keyboard.press('Enter'); await waitBeat(pg, '5'); await waitVis(pg, 'c5'); await pg.click('#tamam5');
  await waitBeat(pg, '6'); await waitLineAge(pg, .85); await check('6'); await tapEmpty(pg);
  await waitBeat(pg, '7'); await waitVis(pg, 'opt0'); await check('7'); await pg.click('#opt0');
  await waitBeat(pg, '7b'); await waitLineAge(pg, .85); await check('7b'); await tapEmpty(pg);
  await waitBeat(pg, '8'); await waitVis(pg, 'ver'); await check('8'); await pg.click('#ver1');
  await waitVis(pg, 'sysN'); await check('8 ios'); await pg.click('#sysYes');
  await waitLineAge(pg, .85); await check('8 answer'); await tapEmpty(pg);
  await waitBeat(pg, '9'); await waitVis(pg, 'opt1'); await check('9'); await pg.click('#opt1');
  await waitBeat(pg, '9b'); await waitLineAge(pg, .85); await check('9b'); await pg.click('#undo');   // undo: back to 9
  await waitBeat(pg, '9'); await waitVis(pg, 'opt0'); await pg.click('#opt0');
  await waitBeat(pg, '9b'); await waitLineAge(pg, .85); await tapEmpty(pg);
  await waitBeat(pg, '10'); await waitVis(pg, 'picker'); await check('10');
  const [ax, ay] = await phonePt(pg, 320, 560), [bx] = await phonePt(pg, 90, 560);
  await pg.mouse.move(ax, ay); await pg.mouse.down(); for (let i = 1; i <= 12; i++) { await pg.mouse.move(ax + (bx - ax) * i / 12, ay); await pg.waitForTimeout(16); } await pg.mouse.up();
  await waitVis(pg, 'tamam10'); await pg.waitForTimeout(700); await check('10 swiped');
  ok(await pg.evaluate(() => window.__fr.S.world) === 1, `[${label}] swipe changed the world`);
  await pg.click('#tamam10');
  await waitBeat(pg, '11'); await waitVis(pg, 'sonra11'); await check('11'); await pg.click('#sonra11');
  await waitBeat(pg, '12'); await waitLineAge(pg, 1); await check('12');
  await waitFor(pg, () => window.__fr.S.line == null, null, 12000);
  const res = await pg.evaluate(() => { const S = window.__fr.S; return {log: S.log.map(L => ({text: L.text, shown: L.shown, end: L.end, by: L.by, rule: L.rule})), beats: S.beats, total: S.total}; });
  ['1', '2', '3', '4', '5', '6', '7', '7b', '8', '9', '9b', '10', '11', '12'].forEach(id => ok(res.beats.some(x => x.id === id), `[${label}] beat ${id} reached`));
  const n = checkHolds(res.log, label);
  console.log(`${label}: real run total ${res.total.toFixed(1)} s, ${n} lines checked`);
  errs.forEach(e => ok(false, `[${label}] console ${e}`));
  await ctx.close();
  return res;
}

// each beat at rest, on the paused clock (deterministic), shot at deviceScaleFactor 2
async function shots(b) {
  const {ctx, pg, errs} = await open(b, 1280, 940);
  const adv = t => pg.evaluate(t => window.__fr.advance(t), t);
  const shoot = async (name, label) => { await pg.waitForTimeout(60); await layoutCheck(pg, 'shot ' + name); await (await pg.$('#pbox')).screenshot({path: path.join(HERE, 'shots', `first_run_${name}.png`)}); console.log('shot', name, label || ''); };
  const J = async (id, t) => { await pg.evaluate(id => { window.__fr.pause(true); window.__fr.jumpTo(id); }, id); await adv(t); };
  const click = async sel => { await pg.evaluate(sel => document.querySelector(sel).click(), sel); };
  await J('1', 3); await shoot('01_asleep');
  await J('1', 5.35); await shoot('01b_ring');
  await J('1', 2); await pg.evaluate(() => window.__fr.S); await tapStray(pg); await adv(.35); await shoot('01c_stray_look');
  await J('1', 16); await shoot('01d_hint');
  await J('2', 1.6); await shoot('02_merhaba');
  await J('3', 2.5); await shoot('03_what');
  await J('4', 1.2); await pg.evaluate(() => { const i = document.getElementById('name'); i.value = 'Pamuk'; }); await adv(.1); await shoot('04_name');
  await J('5', 1.6); await shoot('05_confirm');
  await J('5b', 1.5); await shoot('05b_unnamed');
  await J('6', .7); await shoot('06a_light_rising', 'motion, mid-way');
  await J('6', 2.0); await shoot('06_empty_home');
  await J('7', 1.4); await shoot('07_choices');
  await click('#opt0'); await adv(1.0); await shoot('07a_carry', 'motion, mid-carry');
  await adv(1.3); await shoot('07b_placed');
  await J('8', 1.4); await shoot('08_ask');
  await click('#ver1'); await adv(1); await shoot('08b_ios');
  await click('#sysYes'); await adv(1.2); await shoot('08c_answer');
  await J('9', 1.4); await shoot('09_choices');
  await click('#opt1'); await adv(2.3); await shoot('09b_waiting');
  await J('10', 1.6); await shoot('10_picker');
  await pg.evaluate(() => { const S = window.__fr.S; S.drag = null; }); await swipeSim(pg); await adv(1.2); await shoot('10b_lagun');
  await swipeSim(pg); await adv(1.2); await shoot('10c_derin');
  await J('11', 1.8); await shoot('11_speak');
  await J('12', 1.5); await shoot('12_rest');
  // Reduce Motion: the ring becomes a pulse, the hint at 5 s; placing appears in place
  await pg.evaluate(() => window.__fr.setRM(true));
  await J('1', 5.5); await shoot('rm_01_hint5');
  await J('7', 1.4); await click('#opt0'); await adv(1.2); await shoot('rm_07b_placed');
  await pg.evaluate(() => window.__fr.setRM(false));
  // whole page, desktop
  await J('7', 1.4); await click('#opt0'); await adv(2.3);
  await pg.screenshot({path: path.join(HERE, 'shots', 'first_run_page_desktop.png'), fullPage: false});
  errs.forEach(e => ok(false, `[shots] console ${e}`));
  await ctx.close();
  // page at 390
  const n = await open(b, 390, 844);
  await n.pg.evaluate(() => { window.__fr.pause(true); window.__fr.jumpTo('9'); }); await n.pg.evaluate(() => window.__fr.advance(1.4));
  await n.pg.screenshot({path: path.join(HERE, 'shots', 'first_run_page_390.png'), fullPage: true});
  await layoutCheck(n.pg, 'page 390');
  n.errs.forEach(e => ok(false, `[390] console ${e}`));
  await n.ctx.close();
}
async function tapStray(pg) { await pg.evaluate(() => window.__fr.touch(80, 640)); }
async function swipeSim(pg) { await pg.evaluate(() => window.__fr.swipe(1)); }

async function autoRun(b, kind) {
  const {ctx, pg, errs} = await open(b, 1280, 940);
  await pg.click(kind === 'fast' ? '#autoFast' : '#autoSlow');
  await waitFor(pg, () => window.__autoResult, null, kind === 'fast' ? 80000 : 200000);
  const r = await pg.evaluate(() => window.__autoResult);
  await pg.waitForTimeout(9000);
  const log = await pg.evaluate(() => window.__fr.S.log.map(L => ({text: L.text, shown: L.shown, end: L.end, by: L.by, rule: L.rule})));
  checkHolds(log, 'auto ' + kind);
  console.log(`auto ${kind}: total ${r.total.toFixed(1)} s; ` + r.beats.map(x => `${x.id} ${x.d.toFixed(1)}`).join(' · '));
  errs.forEach(e => ok(false, `[auto ${kind}] console ${e}`));
  await ctx.close();
  return r;
}

(async () => {
  const b = await chromium.launch();
  const out = {};
  if (what === 'shots' || what === 'all') await shots(b);
  if (what === 'real' || what === 'all') { out.desk = await realRun(b, 1280, 940, 'desktop'); out.p390 = await realRun(b, 390, 844, '390'); }
  if (what === 'auto' || what === 'all') { out.fast = await autoRun(b, 'fast'); out.slow = await autoRun(b, 'slow'); }
  await b.close();
  const RP = path.join(HERE, 'shots', 'first_run_results.json'), fs = require('fs');
  let prev = {}; try { prev = JSON.parse(fs.readFileSync(RP, 'utf8')); } catch (e) { /* first run */ }
  fs.writeFileSync(RP, JSON.stringify(Object.assign(prev, out), null, 1));
  console.log(fails.length ? `\n${fails.length} failures` : '\nall checks hold');
  process.exit(fails.length ? 1 : 0);
})();
