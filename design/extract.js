#!/usr/bin/env node
/* Extract the design from the frozen prototype build into design/tokens.json.
     NODE_PATH=$(npm root -g) node design/extract.js
   Sources, in order of trust (each value in tokens.json carries its "src"):
     runtime   read from the running page (OLI.SPRINGS, OLI.HAPTICS, …, getComputedStyle, canvas colour resolution)
     theme     the Kil theme's own definition, evaluated in a sandbox (tokens, marks, shaders, tile, uniforms)
     source    parsed from core.js / kil.js text inside the build (constants that are not exported)
     hand      written here by hand with a file:line reference, where no script can read it (meaning, usage)
   Also writes design/reference/assets/ (the 512² surface tile, the five sounds as WAV, the light shaders as GLSL).
   Deterministic: seeded Math.random, sorted keys, no timestamps. */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path'), vm = require('vm'), zlib = require('zlib');
const {HERE, BUILD, APP, openPage, sleep} = require('./lib');
const ASSETS = path.join(HERE, 'reference', 'assets');
const html = fs.readFileSync(BUILD, 'utf8');
const scriptOf = label => { const m = html.match(new RegExp('<script>/\\* ' + label.replace(/[./]/g, '\\$&') + ' \\*/\\n([\\s\\S]*?)\\n</script>')); if (!m) throw new Error('no ' + label + ' in build'); return m[1]; };
const CORE = scriptOf('core.js'), KIL = scriptOf('themes/kil.js');
const lineOf = (src, needle) => src.slice(0, src.indexOf(needle)).split('\n').length;

/* ---------- 1. the theme, evaluated in a sandbox ---------- */
function evalTheme() {
  let def = null;
  const sandbox = {window: {}, OLI: {theme: d => { def = d; }}, document: {getElementById: () => true}, CSS: {registerProperty() {}}, Math, Float32Array, Uint8Array, parseInt, Array, Object, String, Number, JSON};
  sandbox.window.OLI = sandbox.OLI;
  vm.runInNewContext(KIL, sandbox, {filename: 'themes/kil.js'});
  return def;
}
const THEME = evalTheme();

/* ---------- tiny PNG and WAV writers (stdlib only) ---------- */
const CRC = (() => { const t = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } return b => { let c = 0xffffffff; for (const x of b) c = t[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }; })();
function png(w, h, rgba) {
  const chunk = (type, data) => { const len = Buffer.alloc(4); len.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(CRC(td)); return Buffer.concat([len, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6; ihdr[10] = ihdr[11] = ihdr[12] = 0;
  const raw = Buffer.alloc((w * 4 + 1) * h); for (let y = 0; y < h; y++) { raw[y * (w * 4 + 1)] = 0; Buffer.from(rgba.buffer, rgba.byteOffset + y * w * 4, w * 4).copy(raw, y * (w * 4 + 1) + 1); }
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, {level: 9})), chunk('IEND', Buffer.alloc(0))]);
}
function wav(samples, sr) {
  const b = Buffer.alloc(44 + samples.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + samples.length * 2, 4); b.write('WAVEfmt ', 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(sr, 24); b.writeUInt32LE(sr * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((v, i) => b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(v * 32767))), 44 + i * 2));
  return b;
}

/* ---------- 2. what the running page knows ---------- */
// components measured on the home (light and full day), in an opened group, an open work and a pop
const PARTS = {
  'header.date': '.o-date', 'header.sentence': '.o-sentence', 'header.sub': '.o-sub', 'header.top': '.o-top',
  'section.label': '.o-today>.o-label', 'dayline': '.o-day', 'dayline.time': '.o-day .o-day-tx em', 'dayline.name': '.o-day .o-day-nm',
  'strip.label': '.o-dl-label', 'strip.box': '.o-dl-box', 'strip.view': '.o-dl-view', 'strip.card': '.o-dl-card:not(.o-dl-more)', 'strip.more': '.o-dl-more', 'strip.name': '.o-dl-card .o-dl-name',
  'strip.bar': '.o-dl-bar', 'strip.day': '.o-dl-day', 'strip.dayDot': '.o-dl-day.has>i', 'strip.window': '.o-dl-win',
  'row': '.o-today>.o-thing.o-small:not(.is-quiet)', 'row.quiet': '.o-thing.is-quiet', 'row.title': '.o-today>.o-thing.o-small .o-thing-title', 'row.meta': '.o-today>.o-thing.o-small .o-thing-meta',
  'row.area': '.o-thing .o-area', 'row.mark': '.o-today>.o-thing.o-small .o-mark', 'row.markSvg': '.o-today>.o-thing.o-small .kil-mk', 'row.body': '.o-today>.o-thing.o-small .o-thing-body',
  'leaf': '.o-thing .o-leaf', 'leaf.band': '.o-thing .o-leaf>b', 'leaf.day': '.o-thing .o-leaf>span', 'leaf.small': '.o-due.is-small .o-leaf', 'leaf.smallBand': '.o-due.is-small .o-leaf>b', 'leaf.smallDay': '.o-due.is-small .o-leaf>span', 'strip.hour': '.o-dl-top .o-due-hr', 'strip.hourArea': '.o-dl-top .o-due-hr .o-area', 'dayline.free': '.o-day .o-day-fr', 'say.float': '.o-say.is-float', 'due.hour': '.o-thing .o-due-hr',
  'work': '.o-pinned.o-work', 'work.back': '.o-work-back', 'work.title': '.o-work-title', 'work.days': '.o-work-days', 'work.day': '.o-wd', 'work.dayToday': '.o-wd.is-today', 'work.dayDone': '.o-wd.is-done',
  'share': '.o-pinned.o-work .o-share', 'share.title': '.o-pinned.o-work .o-share .o-thing-title',
  'group': '.o-today>.o-stack', 'group.title': '.o-today>.o-stack .o-stack-title', 'group.sign': '.o-today>.o-stack .o-stack-sign', 'group.name': '.o-today>.o-stack .o-stack-name', 'group.count': '.o-today>.o-stack .o-stack-count',
  'group.pile0': '.o-today>.o-stack .o-pile-0 .kil-mk', 'group.pile1': '.o-today>.o-stack .o-pile-1 .kil-mk', 'group.pile2': '.o-today>.o-stack .o-pile-2 .kil-mk',
  'done': '.o-done', 'done.title': '.o-done .o-done-title', 'done.note': '.o-done .o-done-note', 'dropped': '.o-dropped', 'dropped.title': '.o-dropped .o-done-title',
  'past.line': '.o-past-line', 'bot': '.o-bot', 'scrim': '.o-scrim', 'stage.veil': '.o-stage', 'home': '.o-home'
};
const OPEN_PARTS = {
  'group.open': '.o-stack.is-open', 'piece.square': '.o-stack.is-open .o-thing.is-sq', 'piece.half': '.o-stack.is-open .o-thing.is-half', 'piece.full': '.o-stack.is-open .o-thing.is-full', 'group.inner': '.o-stack.is-open .o-stack-inner',
  'work.open': '.o-work.is-open', 'work.backOpen': '.o-work.is-open .o-work-back', 'work.dayOpen': '.o-work.is-open .o-wd', 'work.labels': '.o-work.is-open .o-work-labels>u', 'work.labelStrong': '.o-work.is-open .o-work-labels>u b', 'share.attached': '.o-work.is-open>.o-thing'
};
const POP_PARTS = {
  'pop.scroll': '.o-pop-scroll', 'pop.card': '.o-pop-card', 'pop.head': '.o-pop-head', 'pop.talk': '.o-pop-talk', 'pop.botslot': '.o-pop-botslot', 'pop.say': '.o-pop .o-say', 'pop.sayAsk': '.o-pop .o-say-ask',
  'menu': '.o-pop .o-menu', 'menu.part': '.o-pop .o-menu-part', 'menu.partFirst': '.o-pop .o-menu-part:first-child', 'menu.or': '.o-pop .o-menu-or', 'scrim.open': '.o-scrim'
};
// text parts that exist only in one manifest state (measured in that state, reached by capture.js's steps)
const STATE_PARTS = {
  'home.full': {'group.shapeTime': '.o-stack-shape b'},
  'row.done': {'row.doneTitle': '.o-done .o-done-title'},
  'overview': {'overview.dayName': '.o-due-dayname', 'overview.rowTitle': '.o-due-rowt'},
  'pop.steps': {'pop.stepTitle': '.o-step:not(.is-done) .o-step-title', 'pop.stepDoneTitle': '.o-step.is-done .o-step-title'},
  'menu.notToday': {'menu.head': '.o-menu-head'},
  'pop.share': {'pop.bandLabel': '.o-pop-bandl'},
  'stage.listening': {'stage.listenHint': '.o-listen-hint'},
  'stage.speaking': {'stage.lyricLine': '.o-lyric-line:not(.is-current)', 'stage.lyricCurrent': '.o-lyric-line.is-current'},
  'stage.waiting': {'stage.waitSay': '.o-wait-say', 'stage.waitHint': '.o-wait-hint', 'stage.exDay': '.o-ex-day', 'stage.exSaid': '.o-ex-said', 'stage.exLineStrong': '.o-ex-line b', 'stage.exRow': '.o-ex .o-heard-row', 'stage.hint': '.o-stage-hint'},
  'stage.heard': {'stage.heardRow': '.o-heard>.o-heard-row', 'stage.heardWhere': '.o-heard .o-heard-where', 'stage.heardTitle': '.o-heard .o-heard-title', 'stage.say': '.o-stage .o-stage-say'}
};
const PROPS = ['fontFamily', 'fontSize', 'fontWeight', 'lineHeight', 'letterSpacing', 'color', 'backgroundColor', 'backgroundImage', 'borderTopLeftRadius', 'borderTopRightRadius', 'borderBottomLeftRadius', 'borderBottomRightRadius',
  'boxShadow', 'paddingTop', 'paddingRight', 'paddingBottom', 'paddingLeft', 'marginTop', 'marginBottom', 'gap', 'rowGap', 'columnGap', 'opacity', 'backdropFilter', 'filter', 'zIndex', 'textTransform', 'minHeight', 'maskImage'];

