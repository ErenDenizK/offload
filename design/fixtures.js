#!/usr/bin/env node
/* The prototype's fake day as data for the native Gallery, in OffloadCore's persisted state format.
     NODE_PATH=$(npm root -g) node design/fixtures.js            writes design/fixtures/*.json
     NODE_PATH=$(npm root -g) node design/fixtures.js --check    exits 1 if a written file is out of date
   Source: the prototype's own data and model (core.js "fake data" and "the model" sections of
   design/reference/prototype_v13.html), evaluated in a sandbox, so nothing here is retyped. The states and their steps
   are capture.js's (the manifest ids); the few test seams they call (_deadlines, _add, closeShare) are taken from the
   build's text too. Writes:
     day_light.json, day_full.json, day_empty.json   OffloadState v1 (OffloadCore Model.swift) per load
     clock.json      the "now" every fixture and golden assumes
     states.json     per manifest id: the fixture, the core ops that turn it into that state's data, the view state
     display.json    what the prototype shows that the core does not hold (the bot's lines, "since", picks, …)
     prototype.json  what the prototype's own model says per fixture and state (counts the Swift test checks)
   No browser runs (capture.js is only read; it loads Playwright, so run with NODE_PATH=$(npm root -g)). Deterministic. Fake data only: every title is the prototype's invented student. */
const fs = require('fs'), path = require('path'), vm = require('vm');
const HERE = __dirname, OUT = path.join(HERE, 'fixtures');
const BUILD = path.join(HERE, 'reference', 'prototype_v13.html');
const html = fs.readFileSync(BUILD, 'utf8');
const CORE = html.match(/<script>\/\* core\.js \*\/\n([\s\S]*?)\n<\/script>/)[1];
const manifest = JSON.parse(fs.readFileSync(path.join(HERE, 'reference', 'manifest.json'), 'utf8'));
const {STATES, FILL4, FILL9} = require('./capture');

/* ---------- 1. the prototype's data and model, in a sandbox ---------- */
const cut = (a, b) => { const i = CORE.indexOf(a), j = CORE.indexOf(b, i); if (i < 0 || j < 0) throw new Error('build changed: ' + a); return CORE.slice(i, j); };
const DATA_SRC = cut('  const esc = ', '  /* =====================================================================\n     theme registry');
const method = name => { const m = CORE.match(new RegExp('\\n\\s*' + name + '\\(([^)]*)\\) \\{([^\\n]*)\\n')); if (!m) throw new Error('no ' + name); return `function ${name}(S, ${m[1]}) {${m[2].replace(/;?\s*render\(\);\s*return api;\s*\}\s*,?\s*$/, '; }')}`; };
const CLOSE_SRC = (CORE.match(/\n(\s*function closeShare\(t\) \{[\s\S]*?\n\s*\})\n/) || [])[1];
if (!CLOSE_SRC) throw new Error('no closeShare');
// the pop's words and menus (core.js "the pop"): what the bot says about an entry and the choices it offers
const FIRST_FREE = (CORE.match(/\n(\s*const firstFree = [^\n]*)\n/) || [])[1];
const TALK_MENU = cut('    function talkOf(e) {', '    // the bot\'s line: words arrive');
if (!FIRST_FREE) throw new Error('no firstFree');
const P = vm.runInNewContext(`(function () { const OLI = {}; const window = {OLI}; const matchMedia = () => ({matches: false});\n${DATA_SRC}\n${CLOSE_SRC}\n${method('_deadlines')}\n${method('_add')}\n
  const popOf = shape => { const S = {shape};\n${FIRST_FREE}\n${TALK_MENU}\n return {talkOf, menuFor}; };
  return {things, shapeOf, model, PAST, NOW, TODAY_LABEL, NEW, num, cap, AREAS, AREA_OF, isUndated, closeShare, _deadlines, _add, DAYS, popOf}; })()`, {JSON, Math, Object, Array, String, Number, Map, Set}, {filename: 'prototype core.js (data + model)'});

/* ---------- 2. the clock ---------- */
const [, DATE, CLOCK] = manifest.clock.match(/(\d{4}-\d{2}-\d{2}) (\d\d:\d\d)/);
if (CLOCK !== P.NOW) throw new Error(`manifest clock ${CLOCK} ≠ prototype NOW ${P.NOW}`);
const ord = s => { const [y, m, d] = s.split('-').map(Number); return Date.UTC(y, m - 1, d) / 864e5; };
const iso = n => new Date(n * 864e5).toISOString().slice(0, 10);
const T0 = ord(DATE), day = d => iso(T0 + d);
const WD = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'], wd = d => WD[new Date((T0 + d) * 864e5).getUTCDay()];
if (P.TODAY_LABEL.split(',')[0] !== P.DAYS[0] || wd(0) !== 'sat') throw new Error('the prototype\'s day 0 is not ' + DATE);

