#!/usr/bin/env node
/* The stage's tokens: the heard rows' ring, the lyric / hint / bot-line text roles with their opacity steps and breath,
   and the sound rules (synthesis graph per sound, when it plays and when it must not, the haptic paired with it).
     NODE_PATH=$(npm root -g) node design/extract_stage.js     merges the `stage` section into design/tokens.json
     node design/extract_stage.js --source                      refreshes only stage.layout (parsed from the prototype text; no browser)
   design/extract.js calls run() too, so a full re-extraction carries the section; this entry point refreshes only it
   (a full run re-renders every font and shader, which this section does not need).
   Sources: runtime (computed styles, the CSSOM's keyframes, the prototype's own synth run against a recording
   AudioContext) and source (rules the prototype keeps in code: parsed from core.js text, the build must still match).
   Deterministic: seeded Math.random (lib.js), fake clock, sorted keys. */
const fs = require('fs'), path = require('path');
const {HERE, BUILD, openPage} = require('./lib');
const html = fs.readFileSync(BUILD, 'utf8');
const CORE = html.match(/<script>\/\* core\.js \*\/\n([\s\S]*?)\n<\/script>/)[1];
const need = (re, what) => { const m = CORE.match(re); if (!m) throw new Error('build changed: ' + what); return m; };

/* ---------- 1. the ring: a heard row's mark before the thing is placed ---------- */
const SLOTS = ['apricot', 'butter', 'lilac', 'peach', 'rose', 'sage', 'sand', 'sky'];
async function ring(page) {
  return page.evaluate(slots => {
    const R = document.querySelector('.sh-phone .oli'), heard = R.querySelector('.o-heard'), px = v => parseFloat(v);
    const row = (slot, cls = '') => { const r = document.createElement('div'); r.className = 'o-heard-row' + cls; if (slot) r.style.cssText = `--o-c:var(--o-tag-${slot})`;
      r.innerHTML = '<i class="o-mark-dot"></i><span class="o-heard-title">x</span><span class="o-heard-where">y</span>'; heard.appendChild(r); return r; };
    const shadow = s => { const m = String(s).match(/^(rgba?\([^)]*\)) 0px 0px 0px ([\d.]+)px inset$|^inset (rgba?\([^)]*\)) 0px 0px 0px ([\d.]+)px$/); return m ? {color: m[1] || m[3], stroke: px(m[2] || m[4])} : {raw: s}; };
    const rgba = c => { const m = c.match(/[\d.]+/g).map(Number); return [m[0], m[1], m[2], m.length > 3 ? m[3] : 1]; };
    const first = row(slots[0]), dot = first.querySelector('.o-mark-dot'), cs = getComputedStyle(dot), rcs = getComputedStyle(first);
    const sh = shadow(cs.boxShadow), box = dot.getBoundingClientRect(), rb = first.getBoundingClientRect();
    const out = {diameter: px(cs.width), height: px(cs.height), radius: cs.borderTopLeftRadius, stroke: sh.stroke, inset: true, background: cs.backgroundColor,
      column: px(rcs.gridTemplateColumns.split(' ')[0]), rowPaddingLeft: px(rcs.paddingLeft), centreX: Math.round((box.x + box.width / 2 - rb.x) * 100) / 100, rowHeight: px(rcs.minHeight), colours: {}};
    slots.forEach(s => { const r = row(s); out.colours[s] = rgba(shadow(getComputedStyle(r.querySelector('.o-mark-dot')).boxShadow).color); r.remove(); });
    // the history rows (stage.waiting) carry the same ring in a smaller row
    const hr = row(slots[0]); hr.classList.add('probe'); const ex = document.createElement('div'); ex.className = 'o-ex'; ex.appendChild(hr); R.querySelector('.o-stage-past-inner').appendChild(ex);
    const ecs = getComputedStyle(hr.querySelector('.o-mark-dot')), ercs = getComputedStyle(hr);
    out.history = {diameter: px(ecs.width), stroke: shadow(ecs.boxShadow).stroke, rowHeight: px(ercs.minHeight), paddingLeft: px(ercs.paddingLeft)};
    ex.remove(); first.remove();
    return out;
  }, SLOTS);
}

