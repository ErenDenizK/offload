// QA3 pop harness: deterministic virtual frames (playwright clock, 16 ms per frame) + per-frame style sampler + pixel sampler.
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const HERE = __dirname, FILE = path.join(HERE, '..', 'snapshot.html'), SHOTS = path.join(HERE, '..', 'shots', 'pops'), RES = path.join(HERE, '..', 'results', 'pops');
const sleep = ms => new Promise(r => setTimeout(r, ms));
const FRAME = 16;

// ---------- page-side sampler (injected as a string) ----------
const SAMPLER = `(() => {
  const P = window.__P = {};
  const intern = new Map(), table = [];
  const sid = o => { const k = JSON.stringify(o); let i = intern.get(k); if (i == null) { i = table.length; table.push(o); intern.set(k, i); } return i; };
  const root = () => document.querySelector('.oli');
  P.table = () => table;
  const eop = (el, rootEl) => { let o = 1; for (let e = el; e && e.nodeType === 1; e = e.parentElement) { const cs = getComputedStyle(e); o *= +cs.opacity; if (cs.visibility === 'hidden') return 0; if (e === rootEl) break; } return o; };
  const rec = (el, ro, full) => {
    if (!el) return null;
    const b = el.getBoundingClientRect(), cs = getComputedStyle(el);
    let vh = b.height; const m = /inset\\(0px 0px ([\\d.]+)px/.exec(cs.clipPath || ''); if (m) vh = Math.max(0, b.height - parseFloat(m[1]));
    const r = [b.left - ro.left, b.top - ro.top, b.width, b.height, vh, parseFloat(cs.borderTopLeftRadius) || 0, parseFloat(cs.borderTopRightRadius) || 0, parseFloat(cs.borderBottomRightRadius) || 0, parseFloat(cs.borderBottomLeftRadius) || 0, +cs.opacity, +eop(el, root()).toFixed(3)];
    r.push(sid({bg: cs.backgroundColor, bgi: cs.backgroundImage, sh: cs.boxShadow, flt: cs.filter, bf: cs.backdropFilter || cs.webkitBackdropFilter || 'none', z: cs.zIndex, pos: cs.position, tr: cs.transform, cp: cs.clipPath, ov: cs.overflow, vis: cs.visibility, col: full ? cs.color : undefined, cls: full ? el.className.toString() : undefined}));
    return r;
  };
  const layer = el => { if (!el) return 'none'; const l = el.closest('.o-bot,.o-pop-talk,.o-pop-card,.o-pop,.o-scrim,.o-stage,.o-home,.o-ghosts'); return l ? l.className.toString().split(' ')[0] : 'other'; };
  P.sample = (spec) => {
    const R = root(), rr = R.getBoundingClientRect(), q = s => R.querySelector(s);
    const f = {scene: R.dataset.scene || '', pop: R.dataset.pop || '', els: {}, kids: []};
    f.ro = [rr.left, rr.top];
    const T = Object.assign({
      card: '.o-pop .o-pop-card', head: '.o-pop .o-pop-head', mark: '.o-pop .o-pop-head .o-mark', title: '.o-pop .o-pop-head .o-thing-title', meta: '.o-pop .o-pop-head .o-thing-meta',
      bd: '.o-pop .o-pop-bd', talk: '.o-pop .o-pop-talk', say: '.o-pop .o-say', menu: '.o-pop .o-menu', or: '.o-pop .o-menu-or', slot: '.o-pop .o-pop-botslot', bot: '.o-bot', scrim: '.o-scrim', home: '.o-home', pop: '.o-pop', popscroll: '.o-pop-scroll', flow: '.o-flow'
    }, spec.targets || {});
    for (const [n, s] of Object.entries(T)) { const el = q(s) || (s.startsWith('.o-bot') || s.startsWith('.o-home') ? document.querySelector(s) : null); f.els[n] = rec(el, rr, n === 'head' || n === 'title' || n === 'meta'); }
    // ghost layer (detached pops)
    f.ghosts = [...R.querySelectorAll('.o-ghosts > *')].map(g => rec(g, rr)).slice(0, 4);
    f.ghostCards = [...R.querySelectorAll('.o-ghosts .o-pop-card')].map(g => rec(g, rr)).slice(0, 4);
    const head = q('.o-pop .o-pop-head');
    if (head) f.kids = [...head.querySelectorAll('*')].filter(e => !e.closest('svg') || e.tagName === 'svg').slice(0, 14).map(e => { const r = rec(e, rr); return [e.className && e.className.toString ? e.className.toString().split(' ')[0] || e.tagName : e.tagName].concat(r.slice(0, 5), [r[9], r[10]]); });
    // text colour of head title (non-interned numeric)
    // z-order hits
    const card = q('.o-pop .o-pop-card'), popEl = q('.o-pop');
    f.pe = popEl ? getComputedStyle(popEl).pointerEvents : 'none';
    f.botBehind = R.dataset.botBehind != null; f.z = {pop: popEl ? getComputedStyle(popEl).zIndex : null, scrim: getComputedStyle(q('.o-scrim')).zIndex};
    if (card && f.pe !== 'none') { const b = card.getBoundingClientRect(); const m = /inset\\(0px 0px ([\\d.]+)px/.exec(getComputedStyle(card).clipPath || ''); const vh = m ? Math.max(0, b.height - parseFloat(m[1])) : b.height; const pts = [[.5, .5], [.15, .5], [.85, .5]]; f.hits = pts.map(([a, c]) => { const x = b.left + b.width * a, y = b.top + vh * c; const e = document.elementFromPoint(x, y); return layer(e); }); }
    const mrect = q('.o-pop .o-menu') ? q('.o-pop .o-menu').getBoundingClientRect() : null;
    f.menuHits = f.pe === 'none' ? [] : [...R.querySelectorAll('.o-pop .o-menu-part,.o-pop .o-menu-head,.o-pop .o-menu-or')].map(p => { const b = p.getBoundingClientRect(); if (b.width < 4 || b.height < 4) return null; if (mrect && p.classList.contains('o-menu-or') === false && (b.bottom > mrect.bottom + 1)) return null; const e = document.elementFromPoint(b.left + b.width / 2, b.top + b.height / 2); const vis = eop(p, R); return {t: (p.textContent || '').trim().slice(0, 14), l: layer(e), ok: !!(e && p.contains(e)), op: +vis.toFixed(2), y: b.top - rr.top, h: b.height}; });
    return f;
  };
  // DOM state diff helpers
  P.dom = () => { const out = {}; const R = root(); let i = 0; R.querySelectorAll('*').forEach(e => { const k = e.dataset && e.dataset.k ? 'k:' + e.dataset.k : null; const st = e.getAttribute('style'); const cl = e.className && e.className.toString ? e.className.toString() : ''; if (k) { out[k] = {st: st || '', cl}; } else if (st) { out['p' + (i++) + ':' + e.tagName + '.' + cl.split(' ')[0]] = {st, cl}; } }); out.__root = {st: R.getAttribute('style') || '', cl: R.className, data: JSON.stringify(Object.assign({}, R.dataset))}; out.__pop = {hidden: R.querySelector('.o-pop').hidden, inner: R.querySelector('.o-pop').innerHTML.length, ghosts: R.querySelectorAll('.o-ghosts > *').length}; return out; };
  P.tapAt = (x, y) => { const el = document.elementFromPoint(x, y); if (!el) return {hit: null}; const o = {bubbles: true, cancelable: true, clientX: x, clientY: y, view: window, pointerId: 1, pointerType: 'touch', isPrimary: true}; el.dispatchEvent(new PointerEvent('pointerdown', o)); el.dispatchEvent(new PointerEvent('pointerup', o)); el.dispatchEvent(new MouseEvent('click', o)); return {hit: (el.className && el.className.toString().split(' ')[0]) || el.tagName, x: Math.round(x), y: Math.round(y)}; };
  P.tap = sel => { const el = document.querySelector('.oli ' + sel.replace(/^\\.oli /, '')); if (!el) return {hit: null, err: 'nosel ' + sel}; const b = el.getBoundingClientRect(); return P.tapAt(b.left + b.width / 2, b.top + b.height / 2); };
  P.rect = sel => { const el = document.querySelector('.oli ' + sel.replace(/^\\.oli /, '')); if (!el) return null; const b = el.getBoundingClientRect(), cs = getComputedStyle(el); return {x: b.left, y: b.top, w: b.width, h: b.height, rtl: parseFloat(cs.borderTopLeftRadius) || 0, rbl: parseFloat(cs.borderBottomLeftRadius) || 0}; };
})();`;

