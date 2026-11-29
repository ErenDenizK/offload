#!/usr/bin/env node
/* Golden references from the frozen prototype build, for the native parity loop (docs/native_parity.md).
     NODE_PATH=$(npm root -g) node design/capture.js            everything
     NODE_PATH=$(npm root -g) node design/capture.js states     still states only
     NODE_PATH=$(npm root -g) node design/capture.js motions    motions only
     NODE_PATH=$(npm root -g) node design/capture.js <id>…      the named states / motions
   Writes design/reference/golden/<state>.webp (via design/pack.py: lossless WebP) (the phone area only, 390 × 780 CSS px × deviceScaleFactor 2 by default, GOLDEN_DPR=3 for ×3),
   design/reference/motion/<motion>.json (animated properties per frame) and, for each motion, raw frames in
   design/reference/frames/<motion>/ (1x, not for git) that design/pack.py samples into motion/<motion>.jpg.
   design/reference/manifest.json lists every reference with the data state that produced it.
   Time is Playwright's fake clock (page.clock): the page sees exactly the time we give it, so every capture is the
   same on every run (the light, the bot's blink, the springs). The default shell settings are kept (header 35 %,
   Gren off, Zemin düz kil, Işık oto). The light is pinned at Q2, the level the prototype starts at.
   The light's time is pinned too: before each still is taken, the light is drawn at LIGHT_TIME (or the state's own
   lightTime) through the theme's own uniforms seam (OLI._themes → kil background.passes.uniforms(st, u), which every
   draw calls); the manifest records it per state as `lightTime` with the exact uniforms drawn (`light`), so native
   renders the same instant. Motions keep the moving light.
   Clicks are dispatched in the page (el.click()), never Playwright's actionability wait, which needs real frames. */
const {chromium} = require('playwright');
const DPR = +(process.env.GOLDEN_DPR || 2); // goldens at ×2 (repo size; see docs/native_parity.md §4)
const fs = require('fs'), path = require('path');
const {HERE, BUILD, APP, openPage} = require('./lib');
const REF = path.join(HERE, 'reference'), GOLD = path.join(REF, 'golden'), MOT = path.join(REF, 'motion'), FRAMES = path.join(REF, 'frames');
const FRAME_MS = 1000 / 60;
const R = '.sh-phone .oli';
const LIGHT_TIME = 0; // s of the light's clock (core.js engine st.time) every golden is drawn at: uT = 0 × 1.12 + 14 = 14

/* ---------- the light's clock, pinned (runs in the page; state_driver.js embeds the same two functions) ----------
   core.js's engine advances st.time by dt × timeK each frame (timeK eases to 1 − 0.92 × think, × 0.8 at night,
   × 0.6 when calm) and calls the theme's passes.uniforms(st, u) at every draw: uT (light) = st.time × 1.12 + 14,
   uT (composite) = st.time. Wrapping that seam draws the light at time t (null: the live clock again) while
   listen, think and the settle impulse stay live; the last uniforms drawn are kept for the manifest. */
const PIN_LIGHT = t => {
  const th = ((window.OLI && window.OLI._themes) || []).find(x => x.id === window.oli.theme), P = th && th.background && th.background.passes;
  if (!P || !P.uniforms) return false;
  if (!P.__live) P.__live = P.uniforms;
  P.uniforms = function (st, u) { const s = t == null ? st : Object.assign({}, st, {time: t}), v = P.__live.call(this, s, u);
    P.__drawn = {time: s.time, uT: v.light.uT, uTComposite: v.composite.uT, uTf32: Math.fround(v.light.uT), listen: s.listen, think: s.think, settle: Array.from(s.settle || [])}; return v; };
  P.__drawn = null;
  return true;
};
const LIGHT_DRAWN = () => { const th = ((window.OLI && window.OLI._themes) || []).find(x => x.id === window.oli.theme), P = th && th.background && th.background.passes; return P ? P.__drawn : null; };

