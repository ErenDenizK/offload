// injected into the page: window.__Q
(() => {
  const Q = window.__Q = {};
  let frames = [], running = false, t0 = 0, uid = 0, raf = 0, nodes = new Map(), marks = [], textHist = new Map(), ovHist = new Map(), ofl = new Map(), frameNo = 0;
  const ids = new WeakMap();
  const R = () => document.querySelector('.oli');
  const SEL = '.oli [data-k], .oli .o-day>*, .oli .o-pop-card, .oli .o-pop-close, .oli .o-pop-title, .oli .o-menu-part, .oli [class*="o-stage"], .oli .o-bot, .oli [class*="o-dl-"], .oli .o-date, .oli .o-top';
  const layerOf = el => { const l = el.closest('.o-pop,.o-stage,.o-home,.o-scrim,.o-bot'); return l ? l.className.split(' ')[0] : 'other'; };
  const effOp = el => { let o = 1; for (let e = el; e && e.nodeType === 1; e = e.parentElement) { const cs = getComputedStyle(e); o *= +cs.opacity; if (cs.visibility === 'hidden') return 0; if (e.classList && e.classList.contains('oli')) break; } return o; };
  const clipFrac = (r, el) => { // visible fraction after ancestor overflow clipping
    let L = r.left, T = r.top, Rr = r.right, B = r.bottom; const area = r.width * r.height; if (!area) return 0;
    for (let e = el; e; e = e.parentElement) {
      const cs = getComputedStyle(e);
      const m = /^inset\(([^)]*)\)/.exec(cs.clipPath || '');
      if (m) { const b = e.getBoundingClientRect(), v = m[1].split(/\s+/), pc = (x, d) => /%$/.test(x) ? parseFloat(x) / 100 * d : parseFloat(x) || 0, t = pc(v[0], b.height), rt = pc(v[1] ?? v[0], b.width), bt = pc(v[2] ?? v[0], b.height), lf = pc(v[3] ?? v[1] ?? v[0], b.width); L = Math.max(L, b.left + lf); Rr = Math.min(Rr, b.right - rt); T = Math.max(T, b.top + t); B = Math.min(B, b.bottom - bt); }
      if (cs.overflowX !== 'visible' || cs.overflowY !== 'visible' || cs.clipPath !== 'none') { const b = e.getBoundingClientRect(); if (cs.overflowX !== 'visible') { L = Math.max(L, b.left); Rr = Math.min(Rr, b.right); } if (cs.overflowY !== 'visible') { T = Math.max(T, b.top); B = Math.min(B, b.bottom); } }
      if (e.classList && e.classList.contains('oli')) break;
    }
    return Math.max(0, Rr - L) * Math.max(0, B - T) / area;
  };
  Q.start = () => { frames = []; nodes = new Map(); ovHist = new Map(); ofl = new Map(); marks = []; frameNo = 0; running = true; t0 = performance.now(); loop(); };
  Q.mark = name => marks.push({name, t: performance.now() - t0});
  const loop = () => { if (!running) return; sample(); raf = requestAnimationFrame(loop); };
  function sample() {
    const root = R(); if (!root) return; const rr = root.getBoundingClientRect(), flow = root.querySelector('.o-flow'), fr = flow ? flow.getBoundingClientRect() : rr;
    const t = performance.now() - t0, f = {t, m: new Map(), scene: root.dataset.scene + '/' + (root.dataset.pop || '')}; frameNo++;
    for (const el of new Set(root.querySelectorAll(SEL))) {
      if (el.closest('svg') && el.tagName !== 'svg') continue;
      let id = el.dataset && el.dataset.k; if (!id) { if (!ids.has(el)) ids.set(el, el.className.toString().split(' ')[0] + '~' + (++uid)); id = ids.get(el); }
      const b = el.getBoundingClientRect(), inflow = flow && flow.contains(el) && el !== flow, o = inflow ? fr : rr;
      const vis = b.width > 0 && b.height > 0 && el.checkVisibility({opacityProperty: true, visibilityProperty: true});
      f.m.set(id, [b.left - o.left, b.top - o.top, b.width, b.height, vis ? 1 : 0, inflow ? 1 : 0]);
      const prev = nodes.get(id); if (prev && prev.el !== el && el.dataset.k) { (Q.replaced = Q.replaced || new Map()).set(id, (Q.replaced.get(id) || 0) + 1); } nodes.set(id, {el});
      if (frameNo % 3 === 0 && vis) { // horizontal overflow outside the phone, not clipped by an ancestor
        const ex = Math.max(rr.left - b.left, b.right - rr.right);
        if (ex > 2 && !el.closest('.o-bot') && effOp(el) > .05) { let clipped = false; for (let e = el.parentElement; e && e !== root; e = e.parentElement) { const cs = getComputedStyle(e); if (cs.overflowX !== 'visible') { const eb = e.getBoundingClientRect(); if (eb.left >= rr.left - 1 && eb.right <= rr.right + 1) { clipped = true; break; } } } if (!clipped) { const k = id; const c = ofl.get(k) || {id: k, n: 0, max: 0, t: t}; c.n++; c.max = Math.max(c.max, ex); ofl.set(k, c); } }
      }
    }
    if (frameNo % 3 === 0) textOverlap(root, t);
    frames.push(f);
  }
  function textOverlap(root, t) {
    const items = [], tw = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    const rng = document.createRange();
    for (let n; (n = tw.nextNode());) {
      if (!n.textContent.trim()) continue; const el = n.parentElement; if (!el || el.closest('svg,canvas,script,style')) continue;
      rng.selectNodeContents(n); const b = rng.getBoundingClientRect(); if (b.width < 2 || b.height < 2) continue;
      if (!el.checkVisibility({opacityProperty: true, visibilityProperty: true})) continue;
      if (clipFrac(b, el) < .8) continue; if (effOp(el) < .35) continue;
      const rr = root.getBoundingClientRect(); if (b.right < rr.left || b.left > rr.right || b.bottom < rr.top || b.top > rr.bottom) continue;
      items.push({n, el, b, layer: layerOf(el), txt: n.textContent.trim().slice(0, 24)});
    }
    for (let i = 0; i < items.length; i++) for (let j = i + 1; j < items.length; j++) {
      const a = items[i], c = items[j]; if (a.layer !== c.layer || a.el === c.el || a.el.contains(c.el) || c.el.contains(a.el)) continue;
      const w = Math.min(a.b.right, c.b.right) - Math.max(a.b.left, c.b.left), h = Math.min(a.b.bottom, c.b.bottom) - Math.max(a.b.top, c.b.top); if (w <= 1 || h <= 1) continue;
      const fr = (w * h) / Math.min(a.b.width * a.b.height, c.b.width * c.b.height); if (fr < .2) continue;
      const key = a.txt + ' | ' + c.txt, e = ovHist.get(key) || {key, layer: a.layer, first: t, last: t, n: 0, max: 0, lastFrame: -9};
      e.n++; e.last = t; e.max = Math.max(e.max, fr); e.consec = (e.lastFrame === frameNo - 3) ? (e.consec || 1) + 1 : 1; e.maxConsec = Math.max(e.maxConsec || 1, e.consec); e.lastFrame = frameNo; e.at = [Math.round(a.b.left), Math.round(a.b.top)]; ovHist.set(key, e);
    }
  }
  Q.stop = (opts = {}) => {
    running = false; cancelAnimationFrame(raf);
    const out = {frames: frames.length, dur: frames.length ? frames[frames.length - 1].t : 0, maxDt: 0, spikes: [], fast: {n: 0, max: 0}, flicker: [], overlaps: [], overflow: [...ofl.values()], replaced: Q.replaced ? [...Q.replaced].map(([k, n]) => k + 'x' + n) : [], activity: []};
    Q.replaced = null;
    for (let i = 1; i < frames.length; i++) out.maxDt = Math.max(out.maxDt, frames[i].t - frames[i - 1].t);
    const inside = opts.inside || (() => false);
    const seen = new Map();
    frames.forEach((f, i) => { for (const [id, v] of f.m) { if (!seen.has(id)) seen.set(id, []); seen.get(id)[i] = v; } });
    for (let i = 1; i < frames.length; i++) { let act = 0; for (const [id, arr] of seen) { if (/^o-bot/.test(id)) continue; const a = arr[i - 1], b = arr[i]; if (a && b && a[4] && b[4]) act += Math.abs(b[0] - a[0]) + Math.abs(b[1] - a[1]) + Math.abs(b[3] - a[3]) * .5; } out.activity.push([Math.round(frames[i].t), +act.toFixed(1)]); }
    for (const [id, arr] of seen) {
      const dts = i => Math.max(1, frames[i].t - frames[i - 1].t) / 16.7;
      const norm = (i, k) => { const a = arr[i - 1], b = arr[i]; return a && b && a[4] && b[4] ? (b[k] - a[k]) / dts(i) : 0; };
      for (const k of [0, 1, 2, 3]) for (let i = 1; i < arr.length; i++) {
        const d = norm(i, k), raw = d * dts(i); if (Math.abs(raw) <= 40) continue;
        const nb = Math.max(Math.abs(i > 1 ? norm(i - 1, k) : 0), Math.abs(i + 1 < arr.length ? norm(i + 1, k) : 0));
        if (Math.abs(d) > 2.5 * nb) out.spikes.push({id, axis: 'xywh'[k], at: Math.round(frames[i].t), d: Math.round(raw), nb: Math.round(nb), rawDt: Math.round(frames[i].t - frames[i - 1].t)});
        else { out.fast.n++; out.fast.max = Math.max(out.fast.max, Math.abs(raw)); }
      }
      // visibility transitions
      let tr = 0, last = null, firstOff = -1; for (let i = 0; i < arr.length; i++) { const v = arr[i] ? arr[i][4] : 0; if (last !== null && v !== last) { tr++; } last = v; }
      let pat = arr.map(v => v ? v[4] : 0).join(''); const re = /10+1/.test(pat);
      if (re) out.flicker.push({id, transitions: tr, in: inside(id), pattern: pat.replace(/(.)\1+/g, '$1')});
    }
    out.overlaps = [...ovHist.values()].filter(e => e.maxConsec >= 2).map(e => ({pair: e.key, layer: e.layer, from: Math.round(e.first), to: Math.round(e.last), samples: e.n, maxFrac: +e.max.toFixed(2), at: e.at}));
    out.pageOverflow = {doc: document.documentElement.scrollWidth - innerWidth, home: (() => { const h = document.querySelector('.o-home'); return h ? h.scrollWidth - h.clientWidth : 0; })(), flow: (() => { const h = document.querySelector('.o-flow'); return h ? h.scrollWidth - h.clientWidth : 0; })()};
    out.marks = marks;
    return out;
  };
  // synthetic tap at an element's centre (hit-tested at that point, as a finger would)
  Q.tap = (sels, fallback) => {
    for (const s of [].concat(sels)) { const el = document.querySelector('.oli ' + s.replace(/^\.oli /, '')); if (!el) continue; const b = el.getBoundingClientRect(); if (b.width <= 0 || b.height <= 0) continue; return Q.tapAt(b.left + b.width / 2, b.top + b.height / 2, s); }
    if (fallback) return Q.tapAt(fallback.x, fallback.y, 'fallback'); return null;
  };
  Q.tapAt = (x, y, why) => {
    const el = document.elementFromPoint(x, y); if (!el) return {hit: null};
    const tgt = Q._tgt; Q._tgt = null;
    const o = {bubbles: true, cancelable: true, clientX: x, clientY: y, view: window, pointerId: 1, pointerType: 'touch', isPrimary: true};
    el.dispatchEvent(new PointerEvent('pointerdown', o)); el.dispatchEvent(new PointerEvent('pointerup', o)); el.dispatchEvent(new MouseEvent('click', o));
    const ok = tgt ? (tgt.contains(el) || el.contains(tgt)) : null;
    return {ok, tgtOp: tgt ? +effOp(tgt).toFixed(2) : null, hit: (el.className && el.className.toString().split(' ')[0]) || el.tagName, x: Math.round(x), y: Math.round(y), why, t: Math.round(performance.now() - t0)};
  };
  Q.center = sel => { const el = document.querySelector('.oli ' + sel); if (!el) return null; const b = el.getBoundingClientRect(); return {x: b.left + b.width / 2, y: b.top + b.height / 2}; };
  // state read-outs
  Q.state = () => {
    const r = R(), S = window.oli.state;
    const g = document.querySelector('.oli [data-k="stack:g:Ev"]');
    return {scene: S.scene, busy: S.busy, pop: r.dataset.pop || '', day: !!document.querySelector('.o-day.is-open'), work: !!document.querySelector('.o-pinned.is-open'), group: !!(g && g.classList.contains('is-open')), gathering: document.querySelectorAll('.is-gathering').length, phase: undefined};
  };
  // half-state residue: finite animations still running, plus layout geometry vs the canonical one (render)
  Q.rects = () => { const o = {}, root = R(), flow = root.querySelector('.o-flow'), fr = flow.getBoundingClientRect(), rr = root.getBoundingClientRect(); document.querySelectorAll('.oli [data-k]').forEach(e => { const b = e.getBoundingClientRect(); if (!b.width) return; const inf = flow.contains(e); o[e.dataset.k] = [Math.round((b.left - (inf ? fr.left : rr.left)) * 10) / 10, Math.round((b.top - (inf ? fr.top : rr.top)) * 10) / 10, Math.round(b.width * 10) / 10, Math.round(b.height * 10) / 10]; }); return o; };
  Q.anims = () => document.getAnimations().filter(a => a.playState === 'running' && isFinite(a.effect.getComputedTiming().endTime)).map(a => (a.effect.target && (a.effect.target.dataset && a.effect.target.dataset.k || a.effect.target.className)) + ':' + Math.round(a.effect.getComputedTiming().endTime)).slice(0, 8);
  Q.leftovers = () => { const out = []; document.querySelectorAll('.oli .o-flow [style], .oli .o-pop [style], .oli .o-stage [style]').forEach(e => { const s = e.getAttribute('style') || ''; if (/(^|;\s*)(height|opacity|width|max-height|filter)\s*:/.test(s) && !e.closest('.o-bot') && !/o-dl-card/.test(e.className)) out.push((e.dataset.k || e.className.toString().split(' ')[0]) + ' => ' + s.slice(0, 80)); }); return out; };
})();
