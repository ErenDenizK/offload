/* Shared helpers for design/extract.js and design/capture.js.
   Loads the frozen prototype build (design/reference/prototype_v13.html) the way sketches/iskelet/shoot.js does:
   a phone-width viewport puts the shell's 40 px test strip above the app, so the app itself is 390 × 780 CSS px.
   Math.random is replaced by a seeded generator before any page script runs, so the bot's blinks and gaze, the sound
   noise and every other random choice are the same on every run. The page is served from a routed URL and navigated
   to (not page.setContent): init scripts (the seed, the fake clock) only run on a navigation, so with setContent the
   seed never reached the page and the bot's gaze differed from run to run. */
const fs = require('fs'), path = require('path');
const HERE = __dirname;
const BUILD = process.env.OLI_REF || path.join(HERE, 'reference', 'prototype_v13.html');
const VIEWPORT = {width: 390, height: 820};      // 40 px shell strip + 390 × 780 app
const APP = {x: 0, y: 40, width: 390, height: 780}; // the phone area inside that viewport
const SEED = `(() => { let s = 0x2545F491; Math.random = () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; })();`;
const wrap = body => `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"></head><body>${body}</body></html>`;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const PAGE_URL = 'http://offload.invalid/prototype_v13.html'; // never fetched: openPage fulfils it from BUILD

async function openPage(browser, {dpr = 3, reduced = false, clock = false} = {}) {
  const ctx = await browser.newContext({viewport: VIEWPORT, deviceScaleFactor: dpr, reducedMotion: reduced ? 'reduce' : 'no-preference'});
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => { if (m.type() === 'error' && !/GL Driver Message/.test(m.text())) errors.push(m.text()); });
  await page.addInitScript(SEED);
  if (clock) { await page.clock.install({time: new Date('2026-11-28T14:20:00')}); await page.clock.pauseAt(new Date('2026-11-28T14:20:01')); }
  const body = wrap(fs.readFileSync(BUILD, 'utf8'));
  await page.route(PAGE_URL, r => r.fulfill({status: 200, contentType: 'text/html; charset=utf-8', body}));
  await page.goto(PAGE_URL, {waitUntil: 'load'});
  if (await page.evaluate(() => /native code/.test(String(Math.random)))) throw new Error('the seeded Math.random did not reach the page');
  if (clock) await page.clock.runFor(600); else await sleep(600);
  // the shell toolbar must not be the app's: confirm the app sits exactly where APP says
  const r = await page.evaluate(() => { const b = document.querySelector('.sh-phone .oli').getBoundingClientRect(); return [b.x, b.y, b.width, b.height]; });
  if (Math.abs(r[0] - APP.x) > .5 || Math.abs(r[1] - APP.y) > .5 || Math.abs(r[2] - APP.width) > .5 || Math.abs(r[3] - APP.height) > .5) throw new Error('app area is not 390 × 780 at y 40: ' + r.join(','));
  return {ctx, page, errors};
}
module.exports = {HERE, BUILD, VIEWPORT, APP, SEED, wrap, sleep, openPage};