// ---------- png decode (8-bit RGB/RGBA, non-interlaced) ----------
function decodePNG(buf) {
  let p = 8, w, h, ct, idat = [];
  while (p < buf.length) { const len = buf.readUInt32BE(p), type = buf.toString('ascii', p + 4, p + 8); if (type === 'IHDR') { w = buf.readUInt32BE(p + 8); h = buf.readUInt32BE(p + 12); ct = buf[p + 17]; } else if (type === 'IDAT') idat.push(buf.slice(p + 8, p + 8 + len)); p += 12 + len; }
  const bpp = ct === 6 ? 4 : 3, raw = zlib.inflateSync(Buffer.concat(idat)), stride = w * bpp, out = Buffer.alloc(h * stride);
  for (let y = 0; y < h; y++) { const f = raw[y * (stride + 1)]; for (let x = 0; x < stride; x++) { const r = raw[y * (stride + 1) + 1 + x], a = x >= bpp ? out[y * stride + x - bpp] : 0, b = y ? out[(y - 1) * stride + x] : 0, c = x >= bpp && y ? out[(y - 1) * stride + x - bpp] : 0; let v;
    switch (f) { case 0: v = r; break; case 1: v = r + a; break; case 2: v = r + b; break; case 3: v = r + ((a + b) >> 1); break; default: { const pp = a + b - c, pa = Math.abs(pp - a), pb = Math.abs(pp - b), pc = Math.abs(pp - c); v = r + (pa <= pb && pa <= pc ? a : pb <= pc ? b : c); } }
    out[y * stride + x] = v & 255; } }
  return {w, h, bpp, data: out, at(x, y) { x = Math.max(0, Math.min(w - 1, Math.round(x))); y = Math.max(0, Math.min(h - 1, Math.round(y))); const i = y * stride + x * bpp; return [out[i], out[i + 1], out[i + 2]]; },
    patch(x, y, r = 1) { let s = [0, 0, 0], n = 0; for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) { const c = this.at(x + i, y + j); s[0] += c[0]; s[1] += c[1]; s[2] += c[2]; n++; } return s.map(v => Math.round(v / n)); }};
}