/* ---------- the driver ---------- */
function driver(page) {
  const A = {
    page,
    run: ms => page.clock.runFor(Math.round(ms)),
    js: (fn, arg) => page.evaluate(fn, arg),
    click: sel => page.evaluate(s => { const e = document.querySelector(s); if (!e) throw new Error('no ' + s); e.click(); }, `${R} ${sel}`),
    shell: sel => page.evaluate(s => document.querySelector(s).click(), `.sh-ctl ${sel}`),
    key: k => page.keyboard.press(k),
    load: async l => { await A.shell(`[data-load=${l}]`); await A.run(600); },
    scrollTo: async (sel, top = 220) => { await page.evaluate(([s, t]) => { const e = document.querySelector(s), h = document.querySelector('.oli .o-home'); h.scrollTo(0, h.scrollTop + e.getBoundingClientRect().top - 40 - t); }, [`${R} ${sel}`, top]); await A.run(300); },
    scroll: async y => { await page.evaluate(y => document.querySelector('.oli .o-home').scrollTo(0, y), y); await A.run(300); },
    // a menu part by its words (the copy is fixed by the structure); falls back to an index
    menu: async (words, i) => { const ok = await page.evaluate(([w, i]) => { const ps = [...document.querySelectorAll('.oli .o-pop .o-menu-part, .oli .o-stage-ask .o-menu-part')]; const p = ps.find(x => x.textContent.trim().startsWith(w)) || ps[i]; if (p) p.click(); return p ? p.textContent.trim() : null; }, [words, i]); if (!ok) throw new Error('no menu part ' + words); await A.run(900); return ok; },
    phase: async (p, max = 20000) => { for (let t = 0; t < max; t += 100) { if (await page.evaluate(p => window.oli.state.phase === p, p)) return; await A.run(100); } throw new Error('phase ' + p + ' not reached'); },
    idle: async (max = 30000) => { for (let t = 0; t < max; t += 100) { if (await page.evaluate(() => !window.oli.state.busy && window.oli.state.scene === 'home')) return; await A.run(100); } throw new Error('not idle'); },
    aid: async () => { await page.evaluate(() => window.oli.aid()); },
    deadlines: async (n, span) => { await page.evaluate(([n, s]) => window.oli._deadlines(n, s), [n, span]); await A.run(600); },
    add: async (g, ts) => { await page.evaluate(([g, ts]) => window.oli._add(g, ts), [g, ts]); await A.run(600); },
    strip: async i => { await page.evaluate(i => { const v = document.querySelector('.oli .o-dl-view'); v._sc.go(i === 'end' ? 99 : i); }, i); await A.run(1200); },
    pop: async sel => { await A.click(sel); await A.run(1600); }
  };
  return A;
}
const FILL4 = ['Çiçekleri sula', 'Faturaları ayır'];
const FILL9 = ['Çiçekleri sula', 'Faturaları ayır', 'Bulaşık', 'Perdeleri yıka', 'Lamba', 'Kapı kolu', 'Toz al'];