async function measure(page, parts) {
  return page.evaluate(({parts, PROPS}) => {
    const root = document.querySelector('.sh-phone .oli'), R = root.getBoundingClientRect(), out = {};
    for (const [name, sel] of Object.entries(parts)) {
      const e = [...root.querySelectorAll(sel)].find(x => { const b = x.getBoundingClientRect(); return b.width > 0 && b.height > 0; }) || root.querySelector(sel);
      if (!e) { out[name] = null; continue; }
      const cs = getComputedStyle(e), b = e.getBoundingClientRect(), o = {sel, rect: [b.x - R.x, b.y - R.y, b.width, b.height].map(v => Math.round(v * 100) / 100)};
      // the element itself (tag, classes) and its ancestors' classes up to the root, so a CSS rule can be matched to it
      o.el = {tag: e.tagName.toLowerCase(), cls: [...e.classList].sort(), anc: [...new Set((() => { const a = []; for (let p = e.parentElement; p && p !== root.parentElement; p = p.parentElement) a.push(...p.classList); return a; })())].sort()};
      PROPS.forEach(p => { o[p] = cs[p]; });
      out[name] = o;
    }
    return out;
  }, {parts, PROPS});
}

// every colour string the page produced, resolved to 8-bit sRGB by the browser itself (it understands oklab,
// color-mix and color(srgb …)); alpha unpremultiplied
async function resolveColors(page, list) {
  return page.evaluate(list => {
    const c = document.createElement('canvas'); c.width = c.height = 1; const g = c.getContext('2d', {willReadFrequently: true}), out = {};
    const probe = document.createElement('div'); document.body.appendChild(probe);
    for (const s of list) {
      // alpha from the string, colour drawn opaque (a canvas is premultiplied 8-bit: faint colours would lose their rgb)
      probe.style.color = ''; probe.style.color = s; let cs = getComputedStyle(probe).color, al = 1;
      const m4 = cs.match(/^rgba\(\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\)$/); if (m4) { out[s] = [+m4[1], +m4[2], +m4[3], Math.round(+m4[4] * 1000) / 1000]; continue; }
      const ma = cs.match(/\s\/\s*([\d.]+)\)$/); if (ma) { al = +ma[1]; cs = cs.replace(/\s\/\s*[\d.]+\)$/, ')'); }
      g.clearRect(0, 0, 1, 1); g.fillStyle = '#000'; g.fillStyle = cs; g.fillRect(0, 0, 1, 1);
      const d = g.getImageData(0, 0, 1, 1).data; out[s] = [d[0], d[1], d[2], Math.round(al * d[3] / 255 * 1000) / 1000];
    }
    probe.remove(); return out;
  }, list);
}

async function fontMetrics(page) {
  return page.evaluate(() => {
    const root = document.querySelector('.sh-phone .oli'), fam = getComputedStyle(root).fontFamily, c = document.createElement('canvas'), g = c.getContext('2d'), out = {family: fam, weights: {}};
    for (const w of [500, 620, 700]) {
      g.font = `${w} 100px ${fam}`;
      const H = g.measureText('H'), x = g.measureText('x'), M = g.measureText('Hxgp');
      out.weights[w] = {capHeight: +(H.actualBoundingBoxAscent / 100).toFixed(4), xHeight: +(x.actualBoundingBoxAscent / 100).toFixed(4),
        ascent: +(M.fontBoundingBoxAscent / 100).toFixed(4), descent: +(M.fontBoundingBoxDescent / 100).toFixed(4), advanceH: +(H.width / 100).toFixed(4)};
    }
    // which face the browser actually used: compare widths against the named candidates
    const probe = s => { g.font = `500 100px ${s}`; return g.measureText('Bugün beş şey sende. 17:00').width; };
    const used = probe(fam), cand = {'SF Pro Rounded': probe('"SF Pro Rounded", monospace'), Inter: probe('Inter, monospace'), 'system-ui': probe('system-ui, monospace')};
    out.rendered = Object.entries(cand).filter(([, v]) => Math.abs(v - used) < .01).map(([k]) => k)[0] || 'unknown';
    return out;
  });
}

async function renderSounds(page) {
  return page.evaluate(async () => {
    const out = {};
    for (const n of ['tick', 'whole', 'drop', 'listen', 'held']) {
      { let sd = 0x9E3779B9; Math.random = () => { sd ^= sd << 13; sd >>>= 0; sd ^= sd >>> 17; sd ^= sd << 5; sd >>>= 0; return sd / 4294967296; }; } // the same noise every run
      const b = await OLI.sound.render(n), d = b.getChannelData(0); let last = 0, peak = 0;
      for (let i = 0; i < d.length; i++) { const a = Math.abs(d[i]); if (a > peak) peak = a; if (a > 1e-4) last = i; }
      out[n] = {sr: b.sampleRate, peakDbfs: +(20 * Math.log10(peak || 1e-9)).toFixed(1), samples: Array.from(d.slice(0, Math.min(d.length, last + 441)))};
    }
    return out;
  });
}

/* ---------- 3. parse shadows and colours out of computed strings ---------- */
const COLOR_RE = /(rgba?\([^)]*\)|oklab\([^)]*\)|oklch\([^)]*\)|color\((?:[^()]|\([^)]*\))*\)|#[0-9a-fA-F]{3,8}\b)/g;
function shadowLayers(s) {
  if (!s || s === 'none') return [];
  const parts = []; let depth = 0, cur = '';
  for (const ch of s) { if (ch === '(') depth++; if (ch === ')') depth--; if (ch === ',' && !depth) { parts.push(cur.trim()); cur = ''; } else cur += ch; }
  if (cur.trim()) parts.push(cur.trim());
  return parts.map(p => { const color = (p.match(COLOR_RE) || [null])[0], rest = p.replace(color || '', '').trim(), inset = /\binset\b/.test(rest), n = rest.replace('inset', '').trim().split(/\s+/).map(parseFloat);
    return {inset, x: n[0] || 0, y: n[1] || 0, blur: n[2] || 0, spread: n[3] || 0, color}; });
}