/* ---------- 2. text: the lyric's three steps, the caught word, the hint and its breath, the bot's line ---------- */
async function stageText(page) {
  return page.evaluate(() => {
    const R = document.querySelector('.sh-phone .oli'), px = v => parseFloat(v), q = s => R.querySelector(s), qa = s => [...R.querySelectorAll(s)];
    const rgba = c => { const m = String(c).match(/[\d.]+/g).map(Number); return [m[0], m[1], m[2], m.length > 3 ? m[3] : 1]; };
    const role = el => { const cs = getComputedStyle(el); return {size: px(cs.fontSize), weight: +cs.fontWeight, lineHeight: px(cs.lineHeight), tracking: px(cs.letterSpacing) || 0, color: rgba(cs.color), opacityInline: el.style.opacity === '' ? null : +el.style.opacity, opacity: +cs.opacity}; };
    const lines = qa('.o-lyric-line'), n = lines.length, out = {lines: n};
    out.current = role(lines[n - 1]); out.previous = role(lines[n - 2]); out.older = role(lines[n - 3]); out.oldest = lines.length > 4 ? role(lines[n - 5]) : null;
    out.steps = lines.map((l, i) => ({distance: n - 1 - i, opacity: l.style.opacity === '' ? 1 : +l.style.opacity})).reverse();
    const cw = q('.o-lyric-line.is-current .o-block.is-caught .o-word') || q('.o-lyric-line .o-block.is-caught .o-word'), pw = q('.o-lyric-line:not(.is-current) .o-block.is-caught .o-word');
    const sh = el => { const m = getComputedStyle(el).textShadow.match(/(rgba?\([^)]*\)) (-?[\d.]+)px (-?[\d.]+)px ([\d.]+)px/); return m ? {color: rgba(m[1]), x: px(m[2]), y: px(m[3]), blur: px(m[4])} : null; };
    out.caught = {current: {color: rgba(getComputedStyle(cw).color), shadow: sh(cw)}, earlier: {color: rgba(getComputedStyle(pw).color), shadow: sh(pw)}};
    const flow = q('.o-lyric-flow'), fcs = getComputedStyle(flow);
    out.gap = px(fcs.rowGap); out.transition = getComputedStyle(lines[n - 1]).transitionDuration;
    out.say = role(q('.o-stage-say'));
    return out;
  });
}
async function hint(page) {
  return page.evaluate(() => {
    const R = document.querySelector('.sh-phone .oli'), el = R.querySelector('.o-listen-hint'), cs = getComputedStyle(el), px = v => parseFloat(v);
    const rgba = c => { const m = String(c).match(/[\d.]+/g).map(Number); return [m[0], m[1], m[2], m.length > 3 ? m[3] : 1]; };
    const name = cs.animationName, kf = [];
    let base = null;
    for (const sheet of document.styleSheets) { let rules; try { rules = sheet.cssRules; } catch (e) { continue; } for (const r of rules) {
      if (r.type === CSSRule.KEYFRAMES_RULE && r.name === name) for (const k of r.cssRules) kf.push({at: k.keyText, opacity: k.style.opacity === '' ? null : +k.style.opacity});
      if (r.type === CSSRule.STYLE_RULE && /data-phase=["']?listen["']?\]\s*\.o-listen-hint/.test(r.selectorText)) base = r.style.opacity === '' ? null : +r.style.opacity; } }
    return {text: el.textContent, size: px(cs.fontSize), weight: +cs.fontWeight, lineHeight: px(cs.lineHeight), tracking: px(cs.letterSpacing) || 0, color: rgba(cs.color),
      animation: {name, duration: px(cs.animationDuration), timing: cs.animationTimingFunction, iterations: cs.animationIterationCount, keyframes: kf, opacityAtRest: base},
      fadeIn: {duration: px(cs.transitionDuration), property: cs.transitionProperty, timing: cs.transitionTimingFunction}};
  });
}

/* ---------- 3. sound: the prototype's own recipes against a recording AudioContext ---------- */
async function synth(page, pink) {
  return page.evaluate(async pink => {
    const names = ['tick', 'whole', 'drop', 'listen', 'held'], out = {};
    for (const name of names) {
      const nodes = [];
      const param = (node, key, init) => { const rec = node.params[key] = {init, ev: []}, ev = rec.ev; const p = {get value() { return rec.init; }, set value(v) { rec.init = v; },
        setValueAtTime(v, t) { ev.push({r: 'set', v, t}); return p; }, linearRampToValueAtTime(v, t) { ev.push({r: 'linear', v, t}); return p; },
        exponentialRampToValueAtTime(v, t) { ev.push({r: 'exp', v, t}); return p; }, cancelScheduledValues() { return p; }}; return p; };
      const node = (kind, extra = {}) => { const n = Object.assign({id: nodes.length, kind, params: {}, to: [], start: null, stop: null}, extra); nodes.push(n); return n; };
      const wrap = n => Object.assign(n.api = {}, {connect(o) { n.to.push(o.__n.id); return o; }, __n: n});
      const dest = node('destination'), destApi = {__n: dest};
      const ac = {sampleRate: 44100, currentTime: 0,
        createBuffer(ch, len, sr) { return {len, sr, getChannelData() { return new Float32Array(len); }}; },
        createBufferSource() { const n = node('noise'); const a = wrap(n); a.start = t => { n.start = t; }; a.stop = t => { n.stop = t; }; Object.defineProperty(a, 'buffer', {set(b) { n.seconds = +(b.len / b.sr).toFixed(4); }}); return a; },
        createBiquadFilter() { const n = node('biquad', {type: 'lowpass'}); const a = wrap(n); a.frequency = param(n, 'frequency', 350); a.Q = param(n, 'Q', 1); Object.defineProperty(a, 'type', {set(v) { n.type = v; }, get() { return n.type; }}); return a; },
        createOscillator() { const n = node('osc', {type: 'sine'}); const a = wrap(n); a.frequency = param(n, 'frequency', 440); a.start = t => { n.start = t; }; a.stop = t => { n.stop = t; }; Object.defineProperty(a, 'type', {set(v) { n.type = v; }, get() { return n.type; }}); return a; },
        createGain() { const n = node('gain'); const a = wrap(n); a.gain = param(n, 'gain', 1); return a; }};
      // connect(a).connect(b) chains: every node's api.connect returns the target, so a chain reads left to right
      const seen = {}; const origs = ['createBufferSource', 'createBiquadFilter', 'createOscillator', 'createGain'];
      origs.forEach(f => { const o = ac[f]; ac[f] = (...a) => { const api = o(...a); api.__n = nodes[nodes.length - 1]; return api; }; });
      const {g, len} = OLI.sound.build(ac, destApi, name, 0, {});
      out[name] = {length: +len.toFixed(4), nodes: nodes.filter(n => n.kind !== 'destination')};
    }
    return out;
  }, pink);
}
function soundTokens(raw) {
  // pink noise is a flag of the recipe's source text (noiseBuf(ac, sec, true)); the recorder sees only a buffer
  const RECIPES = CORE.slice(CORE.indexOf('const RECIPES = {'), CORE.indexOf('const NORM = '));
  const order = ['tick', 'whole', 'drop', 'listen', 'held'], pink = {};
  order.forEach((n, i) => { const a = RECIPES.indexOf('\n    ' + n + '(ac, out, t0, p) {'), b = i + 1 < order.length ? RECIPES.indexOf('\n    ' + order[i + 1] + '(ac, out, t0, p) {') : RECIPES.length; if (a < 0) throw new Error('build changed: recipe ' + n); pink[n] = /noiseBuf\(ac, [\d.]+, true\)/.test(RECIPES.slice(a, b)); });
  const PEAK = Object.fromEntries([...need(/const PEAK = \{([^}]*)\}/, 'PEAK')[1].matchAll(/(\w+): (-?[\d.]+)/g)].map(m => [m[1], +m[2]]));
  const NORM = Object.fromEntries([...need(/const NORM = \{([^}]*)\}/, 'NORM')[1].matchAll(/(\w+): ([\d.]+)/g)].map(m => [m[1], +m[2]]));
  const MASTER = +need(/const MASTER = ([.\d]+);/, 'MASTER')[1];
  const voices = {};
  for (const n of order) {
    const v = raw[n], dest = v.nodes.find(x => x.kind === 'gain' && x.to.includes(0)), idx = new Map(v.nodes.map((x, i) => [x.id, i]));
    if (!dest) throw new Error('sound ' + n + ': no output gain');
    const nodes = v.nodes.map((x, i) => {
      const kind = x.kind === 'noise' ? (pink[n] ? 'pinkNoise' : 'noise') : x.kind === 'osc' ? 'oscillator' : x.kind === 'biquad' ? x.type : 'gain';
      const params = {};
      for (const [k, p] of Object.entries(x.params)) params[k] = {value: +p.init.toFixed(6), events: p.ev.map(e => ({ramp: e.r, value: +e.v.toFixed(6), at: +e.t.toFixed(6)}))};
      return {id: i, kind, wave: x.kind === 'osc' ? x.type : null, seconds: x.seconds != null ? x.seconds : null, start: x.start, stop: x.stop, to: x.to.filter(t => t !== 0).map(t => idx.get(t)), params};
    });
    // the output gain is the sound's level, dB(PEAK) / MASTER × NORM (SOUND.build): the one node that feeds the destination
    voices[n] = {length: v.length, peakDbfsSpec: PEAK[n], norm: NORM[n], master: MASTER, output: idx.get(dest.id), nodes};
  }
  return voices;
}
function soundRules() {
  const num = (re, what, g = 1) => +need(re, what)[g];
  const feelSrc = need(/function feel\(type, d\) \{([\s\S]*?)\n    \}\n/, 'feel()')[1];
  const moments = [];
  // settle kinds: if (d.kind === 'held') { play(night ? 'tick' : 'held'); SOUND.feel('held'); } …
  for (const m of feelSrc.matchAll(/d\.kind === '(\w+)'(?: \|\| d\.kind === '(\w+)')?\) \{ play\(([^)]*)\); SOUND\.feel\('(\w+)'\); \}/g)) {
    const kinds = [m[1], m[2]].filter(Boolean), expr = m[3], sub = expr.match(/^night \? '(\w+)' : '(\w+)'$/);
    kinds.forEach(k => moments.push({event: 'settle.' + k, sound: sub ? sub[2] : expr.replace(/'/g, ''), nightSound: sub ? sub[1] : null, haptic: m[4]}));
  }
  const listen = need(/if \(ST\.phase !== 'listen'\) \{ SOUND\.play\('listen', \{night: timeNow\(\)\.night[^}]*\}\); SOUND\.feel\('listen'\); \}/, 'the listen sound');
  moments.push({event: 'stage.listen', sound: 'listen', nightSound: null, haptic: 'listen'});
  for (const m of feelSrc.matchAll(/type === '(\w+)'(?: \|\| type === '(\w+)')?\) SOUND\.feel\('(\w+)'\)/g)) [m[1], m[2]].filter(Boolean).forEach(k => moments.push({event: k, sound: null, nightSound: null, haptic: m[3]}));
  const sel = need(/if \(\/\^\(plan:\|later\|share-not\|due:\|undated\)\/\.test\(id\)\) SOUND\.feel\('(\w+)'\)/, 'the menu selection haptic');
  moments.push({event: 'menu.reschedule', sound: null, nightSound: null, haptic: sel[1]});
  const dayHours = need(/night: hour >= (\d+) \|\| hour < (\d+)/, 'night hours');
  const jit = need(/pitch: 1 \+ \(Math\.random\(\) \* 2 - 1\) \* ([.\d]+), gain: dB\(\(Math\.random\(\) \* 2 - 1\) \* ([.\d]+) \+ \(o\.night \? (-?\d+) : 0\)\)/, 'jitter and night gain');
  const duck = need(/g\.value \* dB\((-?\d+)\), t0 \+ ([.\d]+)\)/, 'duck');
  const checks = {muted: /if \(!SOUND\.on\)/, speech: /if \(o\.speech\)/, locked: /SOUND\.ac\.state !== 'running'/, repeat: /< 250\) \{ entry\.reason = 'repeat'/, oneAtATime: /SOUND\.inflight && SOUND\.inflight\.end > t0/,
    micIsSpeech: /const speaking = \(\) => R\.dataset\.mic === 'on'/, micOnPhases: /const mic = p === 'listen' \|\| p === 'speak'/, unlock: /\['pointerdown', 'keydown'\]\.forEach\(t => document\.addEventListener\(t, \(\) => SOUND\.unlock\(\)/,
    hapticsAlways: /SOUND\.feel\('held'\); \}/, hapticsSetting: /if \(!h \|\| !SOUND\.haptics\) return;/};
  for (const [k, re] of Object.entries(checks)) if (!re.test(CORE)) throw new Error('build changed: sound rule ' + k);
  const order = [...CORE.slice(CORE.indexOf('    play(name, o = {}) {')).matchAll(/entry\.reason = '(\w+)'/g)].map(m => m[1]).slice(0, 4);
  return {src: 'source', moments, gate: order, minRepeatMs: num(/< (\d+)\) \{ entry\.reason = 'repeat'/, 'repeat'), duck: {db: +duck[1], s: +duck[2]}, jitter: {pitch: +jit[1], db: +jit[2]}, night: {from: +dayHours[1], to: +dayHours[2], gainDb: +jit[3], held: 'tick'},
    mic: {phases: ['listen', 'speak'], note: 'R.dataset.mic = on while the phase is listen or speak (phase()); speaking() reads it'}, unlock: ['pointerdown', 'keydown'], master: +need(/const MASTER = ([.\d]+);/, 'MASTER')[1],
    hapticRule: 'the haptic is called next to the sound at every moment and does not check the microphone: only the haptics switch (SOUND.haptics) and the browser stop it', timbre: Object.fromEntries([...need(/const TIMBRE = \{([^}]*)\}/, 'TIMBRE')[1].matchAll(/(\w+): \[([.\d]+), ([.\d]+)\]/g)].map(m => [m[1], [+m[2], +m[3]]]))};
}

/* ---------- 4. the section ---------- */
async function run(browser) {
  const C = require('./capture'), out = {};
  const w = await C.fresh(browser, 'packed');
  out.ring = await ring(w.page); await w.ctx.close();
  // a long dictation on the light day: more than four lines, so every step of the lyric exists
  const s = await C.fresh(browser, 'light');
  await C.STATES['stage.speaking'].steps(s.A); await s.A.run(9000);
  out.text = await stageText(s.page);
  await s.ctx.close();
  const l = await C.fresh(browser, 'packed');
  await C.STATES['stage.listening'].steps(l.A);
  out.hint = await hint(l.page);
  out.sound = {synth: soundTokens(await synth(l.page)), rules: soundRules()};
  await l.ctx.close();
  out.wordStaggerMs = +need(/ws\.forEach\(\(w, i\) => setTimeout\(\(\) => \{ w\.style\.opacity = ''; hook\('word', w\)[\s\S]*?i \* (\d+)\)\);/, 'the bot line\'s word stagger')[1];
  out.layout = sourceLayout();
  out.src = {ring: 'runtime', text: 'runtime', hint: 'runtime (computed style, CSSOM keyframes)', sound: 'runtime (recorded graph) + source (rules)'};
  return out;
}

/* ---------- 3. layout and timing the stage and the sheets read from the prototype's source (CSS and core.js text) ---------- */
function sourceLayout() {
  const lineOf = re => { const m = html.match(re); if (!m) throw new Error('build changed: ' + re); return {m, line: html.slice(0, m.index + m[0].search(/[^\n]/)).split('\n').length}; };
  const bot = lineOf(/const stageX = \(\) => gutter\(\) \+ BOT\(\) \* ([\d.]+) \/ 2;/), mid = lineOf(/const lineMid = \(\) => pxTok\('fs-lyric', \d+\) \* ([\d.]+);/);
  const inset = lineOf(/\n\.o-menu-part\{min-height:\d+px;padding:0 (\d+)px;font-size:17px/);        // the theme's menu part (the stage's ask menu has no override)
  const sheet = lineOf(/\.o-pop-scroll\{[^}]*?padding:max\((\d+)px,calc\(var\(--o-h\) \* ([\d.]+)\)\)/);
  const head = lineOf(/\.o-due-dayhead\{[^}]*margin-bottom:(\d+)px\}/), row = lineOf(/\.o-due-row\{[^}]*margin-top:(\d+)px\}/);
  const title = lineOf(/\.o-pop-title\{[^}]*font-size:calc\(var\(--o-fs-display\) \* ([\d.]+)\);line-height:([\d.]+);/);
  const hold = lineOf(/stTimer\(\(\) => \{ if \(ST\.phase === 'heard' && g === S\.gen\) stageClose\(res\); \}, (\d+) \+ res\.rows\.length \* (\d+)\);/);
  const last = lineOf(/'Son adım da bitti\. Kapatıyorum\.'\);\s*await W\((\d+)\);\s*await closePop/);
  const glow = lineOf(/const GLOW_MS = (\d+);/), glowKey = lineOf(/@keyframes o-placed\{0%,(\d+)%\{opacity:1\}100%\{opacity:0\}\}/);
  const end = lineOf(/\n\.o-end\{flex:none;height:(\d+)px\}/), endDense = lineOf(/\[data-dense\] \.o-end\{height:(\d+)px\}/);
  const all = re => { const out = []; let m; const g = new RegExp(re.source, 'g'); while ((m = g.exec(html))) out.push({m, line: html.slice(0, m.index).split('\n').length + (m[0][0] === '\n' ? 1 : 0)}); if (!out.length) throw new Error('build changed: ' + re); return out[out.length - 1]; };   // the last rule wins (the theme comes after core)
  const p0 = all(/\n\.o-stack-sign>\.o-pile-0\{left:(\d+)px;top:(\d+)px/), p0lone = all(/\n\.o-stack-sign\[data-n="1"\]>\.o-pile-0\{left:(\d+)px;top:(\d+)px\}/);
  const p1 = all(/\n\.o-stack-sign>\.o-pile-1\{left:(\d+)px;top:(\d+)px/), p1pair = all(/\n\.o-stack-sign\[data-n="2"\]>\.o-pile-1\{left:(\d+)px;top:(\d+)px\}/);
  const stag = lineOf(/delay = animate && !FX\.moving\(e\) \? Math\.min\((\d+), \(open \? r : D\.rows - r\) \* (\d+)\) : 0;/);
  const n = x => +x;
  return {
    bot: {scale: n(bot.m[1]), lineMidShare: n(mid.m[1]), at: {scale: 'prototype_v13.html:' + bot.line, lineMidShare: 'prototype_v13.html:' + mid.line}},
    askTextInset: {value: n(inset.m[1]), at: 'prototype_v13.html:' + inset.line},
    sheet: {topMin: n(sheet.m[1]), topShare: n(sheet.m[2]), dayheadToRow: n(head.m[1]) + n(row.m[1]), titleSizeShare: n(title.m[1]), titleLineHeight: n(title.m[2]),
      at: {top: 'prototype_v13.html:' + sheet.line, dayheadToRow: `prototype_v13.html:${head.line} (margin-bottom ${head.m[1]}) + :${row.line} (margin-top ${row.m[1]})`, title: 'prototype_v13.html:' + title.line}},
    placed: {glowMs: n(glow.m[1]), glowFullShare: n(glowKey.m[1]) / 100, at: 'prototype_v13.html:' + glow.line + ', keyframes :' + glowKey.line},
    pile: {loneShift: [n(p0lone.m[1]) - n(p0.m[1]), n(p0lone.m[2]) - n(p0.m[2])], pairSecondShift: [n(p1pair.m[1]) - n(p1.m[1]), n(p1pair.m[2]) - n(p1.m[2])],
      at: `prototype_v13.html:${p0lone.line} against :${p0.line}; :${p1pair.line} against :${p1.line}`},
    stackStagger: {maxMs: n(stag.m[1]), perRowMs: n(stag.m[2]), at: 'prototype_v13.html:' + stag.line},
    endRoom: {value: n(end.m[1]), dense: n(endDense.m[1]), at: 'prototype_v13.html:' + end.line + ', dense :' + endDense.line},
    timing: {heardHoldMs: n(hold.m[1]), heardHoldPerRowMs: n(hold.m[2]), lastStepCloseHoldMs: n(last.m[1]),
      at: {heardHold: 'prototype_v13.html:' + hold.line, lastStepCloseHold: 'prototype_v13.html:' + last.line}},
  };
}
const sortKeys = o => Array.isArray(o) ? o.map(sortKeys) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map(k => [k, sortKeys(o[k])])) : o;
module.exports = {run, sortKeys, sourceLayout};
if (require.main === module && process.argv.includes('--source')) {   // source-only refresh: no browser needed
  const file = path.join(HERE, 'tokens.json'), t = JSON.parse(fs.readFileSync(file, 'utf8'));
  t.stage.layout = sourceLayout();
  fs.writeFileSync(file, JSON.stringify(sortKeys(t), null, 1) + '\n');
  console.log('tokens.json: stage.layout written from the prototype source');
} else if (require.main === module) (async () => {
  const {chromium} = require('playwright'), browser = await chromium.launch();
  try {
    const stage = await run(browser), file = path.join(HERE, 'tokens.json'), t = JSON.parse(fs.readFileSync(file, 'utf8'));
    t.stage = stage;
    fs.writeFileSync(file, JSON.stringify(sortKeys(t), null, 1) + '\n');
    console.log('tokens.json: stage section written (ring, text, hint, sound)');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
