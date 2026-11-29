#!/usr/bin/env node
/* Checks design/reference/state_driver.js the way the native Referans web view uses it: the prototype loaded as a
   page in a 390 × 780 view, in standards mode as lib.js wraps it (no fake clock, no seeded page), the driver evaluated after load, then
   __offloadSetState(id) for every manifest id in turn, in the same page. After each, the page must show what the
   manifest recorded for that golden (light time and uT, scene, pop, stage phase, open group / work, day line, strip position, the forms
   of the things on the home, scroll within 2 pt) and the phone area must fill the view with the tool strip hidden.
     NODE_PATH=$(npm root -g) node design/test_state_driver.js [id…] */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');
const REF = path.join(__dirname, 'reference');
const manifest = JSON.parse(fs.readFileSync(path.join(REF, 'manifest.json'), 'utf8'));
const {wrap} = require('./lib');
const DRIVER = fs.readFileSync(path.join(REF, 'state_driver.js'), 'utf8');

const SEEN = () => { const root = document.querySelector('.sh-phone .oli'), RB = root.getBoundingClientRect(), things = {};
  root.querySelectorAll('.o-flow [data-form]').forEach(e => { things[e.dataset.k] = e.dataset.form; });
  const ctl = document.querySelector('.sh-ctl');
  return {rect: [RB.x, RB.y, RB.width, RB.height], ctlShown: !!(ctl && ctl.getBoundingClientRect().height), scene: root.dataset.scene, pop: root.dataset.pop || null,
    phase: window.oli.state.phase, stateScene: window.oli.state.scene, scroll: root.querySelector('.o-home').scrollTop, things,
    openGroups: [...root.querySelectorAll('.o-stack.is-open')].map(e => e.dataset.k), openWork: [...root.querySelectorAll('.o-work.is-open')].map(e => e.dataset.k),
    dayOpen: !!root.querySelector('.o-day.is-open'), dlPos: (root.querySelector('.o-dl-view') || {})._sc ? root.querySelector('.o-dl-view')._sc.pos : null}; };

(async () => {
  const want = process.argv.slice(2), ids = Object.keys(manifest.states).sort().filter(i => !want.length || want.includes(i));
  const browser = await chromium.launch();
  const ctx = await browser.newContext({viewport: {width: 390, height: 780}, deviceScaleFactor: 1});
  const page = await ctx.newPage(), errors = [];
  page.on('pageerror', e => errors.push(e.message));
  // as the native web view must load it: the build in standards mode (lib.js wrap), base URL its folder
  await page.goto('file://' + path.join(REF, 'prototype_v13.html'), {waitUntil: 'load'}); // a file URL as base
  await page.setContent(wrap(fs.readFileSync(path.join(REF, 'prototype_v13.html'), 'utf8')), {waitUntil: 'load'});
  await page.evaluate(DRIVER);
  const listed = await page.evaluate(() => window.__offloadStates);
  const fails = [];
  if (JSON.stringify([...listed].sort()) !== JSON.stringify(Object.keys(manifest.states).sort())) fails.push('driver ids ≠ manifest ids');
  for (const id of ids) {
    const t0 = Date.now();
    let r, err = null;
    try { r = await page.evaluate(id => window.__offloadSetState(id), id); } catch (e) { err = e.message.split('\n')[0]; }
    const s = await page.evaluate(SEEN), d = manifest.states[id].data, bad = [];
    if (err) bad.push('threw ' + err); else if (r.quirks) bad.push('quirks mode');
    if (s.rect.some((v, i) => Math.abs(v - [0, 0, 390, 780][i]) > .5)) bad.push('phone area ' + s.rect.join(','));
    if (s.ctlShown) bad.push('tool strip visible');
    for (const k of ['scene', 'pop', 'dayOpen', 'dlPos']) if (JSON.stringify(s[k]) !== JSON.stringify(d[k])) bad.push(`${k} ${JSON.stringify(s[k])} ≠ ${JSON.stringify(d[k])}`);
    if (s.phase !== d.state.phase) bad.push(`phase ${s.phase} ≠ ${d.state.phase}`);
    for (const k of ['openGroups', 'openWork']) if (JSON.stringify(s[k]) !== JSON.stringify(d[k])) bad.push(`${k} ${JSON.stringify(s[k])} ≠ ${JSON.stringify(d[k])}`);
    const lt = manifest.states[id].lightTime;
    if (!err && (lt == null || !r.light || r.lightTime !== lt || r.light.time !== lt || r.light.uT !== manifest.states[id].light.uT)) bad.push(`light time ${r.light && r.light.time} (uT ${r.light && r.light.uT}) ≠ golden ${lt}`);
    if (Math.abs(s.scroll - d.scroll) > 2) bad.push(`scroll ${s.scroll} ≠ ${d.scroll}`);
    const sorted = o => JSON.stringify(Object.keys(o).sort().map(k => [k, o[k]]));
    if (sorted(s.things) !== sorted(d.things)) bad.push(`things ${JSON.stringify(s.things)} ≠ ${JSON.stringify(d.things)}`);
    console.log((bad.length ? 'FAIL ' : 'ok   ') + id.padEnd(20) + ` ${((Date.now() - t0) / 1000).toFixed(1)} s` + (r && r.scrollPinned ? ' (scroll pinned to the golden)' : '') + (bad.length ? '  ' + bad.join('; ') : ''));
    if (bad.length) fails.push(id);
  }
  await browser.close();
  if (errors.length) console.log('page errors: ' + [...new Set(errors)].join(' | '));
  console.log(fails.length ? `\n${fails.length} failed: ${fails.join(', ')}` : `\nall ${ids.length} states reached`);
  process.exit(fails.length ? 1 : 0);
})();