/* ---------- still states: id → {load, steps, regions (data-k keys to measure), note} ---------- */
const STATES = {
  'home.light': {load: 'light', steps: async A => {}, regions: ['over', 'shape', 'dl:box', 'pin:donem', 'share:donem']},
  'home.light.scrolled': {load: 'light', steps: async A => A.scroll(420), regions: ['burs', 'stack:g:Ev', 'staj']},
  'home.light.end': {load: 'light', steps: async A => A.scroll(2000), regions: ['stack:day:1', 'past']},
  'home.full': {load: 'packed', steps: async A => {}, regions: ['over', 'shape', 'dl:box']},
  'home.full.mid': {load: 'packed', steps: async A => A.scroll(460), regions: ['pin:donem', 'burs', 'stack:g:Ev']},
  'home.full.end': {load: 'packed', steps: async A => A.scroll(2000), regions: ['stack:day:1', 'stack:day:2', 'past']},
  'strip.pos1': {load: 'packed', steps: async A => A.strip(1), regions: ['dl:box', 'dl:bar']},
  'strip.pos2': {load: 'packed', steps: async A => A.strip(2), regions: ['dl:box', 'dl:bar']},
  'strip.end': {load: 'packed', steps: async A => A.strip('end'), regions: ['dl:box', 'dl:bar']},
  'strip.none': {load: 'light', steps: async A => A.deadlines(0), regions: ['dl'], note: 'no deadlines: one quiet line'},
  'strip.one': {load: 'light', steps: async A => A.deadlines(1, 0), regions: ['dl:box']},
  'strip.many': {load: 'light', steps: async A => { await A.deadlines(8, 20); await A.strip(3); }, regions: ['dl:box', 'dl:bar'], note: 'bar slider: 8 deadlines over 20 days, strip at card 3'},
  'dayline.open': {load: 'light', steps: async A => { await A.click('.o-day'); await A.run(1400); }, regions: ['shape']},
  'row.open': {load: 'light', steps: async A => A.scrollTo('[data-k="burs"]'), regions: ['burs'], note: 'a small thing whose deadline passed (leaf, "Pazar")'},
  'row.done': {load: 'light', steps: async A => { await A.scrollTo('[data-k="burs"]'); await A.click('[data-k="burs"] .o-mark'); await A.run(1400); }, regions: ['burs']},
  'row.dropped': {load: 'light', steps: async A => { await A.scrollTo('[data-k="staj"]'); await A.pop('[data-k="staj"] .o-thing-body'); await A.menu('Bırak', 2); await A.idle(); await A.run(800); }, regions: ['staj']},
  'row.waiting': {load: 'light', steps: async A => A.scrollTo('[data-k="staj"]'), regions: ['staj', 'pasaport'], note: 'undated things kept in today: quiet plate, quieter mark'},
  'share.closed': {load: 'light', steps: async A => { await A.click('[data-k="share:donem"] .o-mark'); await A.run(1400); }, regions: ['pin:donem']},
  'group.closed.2': {load: 'light', steps: async A => A.scrollTo('[data-k="stack:g:Ev"]'), regions: ['stack:g:Ev']},
  'group.closed.4': {load: 'light', steps: async A => { await A.add('Ev', FILL4); await A.scrollTo('[data-k="stack:g:Ev"]'); }, regions: ['stack:g:Ev']},
  'group.open.4': {load: 'light', steps: async A => { await A.add('Ev', FILL4); await A.scrollTo('[data-k="stack:g:Ev"]', 120); await A.click('[data-k="stack:g:Ev"] .o-stack-title'); await A.run(1200); }, regions: ['stack:g:Ev']},
  'group.closed.9': {load: 'light', steps: async A => { await A.add('Ev', FILL9); await A.scrollTo('[data-k="stack:g:Ev"]'); }, regions: ['stack:g:Ev']},
  'group.open.9': {load: 'light', steps: async A => { await A.add('Ev', FILL9); await A.scrollTo('[data-k="stack:g:Ev"]', 80); await A.click('[data-k="stack:g:Ev"] .o-stack-title'); await A.run(1200); }, regions: ['stack:g:Ev']},
  'work.closed': {load: 'light', steps: async A => A.scrollTo('[data-k="pin:donem"]'), regions: ['pin:donem']},
  'work.open': {load: 'light', steps: async A => { await A.scrollTo('[data-k="pin:donem"]'); await A.click('[data-k="pin:donem#b"]'); await A.run(1400); }, regions: ['pin:donem']},
  'pop.thing': {load: 'light', steps: async A => { await A.scrollTo('[data-k="burs"]'); await A.pop('[data-k="burs"] .o-thing-body'); }, regions: [], pop: true, note: 'a passed deadline: Bitti / Yeni tarih / Tarihsiz kalsın / Bırak'},
  'pop.share': {load: 'light', steps: async A => A.pop('[data-k="share:donem"] .o-thing-body'), pop: true},
  'pop.steps': {load: 'light', steps: async A => A.pop('[data-k="share:fizik"] .o-thing-body'), pop: true, note: 'a work with steps, due tonight'},
  'pop.waiting': {load: 'light', steps: async A => { await A.scrollTo('[data-k="staj"]'); await A.pop('[data-k="staj"] .o-thing-body'); }, pop: true},
  'pop.strip': {load: 'light', steps: async A => A.pop('[data-k="dl:kira"]'), pop: true, note: 'a strip card opens its thing; the card becomes the row form'},
  'pop.piece': {load: 'light', steps: async A => { await A.scrollTo('[data-k="stack:g:Ev"]', 120); await A.click('[data-k="stack:g:Ev"] .o-stack-title'); await A.run(1000); await A.pop('[data-k="dus"] .o-thing-body'); }, pop: true},
  'pop.done': {load: 'light', steps: async A => { await A.scrollTo('[data-k="burs"]'); await A.click('[data-k="burs"] .o-mark'); await A.run(1400); await A.pop('[data-k="burs"]'); }, pop: true, note: 'a closed thing: Geri aç'},
  'pop.closedShare': {load: 'light', steps: async A => { await A.click('[data-k="share:donem"] .o-mark'); await A.run(1400); await A.pop('[data-k="share:donem"]'); }, pop: true},
  'pop.work': {load: 'light', steps: async A => A.pop('[data-k="pin:donem#b"]'), pop: true, note: 'unused when the backing toggles the week; kept if it opens'},
  'menu.notToday': {load: 'light', steps: async A => { await A.scrollTo('[data-k="staj"]'); await A.pop('[data-k="staj"] .o-thing-body'); await A.menu('Bugün değil', 1); }, pop: true},
  'menu.pickDay': {load: 'light', steps: async A => { await A.scrollTo('[data-k="staj"]'); await A.pop('[data-k="staj"] .o-thing-body'); await A.menu('Bugün değil', 1); await A.menu('Bir gün seç', 1); }, pop: true},
  'menu.less': {load: 'light', steps: async A => { await A.pop('[data-k="share:donem"] .o-thing-body'); await A.menu('Daha az', 1); }, pop: true},
  'menu.whole': {load: 'light', steps: async A => { await A.pop('[data-k="share:donem"] .o-thing-body'); await A.menu('Bütün iş', 3); }, pop: true},
  'overview': {load: 'packed', steps: async A => { await A.click('.o-dl-label'); await A.run(1600); }, pop: true},
  'past': {load: 'light', steps: async A => { await A.scroll(2000); await A.click('.o-past-line'); await A.run(1600); }, pop: true},
  'stage.listening': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.run(700); }, stage: true},
  'stage.waiting': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(1000); }, stage: true},
  'stage.speaking': {load: 'light', steps: async A => { await A.click('.o-bot'); await A.run(500); await A.aid(); await A.run(4000); }, stage: true, note: 'the prova aid stands in for the voice'},
  'stage.typing': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(2600); }, stage: true},
  'stage.thinking': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(9000); await A.key('Enter'); await A.run(600); }, stage: true},
  'stage.ask': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(9000); await A.key('Enter'); await A.phase('ask'); await A.run(1100); }, stage: true, note: 'the bot asks (the choice menu on the stage); the date question uses this same form'},
  'stage.heard': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(9000); await A.key('Enter'); await A.phase('ask'); await A.run(1100); await A.menu('', 2); await A.phase('heard'); await A.run(900); }, stage: true},
  'stage.placing': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(9000); await A.key('Enter'); await A.phase('ask'); await A.run(1100); await A.menu('', 2); await A.phase('heard'); await A.phase('off', 8000); await A.run(2200); }, note: 'the tour: the bot carries the understood things to their places'},
  'stage.placed': {load: 'packed', steps: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(900); await A.click('.o-ctl-key'); await A.run(500); await A.aid(); await A.run(9000); await A.key('Enter'); await A.phase('ask'); await A.run(1100); await A.menu('', 2); await A.phase('heard'); await A.phase('off', 8000); await A.idle(); await A.run(500); }},
  'home.closedDay': {load: 'light', steps: async A => { for (const k of ['share:fizik', 'share:donem', 'burs']) { await A.click(`[data-k="${k}"] .o-mark`); await A.run(900); } await A.run(800); }, regions: ['over', 'pin:donem'], note: 'the nearest the prototype has to an empty day: every dated thing of today closed (a truly empty day has no data seam)'}
};