/* ---------- 3. prototype thing → core Thing ---------- */
const AREA = {okul: 'school', resmi: 'official', ev: 'home', is: 'work', kendim: 'myself', sosyal: 'social'};
const SLOT_AREA = Object.fromEntries(Object.entries(P.AREAS).map(([k, v]) => [v.c, AREA[k]]));
// past items carry only a colour; two colours are no area's slot (core.js's older palette): see docs/native_parity.md §9
const PAST_COLOUR_AREA = Object.assign({sage: 'school', peach: 'myself'}, SLOT_AREA);
const HHMM = /^\d\d:\d\d$/;
const clean = o => JSON.parse(JSON.stringify(o)); // drops undefined: the core decodes absent optionals as nil
const isStepsWork = t => t.kind === 'work' && t.steps.length > 0;

// the model's entries, flat (stacks opened, a pinned work's share beside it)
const entries = m => { const all = []; const walk = e => { all.push(e); if (e.items) e.items.forEach(walk); if (e.share) all.push(e.share); }; m.today.forEach(walk); return all; };
// the prototype's pick (t.pick): an undated thing the bot keeps quietly in today, as its own row, only on a light day;
// on a full day (model(): dense) it stays in Bekleyenler. Exactly the things model() shows as such get pickedFor today.
const quietPicks = (list, shape) => entries(P.model(list, shape)).filter(e => e.as === 'quiet' && P.isUndated(e.t)).map(e => e.t.id);

function coreThing(t, picks = []) {
  const o = {id: t.id, title: t.t, area: t.area ? AREA[t.area] : 'myself', group: t.group || undefined, kind: 'thing',
    state: t.state === 'open' ? 'open' : t.state, when: {none: {}}};
  if (t.plan != null && !t.spread) o.pickedFor = day(t.plan);
  else if (picks.includes(t.id)) o.pickedFor = day(0);
  if (t.due) o.deadline = {day: day(t.due.d), time: HHMM.test(t.due.at) ? t.due.at : undefined};
  if (t.info && t.info.what) o.note = t.info.what;
  if (isStepsWork(t)) {
    // steps done before today become one closed share the day before (the prototype keeps only per-step flags)
    const k = t.steps.filter(s => s.done).length, n = t.steps.length, shares = [];
    if (k) shares.push({day: day(-1), amount: k, done: k, status: 'closed'});
    if (t.plan != null && n - k > 0) shares.push({day: day(t.plan), amount: n - k, done: 0, status: 'open'});
    o.work = {unit: 'steps', total: n, stepNames: t.steps.map(s => s.t), shares};
  }
  if (t.spread) {
    const sp = t.spread, shares = [];
    if (sp.done) shares.push({day: day(-1), amount: sp.done, done: sp.done, status: 'closed'});
    Object.keys(sp.plan).map(Number).sort((a, b) => a - b).forEach(d => { if (sp.plan[d] > 0) shares.push({day: day(d), amount: sp.plan[d], done: 0, status: 'open'}); });
    const planned = shares.filter(s => s.status === 'open').reduce((n, s) => n + s.amount, 0);
    if (planned !== sp.total - sp.done) throw new Error(`${t.id}: plan ${planned} ≠ total − done ${sp.total - sp.done}`);
    o.work = {unit: 'hours', total: sp.total, stepNames: t.steps.map(s => s.t), shares};
  }
  if (t.state !== 'open') o.closedOn = day(0);
  return clean(o);
}
function fixed(shape) {
  const out = [];
  for (const d of Object.keys(shape).map(Number).sort((a, b) => a - b))
    for (const e of shape[d]) {
      const [h, m] = e.h.split(':').map(Number), [h2, m2] = e.end.split(':').map(Number);
      // a fixed entry has no area in the prototype; the core needs one: its default (see §9)
      out.push({id: `fx-${d}-${e.h.replace(':', '')}`, title: e.t, area: 'myself', kind: 'fixed', state: 'open', when: {time: {_0: day(d), _1: e.h}}, minutes: h2 * 60 + m2 - h * 60 - m});
    }
  return out;
}
function past() {
  const out = [];
  P.PAST.forEach((wk, wi) => {
    const [a, b] = wk.range.match(/(\d+)–(\d+)/).slice(1).map(Number), month = DATE.slice(0, 8);
    wk.days.forEach(dd => {
      const name = dd.d === 'Dün' ? P.DAYS[((-1 % 7) + 7) % 7] : dd.d;
      let date = null;
      for (let n = a; n <= b; n++) { const o = ord(month + String(n).padStart(2, '0')) - T0; if (P.DAYS[((o % 7) + 7) % 7] === name && o < 0) date = day(o); }
      if (!date) throw new Error('past day ' + dd.d + ' not in ' + wk.range);
      dd.items.forEach(([title, c, dropped], i) => out.push({id: `past-${date}-${i}`, title, area: PAST_COLOUR_AREA[c], kind: 'thing', state: dropped ? 'dropped' : 'done', when: {none: {}}, closedOn: date}));
    });
  });
  return out;
}
const stateOf = (list, shape, withPast = true) => { const picks = quietPicks(list, shape); return {version: 2, things: list.map(t => coreThing(t, picks)).concat(fixed(shape), withPast ? past() : []), nextNumber: 1, appliedUtterances: []}; };

