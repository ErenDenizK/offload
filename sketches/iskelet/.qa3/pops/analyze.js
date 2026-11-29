// usage: node analyze.js <result.json>... ; prints per-result findings (JSON when --json)
const fs = require('fs');
const files = process.argv.slice(2).filter(a => !a.startsWith('--'));
const fmt = (v, d = 1) => (+v).toFixed(d);
const cd = (a, b) => Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1]), Math.abs(a[2] - b[2]));
const rgb = a => a ? a.join(',') : '-';

function analyze(R) {
  const F = {id: `${R.w}/${R.load}/${R.sc}/${R.variant}${R.reduced ? '/reduced' : ''}`, flags: [], nums: {}};
  if (R.crash) { F.flags.push({sev: 'blocker', k: 'crash', msg: R.crash}); return F; }
  const T = R.table || [];
  const sty = id => T[id] || {};
  const flag = (sev, k, msg, extra) => F.flags.push(Object.assign({sev, k, msg}, extra || {}));
  const ro = R.ro, s0 = R.src0 || {x:0,y:0,w:0,h:0,rtl:0,rbl:0}, s1 = R.src1 || s0;
  const open = R.phases.open || [], close = R.phases.close || [];
  const first = open.find(f => f.els.card), fcard = first && first.els.card;
  // ---- origin
  if (fcard) { const dx = ro[0] + fcard[0] - s0.x, dy = ro[1] + fcard[1] - s0.y, dw = fcard[2] - s0.w, dh = fcard[4] - s0.h; F.nums.originOpen = {dx: +fmt(dx), dy: +fmt(dy), dw: +fmt(dw), dvh: +fmt(dh), rTop: +fmt(fcard[5]), srcRtl: s0.rtl, srcRbl: s0.rbl};
    if (Math.abs(dx) > 2 || Math.abs(dy) > 2 || Math.abs(dw) > 2 || Math.abs(dh) > 2) flag('major', 'origin-open', `card at first frame is off the touched element: dx ${fmt(dx)} dy ${fmt(dy)} dw ${fmt(dw)} dvisH ${fmt(dh)} px`, {num: F.nums.originOpen});
    if (Math.abs(fcard[5] - s0.rtl) > 1.5 || Math.abs(fcard[8] - s0.rbl) > 1.5) flag('minor', 'radius-origin', `first-frame radius top/bottom ${fmt(fcard[5])}/${fmt(fcard[8])} vs touched element ${s0.rtl}/${s0.rbl}`); }
  else if (R.openTapRes && R.openTapRes.hit) flag('blocker', 'no-pop', `tap hit ${R.openTapRes.hit} but no .o-pop-card appeared in ${open.length} frames`);
  let lastCard = null; for (const f of close) if (f.els.card) lastCard = f;
  if (lastCard) { const c = lastCard.els.card, dx = ro[0] + c[0] - s1.x, dy = ro[1] + c[1] - s1.y, dh = c[4] - s1.h; F.nums.originClose = {dx: +fmt(dx), dy: +fmt(dy), dvh: +fmt(dh), rTop: +fmt(c[5]), rBot: +fmt(c[8]), lastFrame: lastCard.i};
    if (Math.abs(dx) > 2 || Math.abs(dy) > 2 || Math.abs(dh) > 2) flag('major', 'origin-close', `last card frame is off the row it lands on: dx ${fmt(dx)} dy ${fmt(dy)} dvisH ${fmt(dh)} px`, {num: F.nums.originClose}); }
  // ---- jumps / vanish across both phases
  const J = {};
  const track = (ph, name) => {
    const cs = ph.filter(f => f.els.card);
    for (let k = 1; k < cs.length; k++) { const f = cs[k], p = cs[k - 1], n = cs[k + 1], q = cs[k - 2], c = f.els.card, pc = p.els.card;
      for (const [nm, i, lim] of [['x', 0, 12], ['y', 1, 12], ['w', 2, 12], ['visH', 4, 12], ['rTL', 5, 4], ['rBL', 8, 4]]) { const d = Math.abs(c[i] - pc[i]); if (d <= lim) continue;
        const nb = Math.max(q ? Math.abs(pc[i] - q.els.card[i]) : 0, n ? Math.abs(n.els.card[i] - c[i]) : 0); const kind = d > 2.2 * nb + 4 ? 'snap' : 'fast'; const key = name + nm + kind; J[key] = J[key] || {n: 0, max: 0, first: f.i, name, q: nm, kind}; J[key].n++; if (d > J[key].max) { J[key].max = d; J[key].at = f.i; J[key].nb = nb; } } }
    let prev = null, seenGone = false, wasVisible = false;
    for (const f of ph) { const c = f.els.card;
      if (prev && prev.els.card && c) { const p = prev.els.card; const dop = Math.abs(c[10] - p[10]); if (dop > .3) flag('major', 'opacity-jump', `${name} card effective opacity ${fmt(p[10], 2)} → ${fmt(c[10], 2)} in one frame (frame ${f.i})`);
        for (let i = 0; i < f.kids.length; i++) { const a = f.kids[i], b = prev.kids[i]; if (!b || a[0] !== b[0]) continue; const dxk = Math.abs((a[1] - c[0]) - (b[1] - p[0])), dyk = Math.abs((a[2] - c[1]) - (b[2] - p[1])); if (dxk > 12 || dyk > 12) flag('major', 'child-jump', `${name} head child .${a[0]} moves ${fmt(dxk)}/${fmt(dyk)} px relative to its card in one frame (frame ${f.i})`); } }
      if (c) { if (seenGone && wasVisible) flag('major', 'reappear', `${name} card reappears after being absent (frame ${f.i})`); wasVisible = true; } else if (wasVisible) seenGone = true;
      prev = f; }
  };
  track(open, 'open'); track(close, 'close');
  for (const j of Object.values(J)) flag(j.kind === 'snap' ? 'major' : 'minor', j.kind === 'snap' ? 'snap' : 'fast-travel', `${j.name}: card ${j.q} moves ${fmt(j.max)} px in one frame (limit ${j.q.startsWith('r') ? 4 : 12}) on ${j.n} frames, worst at frame ${j.at} (neighbouring frames ${fmt(j.nb)} px: ${j.kind === 'snap' ? 'a step, not the spring' : 'spring velocity'})`);
  // ---- head children clipped by the card's visible height / cut sides
  for (const [ph, nm] of [[open, 'open'], [close, 'close']]) { let n = 0, ex = null; for (const f of ph) { const c = f.els.card; if (!c || c[10] < .3) continue; for (const k of f.kids) { if (!/title|meta/.test(k[0])) continue; const bottom = k[2] + k[4]; if (k[6] > .3 && (bottom > c[1] + c[4] + .5 || k[1] < c[0] - 1 || k[1] + k[3] > c[0] + c[2] + 1)) { n++; if (!ex) ex = `frame ${f.i} .${k[0]} bottom ${fmt(bottom)} vs visible bottom ${fmt(c[1] + c[4])}`; } } } if (n) flag('major', 'text-cut', `${nm}: head text is cut by the card clip / edges in ${n} samples, first ${ex}`); }
  // ---- z-order
  for (const [ph, nm] of [[open, 'open']]) { let bad = {}; for (const f of ph) { const c = f.els.card; if (!c || c[10] < .6 || !f.hits) continue; f.hits.forEach(h => { if (h !== 'o-pop-card' && h !== 'o-pop-talk') bad[h] = (bad[h] || 0) + 1; }); } if (Object.keys(bad).length) flag('major', 'z-order', `${nm}: element at the card's centre/left/right is not the card: ${JSON.stringify(bad)}`);
    let mb = {}; for (const f of ph) for (const m of f.menuHits || []) if (m && !m.ok && m.op > .6) mb[m.l] = (mb[m.l] || 0) + 1; if (Object.keys(mb).length) flag('major', 'z-order-menu', `${nm}: choice parts covered by another layer while visible: ${JSON.stringify(mb)}`); }
  // ---- scrim / flash of unblurred home
  const prog = (f, ph) => { const c = f.els.card; if (!c) return null; const rest = R.rest && R.rest.els.card; if (!rest) return null; const from = fcard; if (!from) return null; const full = rest[4] - from[4]; return full ? (c[4] - from[4]) / full : null; };
  { let flash = 0, ex = null; for (const f of close) { const c = f.els.card; if (!c || c[10] < .5) continue; const sc = f.els.scrim ? f.els.scrim[10] : 1; const rest = R.rest && R.rest.els.card; const dist = Math.abs(ro[1] + c[1] - s1.y) + Math.abs(c[4] - s1.h); if (sc < .2 && dist > 12) { flash++; if (!ex) ex = `frame ${f.i}: scrim ${fmt(sc, 2)}, card still ${fmt(dist)} px from its row`; } } if (flash) flag('major', 'unblur-early', `closing: the home is unblurred (scrim < 0.2) while the card is still > 12 px from its row, ${flash} frames; first ${ex}`); }
  { let flash = 0, ex = null; for (const f of open) { const c = f.els.card; if (!c) continue; const sc = f.els.scrim ? f.els.scrim[10] : 1; const rest = R.rest && R.rest.els.card; if (!rest) break; const moved = Math.abs(c[1] - (fcard ? fcard[1] : c[1])) + Math.abs(c[4] - (fcard ? fcard[4] : c[4])); if (sc < .3 && moved > 20) { flash++; if (!ex) ex = `frame ${f.i}: scrim ${fmt(sc, 2)} while card has moved ${fmt(moved)} px`; } } if (flash) flag('minor', 'unblur-open', `opening: card well under way while home is still mostly sharp (${flash} frames); first ${ex}`); }
  // scrim series (for numbers)
  F.nums.scrimOpen = open.filter((f, i) => i % 4 === 0).map(f => f.els.scrim ? +fmt(f.els.scrim[10], 2) : null);
  F.nums.scrimClose = close.filter((f, i) => i % 4 === 0).map(f => f.els.scrim ? +fmt(f.els.scrim[10], 2) : null);
  F.nums.Topen = R.Topen; F.nums.Tclose = R.Tclose;
  // ---- computed colour of the card vs the touched element
  const pre = R.pre && R.pre.els.src, restC = R.rest && R.rest.els.card, restH = R.rest && R.rest.els.head;
  if (pre && restC) { const a = sty(pre[11]), b = sty(restC[11]); F.nums.styleSrc = {bg: a.bg, bgi: (a.bgi || '').slice(0, 160), sh: a.sh}; F.nums.styleCard = {bg: b.bg, bgi: (b.bgi || '').slice(0, 160), sh: b.sh};
    if (a.bg !== b.bg) flag('major', 'bg-colour', `row background-colour ${a.bg} ≠ card ${b.bg}`);
    const norm = s => (s || '').replace(/at [\d.]+px [\d.%]+px?/g, 'at').replace(/at [\d.]+px [\d.]+%/g, 'at');
    if (norm(a.bgi) !== norm(b.bgi)) flag('major', 'bg-image', `row background-image ≠ card background-image`, {src: (a.bgi || '').slice(0, 300), card: (b.bgi || '').slice(0, 300)}); }
  // card style changes across frames
  for (const [ph, nm] of [[open, 'open'], [close, 'close']]) { const ids = new Set(), ch = []; let pv = null; for (const f of ph) { const c = f.els.card; if (!c) continue; const st = sty(c[11]); const key = st.bg + '|' + st.bgi; if (pv != null && key !== pv) ch.push(f.i); pv = key; ids.add(key); } if (ch.length) flag('major', 'card-bg-change', `${nm}: card background changes at frames ${ch.slice(0, 6).join(',')}`); }
  // shadow transitions: count distinct shadow strings and the biggest per-frame change of the main shadow alpha
  // ---- pixel colour
  if (R.mode === 'pixel') {
    const trace = []; for (const ph of [['open', open], ['close', close]]) for (const f of ph[1]) if (f.px) trace.push({ph: ph[0], i: f.i, on: f.pxOn, px: f.px, home: f.pxHome});
    F.nums.px = {src0: R.pxSrc0 && R.pxSrc0.map(rgb), restCard: R.pxRest && R.pxRest.map(rgb), src1: R.pxSrc1 && R.pxSrc1.map(rgb)};
    // origin colour: src rest vs first card frame
    const tf = trace.find(t => t.ph === 'open' && t.on === 'card'); if (tf && R.pxSrc0) { const d = [0, 1].map(i => cd(R.pxSrc0[i], tf.px[i])); F.nums.pxOriginDelta = d; if (Math.max(...d) > 6) flag('major', 'colour-origin', `first card frame vs row at rest: Δ ${d.join('/')} (row ${R.pxSrc0.slice(0, 2).map(rgb).join(' | ')}; card ${tf.px.slice(0, 2).map(rgb).join(' | ')})`); }
    if (R.pxRest && R.pxSrc0) { const d = [0, 1].map(i => cd(R.pxSrc0[i], R.pxRest[i])); F.nums.pxRestDelta = d; if (Math.max(...d) > 8) flag('major', 'colour-rest', `lifted card at rest vs the row it came from: Δ ${d.join('/')} (row ${R.pxSrc0.slice(0, 2).map(rgb).join(' | ')}; card ${R.pxRest.slice(0, 2).map(rgb).join(' | ')})`); }
    const transparentSrc = pre && sty(pre[11]).bg === 'rgba(0, 0, 0, 0)' && sty(pre[11]).bgi === 'none';
    if (R.pxSrc1 && R.pxSrc0 && !transparentSrc) { const d = [0, 1, 2].map(i => cd(R.pxSrc0[i], R.pxSrc1[i])); F.nums.pxLandDelta = d; if (Math.max(...d) > 6) flag('major', 'colour-land', `row after close vs before: Δ ${d.join('/')} (before ${R.pxSrc0.map(rgb).join(' | ')}; after ${R.pxSrc1.map(rgb).join(' | ')})`); }
    // frame-to-frame steps on the card, and hand-over
    for (const phn of ['open', 'close']) { const tr = trace.filter(t => t.ph === phn); let worst = {d: 0}; for (let i = 1; i < tr.length; i++) { if (tr[i].on !== tr[i - 1].on) continue; for (const p of [0, 1]) { const d = cd(tr[i].px[p], tr[i - 1].px[p]); if (d > worst.d) worst = {d, i: tr[i].i, p, a: rgb(tr[i - 1].px[p]), b: rgb(tr[i].px[p])}; } } F.nums['pxStep' + phn] = worst; if (worst.d > 6) flag('major', 'colour-step', `${phn}: colour step of ${worst.d} between consecutive frames at frame ${worst.i}, point ${worst.p}: ${worst.a} → ${worst.b}`); }
    const tr = trace.filter(t => t.ph === 'close'); for (let i = 1; i < tr.length; i++) if (tr[i - 1].on === 'card' && tr[i].on === 'src') { const d = [0, 1].map(k => cd(tr[i - 1].px[k], tr[i].px[k])); F.nums.pxHandover = {frame: tr[i].i, d, card: tr[i - 1].px.slice(0, 2).map(rgb), src: tr[i].px.slice(0, 2).map(rgb)}; if (Math.max(...d) > 6) flag('major', 'colour-handover', `hand-over card → row at close frame ${tr[i].i}: Δ ${d.join('/')} (${tr[i - 1].px.slice(0, 2).map(rgb).join(' | ')} → ${tr[i].px.slice(0, 2).map(rgb).join(' | ')})`); break; }
    // the home beside: does the unblurred home flash? record home point trace
    F.nums.pxHomeClose = tr.filter((t, i) => i % 6 === 0).map(t => rgb(t.home));
  }
  // ---- leftovers
  { const a = R.dom0, b = R.dom1, diffs = []; const skip = k => /^p\d+:/.test(k); const keys = new Set([...Object.keys(a), ...Object.keys(b)]);
    for (const k of keys) { if (k === '__pop') continue; const x = a[k], y = b[k]; if (!x || !y) { if (!skip(k)) diffs.push(`${k}: ${x ? 'removed' : 'added'}`); continue; } if (k === '__root') { if (x.st !== y.st || x.cl !== y.cl || x.data !== y.data) diffs.push(`root: style "${x.st}"→"${y.st}" class "${x.cl}"→"${y.cl}" data ${x.data}→${y.data}`); continue; } const nz = t => t.replace(/\s+/g, '').replace(/;$/, ''); if (/o-bot/.test(k)) continue; if (nz(x.st) !== nz(y.st)) diffs.push(`${k}: style "${x.st.slice(0, 80)}" → "${y.st.slice(0, 80)}"`); const cx = x.cl.split(/\s+/).sort().join(' '), cy = y.cl.split(/\s+/).sort().join(' '); if (cx !== cy) diffs.push(`${k}: class "${x.cl}" → "${y.cl}"`); }
    // anonymous styled elements: compare count of inline-styled nodes
    const pa = Object.keys(a).filter(k => skip(k) && !/o-bot/.test(k)).length, pb = Object.keys(b).filter(k => skip(k) && !/o-bot/.test(k)).length; if (pa !== pb) diffs.push(`anonymous inline-styled elements ${pa} → ${pb}`);
    F.nums.domDiff = diffs.slice(0, 12); if (diffs.length) flag('minor', 'leftover', `after close the DOM differs from before open: ${diffs.slice(0, 4).join(' || ')}`, {all: diffs}); }
  const st = R.state1; if (st && (st.scene !== 'home' || !st.popHidden || st.ghosts || st.lifted)) flag('major', 'state', `after close: ${JSON.stringify(st)}`);
  if (s0 && s1 && (Math.abs(s0.x - s1.x) > .5 || Math.abs(s0.y - s1.y) > .5 || Math.abs(s0.w - s1.w) > .5 || Math.abs(s0.h - s1.h) > .5)) flag('minor', 'src-moved', `touched element rect before/after: ${JSON.stringify(s0)} vs ${JSON.stringify(s1)}`);
  if (R.errs && R.errs.length) flag('major', 'console', R.errs.join(' | '));
  return F;
}
module.exports = {analyze};
if (require.main === module) { for (const f of files) { const R = JSON.parse(fs.readFileSync(f)); const F = analyze(R); console.log('==', F.id); console.log(' nums', JSON.stringify(F.nums).slice(0, 1400)); for (const x of F.flags) console.log(' ', x.sev, x.k, x.msg); } }