/* ---------- motions: id → {load, setup, trigger, track (selectors), frames} ---------- */
const POPTRACK = ['.o-pop-plate', '.o-pop-card', '.o-pop-talk', '.o-pop-clone', '.o-scrim', '.o-pop .o-menu'];
const MOTIONS = {
  'pop.open': {load: 'light', setup: async A => A.scrollTo('[data-k="burs"]'), trigger: A => A.click('[data-k="burs"] .o-thing-body'), track: ['[data-k="burs"]', ...POPTRACK], n: 50, spring: 'pop'},
  'pop.close': {load: 'light', setup: async A => { await A.scrollTo('[data-k="burs"]'); await A.pop('[data-k="burs"] .o-thing-body'); }, trigger: A => A.key('Escape'), track: ['[data-k="burs"]', ...POPTRACK], n: 50, spring: 'pop'},
  'work.open': {load: 'light', setup: async A => A.scrollTo('[data-k="pin:donem"]'), trigger: A => A.click('[data-k="pin:donem#b"]'),
    track: ['[data-k="pin:donem"]', '[data-k="pin:donem#b"]', '[data-k="pin:donem#days"]', '[data-k="pin:donem#d0"]', '[data-k="pin:donem#d1"]', '[data-k="pin:donem#lb"]', '[data-k="share:donem"]', '[data-k="share:fizik"]'], n: 50, spring: 'stack'},
  'work.close': {load: 'light', setup: async A => { await A.scrollTo('[data-k="pin:donem"]'); await A.click('[data-k="pin:donem#b"]'); await A.run(1400); }, trigger: A => A.click('[data-k="pin:donem#b"]'),
    track: ['[data-k="pin:donem"]', '[data-k="pin:donem#b"]', '[data-k="pin:donem#days"]', '[data-k="pin:donem#d0"]', '[data-k="pin:donem#d1"]', '[data-k="pin:donem#lb"]', '[data-k="share:donem"]', '[data-k="share:fizik"]'], n: 50, spring: 'stack'},
  'group.open': {load: 'light', setup: async A => { await A.add('Ev', FILL4); await A.scrollTo('[data-k="stack:g:Ev"]', 120); }, trigger: A => A.click('[data-k="stack:g:Ev"] .o-stack-title'),
    track: ['[data-k="stack:g:Ev"]', '[data-k="stack:g:Ev"] .o-stack-body', '[data-k="dus"]', '[data-k="masa"]', '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(3)', '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(4)', '[data-k="staj"]'], n: 55, spring: 'stack'},
  'group.close': {load: 'light', setup: async A => { await A.add('Ev', FILL4); await A.scrollTo('[data-k="stack:g:Ev"]', 120); await A.click('[data-k="stack:g:Ev"] .o-stack-title'); await A.run(1200); }, trigger: A => A.click('[data-k="stack:g:Ev"] .o-stack-title'),
    track: ['[data-k="stack:g:Ev"]', '[data-k="stack:g:Ev"] .o-stack-body', '[data-k="dus"]', '[data-k="masa"]', '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(3)', '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(4)', '[data-k="staj"]'], n: 55, spring: 'stack'},
  'strip.slide': {load: 'packed', setup: async A => {}, trigger: A => A.js(() => document.querySelector('.oli .o-dl-view')._sc.go(1)),
    track: ['.o-dl-track', '[data-k="dl:fizik"]', '[data-k="dl:calc"]', '[data-k="dl:quiz"]', '.o-dl-win', '.o-dl-days'], n: 45, spring: 'stack'},
  'dayline.open': {load: 'light', setup: async A => {}, trigger: A => A.click('.o-day'), track: ['.o-day', '.o-day>:nth-child(1)', '.o-day>:nth-child(2)', '.o-day>:nth-child(3)', '.o-day>:nth-child(5)', '.o-day>:nth-child(6)', '.o-day>:nth-child(7)', '.o-day>:nth-child(10)', '.o-day>:nth-child(11)', '.o-day>:nth-child(12)', '[data-k="dl"]'], n: 55, spring: 'stack'},
  'dayline.close': {load: 'light', setup: async A => { await A.click('.o-day'); await A.run(1400); }, trigger: A => A.click('.o-day'), track: ['.o-day', '.o-day>:nth-child(1)', '.o-day>:nth-child(2)', '.o-day>:nth-child(3)', '.o-day>:nth-child(5)', '.o-day>:nth-child(6)', '.o-day>:nth-child(7)', '.o-day>:nth-child(10)', '.o-day>:nth-child(11)', '.o-day>:nth-child(12)', '[data-k="dl"]'], n: 55, spring: 'stack'},
  'row.settle': {load: 'light', setup: async A => A.scrollTo('[data-k="burs"]'), trigger: A => A.click('[data-k="burs"] .o-mark'), track: ['[data-k="burs"]', '[data-k="burs"] .o-mark-dot', '[data-k="stack:g:Ev"]'], n: 45, spring: 'settle'},
  'stage.open': {load: 'packed', setup: async A => {}, trigger: A => A.click('.o-bot'), track: ['.o-stage', '.o-bot', '.o-listen-hint', '.o-stage-controls'], n: 60, spring: 'scene / travel'},
  'stage.close': {load: 'packed', setup: async A => { await A.click('.o-bot'); await A.phase('wait'); await A.run(1000); }, trigger: A => A.click('.o-bot'), track: ['.o-stage', '.o-bot', '.o-stage-past', '.o-stage-controls'], n: 60, spring: 'scene / travel'}
};

