#!/usr/bin/env node
/* Writes design/reference/state_driver.js, the script the native "Referans" web view evaluates after loading
   prototype_v13.html, from design/capture.js's own STATES (the same steps, the same order, the same waits), so the
   web view shows exactly the state each golden was captured in.
     NODE_PATH=$(npm root -g) node design/build_driver.js           write
     NODE_PATH=$(npm root -g) node design/build_driver.js --check   exit 1 if the file is out of date
   In the page: `await window.__offloadSetState(id)` → {id, scene, pop, phase, quirks, scrollPinned, lightTime, light}; the light is
   drawn at the golden's light time (manifest lightTime, capture.js PIN_LIGHT) from then on, `light` the uniforms last drawn. Load the page as lib.js does
   ("<!doctype html>…<body>" + the file + "</body></html>", standards mode), or `quirks` is true and layout differs. Time is the page's real clock (the
   web view has no fake clock): every A.run(ms) waits ms. Tested by design/test_state_driver.js. */
const fs = require('fs'), path = require('path');
const {STATES, FILL4, FILL9, PIN_LIGHT, LIGHT_DRAWN} = require('./capture');
const OUT = path.join(__dirname, 'reference', 'state_driver.js');

const RUNTIME = String.raw`
  const R = '.sh-phone .oli';
  const FILL4 = ${JSON.stringify(FILL4)}, FILL9 = ${JSON.stringify(FILL9)};
  // capture.js's own: the light drawn at a fixed time of its clock (the golden's lightTime), and what was drawn
  const PIN_LIGHT = ${PIN_LIGHT.toString()};
  const LIGHT_DRAWN = ${LIGHT_DRAWN.toString()};
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const frames = n => new Promise(r => { const f = k => k ? requestAnimationFrame(() => f(k - 1)) : r(); f(n); });
  let current = 0;
  // the shell's tool strip, menus and notes are not the app: hide them and give the phone the whole view
  function hideShell() {
    if (document.getElementById('offload-referans')) return;
    const s = document.createElement('style'); s.id = 'offload-referans';
    s.textContent = '.sh-ctl,.sh-menu,.sh-notes{display:none!important}.sh{inset:0!important;gap:0!important}'
      + '.sh-phone{width:100vw!important;height:100vh!important;height:100dvh!important;border-radius:0!important;box-shadow:none!important;transform:none!important;margin:0!important}';
    document.head.appendChild(s);
  }
  // capture.js's driver, run inside the page (page.evaluate → direct calls, page.clock.runFor → real waits)
  function driver(tok) {
    const live = () => { if (tok !== current) throw new Error('superseded by a later __offloadSetState'); };
    const $ = s => document.querySelector(s);
    const A = {
      run: async ms => { live(); await sleep(Math.round(ms)); live(); },
      js: (fn, arg) => fn(arg),
      click: sel => { const e = $(R + ' ' + sel); if (!e) throw new Error('no ' + sel); e.click(); },
      shell: sel => $('.sh-ctl ' + sel).click(),
      key: k => { const t = document.activeElement || document.body; t.dispatchEvent(new KeyboardEvent('keydown', {key: k, bubbles: true, cancelable: true})); },
      load: async l => { A.shell('[data-load=' + l + ']'); await A.run(600); },
      scrollTo: async (sel, top = 220) => { const e = $(R + ' ' + sel), h = $('.oli .o-home'); h.scrollTo(0, h.scrollTop + e.getBoundingClientRect().top - h.getBoundingClientRect().top - top); await A.run(300); },
      scroll: async y => { $('.oli .o-home').scrollTo(0, y); await A.run(300); },
      menu: async (words, i) => { const ps = [...document.querySelectorAll('.oli .o-pop .o-menu-part, .oli .o-stage-ask .o-menu-part')]; const p = ps.find(x => x.textContent.trim().startsWith(words)) || ps[i]; if (!p) throw new Error('no menu part ' + words); p.click(); await A.run(900); return p.textContent.trim(); },
      phase: async (p, max = 20000) => { for (let t = 0; t < max; t += 100) { if (window.oli.state.phase === p) return; await A.run(100); } throw new Error('phase ' + p + ' not reached'); },
      idle: async (max = 30000) => { for (let t = 0; t < max; t += 100) { if (!window.oli.state.busy && window.oli.state.scene === 'home') return; await A.run(100); } throw new Error('not idle'); },
      aid: async () => { window.oli.aid(); },
      deadlines: async (n, span) => { window.oli._deadlines(n, span); await A.run(600); },
      add: async (g, ts) => { window.oli._add(g, ts); await A.run(600); },
      strip: async i => { $('.oli .o-dl-view')._sc.go(i === 'end' ? 99 : i); await A.run(1200); },
      pop: async sel => { A.click(sel); await A.run(1600); },
      live
    };
    return A;
  }
  window.__offloadStates = Object.keys(STATES);
  // put the prototype into manifest state id (design/reference/manifest.json); resolves once it has settled
  window.__offloadSetState = async id => {
    const def = STATES[id]; if (!def) throw new Error('unknown state ' + id);
    const tok = ++current, A = driver(tok);
    hideShell();
    if (performance.now() < 600) await sleep(600 - performance.now()); // lib.js openPage: 600 ms after load
    { let s = 0x2545F491; Math.random = () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; }; }
    window.oli.setQuality(2);
    // capture.js fresh(): a new page on the load; here the same load button resets the app to that load
    await A.load(def.load); await A.run(400);
    await def.steps(A);
    if (!PIN_LIGHT(def.lightTime)) throw new Error('no light uniforms seam');
    await A.run(200);
    await frames(2); A.live();
    // the placing tour scrolls the home smoothly between timed steps; under capture's fake clock those smooth scrolls
    // were cut short, so the golden's scroll is not what real time gives: pin the home to the golden's scroll
    const home = document.querySelector('.oli .o-home'); let scrollPinned = false;
    if (def.scroll != null && window.oli.state.scene === 'home' && Math.abs(home.scrollTop - def.scroll) > 1) { home.scrollTo({top: def.scroll, behavior: 'instant'}); scrollPinned = true; await frames(2); }
    // the goldens were taken in standards mode (lib.js wraps the build in <!doctype html>); the build file itself has no
    // doctype, so loaded as a plain file it renders in quirks mode (line boxes differ by a few pt): report it
    const quirks = document.compatMode !== 'CSS1Compat';
    if (quirks) console.warn('offload state driver: the page is in quirks mode; load it as "<!doctype html>" + the file (lib.js wrap) to match the goldens');
    const light = LIGHT_DRAWN();
    return {id, scene: window.oli.state.scene, pop: window.oli.root.dataset.pop || null, phase: window.oli.state.phase, quirks, scrollPinned, lightTime: def.lightTime, light};
  };`;