async function launch(o = {}) {
  const w = o.w || 390, h = o.h || (w === 360 ? 720 : w === 430 ? 900 : 820);
  const browser = await chromium.launch();
  const ctx = await browser.newContext({viewport: {width: w, height: h}, deviceScaleFactor: 1, reducedMotion: o.reduced ? 'reduce' : 'no-preference'});
  const page = await ctx.newPage(); const errs = [];
  page.on('console', m => { const t = m.text(); if (/GL Driver Message/.test(t)) return; if (m.type() === 'error' || m.type() === 'warning') errs.push(m.type() + ': ' + t.slice(0, 200)); });
  page.on('pageerror', e => errs.push('pageerror: ' + e.message));
  if (o.virtual !== false) await page.clock.install({time: 0});
  await page.goto('file://' + FILE);
  if (o.virtual !== false) { await sleep(600); await page.clock.pauseAt(4000); } else await sleep(1500);
  await page.evaluate(SAMPLER);
  const L = {browser, ctx, page, errs, w, h, virtual: o.virtual !== false, t: 0};
  L.step = async (n = 1, pace = 0) => { for (let i = 0; i < n; i++) { await page.clock.runFor(FRAME); L.t += FRAME; if (pace) await sleep(pace); } };
  L.curRate = 1; L.settle = async (ms = 1500) => { await page.clock.runFor(ms); L.t += ms; await sleep(Math.min(2500, ms / L.curRate)); };
  L.ev = (fn, a) => page.evaluate(fn, a);
  L.tap = sel => page.evaluate(s => window.__P.tap(s), sel);
  L.tapAt = (x, y) => page.evaluate(([x, y]) => window.__P.tapAt(x, y), [x, y]);
  L.rect = sel => page.evaluate(s => window.__P.rect(s), sel);
  L.load = async (load) => { await page.evaluate(l => window.oli.setLoad(l), load); await L.settle(1800); await page.evaluate(() => { document.querySelector('.o-home').scrollTop = 0; }); await L.settle(400); };
  // scroll the home so the element's top sits at `top` px below the phone's top
  L.place = async (sel, top) => { await page.evaluate(([s, top]) => { const e = document.querySelector('.oli ' + s), h = document.querySelector('.o-home'); if (!e) return; const hb = h.getBoundingClientRect(), b = e.getBoundingClientRect(); h.scrollTop = Math.max(0, h.scrollTop + (b.top - hb.top) - top); }, [sel, top]); await L.settle(500); };
  L.centerOf = async sel => { const r = await L.rect(sel); return [r.x + r.w / 2, r.y + r.h / 2]; };
  L.sampleOnce = spec => page.evaluate(s => window.__P.sample(s), spec || {});
  L.table = () => page.evaluate(() => window.__P.table());
  L.dom = () => page.evaluate(() => window.__P.dom());
  // run n frames, sampling each; hooks: {frameNo: async fn}
  L.run = async (n, spec, hooks = {}) => { const fr = []; for (let i = 0; i < n; i++) { if (hooks[i]) { await hooks[i](i); if (i === 0) { const s0 = await L.sampleOnce(spec); s0.i = -1; s0.t = 0; fr.push(s0); if (hooks.each) await hooks.each(-1, s0); } } await L.step(1, L.pace); const s = await L.sampleOnce(spec); s.i = i; s.t = (i + 1) * FRAME; fr.push(s); if (hooks.each) await hooks.each(i, s); } return fr; };
  L.pace = o.pace == null ? 0 : o.pace;
  // CSS transitions and WAAPI run on the wall clock: match their rate to the virtual frames (virtual ms per real ms)
  L.calib = async (withShot) => { const t = Date.now(); for (let i = 0; i < 4; i++) { await L.step(1, L.pace); await L.sampleOnce({}); if (withShot) await page.screenshot(); } const m = (Date.now() - t) / 4; await L.rate(Math.min(1, FRAME / m)); L.msPerFrame = m; return m; };
  L.rate = async r => { if (!L.cdp) { L.cdp = await ctx.newCDPSession(page); await L.cdp.send('Animation.enable'); } await L.cdp.send('Animation.setPlaybackRate', {playbackRate: r}); L.curRate = r; };
  L.shot = async (name, clip) => { const buf = await page.screenshot(clip ? {clip} : {}); if (name) fs.writeFileSync(path.join(SHOTS, name + '.png'), buf); return buf; };
  return L;
}
module.exports = {launch, decodePNG, sleep, FRAME, HERE, SHOTS, RES};