// one snapshot of every tracked element: rect in app px, corners, opacity (computed and inline), ground, transform
const SNAP = ([sels, R]) => {
  const root = document.querySelector(R), RB = root.getBoundingClientRect(), out = {};
  for (const s of sels) {
    const e = root.querySelector(s); if (!e) { out[s] = null; continue; }
    const b = e.getBoundingClientRect(), cs = getComputedStyle(e), f = v => Math.round(v * 100) / 100;
    out[s] = {x: f(b.x - RB.x), y: f(b.y - RB.y), w: f(b.width), h: f(b.height), rt: f(parseFloat(cs.borderTopLeftRadius) || 0), rb: f(parseFloat(cs.borderBottomLeftRadius) || 0),
      o: f(+cs.opacity), oi: e.style.opacity === '' ? null : +e.style.opacity, bg: cs.backgroundColor, tf: cs.transform === 'none' ? null : cs.transform, clip: cs.clipPath === 'none' ? null : cs.clipPath};
  }
  const d = root.querySelector('.o-pop') && root.querySelector('.o-pop')._d;
  out.$ = {scene: root.dataset.scene, pop: root.dataset.pop || null, p: d ? Math.round(d.p * 10000) / 10000 : null, phase: window.oli.state.phase};
  return out;
};
// the data state behind a capture: what is on the home and in which form
const DATA = R => { const root = document.querySelector(R), RB = root.getBoundingClientRect(), f = v => Math.round(v * 10) / 10;
  const things = {}; root.querySelectorAll('.o-flow [data-form]').forEach(e => { things[e.dataset.k] = e.dataset.form; });
  return {state: window.oli.state, load: window.oli.load, scene: root.dataset.scene, pop: root.dataset.pop || null, quality: root.dataset.quality, headerY: window.oli.headerY, scroll: root.querySelector('.o-home').scrollTop, things,
    openGroups: [...root.querySelectorAll('.o-stack.is-open')].map(e => e.dataset.k), openWork: [...root.querySelectorAll('.o-work.is-open')].map(e => e.dataset.k), dayOpen: !!root.querySelector('.o-day.is-open'),
    dlPos: (root.querySelector('.o-dl-view') || {})._sc ? root.querySelector('.o-dl-view')._sc.pos : null,
    regionsAll: Object.fromEntries([...root.querySelectorAll('.o-flow [data-k]:not([data-k*="#"])')].map(e => { const b = e.getBoundingClientRect(); return [e.dataset.k, [f(b.x - RB.x), f(b.y - RB.y), f(b.width), f(b.height)]]; }).filter(([, r]) => r[2] > 0 && r[3] > 0 && r[1] < 780 && r[1] + r[3] > 0)),
    popCard: (() => { const c = root.querySelector('.o-pop-card'); if (!c || !root.dataset.pop) return null; const b = c.getBoundingClientRect(); return [f(b.x - RB.x), f(b.y - RB.y), f(b.width), f(b.height)]; })()}; };

