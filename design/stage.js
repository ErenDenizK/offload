#!/usr/bin/env node
/* The stage as data for the native Gallery and StageView: design/fixtures/stage.json, one entry per `stage.*` manifest id.
     NODE_PATH=$(npm root -g) node design/stage.js            writes design/fixtures/stage.json
     NODE_PATH=$(npm root -g) node design/stage.js --check    exits 1 if the file is out of date
     NODE_PATH=$(npm root -g) node design/stage.js --verify   the same states on the page: the DOM's text and counts equal the file
   Two sources, nothing retyped:
     content   the prototype's own data and code, evaluated in a sandbox (core.js "fake data" and "the model", plus the
               stage's understand / whereLabel / summaryOf / applyTo / pastTense functions, cut from the build's text):
               the dictation (SCRIPTS), the meaning blocks (RULES, blocksOf) with the colour each draws and the area of the
               thing it makes, the heard rows with their place label, the bot's line, the ask, the exchanges.
     moment    what the page shows at each golden's instant (capture.js's own steps on its fake clock): how many words of the
               dictation have arrived, which blocks are caught, how many characters are typed. These are timings, not data;
               the page is the only place that knows them. Every other field of the page's DOM is compared with the content
               while writing, and the whole DOM again by --verify.
   Deterministic: seeded Math.random, fake clock, sorted keys. Fake data only (the prototype's invented student). */
const fs = require('fs'), path = require('path'), vm = require('vm');
const HERE = __dirname, OUT = path.join(HERE, 'fixtures', 'stage.json');
const BUILD = path.join(HERE, 'reference', 'prototype_v13.html');
const html = fs.readFileSync(BUILD, 'utf8');
const CORE = html.match(/<script>\/\* core\.js \*\/\n([\s\S]*?)\n<\/script>/)[1];
const manifest = JSON.parse(fs.readFileSync(path.join(HERE, 'reference', 'manifest.json'), 'utf8'));
const IDS = Object.keys(manifest.states).filter(k => k.startsWith('stage.')).sort();

/* ---------- 1. content: the prototype's data and the stage's own functions, in a sandbox ---------- */
const cut = (a, b) => { const i = CORE.indexOf(a), j = CORE.indexOf(b, i); if (i < 0 || j < 0) throw new Error('build changed: ' + a); return CORE.slice(i, j); };
const DATA_SRC = cut('  const esc = ', '  /* =====================================================================\n     theme registry');
const APPLY_SRC = cut('    function applyTo(list, op, real) {', '    function waitScroll(');
const UNDERSTAND_SRC = cut('    function understand(text) {', '    async function finish() {');
const PAST_SRC = cut('    const pastTense = ', '\n\n');
const LYRIC_STEPS_SRC = (CORE.match(/String\((\[[^\]]*\])\[ls\.length - n\] \?\? ([.\d]+)\)/) || []);
if (!LYRIC_STEPS_SRC[1]) throw new Error('build changed: the lyric opacity steps');
const SB = vm.runInNewContext(`(function () { const OLI = {}; const window = {OLI}; const matchMedia = () => ({matches: false});
${DATA_SRC}
const S = {things: null, shape: null, exchanges: EXCHANGES()}, ST = {ctx: null};
const find = id => S.things.find(t => t.id === id);
${PAST_SRC}
${APPLY_SRC}
${UNDERSTAND_SRC}
return {S, ST, things, shapeOf, SCRIPTS, TURNS, RULES, blocksOf, norm, NEW, AREA_OF, AREAS, understand, whereLabel, summaryOf, pastTense, EXCHANGES, NOW,
  setLoad(load) { S.things = things(load); S.shape = shapeOf(load); }}; })()`, {JSON, Math, Object, Array, String, Number, Map, Set, RegExp}, {filename: 'prototype core.js (stage content)'});