/* ---------- 4. what the prototype's model says ---------- */
const NUM = Object.fromEntries(Array.from({length: 50}, (_, n) => [P.num(n), n]));
function says(list, shape) {
  const m = P.model(list, shape);
  const mine = /^Bugün (.+) şey sende\.$/.test(m.sentence) ? NUM[m.sentence.match(/^Bugün (.+) şey sende\.$/)[1]] : 0;
  const held = /şey daha bende/.test(m.sub) ? NUM[m.sub.match(/^(.+) şey daha bende\.$/)[1].toLocaleLowerCase('tr')] : 0;
  const all = entries(m), wait = (m.today.find(e => e.kind === 'wait') || {items: []}).items.map(x => x.t);
  const sp = list.find(t => t.spread && t.pin);
  return {sentence: m.sentence, sub: m.sub, thingsToday: mine, heldElsewhere: held, dense: m.dense,
    groups: m.today.filter(e => e.kind === 'group').map(e => ({name: e.name, ids: e.items.map(x => x.t.id)})),
    deadlines: m.dls.map(t => t.id), deadlineItems: m.dls.map(t => day(t.due.d) + ' ' + t.t).sort(), passed: all.filter(e => e.as === 'passed' && e.t.state === 'open').map(e => e.t.id),
    undated: list.filter(t => t.state === 'open' && P.isUndated(t)).map(t => t.id), undatedTitles: list.filter(t => t.state === 'open' && P.isUndated(t)).map(t => t.t), picked: list.filter(t => t.state === 'open' && P.isUndated(t) && t.pick).map(t => t.id),
    quietPicks: all.filter(e => e.as === 'quiet' && P.isUndated(e.t) && e.t.state === 'open').map(e => e.t.id),
    waitingStack: wait.map(t => t.id), waitingTitles: wait.map(t => t.t),
    work: sp ? {id: sp.id, total: sp.spread.total, done: sp.spread.done, today: sp.spread.plan[0] || 0, plan: Object.fromEntries(Object.entries(sp.spread.plan).filter(([, v]) => v > 0).map(([d, v]) => [day(+d), v]))} : null,
    fixedPerDay: Object.fromEntries(Object.entries(shape).map(([d, es]) => [day(+d), es.length]))};
}

// the pop of every entry the home shows (rows, shares, strip dues, later days, waiting), as the prototype opens it: its
// menu (labels and ids, sub-menus nested) and its words [facts, request]. A pinned work with a share today opens the share.
const menuTree = items => items.map(it => Object.assign({id: it.id, label: it.label}, it.next ? {next: menuTree(it.next)} : {}));
const popEntry = (m, key, list) => {
  let e = m.byKey.get(key);
  if (key.startsWith('dl:')) { const id = key.slice(3), t = list.find(x => x.id === id); const home = [...m.byKey.values()].find(x => x.t && x.t.id === id && x.type === 'thing' && x.as !== 'due'); if (t) e = home || {type: 'thing', key, t, as: 'due'}; }
  return e && e.type === 'pin' && e.share ? e.share : e;
};
const popSays = (e, shape) => { const {talkOf, menuFor} = P.popOf(shape); return {thing: e.t.id, as: e.as, menu: menuTree(menuFor(e)), talk: talkOf(e)}; };
function pops(list, shape) {
  const m = P.model(list, shape), out = {};
  for (const [key, e] of m.byKey) if ((e.type === 'thing' || e.type === 'pin') && !(e.type === 'pin' && e.share)) out[key] = popSays(e, shape);
  return out;
}