async function fresh(browser, load) {
  const {ctx, page, errors} = await openPage(browser, {dpr: DPR, clock: true});
  const A = driver(page);
  await page.evaluate(() => window.oli.setQuality(2));
  if (load !== 'light') await A.load(load);
  await A.run(400);
  return {ctx, page, errors, A};
}

async function captureState(browser, id, def, manifest) {
  const {ctx, page, errors, A} = await fresh(browser, def.load);
  await def.steps(A);
  const lightTime = def.lightTime != null ? def.lightTime : LIGHT_TIME;
  if (!await page.evaluate(PIN_LIGHT, lightTime)) throw new Error('no light uniforms seam');
  await A.run(200); // ≥ 5 background frames at the 30 fps cap: the frame on screen is drawn at lightTime
  const light = await page.evaluate(LIGHT_DRAWN);
  if (!light || light.time !== lightTime) throw new Error('light not drawn at ' + lightTime + ': ' + JSON.stringify(light));
  const file = `golden/${id}.webp`;
  fs.mkdirSync(path.join(FRAMES, '_golden'), {recursive: true});
  await page.screenshot({path: path.join(FRAMES, '_golden', `${id}.png`), clip: APP}); // packed to lossless WebP by design/pack.py
  const data = await page.evaluate(DATA, R);
  manifest.states[id] = {file, load: def.load, lightTime, light, steps: def.steps.toString().replace(/\s+/g, ' ').replace(/^async A => /, ''), note: def.note || null, regions: def.regions || [], data, pageErrors: errors.slice()};
  await ctx.close();
  console.log('state ', id, errors.length ? 'errors: ' + errors.join(' | ') : '');
}