const STEP_LIST = vm.runInNewContext(LYRIC_STEPS_SRC[1]), STEP_REST = +LYRIC_STEPS_SRC[2];
const STEPS = STEP_LIST.slice(1).concat([STEP_REST]); // distance from the newest line: 1 → .72, 2 → .5, 3 → .34, then .24
const opacityAt = distance => (STEP_LIST[distance] ?? STEP_REST);

// colour slot → the area the project gives it (the same table fixtures.js uses); sage and peach are no area's slot
const SLOT_AREA = Object.fromEntries(Object.entries(SB.AREAS).map(([k, v]) => [v.c, k]));
const COLOUR_AREA = Object.assign({sage: 'okul', peach: 'kendim'}, SLOT_AREA);
const areaOfRule = id => SB.NEW[id] ? (SB.NEW[id]().area || null) : SB.AREA_OF[id === 'close' ? 'dus' : id === 'bis' ? 'bisiklet' : id] || null;

const blocksFor = (words, rules) => SB.blocksOf(words, rules).map(b => ({a: b.a, b: b.b, rule: b.rule, colour: b.c, area: areaOfRule(b.rule)}));
const lineOf = (text, rules) => { const words = text.split(/\s+/).filter(Boolean); return {text: words.join(' '), words, blocks: blocksFor(words, rules)}; };
const sentences = text => (text.length ? text.split(/(?<=[.!?…])\s+/) : ['']);
const exchangeOf = x => { const words = x.said.split(/\s+/); return {day: x.day, at: x.at, said: x.said, words, blocks: blocksFor(words, SB.RULES.general), line: x.line, rows: x.rows.map(([title, where, c]) => ({title, where, colour: c, area: COLOUR_AREA[c] || null}))}; };

// the menu part stage.heard's step takes: capture.js's driver clicks the first part whose text starts with the words, else the one at the index
const STEP = require('./capture').STATES['stage.heard'].steps.toString().match(/A\.menu\('([^']*)', (\d+)\)/);
if (!STEP) throw new Error('build changed: the heard step\'s menu choice');
// the first scripted turn, understood and answered with that part, as finish() does
function turn() {
  SB.setLoad('packed');
  const text = SB.SCRIPTS.dump.join(' '), res = SB.understand(text);
  const choice = res.ask ? (res.ask.items.find(it => it.label.startsWith(STEP[1])) || res.ask.items[+STEP[2]]) : null;
  if (choice && choice.id.startsWith('plan:')) res.ask.t.plan = +choice.id.slice(5);
  const ask = res.ask ? {question: res.ask.q, choices: res.ask.items.map(it => Object.assign({id: it.id, label: it.label}, it.next ? {next: it.next.map(n => ({id: n.id, label: n.label}))} : {})), or: 'ya da söyle', answer: choice.id, thing: res.ask.t.id} : null;
  res.rows.forEach(r => { if (r.where == null) r.where = SB.whereLabel(res.ops.find(o => o.t === r.t)); });
  res.line = res.line || SB.summaryOf(res.ops);
  const rows = res.rows.map(r => ({id: r.t.id, title: r.title, where: r.where, colour: r.t.c, area: r.t.area || null}));
  const exchange = {day: 'Bugün', at: SB.NOW, said: text, line: SB.pastTense(res.line), rows: rows.map(r => [r.title, r.where, r.colour])};
  return {text, line: res.line, rows, ask, ops: res.ops.map(o => ({type: o.type, id: o.t ? o.t.id : o.id})), exchange};
}
const T = turn();
const WORDS = {listening: (CORE.match(/listening: '([^']+)'/) || [])[1], waitSay: (CORE.match(/say\(pastInner\.querySelector\('\.o-wait-say'\), '([^']+)'\)/) || [])[1],
  waitHint: (CORE.match(/<p class="o-wait-hint">([^<]+)<\/p>/) || [])[1]};
if (!WORDS.listening || !WORDS.waitSay || !WORDS.waitHint) throw new Error('build changed: the stage words');