function build() {
  const mf = JSON.parse(fs.readFileSync(path.join(__dirname, 'reference', 'manifest.json'), 'utf8')).states;
  const states = Object.entries(STATES).map(([id, d]) => `    ${JSON.stringify(id)}: {load: ${JSON.stringify(d.load)}, scroll: ${mf[id] ? mf[id].data.scroll : 'null'}, lightTime: ${mf[id] && mf[id].lightTime != null ? mf[id].lightTime : 'null'}, steps: ${d.steps.toString()}}`).join(',\n');
  return `/* Generated by design/build_driver.js from design/capture.js. Do not edit: change capture.js, rebuild.
   The native Referans web view evaluates this after loading prototype_v13.html, then calls
   window.__offloadSetState(<manifest id>) (a promise; resolves with {id, scene, pop, phase, quirks, scrollPinned, lightTime, light} when settled).
   The light is drawn at the golden's light time (lightTime, s of the light's clock; uT = lightTime × 1.12 + 14), as capture.js did.
   Load the page in standards mode, as design/lib.js wrap() does (the goldens' mode): "<!doctype html>" before the file.
   The shell's tool strip is hidden, so only the phone area shows, at the whole size of the view (390 × 780). */
(() => {
  if (window.__offloadSetState) return;
  const STATES = {
${states}
  };
${RUNTIME}
})();
`;
}
const text = build();
if (process.argv.includes('--check')) {
  const ok = fs.existsSync(OUT) && fs.readFileSync(OUT, 'utf8') === text;
  console.log(ok ? 'state_driver.js is current' : 'out of date: design/reference/state_driver.js');
  process.exit(ok ? 0 : 1);
}
fs.writeFileSync(OUT, text);
console.log('wrote design/reference/state_driver.js (' + Object.keys(STATES).length + ' states)');