// the gradients the Kil marks share (they exist only in the theme's SVG defs string)
function markDefs() {
  const src = (KIL.match(/d\.innerHTML = '([\s\S]*?)';\n/) || [])[1] || '';
  const html = src.replace(/'\s*\+\s*'/g, '');
  return [...html.matchAll(/<(radialGradient|linearGradient) id="([^"]+)"([^>]*)>([\s\S]*?)<\/\1>/g)].map(m => ({kind: m[1] === 'radialGradient' ? 'radial' : 'linear', id: m[2],
    attrs: Object.fromEntries([...m[3].matchAll(/([\w-]+)="([^"]*)"/g)].map(a => [a[1], +a[2]])),
    stops: [...m[4].matchAll(/<stop ([^>]*)\/>/g)].map(st => { const a = Object.fromEntries([...st[1].matchAll(/([\w-]+)="([^"]*)"/g)].map(x => [x[1], x[2]])); return {offset: +a.offset, color: a['stop-color'], opacity: a['stop-opacity'] != null ? +a['stop-opacity'] : 1}; })}));
}
// the mark's press squash (Kil css): scale, shift, duration, easing
function pressRule() {
  const m = KIL.match(/\.o-mark:active \.o-mark-dot\{transform:scale\(([\d.]+),([\d.]+)\) translateY\(([\d.]+)px\);transition:transform (\d+)ms (\w+)\}/);
  const c = (CORE.match(/\.o-mark:active \.o-mark-dot\{transform:scale\(([\d.]+)\)\}/) || []);
  return {src: 'theme', mark: m ? {sx: +m[1], sy: +m[2], dy: +m[3], ms: +m[4], easing: m[5], anchor: 'centre'} : null, tappable: {scale: 0.97, spring: 'press', note: 'every tappable on pointer-down (THEME_API §6, ps channel)'}, at: `themes/kil.js:${lineOf(KIL, '.o-mark:active .o-mark-dot{transform:scale(1.08')}`};
}
// the "Aydınlık zemin" highlight: round ends and body widths in em, as the theme writes them
function highlightGeometry() {
  const hl = KIL.slice(KIL.indexOf('const HL = `'), KIL.indexOf('`;', KIL.indexOf('const HL = `')));
  const em = re => { const m = hl.match(re); return m ? +m[1] : null; };
  return {src: 'theme', endCapEm: em(/calc\(\.(\d+)em \* var\(--kil-p\)\)/) / 100, bodyInsetEm: em(/left \.(\d+)em top 0/) / 100, radiusEm: em(/border-radius:\.(\d+)em/) / 100, padXEm: em(/padding:0 \.(\d+)em/) / 100, marginXEm: em(/margin:0 \.(\d+)em/) / 100,
    growS: em(/transition:--kil-p \.(\d+)s/) / 10, easing: (hl.match(/--kil-p \.\ds (cubic-bezier\([^)]*\))/) || [])[1], word: '#fffaf4', wordShadow: '0 1px 2px rgba(20,10,24,.35)', rest: 'fg-3', breakClone: true, at: `themes/kil.js:${lineOf(KIL, 'const HL = `')}`};
}

// every place core.js starts a motion: the spring (or fade) it uses and the line, so nothing is ported by guess
function motionSites() {
  const out = [], lines = CORE.split('\n');
  lines.forEach((l, i) => {
    for (const m of l.matchAll(/\b(?:c|ctx)\.to\([^;]*?'(\w+)'\s*[,)]/g)) out.push({line: i + 1, kind: 'spring', name: m[1]});
    for (const m of l.matchAll(/FX\.to\([^;]*?springFor\('(\w+)'\)/g)) out.push({line: i + 1, kind: 'spring', name: m[1]});
    if (/FX\.to\([^;]*?\bsp\b/.test(l) && !/springFor/.test(l)) out.push({line: i + 1, kind: 'spring', name: 'stack (sp)'});
    for (const m of l.matchAll(/springFor\('(\w+)'\);/g)) if (!/FX\.to/.test(l)) out.push({line: i + 1, kind: 'driver', name: m[1]});
    for (const m of l.matchAll(/\.animate\(\[[^\]]*\],\s*\{duration: ([^,}]+)/g)) out.push({line: i + 1, kind: 'waapi', name: m[1].trim()});
    if (/springOf\(\.2, 0\)/.test(l)) out.push({line: i + 1, kind: 'reduced', name: 'fade 0.2'});
  });
  const css = (html.match(/<style>\n([\s\S]*?)\n<\/style>/) || [])[1] + THEME.css;
  for (const m of css.matchAll(/transition:([^;}]+)/g)) out.push({line: null, kind: 'css-transition', name: m[1].trim().slice(0, 120)});
  for (const m of css.matchAll(/animation:([^;}]+)/g)) out.push({line: null, kind: 'css-animation', name: m[1].trim().slice(0, 120)});
  return out;
}
// UI copy: Turkish string literals in core.js that a person reads (a heuristic: letters and a space or a Turkish letter,
// no code characters); the native String Catalog is checked against this list by design/completeness.py
function copyStrings() {
  const set = new Set();
  for (const m of CORE.matchAll(/(['"`])((?:(?!\1)[^\\\n]|\\.){2,120})\1/g)) {
    let t = m[2]; if (m[1] === '`') t = t.replace(/\$\{[^}]*\}/g, '%@');
    t = t.replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim();
    if (!t || /^[,:+.'"]|:$| \+ |\+$/.test(t)) continue;
    if (/[{}();=<>\[\]|&]|^[.#-]|\b(o-|is-|data-|px|var|rgba|function)\b/.test(t)) continue;
    if (!/[A-Za-zçğıöşüÇĞİÖŞÜ]{2}/.test(t) || !(/ /.test(t) || /[çğıöşüÇĞİÖŞÜ]/.test(t))) continue;
    if (/^[a-z]+( [a-z]+)*$/.test(t) && !/[çğıöşü]/.test(t) && t.split(' ').length < 2) continue;
    set.add(t);
  }
  return {src: 'source', note: 'heuristic extraction of readable strings from core.js (fake data included: titles of the test things are data, not copy)', strings: [...set].sort()};
}

(async () => {
  fs.mkdirSync(ASSETS, {recursive: true});
  const browser = await chromium.launch();
  const {ctx, page, errors} = await openPage(browser, {dpr: 1});
  const runtime = await page.evaluate(() => ({SPRINGS: OLI.SPRINGS, SPRING_RANGE: OLI.SPRING_RANGE, HAPTICS: OLI.HAPTICS, IMP_KIND: OLI.IMP_KIND, AREAS: OLI.AREAS, TOKEN_RANGES: OLI.TOKEN_RANGES || null,
    BOT: OLI.BOT_DESIGNS.kil, SOUND_NORM: OLI.SOUND_NORM, theme: document.querySelector('.sh-phone .oli').dataset.theme}));
  if (runtime.theme !== 'kil') throw new Error('the build did not open on Kil');
  const rootTokens = await page.evaluate(names => { const cs = getComputedStyle(document.querySelector('.sh-phone .oli')); const o = {}; names.forEach(n => { o[n] = cs.getPropertyValue('--o-' + n).trim(); }); return o; },
    [...new Set(Object.keys(THEME.tokens).concat(['h', 'w', 'top-k', 'lyric-x', 'r-ctl', 'hl-h', 'lh-body', 'lh-tight', 'blur', 'safe-b', 'safe-t', 'work-today']))]);
  // every custom property the build names (core.css, core.js, kil.js), resolved on the Kil root
  const CSSSRC = (html.match(/<style>\n([\s\S]*?)\n<\/style>/) || [])[1] || '';
  const propNames = [...new Set([...(CSSSRC + CORE + KIL).matchAll(/--o-([a-z0-9-]+)/g)].map(m => m[1]))].sort();
  const cssTokens = await page.evaluate(names => { const cs = getComputedStyle(document.querySelector('.sh-phone .oli')); const o = {}; names.forEach(n => { o[n] = cs.getPropertyValue('--o-' + n).trim(); }); return o; }, propNames);
  const fonts = await fontMetrics(page);
  const light = await measure(page, PARTS);
  const LAYOUT = require('./layout'), gaps = await LAYOUT.measure(page, 'home');
  const headerTopShare = await page.evaluate(() => window.oli.headerY);
  await page.click('.sh-ctl [data-load=packed]'); await sleep(600);
  const packed = await measure(page, PARTS);
  // open: the first group and the work
  await page.evaluate(() => { const g = document.querySelector('.oli .o-today>.o-stack .o-stack-title'); if (g) g.click(); const w = document.querySelector('.oli .o-work-back'); if (w) w.click(); });
  await sleep(1400);
  const opened = await measure(page, OPEN_PARTS);
  Object.assign(gaps, await LAYOUT.measure(page, 'opened'));
  await page.evaluate(() => { document.querySelectorAll('.oli .o-stack.is-open .o-stack-title').forEach(b => b.click()); const w = document.querySelector('.oli .o-work.is-open .o-work-back'); if (w) w.click(); });
  await sleep(1200);
  await page.click('.sh-phone .oli [data-k="burs"] .o-thing-body'); await sleep(1800);
  const popped = await measure(page, POP_PARTS);
  Object.assign(gaps, await LAYOUT.measure(page, 'pop'));
  await page.keyboard.press('Escape'); await sleep(900);
  const sounds = await renderSounds(page);
  // text roles that exist only in a state (a closed row, the overview, a pop's steps, the sub-menu, the stage):
  // the states and their steps are capture.js's own, on its fake clock
  const C = require('./capture'), states = {};
  for (const [id, parts] of Object.entries(STATE_PARTS)) {
    const f = await C.fresh(browser, C.STATES[id].load); await C.STATES[id].steps(f.A); await f.A.run(200);
    Object.assign(states, await measure(f.page, parts)); await f.ctx.close();
  }
  // every visual layer, on a page with a fixed clock (the bot at rest is then the same on every run)
  const sp = await openPage(browser, {dpr: 1, clock: true});
  await sp.page.clock.runFor(1500);
  const surf = await require('./surfaces').run(sp.page);
  await sp.ctx.close();
  // the bot's drawing from a reduced-motion page: the rig holds one still pose there, the same on every run
  const rp = await openPage(browser, {dpr: 1, clock: true, reduced: true});
  await rp.page.clock.runFor(1500);
  surf.bot = (await require('./surfaces').run(rp.page)).bot;
  await rp.ctx.close();
  // the pinned work's two forms take their height from the live card in its golden state (work.closed / work.open,
  // capture.js's steps): the probe's markup has a shorter share row and no day labels, so its height was stale
  const workLive = {};
  for (const [id, part] of [['work.closed', 'work'], ['work.open', 'work.open']]) {
    const f = await C.fresh(browser, C.STATES[id].load); await C.STATES[id].steps(f.A); await f.A.run(200);
    const m = (await measure(f.page, {live: '[data-k="pin:donem"]'})).live; await f.ctx.close();
    if (!m || !surf.a[part]) throw new Error('no live work for ' + id);
    workLive[part] = {state: id, h: m.rect[3]}; surf.a[part].size[1] = {pt: m.rect[3], pct: 0, em: 0}; surf.a[part].rect[3] = m.rect[3];
  }

  // all colours seen, resolved by the browser; plus each state's derived colour for every area (the recipes below)
  const recipes = {
    'plate.ground': 'color-mix(in oklab, {surface} 88%, {area})',
    'plate.tint': 'color-mix(in oklab, {area} 13%, transparent)',
    'stripCard.ground': 'color-mix(in oklab, {surface} 80%, {area})',
    'piece.ground': 'color-mix(in oklab, {surface} 92%, {area})',
    'areaName.text': 'color-mix(in oklab, {area} 75%, {fg})',
    'mark.open.fill': '{area}',
    'mark.done.fill': 'color-mix(in oklab, {area} 40%, {ink})',
    'mark.done.check': 'color-mix(in oklab, {area} 62%, #ffffff)',
    'mark.undated.fill': 'color-mix(in oklab, color-mix(in oklab, {area} 58%, {fg3}) 62%, {surface})',
    'work.dayDone': 'color-mix(in oklab, {area} 50%, {surface})',
    'leaf.band': '{area}',
    'highlight.ground': 'color-mix(in oklab, color-mix(in oklab, {area} 72%, {fg}) 40%, #2a1f2c)',
    'heardRow.ground': 'color-mix(in oklab, {surface} 94%, {area})',
    'placed.glow': 'color-mix(in srgb, {area} 26%, transparent)',
    'stripDay.dot': '{area}'
  };
  const T = THEME.tokens, base = {surface: T.surface, fg: T.fg, fg3: T['fg-3'], ink: T.ink};
  const AREA_SLOT = {okul: 'lilac', resmi: 'butter', ev: 'rose', is: 'sky', kendim: 'sand', sosyal: 'apricot'};
  const derivedStr = {};
  for (const [area, slot] of Object.entries(AREA_SLOT)) for (const [k, r] of Object.entries(recipes))
    derivedStr[`${k}.${area}`] = r.replace('{area}', T['tag-' + slot]).replace(/\{(\w+)\}/g, (_, n) => base[n]);
  const allStrings = new Set(Object.values(derivedStr));
  const addColors = o => { if (!o) return; for (const v of Object.values(o)) if (v && typeof v === 'object') for (const p of ['color', 'backgroundColor', 'backgroundImage', 'boxShadow', 'filter']) (String(v[p] || '').match(COLOR_RE) || []).forEach(c => allStrings.add(c)); };
  [light, packed, opened, popped].forEach(addColors);
  Object.values(T).forEach(v => (String(v).match(COLOR_RE) || []).forEach(c => allStrings.add(c)));
  const resolved = await resolveColors(page, [...allStrings].sort());
  await ctx.close(); await browser.close();

  /* ---------- write the assets ---------- */
  const tile = THEME.background.passes.tile; fs.writeFileSync(path.join(ASSETS, 'surface_tile_512.png'), png(tile.n, tile.n, Buffer.from(tile.data)));
  // the clay tooth channel alone, as a grey tile (what the "kil" floor actually uses), for the asset catalog
  const grey = Buffer.alloc(tile.n * tile.n * 4); for (let i = 0; i < tile.n * tile.n; i++) { const v = tile.data[i * 4]; grey[i * 4] = grey[i * 4 + 1] = grey[i * 4 + 2] = v; grey[i * 4 + 3] = 255; }
  fs.writeFileSync(path.join(ASSETS, 'surface_tile_512_tooth.png'), png(tile.n, tile.n, grey));
  fs.writeFileSync(path.join(ASSETS, 'light_pass.frag.glsl'), THEME.background.passes.light.trim() + '\n');
  fs.writeFileSync(path.join(ASSETS, 'composite_pass.frag.glsl'), THEME.background.passes.composite.trim() + '\n');
  for (const [n, s] of Object.entries(sounds)) fs.writeFileSync(path.join(ASSETS, `sound_${n}.wav`), wav(s.samples, s.sr));

  /* ---------- marks: path data per area and state ---------- */
  const marks = {viewBox: [0, 0, 24, 24], drawnSize: 25, states: ['open', 'done', 'undated', 'dropped', 'share'], areas: {}};
  for (const [area, slot] of Object.entries(AREA_SLOT)) {
    marks.areas[area] = {slot, states: {}};
    for (const st of marks.states) { const svg = THEME.marks.render(slot, st), g = svg.match(/<g transform="([^"]*)">([\s\S]*?)<\/g>/);
      const els = (s, tf) => [...s.matchAll(/<(path|rect|circle)\b([^>]*)\/>/g)].map(m => Object.assign({el: m[1], attrs: Object.fromEntries([...m[2].matchAll(/([\w-]+)="([^"]*)"/g)].map(a => [a[1], a[2]]))}, tf ? {transform: tf} : {}));
      const paths = g ? els(svg.slice(0, svg.indexOf('<g ')), null).concat(els(g[2], g[1]), els(svg.slice(svg.indexOf('</g>')), null)) : els(svg, null);
      marks.areas[area].states[st] = {paths, cls: (svg.match(/class="kil-mk ?([^"]*)"/) || [])[1] || ''}; }
  }
  marks.shapePath = Object.fromEntries(Object.entries(marks.areas).map(([a, v]) => [a, v.states.open.paths[0].attrs.d]));

  /* ---------- non-exported constants, parsed from the source text ---------- */
  const num = (src, re) => { const m = src.match(re); if (!m) throw new Error('source pattern not found: ' + re); return m.slice(1).map(Number); };
  const QUALITY = JSON.parse(CORE.match(/const QUALITY = (\[[^\]]*\]);/)[1].replace(/(\w+):/g, '"$1":').replace(/\.(\d)/g, '0.$1'));
  const source = {
    stagger: {stepMs: num(CORE, /i \* (\d+) \* \(I\.character\.stagger/)[0], capMs: num(CORE, /stagger: i => Math\.min\((\d+)/)[0], gatherFactor: num(CORE, /c\.stagger\(n - 1 - i\) \* ([.\d]+)/)[0], dayLineStepMs: num(CORE, /\(open \? r : D\.rows - r\) \* (\d+)/)[0], dayLineCapMs: num(CORE, /Math\.min\((\d+), \(open \? r/)[0], menuPartStepMs: num(CORE, /delay: 20 \+ i \* (\d+), easing/)[0], kilCharacterStagger: THEME.motion.character.stagger,
      at: `core.js:${lineOf(CORE, 'stagger: i => Math.min')}`},
    integrator: {subStepS: 1 / 240, maxFrameS: num(CORE, /Math\.min\(\.0?(\d+), Math\.max\(0, \(now - FX\.last\)/).map(v => v / 1000)[0], firstFrameS: 1 / 60, at: `core.js:${lineOf(CORE, 'const h = 1 / 240;')}`},
    rest: JSON.parse(CORE.match(/const REST = (\{[^}]*\});/)[1].replace(/(\w+):/g, '"$1":').replace(/([:\s,])\.(\d)/g, '$10.$2')),
    quality: QUALITY,
    qualityRules: {startLevel: 2, downAboveMedianMs: 18, upBelowMedianMs: 12, upAfterS: 10, minStepS: 3, sampleFrames: 60, at: `core.js:${lineOf(CORE, 'function ladder(')}`},
    lightTime: {thinkingSlowTo: 0.08, easeS: 0.6, calmFactor: 0.6, calmAfterS: 20, nightFactor: 0.8, sceneSmoothS: 0.4, listenSmoothS: 0.35, thinkSmoothS: 0.6, impulseLifeS: 4, impulseSlots: 8, at: `core.js:${lineOf(CORE, 'const tk = (1 - .92 * st.think)')}`},
    strip: {cardPitch: num(CORE, /const CARD = (\d+);/)[0], peekScale: 0.035, peekDim: 0.16, momentumS: 0.18, rubberBand: 0.3, dragSlopPx: 6, velocityWindowMs: 90, barDays: 9, at: `core.js:${lineOf(CORE, 'const CARD = 162;')}`},
    dayLine: Object.fromEntries(['Y', 'ROW', 'GAP', 'NX'].map(k => [k, num(CORE, new RegExp(`${k} = (\\d+)`))[0]])),
    pop: {plateSkinFade: [0.05, 0.7], cloneFade: [0, 0.45], cardContentIn: [0.25, 0.75], talkIn: [0.35, 0.85], scrimFollows: 'p', restP: 0.0015, restV: 0.01, at: `core.js:${lineOf(CORE, 'function apply(d)')}`},
    // where the pop sits (core.js placePop / menuRoom): at the source lifted, never above the top floor, raised only as far
    // as card + sentence + the tallest menu level + "ya da söyle" + the bottom room need
    popPlace: (() => { const [cardToTalk, sayToMenu, menuToOr, orBox, bottomRoom] = num(CORE, /card\.offsetHeight \+ (\d+) \+ say\.offsetHeight \+ (\d+) \+ menuRoom\(menuFor\(e\)\) \+ (\d+) \+ (\d+) \+ (\d+);/);
      const [topMin, lift] = num(CORE, /Math\.max\((\d+), Math\.min\(H - total, from\.y - (\d+)\)\)/), [headPitch, partPitch, partGap] = num(CORE, /\(head \? (\d+) : 0\) \+ items\.length \* (\d+) - (\d+)/);
      // the same geometry measured on the open pop (burs) and its sub-menu (menu.notToday): rows, indents from the talk column
      const P = popped, x0 = P['pop.talk'].rect[0], measured = {menuHead: states['menu.head'].rect[3], menuPart: P['menu.part'].rect[3], orBox: P['menu.or'].rect[3],
        sayIndent: P['pop.say'].rect[0] - x0, orIndent: P['menu.or'].rect[0] - x0, menuInset: P['menu'].rect[0] - x0, partTextInset: parseFloat(P['menu.part'].paddingLeft)};
      if (measured.menuPart + partGap !== partPitch || measured.menuHead + partGap !== headPitch || measured.orBox !== orBox) throw new Error('placePop constants disagree with the rendered menu: ' + JSON.stringify(measured));
      return {lift, topMin, bottomRoom, cardToTalk, sayToMenu, menuToOr, orBox, headPitch, partPitch, partGap, measured, at: `core.js:${lineOf(CORE, 'function placePop(e, from)')}`}; })(),
    // a sub-menu step (the springs' menuStep): parts fade in staggered and rise from below (forward) or above (back)
    menuStep: (() => { const at = CORE.indexOf("const c = this, was = c.val(menu, 'h');"), src = CORE.slice(at, at + 900);
      const [back, forward] = num(src, /dir === 'back' \? (-?\d+) : (\d+)\}px/), [delayMs, stepMs] = num(src, /delay: (\d+) \+ i \* (\d+)/);
      return {delayMs, stepMs, rise: forward, riseBack: back, fade: 'quick', height: 'menu', at: `core.js:${lineOf(CORE, "const c = this, was = c.val(menu, 'h');")}`}; })(),
    // a group's pieces (the springs' spread / gather): from (or into) the title, offset below its top, scaled
    stackPieces: (() => { const a = CORE.indexOf('// title nearest first; a spread called mid-gather'), src = CORE.slice(a, a + 2600);
      const [spreadScale] = num(src, /from: c\.moving\(k\) \? null : \{y: dy, sx: ([.\d]+), o: 0\}/), [gatherScale] = num(src, /c\.to\(k, \{y: dy, sx: ([.\d]+), o: 0\}, 'stack'/), [titleOffset] = num(src, /tr\.y \+ (\d+) - \(r\.y/);
      return {spreadScale, gatherScale, titleOffset, spring: 'stack', at: `core.js:${lineOf(CORE, '// title nearest first; a spread called mid-gather')}`}; })(),
    sleepAfterS: 300, tourPerThingS: 0.8, tourMaxThings: 5, placedGlowS: 4.2
  };

  /* ---------- the light's fixed numbers, parsed from its own shaders and uniforms (kil.js) and the engine (core.js) ---------- */
  const LG = THEME.background.passes.light, CG = THEME.background.passes.composite, UNI = KIL.slice(KIL.indexOf('uniforms(st, u) {'));
  const v2 = (src, re) => num(src, re);
  const uniformsOf = src => [...src.matchAll(/uniform (?:float|vec2|vec3|vec4|sampler2D) ([^;]+);/g)].flatMap(m => m[1].split(',').map(x => x.trim()));
  const [speed, offset] = num(UNI, /uT: st\.time \* ([.\d]+) \+ ([.\d]+)/), [uSw] = num(UNI, /uSw: ([.\d]+)/), [uSc] = num(UNI, /uSc: ([.\d]+)/);
  const shader = {
    uniforms: {light: uniformsOf(LG), composite: uniformsOf(CG)},
    // the time the light runs on: uT = time × speed + offset in the light pass, time itself in the composite
    time: {speed, offset, compositeSpeed: /uT: st\.time, uMat/.test(UNI) ? 1 : null, maxFrameS: num(CORE, /dt = I\.last \? Math\.min\(([.\d]+), t - I\.last\)/)[0],
      thinkSlow: num(CORE, /const tk = \(1 - ([.\d]+) \* st\.think\)/)[0], night: num(CORE, /\(u\.night \? ([.\d]+) : 1\)/)[0], calm: num(CORE, /\(u\.calm \? ([.\d]+) : 1\);/)[0],
      easeS: num(CORE, /st\.timeK \+= \(tk - st\.timeK\) \* Math\.min\(1, dt \/ ([.\d]+)\)/)[0], listenSmoothS: num(CORE, /st\.listen \+= \(st\.listenT - st\.listen\) \* Math\.min\(1, dt \/ ([.\d]+)\)/)[0],
      thinkSmoothS: num(CORE, /st\.think \+= \(st\.thinkT - st\.think\) \* Math\.min\(1, dt \/ ([.\d]+)\)/)[0], sceneSmoothS: num(CORE, /k4 = still \? 1 : Math\.min\(1, dt \/ ([.\d]+)\)/)[0],
      calmAfterS: num(CORE, /Math\.max\(I\.lastTouch \|\| 0, I\.lastEvent \|\| 0\) > (\d+)/)[0] / 1000,
      rule: 'per frame: timeK += (target − timeK) × min(1, dt / easeS), target = (1 − thinkSlow × think) × (night ? night : 1) × (calm ? calm : 1); time += dt × timeK; dt ≤ maxFrameS',
      at: `core.js:${lineOf(CORE, 'const tk = (1 - .92 * st.think)')}`},
    swell: uSw, scale: uSc,
    // listening lifts the swell and the light a little; thinking calms the waves and gathers one broad pool
    listen: {swell: v2(LG, /\(1\. \+ ([.\d]+) \* uListen\) \* \(1\. - /)[0], light: v2(LG, /\(1\. \+ ([.\d]+) \* uListen\);/)[0]},
    think: {swell: v2(LG, /\(1\. - ([.\d]+) \* uThink\) \* local/)[0], light: v2(LG, /L \* \(1\. - ([.\d]+) \* uThink\)/)[0], pool: v2(LG, /\+ vec2\(([.\d]+), ([.\d]+)\) \* uThink/),
      poolCenter: v2(LG, /dd = \(p - vec2\(([.\d]+), ([.\d]+)\)\)/), poolRadius: v2(LG, /dd = \(p - vec2\([.\d]+, [.\d]+\)\) \/ vec2\(([.\d]+), ([.\d]+)\)/)},
    // a thing settling: the light gathers where it happened, then calms (uSet = x, y in design units, age s; age < 0: none)
    settle: {rise: v2(LG, /smoothstep\(0\., ([.\d]+), age\)/)[0], decay: v2(LG, /\/ ([.\d]+)\);\s*vec2 d = /)[0], radius: v2(LG, /\/ \(([.\d]+) \+ age \* [.\d]+\)/)[0], growth: v2(LG, /\+ age \* ([.\d]+)\)/)[0],
      gain: v2(LG, /return 1\. \+ ([.\d]+) \* env/)[0], kinds: Object.entries(runtime.IMP_KIND).filter(([, k]) => k >= 1 && k <= 4).map(([n]) => n).sort(), lifeS: source.lightTime.impulseLifeS},
    // the caustic's second channel: the same waves, refracted a little less far and a little longer (the cool glow)
    dispersion: {shift: v2(LG, /swell\(p - g0 \* ([.\d]+), t, sc \* [.\d]+, m \* [.\d]+/)[0], scale: v2(LG, /swell\(p - g0 \* [.\d]+, t, sc \* ([.\d]+)/)[0], amplitude: v2(LG, /sc \* [.\d]+, m \* ([.\d]+), beat/)[0],
      gains: v2(LG, /vec2 L = vec2\(([.\d]+) \* \(I\.x - 1\.\), ([.\d]+) \* \(I\.y - 1\.\)\)/)},
    // the light texture's encoding (rg = L × scale + bias) and the composite's decoding
    encoding: (([a, b]) => ({scale: a, bias: b}))(v2(LG, /clamp\(L \* ([.\d]+) \+ ([.\d]+), 0\., 1\.\)/)),
    composite: {warmTarget: v2(CG, /mix\(cLight0, vec3\(([.\d]+), ([.\d]+), ([.\d]+)\), uWarm \* [.\d]+\)/), warmMix: v2(CG, /uWarm \* ([.\d]+)\)/)[0],
      gradient: {midTop: v2(CG, /mix\(cMid, cTop, ([.\d]+)\)/)[0], stops: v2(CG, /smoothstep\(0\., ([.\d]+), ty\)\); b = mix\(b, cMid, smoothstep\(([.\d]+), ([.\d]+), ty\)\); b = mix\(b, cDeep, smoothstep\(([.\d]+), 1\., ty\)\)/)},
      glowLight: (([x, y, rx, ry]) => ({center: [x, y], radius: [rx, ry], gain: v2(CG, /cLight \* ([.\d]+) \* exp\(-dot\(s1, s1\)\)/)[0]}))(v2(CG, /s1 = \(p - vec2\((-?[.\d]+), (-?[.\d]+)\)\) \/ vec2\(([.\d]+), ([.\d]+)\)/)),
      glowCool: (([x, y, rx, ry]) => ({center: [x, y], radius: [rx, ry], gain: v2(CG, /cGlow \* ([.\d]+) \* exp\(-dot\(s2, s2\)\)/)[0]}))(v2(CG, /s2 = \(p - vec2\((-?[.\d]+), (-?[.\d]+)\)\) \/ vec2\(([.\d]+), ([.\d]+)\)/)),
      lightAlpha: v2(CG, /la = clamp\(L\.x \* ([.\d]+), 0\., 1\.\)/)[0], lightOnRoom: v2(CG, /col = b \+ Lc \* \(1\. - b \* ([.\d]+)\); col \*= 1\. \+ tooth/)[0],
      tooth: (([a, b]) => ({base: a, lit: b}))(v2(CG, /tooth \* \(([.\d]+) \+ ([.\d]+) \* la\)/)),
      darken: (([from, amount]) => ({from, amount}))(v2(CG, /smoothstep\(([.\d]+), 1\., ty\); col = mix\(col, cDeep, ([.\d]+) \* e/)),
      dither: 1 / v2(CG, /\(hash\(gl_FragCoord\.xy\) - \.5\) \/ ([.\d]+)\./)[0],
      tileTexelPx: v2(CG, /texture2D\(uTile, gl_FragCoord\.xy \/ ([.\d]+)\.\)/)[0], defaultMaterial: num(UNI, /uMat: ZEMIN\[o\.zemin\] \|\| (\d)/)[0],
      scale: {dprCap: num(CORE, /const kk = two \? Math\.min\((\d), D\)/)[0], q3: num(CORE, /\(opts\.quality\(\) >= 3 \? (\d) : [.\d]+\)/)[0], other: num(CORE, /\(opts\.quality\(\) >= 3 \? \d : ([.\d]+)\)/)[0]},
      note: 'kil (uMat 1): col = b + Lc × (1 − b × lightOnRoom); col ×= 1 + tooth × (base + lit × la); kum and kadife are the other floors (shader)'},
    at: 'design/reference/assets/light_pass.frag.glsl, composite_pass.frag.glsl; themes/kil.js passes.uniforms'
  };

  /* ---------- assemble ---------- */
  const srgb = s => resolved[s] || null;
  const tokColor = {};
  for (const [k, v] of Object.entries(T)) if ((String(v).match(COLOR_RE) || []).length === 1 && String(v).trim().match(COLOR_RE)[0] === String(v).trim()) tokColor[k] = {css: v, srgb8: srgb(v), src: 'theme'};
  tokColor.top = {css: '#5c3651', srgb8: srgb('#5c3651') || null, src: 'theme', note: 'room gradient top (kil.js PA.top; shader cTop)'};
  for (const [k, v] of Object.entries({top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6', cream: '#efe4d5', creamHi: '#f8efe3', creamLo: '#e0d3c3', leafTop: '#f8efe3', leafBottom: '#e6d9c8', menuChosen: '#ddd0bf', menuHead: '#d8cab8', menuHeadText: '#5b4a58', ctl: '#37303d', popCard: '#2a2130', shadowInk: '#08040e', rimLight: '#fff0e4'}))
    tokColor['kil.' + k] = {css: v, srgb8: null, src: 'theme', at: `themes/kil.js:${lineOf(KIL, v)}`};
  const sizeMap = {micro: 'fs-micro', small: 'fs-small', body: 'fs-body', title: 'fs-title', lead: 'fs-lead', display: 'fs-display', lyric: 'fs-lyric', lyricOld: 'fs-lyric-old'};
  const pick = (o, keys) => o ? Object.fromEntries(keys.map(k => [k, o[k]])) : null;
  const typeRole = (name, o) => o && {px: parseFloat(o.fontSize), weight: +o.fontWeight, lineHeightPx: o.lineHeight === 'normal' ? null : parseFloat(o.lineHeight), trackingPx: o.letterSpacing === 'normal' ? 0 : parseFloat(o.letterSpacing), trackingEm: o.letterSpacing === 'normal' ? 0 : +(parseFloat(o.letterSpacing) / parseFloat(o.fontSize)).toFixed(4), color: o.color, transform: o.textTransform, from: name};
  const comp = o => { const r = {}; for (const [k, v] of Object.entries(o)) { if (!v) { r[k] = null; continue; }
    r[k] = {sel: v.sel, el: v.el, rect: v.rect, radius: [v.borderTopLeftRadius, v.borderTopRightRadius, v.borderBottomRightRadius, v.borderBottomLeftRadius].map(parseFloat), padding: [v.paddingTop, v.paddingRight, v.paddingBottom, v.paddingLeft].map(parseFloat),
      background: v.backgroundColor, backgroundImage: v.backgroundImage === 'none' ? null : v.backgroundImage, shadow: shadowLayers(v.boxShadow), font: typeRole(k, v), opacity: +v.opacity, backdrop: v.backdropFilter === 'none' ? null : v.backdropFilter, filter: v.filter === 'none' ? null : v.filter, gap: v.gap === 'normal' ? null : v.gap, z: v.zIndex}; } return r; };

  const tokens = {
    $schema: 'offload-design-tokens/1', $about: 'Extracted from design/reference/prototype_v13.html by design/extract.js. Do not edit by hand: change the prototype, rebuild, re-extract. Every leaf says where it came from (src).',
    source: {build: 'design/reference/prototype_v13.html', theme: 'kil', stamp: (html.match(/sürüm ([0-9a-f]{7} · [0-9. :]+)/) || [])[1] || null},
    frame: {src: 'runtime', cssPx: [APP.width, APP.height], shellRadius: 40, mapping: '1 CSS px = 1 pt. Lengths are points. Quantities written as a share of the screen height in the prototype (header top room 0.35 H, lyric top 0.10 H, lyric bottom 0.25 H, pop top max(56, …)) are shares of the SAFE content height on device.',
      prototypeHasNoSafeArea: true, devices: {'iPhone 16e / 15': [390, 844, 47, 34], 'iPhone 16 / 17': [393, 852, 59, 34], 'iPhone 16/17 Pro': [402, 874, 62, 34], 'iPhone 16/17 Pro Max': [440, 956, 62, 34], 'iPhone SE (3rd)': [375, 667, 20, 0]},
      devicesFormat: '[width pt, height pt, top safe inset pt, bottom safe inset pt]; insets are typical values, read the real ones from the safe area at run time', src2: 'hand'},
    color: {space: 'sRGB (every value authored and rendered as sRGB; P3 numbers are the same colour expressed in Display P3 for asset catalogs, never a reinterpretation)', tokens: tokColor, resolved, derivedRecipes: recipes,
      derived: Object.fromEntries(Object.entries(derivedStr).map(([k, s]) => [k, {css: s, srgb8: resolved[s]}])), areaSlot: AREA_SLOT, areaName: Object.fromEntries(Object.entries(runtime.AREAS).map(([k, v]) => [k, v.n])), src: 'theme+runtime'},
    type: {src: 'theme+runtime', family: {css: T['font-ui'], role: 'one rounded sans for UI, display and lyric', native: 'Font.system(size:weight:design: .rounded) (SF Pro Rounded)', renderedHere: fonts.rendered, metricsHere: fonts.weights},
      sizes: Object.fromEntries(Object.entries(sizeMap).map(([k, t]) => [k, parseFloat(T[t])])), weights: {body: +T['fw-body'], strong: +T['fw-strong'], display: +T['fw-display']}, trackDisplayEm: parseFloat(T['track-display']), rootTrackingEm: -0.003,
      roles: Object.fromEntries(Object.entries(Object.assign({}, states, light, popped, opened)).filter(([, v]) => v && v.fontSize).map(([k, v]) => [k, typeRole(k, v)]))},
    space: {src: 'theme', u: parseFloat(T.u), gutter: parseFloat(T.gutter), scale: [2, 4, 6, 8, 10, 12, 14, 16, 20, 24, 28], popScale: [4, 8, 12, 16], note: 'multiples of u = 4; the pop uses 4 · 8 · 12 · 16 (SPEC "Pops: design A")'},
    radius: {src: 'theme+runtime', thing: 18, work: 20, pop: 26, menu: 22, join: 5, stripCard: 16, stripBox: 26, stripBar: 10, piece: 12, attachedShareTop: 8, done: 16, leaf: 9, leafSmall: 7, workDay: 3, workDayOpen: 4, control: 22, note: 'shapes that change form morph their corners on their own spring (SPEC pass 9); rt/rb channels'},
    shadow: {src: 'theme', lift: shadowLayers(THEME.css.match(/box-shadow:(inset 0 1px 0 rgba\(255,240,228,\.065\)[^;}]*)/)[1]), popDepth: shadowLayers(T['depth-2']), menuDepth: shadowLayers(T['depth-3']), well: shadowLayers('inset 0 1.5px 2.5px rgba(8,4,14,.6),0 1px 0 rgba(255,240,228,.06)'),
      groupPlates: 'box-shadow 0 calc(7px * pl) 0 -4px mix(surface 54%, deep), 0 calc(13px * pl) 0 -8px mix(surface 40%, deep); pl 1 closed … 0 open (spring channel)'},
    blur: {src: 'theme', scrim: parseFloat(T.blur), stageVeil: parseFloat(T.blur) * 0.6, stageVeilSaturate: 0.9},
    opacity: {src: 'theme', scrim: {color: T.scrim}, stageVeil: {color: T['stage-veil']}, homeFadeMask: 'linear-gradient(to bottom, #000 calc(100% - 150px), rgba(0,0,0,.4) calc(100% - 74px), transparent calc(100% - 14px))', groupOpenHint: 0.45, menuDisabled: 0.45},
    z: {src: 'source', background: 0, home: 1, ghosts: 16, scrim: 20, pop: 21, botBehindPop: 20, stage: 30, floatSay: 39, bot: 40},
    hit: {src: 'source', min: 44, mark: [44, 44], row: 48, menuPart: 48, menuHead: 40, control: 44, stripCard: [152, 100], dayLine: 44},
    components: {home: comp(light), homeFull: comp(packed), opened: comp(opened), pop: comp(popped), states: comp(states)},
    layout: {src: 'runtime', note: 'named gaps between two things, measured on the rendered page (design/layout.js): measured = box distance, set = what the CSS sets (use it where present); the phone frame and the header share',
      frame: [APP.width, APP.height], headerTopShare, gaps},
    marks, leaf: {src: 'theme+source+runtime', size: [36, 40], radius: 9, band: 12, bandFont: [8.5, 800, 0.08], dayFont: [17, 750],
      // the small leaf's type is measured (computed style of .o-due.is-small .o-leaf>b / >span), not written by hand
      small: {size: [28, 31], radius: 7, band: 10, bandFont: light['leaf.smallBand'] ? parseFloat(light['leaf.smallBand'].fontSize) : null, dayFont: light['leaf.smallDay'] ? parseFloat(light['leaf.smallDay'].fontSize) : null},
      path: 'M9 0H27A9 9 0 0 1 36 9V31A9 9 0 0 1 27 40H9A9 9 0 0 1 0 31V9A9 9 0 0 1 9 0Z', bandPath: 'M9 0H27A9 9 0 0 1 36 9V12H0V9A9 9 0 0 1 9 0Z'},
    background: {src: 'theme+source', passes: {lightRes: THEME.background.passes.lightRes, fpsCap: THEME.background.passes.fps, light: 'design/reference/assets/light_pass.frag.glsl', composite: 'design/reference/assets/composite_pass.frag.glsl'},
      uniforms: {uT: 'time × 1.12 + 14', uSw: 1.12, uSc: 0.95, uMat: {kil: 1, kum: 2, kadife: 5}, uWarm: '0…1 (default 0)', span: '[390, 390 × H / W] (design units: the screen is 390 wide)'},
      colors: {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6'}, tile: {size: 512, file: 'design/reference/assets/surface_tile_512.png', channels: {r: 'clay tooth relief', g: 'fine grain (sand, velvet)', b: 'sand specks', a: 'speck hue (0 warm, 255 cool)'}, sampling: 'nearest, repeat, at device pixels / 512'},
      quality: source.quality, qualityRules: source.qualityRules, time: source.lightTime, compositeScale: 'min(2, dpr) × (Q3 ? 1 : 0.75)', shader},
    sound: {src: 'runtime', peakDbfs: Object.fromEntries(Object.entries(sounds).map(([k, v]) => [k, v.peakDbfs])), files: Object.keys(sounds).map(n => `design/reference/assets/sound_${n}.wav`),
      rules: {neverWhileMic: true, oneAtATime: true, duckDb: 9, minRepeatMs: 250, jitterPitch: 0.03, jitterDb: 1.5, lateNight: '23–05: −6 dB, held → tick'}},
    haptics: {src: 'runtime', map: runtime.HAPTICS, format: 'i = intensity 0–1, s = sharpness 0–1, at = ms offset; sel = UISelectionFeedbackGenerator',
      moments: {tick: 'Bitti (thing or share)', whole: 'a whole work ends', drop: 'Bırak', listen: 'tap on the bot (before the mic opens)', held: 'end of a placing tour', land: 'a placed thing lands', selection: 'a group opens or closes; Bugün değil'}},
    impulses: {src: 'runtime', kinds: runtime.IMP_KIND},
    motion: {src: 'runtime+source', model: 'mass 1, stiffness k = (2π / duration)², damping c = 4π (1 − bounce) / duration (core.js springOf). Identical to SwiftUI Spring(duration:bounce:).',
      springs: Object.fromEntries(Object.entries(runtime.SPRINGS).map(([k, [d, b]]) => [k, {duration: d, bounce: b, mass: 1, stiffness: +Math.pow(2 * Math.PI / d, 2).toFixed(4), damping: +(4 * Math.PI * (1 - b) / d).toFixed(4), range: runtime.SPRING_RANGE[k]}])),
      kilOverrides: THEME.motion.springs, character: THEME.motion.character, stagger: source.stagger, integrator: source.integrator, rest: source.rest, pop: source.pop, popPlace: source.popPlace, menuStep: source.menuStep, stackPieces: source.stackPieces, strip: source.strip, dayLine: source.dayLine,
      fades: {glowPlacedS: 4.2, highlightS: 0.7, highlightEase: 'cubic-bezier(.3,.75,.2,1)', workLabelsDelay: 'd-stack × 0.4', listenHintBreathS: 2.4, caretBlinkS: 1.1, reducedMotionFadeS: 0.2, menuPartFadeS: 0.24, sentenceChange: {s: 0.336, from: 'opacity .35, y +.18em, blur 2px'}},
      easings: Object.fromEntries(['e-move', 'e-enter', 'e-exit', 'e-spring'].map(k => [k, T[k]]))},
    bot: {src: 'runtime', design: runtime.BOT, parked: 'decision log §43: no new bot work; port as is', sleepAfterS: source.sleepAfterS},
    tour: {src: 'source', perThingS: source.tourPerThingS, maxThings: source.tourMaxThings, totalNearS: 5},
    themeTokens: {src: 'theme', values: T},
    cssTokens: {src: 'runtime', note: 'every --o-* property named anywhere in the build, as the Kil root resolves it ("" = set per element at run time, or unused by Kil)', values: cssTokens},
    surfaces: {src: 'runtime', workLive, note: 'work and work.open take their height from the live card in the work.closed / work.open goldens (workLive); every visual layer per part (design/surfaces.js): ground, fills (gradients with stops, size, position), shadows, corners, filters, mask, text colour and shadow; colours sRGB 8-bit + alpha; areaDependent lists the leaves that change with the area (read with lilac, then sky)', area: surf.areas[0], parts: surf.a, areaDependent: surf.areaDependent},
    botDrawing: {src: 'runtime', note: 'the rig at rest (fixed clock): gradients and shapes in a 100 × 100 viewBox; the rig moves them per frame from its channels', drawing: surf.bot},
    markDefs: markDefs(), press: pressRule(), highlightGeometry: highlightGeometry(),
    sites: motionSites(),
    copy: copyStrings(),
    pageErrors: errors
  };
  // P3 for every resolved colour (exact, from sRGB)
  const lin = c => c <= .04045 ? c / 12.92 : Math.pow((c + .055) / 1.055, 2.4), enc = c => c <= .0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - .055;
  const M = [[0.8224621, 0.1775380, 0.0000000], [0.0331941, 0.9668058, 0.0000000], [0.0170827, 0.0723974, 0.9105199]]; // linear sRGB → linear Display P3
  const p3 = ([r, g, b]) => { const l = [r, g, b].map(v => lin(v / 255)); return M.map(row => +enc(row[0] * l[0] + row[1] * l[1] + row[2] * l[2]).toFixed(4)); };
  tokens.color.resolved = Object.fromEntries(Object.entries(resolved).map(([k, v]) => [k, {srgb8: v, p3: p3(v)}]));
  for (const v of Object.values(tokColor)) { const r = resolved[v.css]; if (r) { v.srgb8 = r; v.p3 = p3(r); } else if (/^#[0-9a-f]{6}$/i.test(v.css)) { const h = v.css; v.srgb8 = [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).concat(1); v.p3 = p3(v.srgb8); } }
  for (const v of Object.values(tokens.color.derived)) if (v.srgb8) v.p3 = p3(v.srgb8);
  const stageBrowser = await chromium.launch(); // the first browser is closed above
  try { tokens.stage = await require('./extract_stage').run(stageBrowser); } finally { await stageBrowser.close(); } // the stage's ring, text roles, hint breath and sound rules (own file: also runnable alone)
  const sortKeys = o => Array.isArray(o) ? o.map(sortKeys) : o && typeof o === 'object' ? Object.fromEntries(Object.keys(o).sort().map(k => [k, sortKeys(o[k])])) : o;
  fs.writeFileSync(path.join(HERE, 'tokens.json'), JSON.stringify(sortKeys(tokens), null, 1) + '\n');
  const count = o => o && typeof o === 'object' ? Object.values(o).reduce((n, v) => n + count(v), 0) : 1;
  console.log(`tokens.json: ${count(tokens)} leaves; colours resolved ${Object.keys(resolved).length}; marks ${Object.keys(marks.areas).length}×${marks.states.length}; sounds ${Object.keys(sounds).length}; font rendered here: ${fonts.rendered}`);
  if (errors.length) console.log('page errors:\n' + errors.join('\n'));
})().catch(e => { console.error(e); process.exit(1); });