/* ---------- 2. the page: capture.js's states, read from the DOM ---------- */
const SNAP = () => {
  const R = document.querySelector('.sh-phone .oli'), q = (s, r = R) => r.querySelector(s), qa = (s, r = R) => [...r.querySelectorAll(s)];
  const slot = el => ((el.style.getPropertyValue('--o-c').match(/tag-(\w+)/) || [])[1]) || null;
  const lineOfEl = l => {
    const ws = qa('.o-word', l);
    return {words: ws.map(w => w.textContent), shown: ws.filter(w => w.style.opacity !== '0').length, current: l.classList.contains('is-current'), opacity: l.style.opacity === '' ? null : +l.style.opacity,
      blocks: qa('.o-block', l).map(b => { const bw = qa('.o-word', b); return {a: ws.indexOf(bw[0]), b: ws.indexOf(bw[bw.length - 1]), colour: slot(b), caught: b.classList.contains('is-caught')}; })};
  };
  const rowsOf = r => qa('.o-heard-row', r).map(x => ({title: q('.o-heard-title', x).textContent, where: q('.o-heard-where', x).textContent, colour: slot(x), dots: qa('.o-mark-dot', x).length}));
  const lyric = q('.o-lyric'), ask = q('.o-stage-ask'), past = q('.o-stage-past-inner'), caret = !!q('.o-lyric .o-caret');
  const ex = [];
  let day = '';
  qa('.o-stage-past-inner > *').forEach(e => {
    if (e.classList.contains('o-ex-day')) day = e.textContent;
    else if (e.classList.contains('o-ex')) { const said = q('.o-ex-said', e), ws = qa('.o-word', said); ex.push({day, at: q('.o-ex-line b', e).textContent, line: q('.o-ex-line', e).textContent.slice(q('.o-ex-line b', e).textContent.length), said: said.textContent.replace(/\s+/g, ' ').trim(), words: ws.map(w => w.textContent),
      blocks: qa('.o-block', said).map(b => { const bw = qa('.o-word', b); return {a: ws.indexOf(bw[0]), b: ws.indexOf(bw[bw.length - 1]), colour: slot(b), caught: b.classList.contains('is-caught')}; }), rows: rowsOf(e)}); }
  });
  return {phase: window.oli.state.phase, scene: R.dataset.scene, mic: R.dataset.mic,
    lyric: {lines: qa('.o-lyric-line', lyric).filter(l => !l.closest('.o-stage-ask')).map(lineOfEl), gone: lyric.classList.contains('is-gone'), dim: lyric.classList.contains('is-dim'), caret},
    typed: q('.o-type-input').value, hint: {text: q('.o-listen-hint').textContent, on: getComputedStyle(q('.o-listen-hint')).opacity > 0},
    say: {text: q('.o-stage-say').textContent, on: q('.o-stage-say').classList.contains('is-on')},
    ask: {on: ask.classList.contains('is-on'), question: q('.o-say', ask).textContent, choices: qa('.o-menu-part', ask).map(b => b.textContent.trim()), or: q('.o-menu-or', ask).textContent.trim()},
    heard: rowsOf(q('.o-heard')), history: ex, wait: {say: q('.o-wait-say') ? q('.o-wait-say').textContent : '', hint: q('.o-wait-hint') ? q('.o-wait-hint').textContent : ''},
    };
};
async function snapshots(browser) {
  const C = require('./capture'), out = {};
  const one = async id => {
    const f = await C.fresh(browser, C.STATES[id].load);
    await C.STATES[id].steps(f.A); await f.A.run(200);
    out[id] = await f.page.evaluate(SNAP);
    // the history of a finished turn is not on screen: the stage the bot opens next lists it (what stage.placed shows after a tap on the bot)
    if (id === 'stage.placed') { await f.A.click('.o-bot'); await f.A.phase('wait', 6000); await f.A.run(300); out[id].probe = await f.page.evaluate(SNAP); }
    if (f.errors.length) throw new Error(id + ': page errors: ' + f.errors.join('; '));
    await f.ctx.close();
  };
  // a few pages at once: each runs on its own fake clock, so the result does not depend on the load
  const queue = IDS.slice(); await Promise.all([0, 1, 2].map(async () => { while (queue.length) await one(queue.shift()); }));
  return out;
}

