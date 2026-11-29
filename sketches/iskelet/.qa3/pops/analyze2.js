// analysers for interrupts (int), sub-menus (sub) and outcomes (out)
const fs = require('fs'), path = require('path'); const {analyze} = require('./analyze');
const fmt = (v, d = 1) => (+v).toFixed(d);
function domDiff(a, b) { const diffs = []; const nz = t => (t || '').replace(/\s+/g, '').replace(/;$/, ''); for (const k of new Set([...Object.keys(a), ...Object.keys(b)])) { if (k === '__pop' || /o-bot/.test(k) || /^p\d+:/.test(k)) continue; const x = a[k], y = b[k]; if (!x || !y) { diffs.push(`${k}: ${x ? 'removed' : 'added'}`); continue; } if (k === '__root') { if (nz(x.st) !== nz(y.st) || x.cl !== y.cl || x.data !== y.data) diffs.push(`root: ${x.st}|${x.cl}|${x.data} -> ${y.st}|${y.cl}|${y.data}`); continue; } if (nz(x.st) !== nz(y.st)) diffs.push(`${k}: style "${x.st.slice(0, 70)}" -> "${y.st.slice(0, 70)}"`); if (x.cl.split(/\s+/).sort().join(' ') !== y.cl.split(/\s+/).sort().join(' ')) diffs.push(`${k}: class "${x.cl}" -> "${y.cl}"`); } return diffs; }
function seqFlags(frames, ro, srcRest) {
  const out = []; const cards = frames.map(f => f.els.card);
  // snaps (neighbour rule), skipping replacement frames (ghost count changes)
  let repl = [];
  for (let k = 1; k < frames.length; k++) { const a = frames[k - 1], b = frames[k]; if ((a.ghostCards || []).length !== (b.ghostCards || []).length) repl.push(b.i); }
  for (let k = 2; k < frames.length - 1; k++) { const c = cards[k], p = cards[k - 1], q = cards[k - 2], n = cards[k + 1]; if (!c || !p || !q || !n) continue; if (repl.some(r => Math.abs(r - frames[k].i) <= 1)) continue;
    for (const [nm, i, lim] of [['x', 0, 12], ['y', 1, 12], ['w', 2, 12], ['visH', 4, 12], ['rTL', 5, 4]]) { const d = Math.abs(c[i] - p[i]), nb = Math.max(Math.abs(p[i] - q[i]), Math.abs(n[i] - c[i])); if (d > lim && d > 2.2 * nb + 4) out.push({sev: 'major', k: 'snap', msg: `card ${nm} steps ${fmt(d)} px in one frame at frame ${frames[k].i} (neighbours ${fmt(nb)})`}); } }
  // ghosts
  const gh = frames.filter(f => (f.ghostCards || []).length); if (gh.length) { const g0 = gh[0].ghostCards[0], gl = gh[gh.length - 1].ghostCards[0]; let mv = 0, opIncr = 0; for (let k = 1; k < gh.length; k++) { const a = gh[k - 1].ghostCards[0], b = gh[k].ghostCards[0]; if (!a || !b) continue; mv = Math.max(mv, Math.abs(b[1] - a[1]), Math.abs(b[4] - a[4])); if (b[10] > a[10] + .02) opIncr++; }
    out.push({sev: mv > 12 ? 'major' : 'info', k: 'ghost', msg: `a detached closing card fades in the ghost layer for ${gh.length} frames: opacity ${fmt(g0[10], 2)} -> ${fmt(gl[10], 2)}, largest per-frame move ${fmt(mv)} px, opacity rises on ${opIncr} frames`}); }
  // unblurred flash while open
  let flash = 0, ex = null; for (const f of frames) { const c = f.els.card, s = f.els.scrim; if (c && c[10] > .5 && f.pe !== 'none' && s && s[10] < .5 && f.pop === 'thing') { flash++; if (!ex) ex = f.i + ': scrim ' + fmt(s[10], 2); } } if (flash) out.push({sev: 'major', k: 'unblur-open-pop', msg: `scene is pop with a visible card but scrim < 0.5 on ${flash} frames, first frame ${ex}`});
  // choices covered / bot over choices
  let mb = {}; for (const f of frames) for (const m of f.menuHits || []) if (m && !m.ok && m.op > .6) mb[m.l] = (mb[m.l] || 0) + 1; if (Object.keys(mb).length) out.push({sev: 'major', k: 'z-order-menu', msg: `choices covered: ${JSON.stringify(mb)}`});
  return out;
}
function analyzeInt(R) {
  const res = [];
  for (const r of R.runs) { const F = {id: `${R.w}/${R.load}/${R.sc}/${r.name}`, flags: [], nums: {}}; const fl = (sev, k, msg) => F.flags.push({sev, k, msg});
    F.nums.after = r.stAfterSettle.scene + (r.stAfterSettle.cards ? '+cards' + r.stAfterSettle.cards : ''); F.nums.final = r.stFinal.scene;
    const fin = r.stFinal; if (fin.scene !== 'home' || !fin.popHidden || fin.ghosts || fin.lifted || fin.cards) fl('major', 'state', `after the last close: ${JSON.stringify(fin)}`);
    const st = r.stAfterSettle; if ((st.scene === 'pop') !== (!st.popHidden) || (st.scene === 'home' && (st.cards || st.ghosts || st.lifted))) fl('major', 'state-mid', `after settling the sequence: ${JSON.stringify(st)}`);
    if (/^c2o/.test(r.name) && st.scene !== 'pop') fl('minor', 'reopen-lost', `close then re-tap at ${r.tapFrame} frames: pop ended ${st.scene} (the second tap is an intent)`);
    if (/^o2c/.test(r.name) && st.scene !== 'home') fl('minor', 'close-lost', `open then outside tap at ${r.tapFrame} frames: pop ended ${st.scene}`);
    if (/^c2o/.test(r.name) && st.scene === 'pop' && r.restCardAfter && r.restCardBase) { const a = r.restCardAfter, b = r.restCardBase, d = [a[1] - b[1], a[4] - b[4], a[0] - b[0]].map(v => Math.abs(v)); F.nums.restDelta = d.map(v => +fmt(v)); if (Math.max(...d) > 1) fl('major', 'rest-differs', `re-opened card rests at dy ${fmt(a[1] - b[1])} dvisH ${fmt(a[4] - b[4])} dx ${fmt(a[0] - b[0])} from the clean open`); }
    if (st.scene === 'pop' && r.finalEls) { const m = r.finalEls.menu; if (!m || m[3] < 20) fl('major', 'menu-missing', `pop open after settle but the choice menu has height ${m ? fmt(m[3]) : 'none'}`); }
    const d = domDiff(r.dom0, r.dom1); if (d.length) fl('minor', 'leftover', d.slice(0, 3).join(' || '));
    const s0 = r.src0, s1 = r.src1; if (Math.abs(s0.x - s1.x) > .5 || Math.abs(s0.y - s1.y) > .5 || Math.abs(s0.h - s1.h) > .5) fl('minor', 'src-moved', `${JSON.stringify(s0)} vs ${JSON.stringify(s1)}`);
    if (r.errs.length) fl('major', 'console', r.errs.join(' | '));
    for (const x of seqFlags(r.frames, R.ro)) F.flags.push(x);
    res.push(F); }
  return res;
}
function analyzeSub(R) {
  const res = [];
  for (const r of R.res) { const F = {id: `${R.w}/${R.load}/${R.sc}/path${r.path.join('.')}/close-${r.closeHow}`, flags: [], nums: {}}; const fl = (sev, k, msg) => F.flags.push({sev, k, msg});
    const restOpen = r.open[r.open.length - 1].els.card; const ys = []; let maxShift = 0, maxMenuTop = 0;
    for (const s of r.steps) { for (const f of s.frames) { const c = f.els.card; if (c && restOpen) maxShift = Math.max(maxShift, Math.abs(c[1] - restOpen[1]), Math.abs(c[4] - restOpen[4]) > .5 && f.i > 20 ? Math.abs(c[4] - restOpen[4]) : 0); } }
    F.nums.cardShiftWhileMenuChanges = +fmt(maxShift); if (maxShift > 1) fl('minor', 'card-moves', `the card moves ${fmt(maxShift)} px while the menu steps ${r.steps.map(s => s.parts.join('/')).join(' > ')}`);
    // menu bottom vs phone bottom
    let off = 0; for (const s of r.steps) for (const f of s.frames) { const m = f.els.menu; if (m && m[1] + m[3] > R.ro[3] + 1) off = Math.max(off, m[1] + m[3] - R.ro[3]); } if (off > 0) fl('major', 'menu-off-screen', `menu bottom is ${fmt(off)} px below the screen bottom at the deepest step`);
    // bot over choices
    let botOver = 0; for (const s of r.steps.concat([{frames: r.close}])) for (const f of s.frames) { const b = f.els.bot, m = f.els.menu; if (b && m && b[10] > .3 && !f.botBehind && f.pe !== 'none') { const ix = Math.min(b[0] + b[2], m[0] + m[2]) - Math.max(b[0], m[0]), iy = Math.min(b[1] + b[3], m[1] + m[3]) - Math.max(b[1], m[1]); if (ix > 6 && iy > 6) botOver++; } } if (botOver) fl('minor', 'bot-over-menu', `the bot rectangle overlaps the menu on ${botOver} frames with the bot in front`);
    const all = {phases: {open: r.open, close: r.close}, rest: r.restSub, src0: r.src0, src1: r.src1, ro: R.ro, table: R.table, dom0: r.dom0, dom1: r.dom1, state1: Object.assign({scene: r.st.scene, popHidden: r.st.popHidden, ghosts: r.st.ghosts, lifted: r.st.lifted}), errs: r.errs, w: R.w, load: R.load, sc: R.sc, variant: 'sub', mode: 'style', pre: null};
    const A = analyze(all); for (const x of A.flags) if (['snap', 'origin-close', 'text-cut', 'unblur-early', 'z-order-menu', 'reappear', 'opacity-jump', 'leftover', 'state', 'console', 'child-jump'].includes(x.k)) { if (x.k === 'origin-close' || x.k === 'text-cut' || x.k === 'unblur-early') F.flags.push(x); else F.flags.push(x); }
    F.nums.origin = A.nums.originClose; F.nums.scrimClose = A.nums.scrimClose;
    res.push(F); }
  return res;
}
function analyzeOut(R) {
  const res = [];
  for (const r of R.res) { const F = {id: `${R.w}/${R.load}/${R.sc}/${r.ending}`, flags: [], nums: {}}; const fl = (sev, k, msg) => F.flags.push({sev, k, msg});
    F.nums.srcClassAfterChoice = r.srcCls; F.nums.stAfterChoice = r.st1.scene; F.nums.stAfterClose2 = r.st2;
    // card geometry while choosing: lands where?
    const lastCard = [...r.choose].reverse().find(f => f.els.card); const sr = r.choose[r.choose.length - 1].srcRect; if (lastCard && sr) { const c = lastCard.els.card; F.nums.lastCardFrame = lastCard.i; F.nums.landOffset = {dy: +fmt(R.ro[1] + c[1] - sr.y), dvisH: +fmt(c[4] - sr.h), dw: +fmt(c[2] - sr.w)}; if (Math.abs(R.ro[1] + c[1] - sr.y) > 3 || Math.abs(c[4] - sr.h) > 3) fl('major', 'land-offset', `the pop's last frame is off the row's new form (${r.srcCls}): dy ${fmt(R.ro[1] + c[1] - sr.y)} dvisH ${fmt(c[4] - sr.h)}`); }
    for (const x of seqFlags(r.choose.concat(r.re).concat(r.close2), R.ro)) F.flags.push(x);
    // row appears at its new size while the card still covers: check src opacity series
    let both = 0; for (const f of r.choose) { const c = f.els.card, s = f.els.src; if (c && c[10] > .5 && s && s[10] > .5) both++; } if (both) fl('minor', 'double', `card and row both visible on ${both} frames after the choice`);
    if (r.st2.scene !== 'home' || r.st2.ghosts || r.st2.lifted) fl('major', 'state', JSON.stringify(r.st2));
    if (r.errs.length) fl('major', 'console', r.errs.join(' | '));
    res.push(F); }
  return res;
}
module.exports = {analyzeInt, analyzeSub, analyzeOut, domDiff};
if (require.main === module) { const dir = path.join(__dirname, '..', 'results', 'pops'); const pat = new RegExp(process.argv[2] || '-(int|sub|out)\\.json'); for (const f of fs.readdirSync(dir).filter(f => pat.test(f)).sort()) { const R = JSON.parse(fs.readFileSync(path.join(dir, f))); const A = /-int\.json/.test(f) ? analyzeInt(R) : /-sub\.json/.test(f) ? analyzeSub(R) : analyzeOut(R); for (const F of A) { console.log('==', F.id, JSON.stringify(F.nums).slice(0, 300)); for (const x of F.flags) console.log('  ', x.sev, x.k, '|', x.msg.slice(0, 260)); } } }
