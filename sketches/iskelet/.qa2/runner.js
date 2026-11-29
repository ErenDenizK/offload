const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');
const HERE = __dirname, sleep = ms => new Promise(r => setTimeout(r, ms));
const SAMPLER = fs.readFileSync(path.join(HERE, 'sampler.js'), 'utf8');
const MOTIONS = {
  day:      {open: ['.o-day'], close: ['.o-day'], inside: id => /^(shape|dl|over)/.test(id) ? false : false, st: s => s.day},
  work:     {open: ['[data-k="pin:donem#b"]'], close: ['[data-k="pin:donem#b"]'], st: s => s.work},
  group:    {open: ['[data-k="stack:g:Ev"] .o-stack-title'], close: ['[data-k="stack:g:Ev"] .o-stack-title'], st: s => s.group},
  pop:      {open: ['[data-k="burs"] .o-thing-body'], close: ['.o-pop-close'], second: {open: ['.o-pop-close'], close: ['[data-k="burs"] .o-thing-body']}, st: s => s.scene === 'pop' || s.scene === 'past'},
  overview: {open: ['.o-dl-label'], close: ['.o-pop-close'], second: {open: ['.o-pop-close'], close: ['.o-dl-label']}, st: s => s.scene === 'past'},
  stage:    {open: ['.o-bot'], close: ['.o-bot'], st: s => s.scene === 'stage'},
};
async function launch(opts = {}) {
  const browser = await chromium.launch();
  const ctx = await browser.newContext({viewport: {width: opts.w || 390, height: opts.h || 820}, deviceScaleFactor: 1, reducedMotion: opts.reduced ? 'reduce' : 'no-preference'});
  const page = await ctx.newPage(); const errs = [];
  page.on('console', m => { const t = m.text(); if (/GL Driver Message/.test(t)) return; if (m.type() === 'error' || m.type() === 'warning') errs.push(m.type() + ': ' + t.slice(0, 200)); });
  page.on('pageerror', e => errs.push('pageerror: ' + e.message));
  await page.goto('file://' + path.join(HERE, opts.file || 'snapshot.html'));
  await sleep(1200);
  await page.addScriptTag({content: SAMPLER});
  return {browser, ctx, page, errs};
}
async function reset(page, load, setup) {
  await page.evaluate(l => { window.oli.setLoad(l); }, load);
  await sleep(500);
  await page.evaluate(() => { document.querySelector('.o-home').scrollTop = 0; });
  if (setup) await setup(page);
  await sleep(500);
}
const getState = page => page.evaluate(() => window.__Q.state());
// scroll so the target is mid-screen and reachable
async function prep(page, sel) {
  await page.evaluate(sel => { const e = document.querySelector('.oli ' + sel), h = document.querySelector('.o-home'); if (!e || !h) return; const b = e.getBoundingClientRect(); const hb = h.getBoundingClientRect(); const want = hb.top + hb.height * .38; h.scrollTop = Math.max(0, h.scrollTop + b.top - want); }, sel);
  await sleep(150);
}
// run the plan in page time: taps [{at, sels, fb}] ; keepMs sampling after the last tap
async function playPlan(page, taps, keepMs, extra) {
  return page.evaluate(async ({taps, keepMs}) => {
    const Q = window.__Q, log = []; Q.start(); const t0 = performance.now();
    const first = {}; 
    for (const tp of taps) {
      while (performance.now() - t0 < tp.at) await new Promise(r => requestAnimationFrame(r));
      const r = Q.tap(tp.sels, first.pt);
      if (!first.pt) { const c = Q.center(tp.sels[0].replace(/^\.oli /, '')); if (c) first.pt = c; }
      log.push(Object.assign({want: tp.at, real: Math.round(performance.now() - t0)}, r));
    }
    const tl = performance.now() - t0;
    return {log, lastTap: Math.round(tl)};
  }, {taps, keepMs});
}
async function trial(page, errs, spec) {
  const M = MOTIONS[spec.motion], dir = spec.dir;
  await reset(page, spec.load || 'packed', spec.setup);
  if (spec.pre) await spec.pre(page);
  const key = M[dir][0];
  let before = await getState(page);
  if (dir === 'close') {
    await prep(page, M.open[0]);
    await page.evaluate(([s]) => window.__Q.tap([s]), M.open);
    await sleep(2300); before = await getState(page);
    if (!M.st(before)) return {spec, error: 'could not reach open state', before};
  }
  await prep(page, key);
  const sec = (M.second && M.second[dir]) || M[dir];
  const T = spec.T || 700;
  let taps;
  if (spec.pct === 'rapid') taps = [0, 100, 200, 300, 400].map(at => ({at, sels: at ? sec : M[dir]}));
  else if (spec.pct == null) taps = [{at: 0, sels: M[dir]}];
  else taps = [{at: 0, sels: M[dir]}, {at: Math.round(T * spec.pct), sels: sec}];
  const e0 = errs.length;
  let ev = null; const evP = spec.during ? spec.during(page) : null;
  const res = await page.evaluate(async ({taps, keepMs}) => {
    const Q = window.__Q, log = []; let pt = null; Q.start(); const t0 = performance.now();
    for (const tp of taps) {
      while (performance.now() - t0 < tp.at) await new Promise(r => requestAnimationFrame(r));
      const r = Q.tap(tp.sels, pt); if (!pt) pt = Q.center(tp.sels[0]) || null;
      log.push(Object.assign({want: tp.at, real: Math.round(performance.now() - t0)}, r));
    }
    const lastTap = performance.now() - t0;
    while (performance.now() - t0 < lastTap + keepMs) await new Promise(r => requestAnimationFrame(r));
    return {log, lastTap: Math.round(lastTap)};
  }, {taps, keepMs: spec.keep || 1700});
  if (evP) await evP;
  const mid = await page.evaluate(() => ({state: window.__Q.state(), anims: window.__Q.anims(), left: window.__Q.leftovers(), rects: window.__Q.rects()}));
  if (spec.shot) await page.screenshot({path: spec.shot});
  const out = await page.evaluate(() => window.__Q.stop());
  // canonical layout: re-render and compare
  await page.evaluate(() => window.oli.setTheme(window.oli.theme));
  await sleep(1300);
  const canon = await page.evaluate(() => ({rects: window.__Q.rects(), state: window.__Q.state()}));
  const drift = []; for (const k of Object.keys(mid.rects)) { const a = mid.rects[k], b = canon.rects[k]; if (!b) { drift.push(k + ' gone after render'); continue; } const d = Math.max(...a.map((v, i) => Math.abs(v - b[i]))); if (d > 2) drift.push(`${k} d=${d.toFixed(0)} (${a.join(',')} vs ${b.join(',')})`); }
  const nTaps = taps.length, expect = (M.st(before) ? 1 : 0) ^ (nTaps % 2), got = M.st(mid.state) ? 1 : 0;
  return {spec: {motion: spec.motion, dir, pct: spec.pct, load: spec.load || 'packed', tag: spec.tag}, taps: res.log, T, before: M.st(before), expect: !!expect, got: !!got, state: mid.state, anims: mid.anims, left: mid.left.slice(0, 6), drift: drift.slice(0, 8), driftN: drift.length, scene: canon.state.scene, ...summ(out), errs: errs.slice(e0)};
}
function summ(o) { return {frames: o.frames, maxDt: Math.round(o.maxDt), spikes: o.spikes, fast: o.fast, flicker: o.flicker, overlaps: o.overlaps, overflow: o.overflow, replaced: o.replaced, pageOverflow: o.pageOverflow, activity: o.activity}; }
// duration: time after tap until activity stays < 1.5 px for the rest
async function calibrate(page, errs, motion, dir, load, setup, pre) {
  if (motion === 'stage') return 900;
  const r = await trial(page, errs, {motion, dir, pct: null, load, setup, pre, keep: 3000});
  if (r.error) return 700;
  let T = 150; for (const [t, a] of r.activity) if (a > 1.5) T = t; return Math.max(200, Math.min(2500, T));
}
module.exports = {launch, reset, trial, calibrate, MOTIONS, sleep, getState, prep};