/* ---------- 5. manifest states → ops + view state ---------- */
const FIXTURE = {light: 'day_light', packed: 'day_full'};
// the driver calls in a steps function, in order: A.name(args), with the args' parentheses and quotes balanced
function calls(src) {
  const out = [], re = /A\.(\w+)\(/g; let m;
  while ((m = re.exec(src))) {
    let i = re.lastIndex, depth = 1, quote = null;
    for (; i < src.length && depth; i++) { const c = src[i]; if (quote) { if (c === quote) quote = null; } else if (`'"\``.includes(c)) quote = c; else if (c === '(') depth++; else if (c === ')') depth--; }
    out.push([m[1], src.slice(re.lastIndex, i - 1)]); re.lastIndex = i;
  }
  return out;
}
const keyId = k => k.replace(/^(share|pin|dl):/, '').replace(/#.*$/, '');
function stateSpec(id) {
  const def = STATES[id];
  // unroll the one loop the steps use (home.closedDay: a mark per key) so every step reads as one call
  const src = def.steps.toString().replace(/for \(const k of \[([^\]]*)\]\) \{ (await A\.click\(`\[data-k="\$\{k\}"\] ([^`]*)`\);[^{}]*)\}/g,
    (_, ks, body, rest) => ks.split(',').map(k => `await A.click('[data-k="${k.trim().slice(1, -1)}"] ${rest}');`).join(' ')),
        data = manifest.states[id].data, load = def.load;
  const list = P.things(load), shape = P.shapeOf(load), S = {things: list}, ops = [], notes = [];
  const byId = i => list.find(t => t.id === i);
  const before = new Map(list.map(t => [t.id, JSON.stringify(t.due)]));
  let popTarget = null; const menuPath = [], scrollTo = [];
  // the steps, in order, read from capture.js's own source
  for (const [fn, args] of calls(src)) {
    const q = (args.match(/^\s*(['"`])(.*?)\1/) || [])[2];
    if (fn === 'add') { const fill = /FILL9/.test(args) ? FILL9 : FILL4, g = q; P._add(S, g, fill); fill.forEach(t => ops.push({op: 'add', title: t, area: 'home', group: g, day: day(0)})); }
    else if (fn === 'deadlines') { const [n, span] = args.split(',').map(Number); P._deadlines(S, n, span === undefined || isNaN(span) ? undefined : span); }
    else if (fn === 'scrollTo') scrollTo.push({key: (q.match(/data-k="([^"]+)"/) || [])[1], top: +(args.split(',')[1] || 220)});
    else if (fn === 'scroll') scrollTo.push({y: +args});
    else if (fn === 'strip') {}
    else if (fn === 'pop') popTarget = (q.match(/data-k="([^"]+)"/) || [null, q])[1];
    else if (fn === 'menu') { menuPath.push(q); if (q === 'Bırak' && popTarget) { const t = byId(keyId(popTarget)); t.state = 'dropped'; ops.push({op: 'drop', id: t.id}); } }
    else if (fn === 'click') {
      const k = (q.match(/data-k="([^"]+)"\] \.o-mark$/) || [])[1];
      if (k) { const t = byId(keyId(k)); if (k.startsWith('share:')) P.closeShare(t); else t.state = 'done'; ops.push({op: 'close', id: t.id}); }
    }
  }
  // the deadlines seam rewrote dues: the same change as core edits
  for (const t of list.filter(x => before.has(x.id))) { const was = before.get(t.id), now = JSON.stringify(t.due); if (was !== now) ops.push(t.due ? clean({op: 'edit', id: t.id, deadline: day(t.due.d), deadline_time: HHMM.test(t.due.at) ? t.due.at : undefined}) : {op: 'edit', id: t.id, deadline: null}); }
  // the stage's placing turn: the first scripted turn ("dump") creates the five NEW things
  let approx = null;
  if (/stage\.(placing|placed)/.test(id)) {
    for (const k of Object.keys(P.NEW)) { const t = P.NEW[k](); list.push(t); ops.push(clean({op: 'add', title: t.t, area: AREA[t.area], group: t.group || undefined, day: t.plan != null ? day(t.plan) : undefined, deadline: t.due ? day(t.due.d) : undefined, deadline_time: t.due ? t.due.at : undefined, note: t.info.what})); }
    approx = 'the dump turn adds the five NEW things; the ask phase\'s answer (choice 3) is not modelled here: check on Referans';
  }
  return {spec: clean({fixture: FIXTURE[load], ops, view: {scene: data.state.scene, pop: data.pop, popTarget: popTarget || undefined, menuPath: menuPath.length ? menuPath : undefined,
      openGroups: data.openGroups, openWork: data.openWork, dayOpen: data.dayOpen, stripPos: data.dlPos, scroll: data.scroll, scrollTo: scrollTo.length ? scrollTo : undefined,
      stagePhase: data.state.phase, bot: data.state.bot, busy: data.state.busy, turn: data.state.turn, quality: 2},
    note: manifest.states[id].note || undefined, approx: approx || undefined}), says: Object.assign(says(list, shape), popTarget && data.pop === 'thing' ? {pop: popSays(popEntry(P.model(list, shape), popTarget, list), shape)} : {})};
}