/* ---------- 3. the fixture, content-first, checked against the page ---------- */
const eq = (a, b, what) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${what}\n  page:    ${JSON.stringify(a).slice(0, 400)}\n  content: ${JSON.stringify(b).slice(0, 400)}`); };
const rulesFor = id => id === 'stage.ask' ? SB.RULES.answer : SB.RULES.general;   // rulesNow(): the answer rules only while the ask phase runs; the lines were built before it
const homeExchanges = () => SB.EXCHANGES().map(exchangeOf);

function build(snaps) {
  const states = {};
  for (const id of IDS) {
    const s = snaps[id], ph = s.phase, e = {phase: ph, scene: s.scene === 'stage' ? 'stage' : 'home'};
    // the lyric: lines are the dictation (spoken: the script's lines, one per turn; typed: its sentences up to the typed length)
    const full = SB.SCRIPTS.dump;
    let want = [];
    if (s.lyric.lines.length) {
      if (ph === 'speak') want = full.slice(0, s.lyric.lines.length);
      else want = sentences(s.typed || T.text);
      if (ph !== 'speak') eq(s.typed, T.text.slice(0, s.typed.length), id + ': typed text is a prefix of the dictation');
      want = want.map(t => lineOf(t, SB.RULES.general));
      eq(s.lyric.lines.map(l => l.words), want.map(l => l.words), id + ': lyric words');
      eq(s.lyric.lines.map(l => l.blocks.map(b => [b.a, b.b, b.colour])), want.map(l => l.blocks.map(b => [b.a, b.b, b.colour])), id + ': lyric blocks');
      const n = want.length;
      eq(s.lyric.lines.map(l => l.opacity), want.map((_, i) => i === n - 1 ? null : opacityAt(n - 1 - i)), id + ': lyric opacity steps');
      e.lyric = {gone: s.lyric.gone, dim: s.lyric.dim, caret: s.lyric.caret,
        lines: want.map((l, i) => Object.assign(l, {current: i === n - 1, opacity: i === n - 1 ? 1 : opacityAt(n - 1 - i), shownWords: s.lyric.lines[i].shown, caught: s.lyric.lines[i].blocks.map(b => b.caught)}))};
      if (ph === 'type') e.typedChars = s.typed.length;
    }
    // hint and the bot's line
    if (ph === 'listen') { eq(s.hint.text, WORDS.listening, id + ': hint'); e.hint = {text: WORDS.listening, on: true}; }
    if (ph === 'wait') {
      eq([s.wait.say, s.wait.hint], [WORDS.waitSay, WORDS.waitHint], id + ': waiting words');
      e.say = {text: WORDS.waitSay}; e.hint = {text: WORDS.waitHint};
      const h = homeExchanges().slice(-6);
      eq(s.history.map(x => [x.day, x.at, x.line, x.said, x.words, x.blocks.map(b => [b.a, b.b, b.colour]), x.rows.map(r => [r.title, r.where, r.colour])]), h.map(x => [x.day, x.at, x.line, x.said, x.words, x.blocks.map(b => [b.a, b.b, b.colour]), x.rows.map(r => [r.title, r.where, r.colour])]), id + ': history');
      e.history = h;
    }
    if (ph === 'ask') {
      eq([s.ask.question, s.ask.choices, s.ask.or], [T.ask.question, T.ask.choices.map(c => c.label), T.ask.or], id + ': ask');
      e.ask = T.ask;
    }
    if (['heard', 'off'].includes(ph) && /heard|placing|placed/.test(id)) {
      if (s.heard.length) eq(s.heard.map(r => [r.title, r.where, r.colour]), T.rows.map(r => [r.title, r.where, r.colour]), id + ': heard rows');
      e.heard = {line: T.line, rows: T.rows};
      if (ph === 'heard') eq(s.say.text, T.line, id + ': the bot\'s line');
      // after the turn the exchange joins the history, in the past tense (heard() pushes it, the waiting stage lists it)
      if (ph === 'off') {
        const hx = homeExchanges().concat([exchangeOf(T.exchange)]);
        if (s.probe) eq(s.probe.history.map(x => [x.day, x.at, x.said, x.line, x.rows.map(r => [r.title, r.where, r.colour])]), hx.slice(-6).map(x => [x.day, x.at, x.said, x.line, x.rows.map(r => [r.title, r.where, r.colour])]), id + ': history after the turn');
        e.history = hx.slice(-6); e.closed = true;
      }
    }
    states[id] = e;
  }
  return {note: 'The stage per manifest id (capture.js\'s states): lyric lines with word boundaries and caught blocks (colour = the highlight\'s tag slot, area = the area of the thing the block makes), the hint, the bot\'s line, the ask, the heard rows with their place label, the exchanges shown in stage.waiting and stage.placed. lyric.lines[].shownWords / caught and typedChars are what the page had arrived at at the golden\'s instant (timings); text, blocks, rows, labels come from the prototype\'s own data and code. opacity = the lyric step: 1 newest, then [.72, .5, .34], then .24. colour is the prototype\'s tag slot (sage and peach are no area\'s slot: area is then the nearest the project maps, as in fixtures.js).',
    source: 'design/stage.js (core.js SCRIPTS, RULES, blocksOf, EXCHANGES, understand, whereLabel, summaryOf, pastTense, evaluated in a sandbox; page instant read with capture.js)',
    words: WORDS, lyricOpacitySteps: [1].concat(STEPS), dictation: {turns: SB.TURNS, scripts: SB.SCRIPTS, rules: SB.RULES}, turn: T, states};
}
const sortKeys = o => Array.isArray(o) ? o.map(sortKeys) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map(k => [k, sortKeys(o[k])])) : o;
const text = o => JSON.stringify(sortKeys(o), null, 1) + '\n';

/* ---------- 4. verify: every field of the DOM against the file ---------- */
function verify(snaps, fx) {
  const bad = [], n = {states: 0, lines: 0, words: 0, blocks: 0, rows: 0, history: 0, choices: 0};
  const chk = (ok, what) => { if (!ok) bad.push(what); };
  for (const id of IDS) {
    const s = snaps[id], e = fx.states[id]; n.states++;
    chk(s.phase === e.phase, `${id}: phase ${s.phase} ≠ ${e.phase}`);
    if (e.lyric) {
      chk(s.lyric.lines.length === e.lyric.lines.length, `${id}: lyric lines ${s.lyric.lines.length} ≠ ${e.lyric.lines.length}`);
      e.lyric.lines.forEach((l, i) => { const d = s.lyric.lines[i]; n.lines++; n.words += l.words.length; n.blocks += l.blocks.length;
        chk(JSON.stringify(d.words) === JSON.stringify(l.words), `${id}: line ${i} words`);
        chk(d.shown === l.shownWords, `${id}: line ${i} shown words ${d.shown} ≠ ${l.shownWords}`);
        chk(JSON.stringify(d.blocks.map(b => [b.a, b.b, b.colour])) === JSON.stringify(l.blocks.map(b => [b.a, b.b, b.colour])), `${id}: line ${i} blocks`);
        chk(JSON.stringify(d.blocks.map(b => b.caught)) === JSON.stringify(l.caught), `${id}: line ${i} caught`);
        chk((d.opacity ?? 1) === l.opacity && d.current === l.current, `${id}: line ${i} opacity / current`); });
      chk(s.lyric.gone === e.lyric.gone && s.lyric.dim === e.lyric.dim && s.lyric.caret === e.lyric.caret, `${id}: lyric gone / dim / caret`);
    } else chk(s.lyric.lines.length === 0, `${id}: fixture has no lyric but the page shows ${s.lyric.lines.length} lines`);
    if (e.typedChars != null) chk(s.typed.length === e.typedChars, `${id}: typed chars`);
    if (e.hint) chk(s.hint.text === e.hint.text || s.wait.hint === e.hint.text, `${id}: hint`);
    if (e.say) chk(s.wait.say === e.say.text, `${id}: bot line`);
    if (e.ask) { n.choices += e.ask.choices.length; chk(s.ask.question === e.ask.question && JSON.stringify(s.ask.choices) === JSON.stringify(e.ask.choices.map(c => c.label)) && s.ask.or === e.ask.or, `${id}: ask`); }
    if (e.heard) { n.rows += e.heard.rows.length; chk(JSON.stringify(s.heard.map(r => [r.title, r.where, r.colour])) === JSON.stringify(e.heard.rows.map(r => [r.title, r.where, r.colour])), `${id}: heard rows`);
      chk(s.heard.every(r => r.dots === 1), `${id}: every heard row has one ring`);
      if (e.phase === 'heard') chk(s.say.text === e.heard.line, `${id}: the bot's line`); }
    if (e.history) { n.history += e.history.length;
      if (e.phase === 'wait') chk(JSON.stringify(s.history.map(x => [x.day, x.at, x.line, x.said, x.words, x.blocks.map(b => [b.a, b.b, b.colour]), x.rows.map(r => [r.title, r.where, r.colour])])) === JSON.stringify(e.history.map(x => [x.day, x.at, x.line, x.said, x.words, x.blocks.map(b => [b.a, b.b, b.colour]), x.rows.map(r => [r.title, r.where, r.colour])])), `${id}: history`);
      else if (s.probe) chk(JSON.stringify(s.probe.history.map(x => [x.day, x.at, x.said, x.line, x.rows.map(r => [r.title, r.where, r.colour])])) === JSON.stringify(e.history.map(x => [x.day, x.at, x.said, x.line, x.rows.map(r => [r.title, r.where, r.colour])])), `${id}: history after the turn`); }
  }
  return {bad, n};
}

