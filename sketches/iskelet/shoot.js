#!/usr/bin/env node
/* Drive İskelet with Playwright and screenshot the main moments into .shots/.
     node sketches/iskelet/shoot.js          every flow at 390×780, a few at 1440×900, widths 360 and 430
     node sketches/iskelet/shoot.js --theme  also load .shots/theme-test.js and switch to it live
   Prints console warnings/errors and page errors; exit code 1 if any error or failed check.
   If require('playwright') fails: NODE_PATH=$(npm root -g) node shoot.js */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');

const HERE = __dirname, SHOTS = process.env.OLI_SHOTS || path.join(HERE, '.shots'), DIST = path.join(process.env.OLI_DIST || path.join(HERE, 'dist'), 'index.html');
const wrap = body => `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"></head><body>${body}</body></html>`;
const errors = [], fails = [];
let driverNotes = 0;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const check = (ok, what) => { console.log((ok ? 'ok   ' : 'FAIL ') + what); if (!ok) fails.push(what); };

async function open(browser, vp, label) {
  const ctx = await browser.newContext({viewport: vp, deviceScaleFactor: 1});
  const page = await ctx.newPage();
  page.on('console', m => { if (m.text().startsWith('OLI: token') && label === 'theme') { console.log('info  expected clamp: ' + m.text()); return; }
    // Chromium's software GL reports its own screenshot readback; a driver notice, not a message from the app
    if (/GL Driver Message .*ReadPixels/.test(m.text())) { driverNotes++; return; } if (m.type() === 'error' || m.type() === 'warning') errors.push(`[${label}] ${m.type()}: ${m.text()}`); });
  page.on('pageerror', e => errors.push(`[${label}] page: ${e.message}`));
  await page.setContent(wrap(fs.readFileSync(DIST, 'utf8')), {waitUntil: 'load'});
  await sleep(500);
  return {ctx, page};
}
const R = '.sh-phone .oli';
// at phone width the shell puts its test strip (40 px) above the app, so the app itself is 390×780
const PHONE = {width: 390, height: 820};
// tap a row's body and measure until the first menu part is on screen, visible and hit-testable
async function tapToMenu(page, sel) {
  return page.evaluate(sel => new Promise(res => {
    const el = document.querySelector(sel), r = el.getBoundingClientRect(), t0 = performance.now();
    el.click();
    const tick = () => {
      const part = document.querySelector('.oli .o-pop .o-menu-part');
      if (part) {
        const b = part.getBoundingClientRect(), hit = document.elementFromPoint(b.left + b.width / 2, b.top + b.height / 2);
        let o = 1; for (let e = part; e && e.classList; e = e.parentElement) o *= +getComputedStyle(e).opacity;
        if (hit && part.contains(hit) && o > .5 && b.bottom <= innerHeight) return res(Math.round(performance.now() - t0));
      }
      if (performance.now() - t0 > 4000) return res(9999);
      requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  }), `${R} ${sel}`);
}
// row typography (≤ 2 sizes for titles and details), one chevron x and centre, no left rail
async function rowRules(page, label) {
  await page.evaluate(() => document.querySelectorAll('.oli .o-stack:not(.is-open) .o-stack-title').forEach(b => b.click()));
  await sleep(800);
  const r = await page.evaluate(() => {
    const vis = e => { const b = e.getBoundingClientRect(); return b.height > 0 && b.width > 0 && !e.closest('.o-stack:not(.is-open) > .o-stack-body'); };
    const sizes = new Set([...document.querySelectorAll('.oli .o-flow :is(.o-thing-title,.o-stack-name,.o-pinned-title,.o-done-title,.o-thing-meta,.o-stack-hint,.o-stack-count,.o-done-note,.o-pinned-meta)')].filter(vis).map(e => getComputedStyle(e).fontSize));
    const ch = [...document.querySelectorAll('.oli .o-flow :is(.o-stack-chev,.o-shape-chev)')].filter(vis).map(e => { const b = e.getBoundingClientRect(), t = e.parentElement.getBoundingClientRect(); return {r: +b.right.toFixed(1), dy: +((b.top + b.height / 2) - (t.top + t.height / 2)).toFixed(1)}; });
    return {sizes: [...sizes], rights: [...new Set(ch.map(c => c.r))], dys: [...new Set(ch.map(c => c.dy))], rail: document.querySelectorAll('.oli .o-stack-rail').length};
  });
  check(r.sizes.length <= 2, `${label}: row titles and details use ${r.sizes.length} sizes (${r.sizes.join(', ')})`);
  // no chevron or arrow on anything that opens (EYE 2026-11-29, pass 5)
  check(r.rights.length === 0, `${label}: no chevrons on things that open (${r.rights.length})`);
  check(r.rail === 0, `${label}: no left rail`);
  await page.evaluate(() => document.querySelectorAll('.oli .o-stack.is-open .o-stack-title').forEach(b => b.click()));
  await sleep(800);
}
// the stage comes forward over the home: the home is still there (not faded out), the veil blurs it
// no chevron on anything that opens, anywhere it can appear: the home, a pop, the overview
async function noChevrons(page, label) {
  const n = await page.evaluate(() => {
    const roots = [...document.querySelectorAll('.oli .o-flow, .oli .o-pop, .oli .o-due, .oli [data-pop]')];
    let bad = [];
    for (const r of roots) for (const e of [r, ...r.querySelectorAll('*')]) {
      const b = e.getBoundingClientRect(); if (!b.width || !b.height) continue;
      if (e.matches('.o-stack-chev,.o-shape-chev,[class*=chev]')) bad.push(e.className);
      for (const ps of ['::before', '::after']) { const c = getComputedStyle(e, ps).content; if (/[⌄⌃›‹▾▴▸▼▲→↓]/.test(c)) bad.push(e.className + ps); }
      for (const t of e.childNodes) if (t.nodeType === 3 && /[⌄⌃›▾▴▸▼▲]/.test(t.textContent)) bad.push(e.className + ' text');
    }
    return [...new Set(bad)];
  });
  check(n.length === 0, `${label}: no chevron glyphs (${n.join(', ') || 'none'})`);
}
async function overHome(page, label) {
  const o = await page.evaluate(() => { const h = document.querySelector('.oli .o-home'), v = getComputedStyle(document.querySelector('.oli .o-stage'), '::before'); return {home: +getComputedStyle(h).opacity, vis: getComputedStyle(h).visibility, veil: v.backdropFilter || v.webkitBackdropFilter || ''}; });
  check(o.home > .95 && o.vis === 'visible' && /blur/.test(o.veil), `${label}: stage over the home (home opacity ${o.home}, veil ${o.veil})`);
}
// test controls never overlap the phone
async function controlsOutside(page, label) {
  const ok = await page.evaluate(() => { const a = document.querySelector('.sh-ctl').getBoundingClientRect(), b = document.querySelector('.sh-phone').getBoundingClientRect();
    return a.right <= b.left + 1 || a.left >= b.right - 1 || a.bottom <= b.top + 1 || a.top >= b.bottom - 1; });
  check(ok, `${label}: test controls sit outside the phone`);
}
const shotter = (page, prefix) => name => page.screenshot({path: path.join(SHOTS, `${prefix}-${name}.png`)});
const phase = (page, p, ms = 20000) => page.waitForFunction(p => window.oli.state.phase === p, p, {timeout: ms});
const idle = (page, ms = 30000) => page.waitForFunction(() => !window.oli.state.busy && window.oli.state.scene === 'home', null, {timeout: ms});
const click = (page, sel) => page.click(`${R} ${sel}`);
const scrollHome = (page, y) => page.evaluate(y => document.querySelector('.o-home').scrollTo(0, y), y);
const scrollTo = (page, sel) => page.evaluate(s => { const e = document.querySelector(s), h = document.querySelector('.o-home'); h.scrollTo(0, h.scrollTop + e.getBoundingClientRect().top - 260); }, `${R} ${sel}`);

// text that is clipped (not by a deliberate ellipsis) or elements that overlap their siblings
async function layoutCheck(page, label) {
  const bad = await page.evaluate(() => {
    const out = [];
    document.querySelectorAll('.oli .o-flow *').forEach(e => {
      const cs = getComputedStyle(e);
      if (cs.textOverflow === 'ellipsis') return;
      if (e.children.length === 0 && e.textContent.trim() && e.scrollWidth > e.clientWidth + 1 && cs.overflow !== 'visible' && e.clientWidth > 0) out.push('clip: ' + e.className + ' "' + e.textContent.trim().slice(0, 30) + '"');
    });
    const flow = document.querySelector('.oli .o-flow');
    if (flow.scrollWidth > flow.clientWidth + 1) out.push('flow wider than screen');
    const rows = [...document.querySelectorAll('.oli .o-today > *, .oli .o-coming > *')].map(e => e.getBoundingClientRect()).filter(r => r.height);
    for (let i = 1; i < rows.length; i++) if (rows[i].top < rows[i - 1].bottom - 1) out.push('overlap at row ' + i);
    return out;
  });
  check(!bad.length, `${label}: layout clean${bad.length ? ' — ' + bad.slice(0, 4).join('; ') : ''}`);
}

async function phoneFlows(browser) {
  const {ctx, page} = await open(browser, PHONE, 'phone');
  const shot = shotter(page, 'p');
  // home, light
  await shot('01-home-light');
  await scrollHome(page, 420); await sleep(200); await shot('02-home-light-scrolled');
  await layoutCheck(page, 'light 390');
  await scrollHome(page, 0);
  // the shape line opens into the rail
  await click(page, '.o-day'); await sleep(260); await shot('03-rail-mid');
  await sleep(900); await shot('04-rail-open');
  await click(page, '.o-day'); await sleep(1200);
  const headLight = await page.evaluate(() => document.querySelector('.oli .o-date').getBoundingClientRect().top);
  await rowRules(page, 'light');
  // packed week
  await page.click('.sh-ctl [data-load=packed]'); await sleep(500);
  const headPacked = await page.evaluate(() => document.querySelector('.oli .o-date').getBoundingClientRect().top);
  check(Math.abs(headLight - headPacked) < .5, `header sits in the same place light and full (${headLight.toFixed(1)} / ${headPacked.toFixed(1)})`);
  await rowRules(page, 'packed');
  await noChevrons(page, 'home');
  // the overview: open, glyph check, close
  await click(page, '.o-dl-label'); await sleep(1400); await shot('05b-overview');
  await noChevrons(page, 'overview');
  await click(page, '.o-pop-close'); await sleep(900);
  await shot('05-home-packed');
  await scrollHome(page, 460); await sleep(200); await shot('06-home-packed-scrolled');
  await scrollHome(page, 900); await sleep(200); await shot('07-home-packed-end');
  await layoutCheck(page, 'packed 390');
  const height = await page.evaluate(() => document.querySelector('.o-flow').scrollHeight / document.querySelector('.o-home').clientHeight);
  // the header no longer moves to make the full day shorter (dictation 13); the length is reported, kept under 2
  check(height <= 2, `packed home is about ${height.toFixed(2)} screens (header fixed; ≤ 2)`);
  // stack spread and gather, mid-motion
  await scrollTo(page, '[data-k="stack:g:Ev"]'); await sleep(200);
  await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(150); await shot('08-stack-spread-mid');
  await sleep(450); await shot('09-stack-open');
  await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(170); await shot('10-stack-gather-mid');
  await sleep(450); await shot('11-stack-gathered');
  // rapid taps never break state
  for (let i = 0; i < 7; i++) { await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(40 + i * 13); }
  await sleep(700);
  const st = await page.evaluate(() => { const e = document.querySelector('[data-k="stack:g:Ev"]'), b = e.querySelector('.o-stack-body'); return {open: e.classList.contains('is-open'), gathering: e.classList.contains('is-gathering'), h: b.style.height, kids: [...e.querySelectorAll('.o-stack-inner > *')].map(k => getComputedStyle(k).opacity)}; });
  check(st.open && !st.gathering && st.h === '' && st.kids.every(o => o === '1'), `rapid stack taps settle open and clean (${JSON.stringify(st)})`);
  await shot('12-stack-after-rapid');
  // mark → done → tap the done row → Geri aç
  await click(page, '[data-k="dus"] .o-mark'); await sleep(120); await shot('13-mark-mid');
  await sleep(500); await shot('14-done');
  await click(page, '[data-k="dus"]'); await phase(page, 'off'); await sleep(1300); await shot('15-done-opened');
  await noChevrons(page, 'pop');
  await click(page, '.o-pop .o-menu-part'); await idle(page); await sleep(600); await shot('16-reopened');
  check(await page.evaluate(() => document.querySelector('[data-k="dus"]').dataset.form === 'open'), 'Geri aç brings the thing back');
  await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(600);
  await scrollHome(page, 0); await sleep(200);
  await controlsOutside(page, 'phone');
  // today's share inside the pinned card: the menu comes with the card
  const tm = await tapToMenu(page, '[data-k="share:donem"] .o-thing-body');
  check(tm <= 450, `tap → first actionable menu part ${tm} ms (≤ 450)`);
  // design A (pass 8): the head is the row itself; no close well; the head, the sentence and every choice on screen
  const popTop = await page.evaluate(() => { const h = document.querySelector('.oli .o-pop-head').getBoundingClientRect(), ps = [...document.querySelectorAll('.oli .o-pop .o-menu-part')].map(x => x.getBoundingClientRect().bottom), H = document.querySelector('.oli .o-pop').getBoundingClientRect().bottom; return {t: Math.round(h.top), parts: ps.every(b => b <= H), close: !!document.querySelector('.oli .o-pop .o-pop-close'), s: document.querySelector('.oli .o-pop').scrollTop}; });
  check(popTop.s === 0 && popTop.t >= 0 && popTop.parts && !popTop.close, `pop opens unscrolled: head and every choice on screen, no close well (${JSON.stringify(popTop)})`);
  await page.keyboard.press('Escape'); await sleep(700);
  await click(page, '[data-k="share:donem"] .o-thing-body'); await sleep(160); await shot('17-pop-share-mid');
  await sleep(1400); await shot('18-pop-share');
  await click(page, '.o-pop .o-menu-part[data-i="1"]'); await sleep(500); await shot('19-menu-less');
  await click(page, '.o-pop .o-menu-part[data-i="1"]'); await sleep(1800); await shot('20-less-redistributed');
  await click(page, '.o-pop-head'); await sleep(700); await shot('21-pinned-after-less');
  // the closed share opened again: Hepsi bitti / Biraz daha yaptım… / Geri aç
  await click(page, '[data-k="share:donem"]'); await sleep(1500); await shot('22-closed-share-opened');
  await click(page, '.o-pop .o-menu-part[data-i="2"]'); await sleep(900);
  // a work with steps, due tonight
  await click(page, '[data-k="share:fizik"] .o-thing-body'); await sleep(1500); await shot('23-pop-steps');
  await page.keyboard.press('Escape'); await sleep(80); await page.keyboard.press('Escape'); await sleep(700);
  // the passed deadline
  await click(page, '[data-k="burs"] .o-thing-body'); await sleep(1500); await shot('24-pop-passed');
  await page.keyboard.press('Escape'); await sleep(700);
  // the menu two levels deep and back (Staj maili)
  // the menu two levels deep and back (Masayı topla, inside Ev; on a full day Staj maili waits in Bekleyenler)
  await scrollTo(page, '[data-k="stack:g:Ev"]'); await sleep(200);
  await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(600);
  await scrollTo(page, '[data-k="masa"]'); await sleep(200);
  await click(page, '[data-k="masa"] .o-thing-body'); await sleep(1500); await shot('25-pop-small');
  await click(page, '.o-pop .o-menu-part[data-i="1"]'); await sleep(120); await shot('26-menu-step-mid');
  await sleep(400); await shot('27-menu-level2');
  await click(page, '.o-pop .o-menu-part[data-i="1"]'); await sleep(500); await shot('28-menu-level3');
  await click(page, '.o-pop .o-menu-head'); await sleep(500); await shot('29-menu-back');
  await click(page, '.o-pop .o-menu-part[data-i="0"]'); await sleep(250); await shot('30-move-mid'); await idle(page); await sleep(900); await shot('31-moved-to-tomorrow');
  // the past pop
  await scrollHome(page, 2000); await sleep(200);
  await click(page, '.o-past-line'); await sleep(500); await shot('32-past');
  await click(page, '.o-pop .o-stack-title'); await sleep(550); await shot('33-past-day-open');
  await click(page, '.o-past-more'); await sleep(700); await shot('34-past-week-before');
  await click(page, '.o-pop-close'); await sleep(600);
  await ctx.close();
}

async function stageFlows(browser) {
  const {ctx, page} = await open(browser, PHONE, 'stage');
  const shot = shotter(page, 's');
  await page.click('.sh-ctl [data-load=packed]'); await sleep(400);
  // silent → waiting
  await click(page, '.o-bot'); await sleep(500); await shot('01-listening');
  await overHome(page, 'listen');
  await phase(page, 'wait'); await sleep(900); await shot('02-waiting');
  await overHome(page, 'waiting');
  // the history scrolls by touch over its whole area and pushes the bot down
  const hs = await page.evaluate(() => {
    const past = document.querySelector('.oli .o-stage-past'), b = past.getBoundingClientRect(), out = {cover: 0, n: 0};
    for (let y = b.top + 70; y < b.bottom - 16; y += 20) for (const x of [40, 195, 350]) { out.n++; const e = document.elementFromPoint(x, y); if (e && past.contains(e)) out.cover++; }
    out.max = past.scrollHeight - past.clientHeight; out.st0 = past.scrollTop; out.h = Math.round(b.height);
    return out;
  });
  const bot0 = await page.evaluate(() => document.querySelector('.oli .o-bot').getBoundingClientRect().top);
  const cdp = await page.context().newCDPSession(page);
  // a real touch drag (finger down, move, up) from the upper text downwards: scroll back to earlier exchanges
  await cdp.send('Input.dispatchTouchEvent', {type: 'touchStart', touchPoints: [{x: 200, y: 260}]});
  for (let i = 1; i <= 12; i++) { await cdp.send('Input.dispatchTouchEvent', {type: 'touchMove', touchPoints: [{x: 200, y: 260 + i * 25}]}); await sleep(16); }
  await cdp.send('Input.dispatchTouchEvent', {type: 'touchEnd', touchPoints: []});
  await sleep(300);
  const after = await page.evaluate(() => ({st: document.querySelector('.oli .o-stage-past').scrollTop, bot: document.querySelector('.oli .o-bot').getBoundingClientRect().top}));
  check(hs.cover >= hs.n - 3 && hs.max > 0 && after.st < hs.st0 - 100 && after.bot > bot0 + 20, `history: scroll area ${hs.h}px covers ${hs.cover}/${hs.n} probes, touch scroll moved it (max ${hs.max}, now ${Math.round(after.st)}), bot pushed down ${Math.round(after.bot - bot0)}px`);
  await shot('02b-waiting-scrolled');
  // the typed path: keyboard control, the prova types the first turn
  await click(page, '.o-ctl-key'); await sleep(400); await shot('03-typing-empty');
  await page.click('[data-aid]'); await sleep(2600); await shot('04-typing-mid');
  await page.waitForFunction(() => /bir ara\.\s*$/.test(document.querySelector('.oli .o-lyric').textContent), null, {timeout: 20000}); await sleep(300); await shot('05-typed');
  await page.keyboard.press('Enter'); await sleep(500); await shot('06-thinking');
  await phase(page, 'ask'); await sleep(1100); await shot('07-question');
  await overHome(page, 'question');
  await click(page, '.o-stage-ask .o-menu-part[data-i="2"]');
  await phase(page, 'heard'); await sleep(900); await shot('08-heard');
  await overHome(page, 'heard');
  await phase(page, 'off', 8000);
  const tourT0 = Date.now();
  await page.waitForFunction(() => window.oli.state.busy, null, {timeout: 8000});
  await sleep(1300); await shot('09-placing');
  await sleep(900); await shot('10-placing-2');
  await sleep(900); await shot('11-placing-3');
  await idle(page); const tourMs = Date.now() - tourT0; await sleep(500); await shot('12-placed');
  const vis = await page.evaluate(() => { const H = document.querySelector('.oli .o-home').getBoundingClientRect(); return ['alg', 'anne', 'pil', 'cop', 'sac'].map(k => { const e = document.querySelector(`.oli [data-k="${k}"]`); if (!e) return 0; const r = e.getBoundingClientRect(); return r.height > 0 && r.top >= H.top && r.bottom <= H.bottom - 90 ? 1 : 0; }); });
  check(tourMs <= 5500, `placing tour ${tourMs} ms from stage close to idle home (≤ ~5 s)`);
  check(vis.some(Boolean) && vis.filter(Boolean).length >= 2, `placed things visible at the end of the tour (${vis.join('')})`);
  const placed = await page.evaluate(() => ['alg', 'anne', 'pil', 'cop', 'sac'].map(k => !!document.querySelector(`[data-k="${k}"]`)));
  check(placed.every(Boolean), `typed turn placed five things (${placed})`);
  await ctx.close();

  // the spoken path, then the second turn closes two things by voice
  const o2 = await open(browser, PHONE, 'speak');
  const p2 = o2.page, shot2 = shotter(p2, 's');
  await click(p2, '.o-bot'); await sleep(450);
  await p2.click('[data-aid]'); await sleep(2200); await shot2('20-speaking');
  await sleep(4200); await shot2('21-speaking-more');
  await click(p2, '.o-bot'); // finish
  await phase(p2, 'ask'); await sleep(1100);
  await click(p2, '.o-bot'); await sleep(900); await shot2('22-answer-by-voice'); // answer by voice
  await phase(p2, 'heard'); await sleep(900); await shot2('23-heard');
  await sleep(3200); await shot2('24-landing-in-stack');
  await idle(p2); await sleep(400); await shot2('25-placed');
  await click(p2, '.o-bot'); await sleep(400); await p2.click('[data-aid]');
  await sleep(2000); await shot2('26-close-two');
  await phase(p2, 'heard', 15000); await sleep(700); await shot2('27-close-heard');
  await p2.waitForFunction(() => window.oli.state.busy, null, {timeout: 8000}); await sleep(1700); await shot2('28-closing-in-stack');
  await idle(p2); await sleep(400);
  const closed = await p2.evaluate(() => ['dus', 'masa'].map(k => document.querySelector(`[data-k="${k}"]`).dataset.form));
  check(closed.every(f => f === 'done'), `second turn closed two things (${closed})`);
  // waiting again shows this session's exchanges
  await click(p2, '.o-bot'); await phase(p2, 'wait'); await sleep(900); await shot2('29-waiting-recent');
  await click(p2, '.o-bot'); await sleep(800);
  // talking about one thing from its pop ("ya da söyle")
  await click(p2, '[data-k="burs"] .o-thing-body'); await sleep(1400);
  await click(p2, '.o-pop .o-menu-or'); await sleep(500); await p2.click('[data-aid]'); await sleep(1500); await shot2('30-ctx-speaking');
  await idle(p2, 20000); await sleep(600); await shot2('31-ctx-done');
  await o2.ctx.close();
}

async function wide(browser) {
  const {ctx, page} = await open(browser, {width: 1440, height: 900}, 'wide');
  const shot = shotter(page, 'w');
  check(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'wide: no horizontal scroll');
  await shot('01-home');
  await controlsOutside(page, 'wide');
  await page.click('.sh-ctl [data-load=packed]'); await sleep(400);
  await click(page, '[data-k="share:donem"] .o-thing-body'); await sleep(1500); await shot('02-pop');
  await page.keyboard.press('Escape'); await sleep(700);
  await click(page, '.o-bot'); await phase(page, 'wait'); await sleep(900); await shot('03-waiting');
  await page.click('[data-notes]'); await sleep(200); await shot('04-notes');
  await ctx.close();
}

async function widths(browser) {
  for (const w of [360, 430]) {
    const {ctx, page} = await open(browser, {width: w, height: w === 360 ? 720 : 900}, 'w' + w);
    const shot = shotter(page, 'x' + w);
    for (const load of ['light', 'packed']) {
      await page.click(`.sh-ctl [data-load=${load}]`); await sleep(400);
      await page.evaluate(() => document.querySelectorAll('.oli .o-stack:not(.is-open) .o-stack-title, .oli .o-day:not(.is-open)').forEach(b => b.click()));
      await sleep(700);
      await layoutCheck(page, `${load} ${w} all open`);
      await shot(`${load}-top`);
      await scrollHome(page, 600); await sleep(200); await shot(`${load}-mid`);
      await scrollHome(page, 0);
    }
    await click(page, '[data-k="share:donem"] .o-thing-body'); await sleep(1500); await shot('pop');
    const fold = await page.evaluate(() => { const H = document.querySelector('.oli').getBoundingClientRect().bottom; return [...document.querySelectorAll('.oli .o-pop .o-menu-part')].map(b => b.getBoundingClientRect().bottom <= H ? 1 : 0).join(''); });
    check(!fold.includes('0'), `${w}: every menu part of the tall pop above the fold (${fold})`);
    await ctx.close();
  }
}

async function themeTest(browser) {
  const f = path.join(SHOTS, 'theme-test.js');
  if (!fs.existsSync(f)) { console.log('skip theme test: .shots/theme-test.js missing'); return; }
  const {ctx, page} = await open(browser, PHONE, 'theme');
  const shot = shotter(page, 't');
  await page.addScriptTag({content: fs.readFileSync(f, 'utf8')});
  await sleep(100);
  check(await page.evaluate(() => OLI.themes().some(t => t.id === 'test')), 'test theme registered');
  await page.click('[data-themes]'); await sleep(200); await shot('01-picker');
  await page.click('.sh-menu [data-id=test]'); await sleep(700); await shot('02-home');
  check(await page.evaluate(() => document.querySelector('.oli').dataset.theme === 'test' && !!document.querySelector('.tt-bot')), 'switched live: tokens, bot');
  await click(page, '[data-k="stack:g:Ev"] .o-stack-title'); await sleep(200); await shot('03-spread-replaced');
  check(await page.evaluate(() => window.__ttSpread > 0), 'replaced motion hook ran');
  await sleep(500);
  await click(page, '[data-k="share:donem"] .o-thing-body'); await sleep(1500); await shot('04-pop');
  await page.keyboard.press('Escape'); await sleep(600);
  await click(page, '.o-bot'); await phase(page, 'wait'); await sleep(900); await shot('05-stage');
  await click(page, '.o-bot'); await sleep(800);
  // two instances on one page, different themes
  await page.evaluate(() => { const a = document.createElement('div'); a.style.cssText = 'position:fixed;left:0;top:0;width:300px;height:600px;z-index:50'; document.body.appendChild(a); window.two = OLI.mount(a, {theme: 'duz', load: 'packed'}); });
  await sleep(600); await shot('06-two-instances');
  check(await page.evaluate(() => document.querySelectorAll('.oli').length === 2 && document.querySelectorAll('.oli')[1].dataset.theme === 'duz'), 'second instance mounts with its own theme');
  await page.evaluate(() => window.two.destroy());
  await ctx.close();
}

(async () => {
  fs.mkdirSync(SHOTS, {recursive: true});
  const browser = await chromium.launch();
  const only = process.argv[2];
  try {
    if (!only || only === '--phone') await phoneFlows(browser);
    if (!only || only === '--stage') await stageFlows(browser);
    if (!only || only === '--wide') await wide(browser);
    if (!only || only === '--widths') await widths(browser);
    if (!only || only === '--theme') await themeTest(browser);
  } catch (e) { fails.push('crash: ' + e.message); console.log(e); }
  await browser.close();
  if (driverNotes) console.log(`info  ${driverNotes} software-GL driver notices (screenshot readback), not app messages`);
  console.log(errors.length ? `\n${errors.length} console/page messages:\n` + errors.join('\n') : '\nno console or page errors');
  if (fails.length) { console.log(`\n${fails.length} failed`); process.exit(1); }
})();