/* ---------- 6. display-only strings (what the core does not hold) ---------- */
function display(load) {
  const o = {};
  for (const t of P.things(load)) o[t.id] = clean({kind: t.kind, colour: t.c, why: t.info.why, when: t.info.when, line: t.line || undefined, since: t.since || undefined, pick: t.pick || undefined,
    dueWord: t.due && !HHMM.test(t.due.at) ? t.due.at : undefined, pinned: t.pin || undefined, steps: t.steps.length ? t.steps.map(s => ({title: s.t, done: s.done})) : undefined});
  return o;
}

/* ---------- 7. write ---------- */
const sortKeys = o => Array.isArray(o) ? o.map(sortKeys) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map(k => [k, sortKeys(o[k])])) : o;
const files = {}, put = (n, o) => { files[n] = JSON.stringify(sortKeys(o), null, 1) + '\n'; };
const lightShape = P.shapeOf('light');
put('day_light.json', stateOf(P.things('light'), lightShape));
put('day_full.json', stateOf(P.things('packed'), P.shapeOf('packed')));
put('day_empty.json', stateOf([], lightShape, false));
put('clock.json', {note: 'The "now" of every fixture and golden: the prototype\'s NOW and TODAY_LABEL, the capture\'s fake clock (design/capture.js, lib.js). Load it as OffloadCore Now(day:time:).',
  day: DATE, time: P.NOW, weekday: wd(0), label: P.TODAY_LABEL, timeZone: 'Europe/Istanbul', fakeClock: `${DATE}T${P.NOW}:00, paused one second later`, lightQuality: 2});
const states = {}, statesSays = {};
for (const id of Object.keys(manifest.states).sort()) { if (!STATES[id]) throw new Error('manifest id not in capture.js: ' + id); const r = stateSpec(id); states[id] = r.spec; statesSays[id] = r.says; }
put('states.json', {note: 'Per manifest id: the fixture, the OffloadCore ops (operations.schema.json) that turn it into the data of that golden (apply with Reducer.reduce at clock.json\'s now), and the view state the golden shows. popTarget, openGroups, openWork and scrollTo.key are the prototype\'s data-k keys (share:<id>, pin:<id>, dl:<id>, stack:g:<group>); scroll is the prototype\'s scrollTop in pt; stripPos the strip\'s shared position (card index).',
  states});
put('display.json', {note: 'What the prototype shows that OffloadCore does not hold, per thing id (light / packed): the bot\'s words (why, when, line), "since", the day pick of an undated thing, a deadline written as a word, the pinned flag, per-step done flags, the legacy colour. Gallery data, not localised.',
  light: display('light'), packed: display('packed')});
put('prototype.json', {note: 'What the prototype\'s own model() says (counts the Swift test checks the core against). thingsToday is the header\'s "Bugün N şey sende". pops: per fixture and entry key, the pop the prototype opens (menuFor: labels, ids, sub-menus; talkOf: [facts, request]); states[id].pop: the same for a golden\'s open pop.',
  past: {days: P.PAST.reduce((n, w) => n + w.days.length, 0), items: P.PAST.reduce((n, w) => n + w.days.reduce((k, d) => k + d.items.length, 0), 0), dropped: P.PAST.reduce((n, w) => n + w.days.reduce((k, d) => k + d.items.filter(x => x[2]).length, 0), 0)},
  fixtures: {day_light: says(P.things('light'), lightShape), day_full: says(P.things('packed'), P.shapeOf('packed')), day_empty: says([], lightShape)}, states: statesSays,
  pops: {day_light: pops(P.things('light'), lightShape), day_full: pops(P.things('packed'), P.shapeOf('packed'))}});

fs.mkdirSync(OUT, {recursive: true});
const stale = [];
for (const [n, s] of Object.entries(files)) {
  const p = path.join(OUT, n);
  if (process.argv.includes('--check')) { if (!fs.existsSync(p) || fs.readFileSync(p, 'utf8') !== s) stale.push(n); }
  else { fs.writeFileSync(p, s); console.log('wrote design/fixtures/' + n); }
}
if (stale.length) { console.log('out of date: ' + stale.join(', ')); process.exit(1); }
if (process.argv.includes('--check')) console.log('fixtures are current');