async function captureMotion(browser, id, def, manifest) {
  const {ctx, page, errors, A} = await fresh(browser, def.load);
  await def.setup(A); await A.run(300);
  const dir = path.join(FRAMES, id); fs.rmSync(dir, {recursive: true, force: true}); fs.mkdirSync(dir, {recursive: true});
  const t0 = await page.evaluate(() => performance.now());
  const frames = [];
  const snap = async i => { const s = await page.evaluate(SNAP, [def.track, R]); s.$.t = Math.round((await page.evaluate(() => performance.now()) - t0) * 10) / 10; s.$.i = i; frames.push(s);
    await page.screenshot({path: path.join(dir, String(i).padStart(3, '0') + '.png'), clip: APP, scale: 'css'}); };
  await snap(0);
  await def.trigger(A);
  // sample on a strict 16.667 ms grid of the page's (fake) time; frame k is the page as it is at t = k × 16.667 ms
  for (let i = 1; i <= def.n; i++) { const el = await page.evaluate(() => performance.now()) - t0; await A.run(Math.max(0, i * FRAME_MS - el)); await snap(i); }
  manifest.motions[id] = {file: `motion/${id}.json`, strip: `motion/${id}.jpg`, load: def.load, spring: def.spring, frames: frames.length, frameMs: FRAME_MS,
    setup: def.setup.toString().replace(/\s+/g, ' '), trigger: def.trigger.toString().replace(/\s+/g, ' '), track: def.track, pageErrors: errors.slice()};
  fs.writeFileSync(path.join(MOT, `${id}.json`), JSON.stringify({id, build: path.basename(BUILD), frameMs: FRAME_MS, spring: def.spring, track: def.track,
    note: 'x y w h in app CSS px (= pt); rt/rb top/bottom-left corner radius; o computed opacity, oi inline opacity (what the runtime wrote; o lags oi where a CSS transition is still on the property); $.p the pop driver progress; $.t ms since the trigger in page time',
    frames}, null, 0) + '\n');
  await ctx.close();
  console.log('motion', id, frames.length, 'frames', errors.length ? 'errors: ' + errors.join(' | ') : '');
}