(async () => {
  const {chromium} = require('playwright');
  const browser = await chromium.launch();
  try {
    const snaps = await snapshots(browser), fx = build(snaps), s = text(fx);
    if (process.argv.includes('--verify')) {
      // a fresh run of the states: the file on disk must be what it builds (byte for byte), and the page's DOM must equal the file
      const disk = JSON.parse(fs.readFileSync(OUT, 'utf8')), r = verify(snaps, disk);
      if (fs.readFileSync(OUT, 'utf8') !== s) r.bad.push('design/fixtures/stage.json is out of date (run design/stage.js)');
      if (r.bad.length) { console.log('stage.json does not match the page:\n  ' + r.bad.join('\n  ')); process.exit(1); }
      console.log(`stage.json matches the page: ${r.n.states} states, ${r.n.lines} lyric lines (${r.n.words} words, ${r.n.blocks} caught blocks), ${r.n.rows} heard rows, ${r.n.choices} ask choices, ${r.n.history} history exchanges`);
    } else if (process.argv.includes('--check')) {
      if (!fs.existsSync(OUT) || fs.readFileSync(OUT, 'utf8') !== s) { console.log('out of date: design/fixtures/stage.json'); process.exit(1); }
      console.log('stage fixtures are current');
    } else { fs.writeFileSync(OUT, s); console.log('wrote design/fixtures/stage.json (' + IDS.length + ' states)'); }
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