// design/extract.js (text roles in states), design/build_driver.js (the Referans state driver) and design/fixtures.js
// reuse the very same states and driver; the capture runs only when this file is the program
module.exports = {STATES, MOTIONS, driver, fresh, FILL4, FILL9, LIGHT_TIME, PIN_LIGHT, LIGHT_DRAWN};
if (require.main === module) (async () => {
  [GOLD, MOT, FRAMES].forEach(d => fs.mkdirSync(d, {recursive: true}));
  const args = process.argv.slice(2), wantS = !args.length || args.includes('states'), wantM = !args.length || args.includes('motions');
  const mfPath = path.join(REF, 'manifest.json');
  const manifest = fs.existsSync(mfPath) ? JSON.parse(fs.readFileSync(mfPath, 'utf8')) : {};
  Object.assign(manifest, {build: 'design/reference/' + path.basename(BUILD), stamp: (fs.readFileSync(BUILD, 'utf8').match(/sürüm ([0-9a-f]{7} · [0-9. :]+)/) || [])[1] || null,
    viewport: `phone area 390 × 780 CSS px (= pt), deviceScaleFactor ${DPR} → ${390 * DPR} × ${780 * DPR} px`, clock: 'Playwright fake clock from 2026-11-28 14:20; the prototype data says Cumartesi 28 Kasım 14:20', light: `quality forced Q2; stills drawn at light time ${LIGHT_TIME} s unless a state says otherwise (states.<id>.lightTime, uniforms drawn in states.<id>.light); motions with the live light`, theme: 'kil', shell: 'defaults (header 35 %, Gren off, Zemin düz kil)'});
  manifest.states = manifest.states || {}; manifest.motions = manifest.motions || {};
  const browser = await chromium.launch();
  const fails = [];
  for (const [id, def] of Object.entries(STATES)) if (wantS || args.includes(id)) { try { await captureState(browser, id, def, manifest); } catch (e) { fails.push(id + ': ' + e.message.split('\n')[0]); console.log('FAIL', id, e.message.split('\n')[0]); } }
  for (const [id, def] of Object.entries(MOTIONS)) if (wantM || args.includes(id)) { try { await captureMotion(browser, id, def, manifest); } catch (e) { fails.push(id + ': ' + e.message.split('\n')[0]); console.log('FAIL', id, e.message.split('\n')[0]); } }
  await browser.close();
  const sortKeys = o => Array.isArray(o) ? o.map(sortKeys) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map(k => [k, sortKeys(o[k])])) : o;
  fs.writeFileSync(mfPath, JSON.stringify(sortKeys(manifest), null, 1) + '\n');
  console.log(`manifest: ${Object.keys(manifest.states).length} states, ${Object.keys(manifest.motions).length} motions${fails.length ? '; failed: ' + fails.join('; ') : ''}`);
  require('child_process').execFileSync('python3', [path.join(HERE, 'pack.py')], {stdio: 'inherit'});
  if (fails.length) process.exit(1);
})();
