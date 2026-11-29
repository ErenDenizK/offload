// variants: interrupts, sub-menus, outcomes.  usage: node run2.js <w> <kind: int|sub|out> [scenario] [--load=..] [--reduced] [--top=..]
const {launch, FRAME, sleep} = require('./lib');
const {S, K} = require('./scenarios');
const fs = require('fs'), path = require('path');
const args = process.argv.slice(2).filter(a => !a.startsWith('--')), flags = process.argv.slice(2).filter(a => a.startsWith('--'));
const W = +args[0] || 390, KIND = args[1] || 'int', SF = args[2] || '', REDUCED = flags.includes('--reduced'), LOADF = (flags.find(f => f.startsWith('--load=')) || '').slice(7), TOPF = (flags.find(f => f.startsWith('--top=')) || '').slice(6);
const OUT = path.join(__dirname, '..', 'results', 'pops'); fs.mkdirSync(OUT, {recursive: true});
const tag = (REDUCED ? 'red-' : '') + (TOPF ? 'top' + TOPF + '-' : '');
(async () => {
  const L = await launch({w: W, reduced: REDUCED}); const P = 70; await L.rate(FRAME / P);
  const pad = async t0 => { const d = P - (Date.now() - t0); if (d > 0) await sleep(d); };
  const ro = await L.ev(() => { const b = document.querySelector('.oli').getBoundingClientRect(); return [b.left, b.top, b.width, b.height]; });
  const outside = () => [ro[0] + 10, ro[1] + 22];
  const stateOf = () => L.ev(() => ({scene: window.oli.state.scene, pop: document.querySelector('.oli').dataset.pop || '', popHidden: document.querySelector('.o-pop').hidden, ghosts: document.querySelectorAll('.o-ghosts > *').length, lifted: document.querySelectorAll('.is-lifted').length, cards: document.querySelectorAll('.o-pop-card').length}));
  const srcSelOf = sc => sc.srcSel || K(sc.key);
  async function prepare(sc, load) { await L.load(load); L.errs.length = 0; if (sc.setup) await sc.setup(L); const top = TOPF ? +TOPF : sc.top; if (top != null) await L.place(srcSelOf(sc), top); else await L.settle(300); }
  const mkSpec = sc => ({targets: Object.assign({src: srcSelOf(sc), pin: K('pin:donem'), pinb: K('pin:donem#b'), pinshare: K('share:donem')}, sc.targets || {})});
  async function frames(n, spec, srcSel, hooks) { const fr = []; for (let i = 0; i < n; i++) { const tf = Date.now(); if (hooks && hooks[i]) { const r = await hooks[i](i); if (r) hooks['r' + i] = r; } await L.step(1, 0); const s = await L.sampleOnce(spec); s.i = i; s.t = (i + 1) * FRAME; s.srcRect = await L.rect(srcSel); fr.push(s); await pad(tf); } return fr; }
  async function openAct(sc) { if (sc.tapPt) { const [x, y] = await sc.tapPt(L); return L.tapAt(x, y); } return L.tap(sc.tapSel); }
  const rows = [];
  const save = (name, o) => fs.writeFileSync(path.join(OUT, `${W}-${tag}${name}.json`), JSON.stringify(o));
  const list = Object.values(S).filter(s => !SF || s.id === SF || (SF.endsWith('*') && s.id.startsWith(SF.slice(0, -1))));
  for (const sc of list) for (const load of (LOADF ? [LOADF] : sc.loads || (sc.load === 'light' ? ['light'] : [sc.load]))) {
    const srcSel = srcSelOf(sc), spec = mkSpec(sc);
    try {
      if (KIND === 'int') {
        // base timing
        await prepare(sc, load); const dom0 = await L.dom(); const src0 = await L.rect(srcSel); const pt = await L.centerOf(srcSel);
        const t0 = await frames(40, spec, srcSel, {0: () => openAct(sc)}); const settleIdx = fr => { let last = 0; for (let i = 1; i < fr.length; i++) { const a = fr[i - 1].els.card, b = fr[i].els.card; if (!a && !b) continue; if (!a || !b) { last = i; continue; } if (Math.abs(a[1] - b[1]) > .15 || Math.abs(a[4] - b[4]) > .15 || Math.abs(a[5] - b[5]) > .15) last = i; } return last; };
        const To = settleIdx(t0) + 1; await L.settle(800); const restCard = (await L.sampleOnce(spec)).els.card; const tc = await frames(46, spec, srcSel, {0: async () => { const [x, y] = outside(); await L.tapAt(x, y); }}); const Tc = settleIdx(tc) + 1; await L.settle(1500);
        const runs = [];
        const finish = async (name, fr, extra) => { const st1 = await stateOf(); await L.settle(1600); const st = await stateOf(); const sample = await L.sampleOnce(spec); let closedClean = null, dom1 = null, src1 = null;
          // final close if still open, then check cleanliness
          if (st.scene === 'pop') { const [x, y] = outside(); await L.tapAt(x, y); await L.settle(1800); }
          const stF = await stateOf(); dom1 = await L.dom(); src1 = await L.rect(srcSel);
          runs.push(Object.assign({name, frames: fr, stAfterSettle: st, stFinal: stF, dom0, dom1, src0, src1, restCardAfter: sample.els.card, restCardBase: restCard, finalEls: sample.els, errs: L.errs.slice()}, extra || {})); L.errs.length = 0; await L.settle(400); };
        for (const pct of [.25, .5, .75]) {
          // open → close at pct
          await prepare(sc, load); { const f = Math.max(1, Math.round(pct * To)); const fr = await frames(f + 50, spec, srcSel, {0: () => openAct(sc), [f]: async () => { const [x, y] = outside(); await L.tapAt(x, y); }}); await finish(`o2c-${pct * 100}`, fr, {tapFrame: f}); }
          // close → reopen at pct
          await prepare(sc, load); await openAct(sc); await L.settle(1200); { const f = Math.max(1, Math.round(pct * Tc)); const [x, y] = outside(); const fr = await frames(f + 60, spec, srcSel, {0: () => L.tapAt(x, y), [f]: () => L.tapAt(pt[0], pt[1])}); await finish(`c2o-${pct * 100}`, fr, {tapFrame: f}); }
        }
        // five rapid taps on the same point, 6 frames (100 ms) apart
        await prepare(sc, load); { const hooks = {}; [0, 6, 12, 18, 24].forEach(f => hooks[f] = () => L.tapAt(pt[0], pt[1])); const fr = await frames(24 + 60, spec, srcSel, hooks); await finish('rapid5', fr, {tapFrames: [0, 6, 12, 18, 24]}); }
        // five rapid taps, alternating the thing and the outside
        await prepare(sc, load); { const hooks = {}; const [ox, oy] = outside(); [0, 6, 12, 18, 24].forEach((f, k) => hooks[f] = () => k % 2 ? L.tapAt(ox, oy) : L.tapAt(pt[0], pt[1])); const fr = await frames(24 + 60, spec, srcSel, hooks); await finish('rapid5-alt', fr, {tapFrames: [0, 6, 12, 18, 24]}); }
        save(`${sc.id}-${load}-int`, {sc: sc.id, w: W, load, To, Tc, ro, table: await L.table(), runs});
        console.log(W, load, sc.id, 'int done', runs.map(r => r.name + ':' + r.stFinal.scene + '/' + r.stAfterSettle.scene).join(' '));
      } else if (KIND === 'sub') {
        const paths = sc.paths || [[1], [1, 1], [2], [2, 2], [3]];
        const res = [];
        for (const pth of paths) {
          for (const closeHow of ['outside', 'head']) {
            await prepare(sc, load); const dom0 = await L.dom(); const src0 = await L.rect(srcSel);
            const open = await frames(36, spec, srcSel, {0: () => openAct(sc)}); await L.settle(700);
            const steps = []; let ok = true;
            for (const i of pth) { const n0 = await L.ev(() => document.querySelectorAll('.o-pop .o-menu-part').length); if (i >= n0) { ok = false; break; } const fr = await frames(34, spec, srcSel, {0: () => L.tap(`.o-pop .o-menu-part[data-i="${i}"]`)}); steps.push({i, frames: fr, parts: await L.ev(() => [...document.querySelectorAll('.o-pop .o-menu-part,.o-pop .o-menu-head')].map(e => e.textContent.trim()))}); }
            if (!ok) { await L.tapAt(...outside()); await L.settle(1500); continue; }
            await L.settle(500); const restSub = await L.sampleOnce(spec);
            const back = []; if (closeHow === 'head' ) { /* tap the menu head: goes back one step, then close */ if (pth.length) { const fr = await frames(30, spec, srcSel, {0: () => L.tap('.o-pop .o-menu-head')}); back.push({frames: fr}); await L.settle(400); } }
            const close = await frames(50, spec, srcSel, {0: async () => closeHow === 'head' ? L.tap('.o-pop-head') : L.tapAt(...outside())});
            await L.settle(1600); const st = await stateOf(); const dom1 = await L.dom(); const src1 = await L.rect(srcSel);
            res.push({path: pth, closeHow, open, steps, back, close, restSub, st, dom0, dom1, src0, src1, errs: L.errs.slice()}); L.errs.length = 0;
          }
        }
        save(`${sc.id}-${load}-sub`, {sc: sc.id, w: W, load, ro, table: await L.table(), res});
        console.log(W, load, sc.id, 'sub done', res.length);
      } else if (KIND === 'out') {
        // outcomes: choose the ending, watch the pop close into the changed row, re-open it, close again
        const endings = sc.endings || [{name: 'bitti', i: 0}, {name: 'birak', i: 2}];
        const res = [];
        for (const e of endings) {
          await prepare(sc, load); const dom0 = await L.dom(); const src0 = await L.rect(srcSel);
          const open = await frames(36, spec, srcSel, {0: () => openAct(sc)}); await L.settle(800);
          const n0 = await L.ev(() => document.querySelectorAll('.o-pop .o-menu-part').length); if (e.i >= n0) continue;
          let path1 = e.path || [e.i]; const pre = []; for (const i of path1.slice(0, -1)) { await L.tap(`.o-pop .o-menu-part[data-i="${i}"]`); await L.settle(900); }
          const choose = await frames(90, spec, srcSel, {0: () => L.tap(`.o-pop .o-menu-part[data-i="${path1[path1.length - 1]}"]`)}); await L.settle(1800);
          const st1 = await stateOf(); const srcCls = await L.ev(s => { const e = document.querySelector('.oli ' + s); return e ? e.className.toString() : null; }, srcSel);
          const re = await frames(40, spec, srcSel, {0: () => L.tap(srcSel)}); await L.settle(1000); const restRe = await L.sampleOnce(spec);
          const close2 = await frames(50, spec, srcSel, {0: () => L.tapAt(...outside())}); await L.settle(1600); const st2 = await stateOf(); const src1 = await L.rect(srcSel);
          res.push({ending: e.name, open, choose, re, close2, restRe, st1, st2, srcCls, dom0, src0, src1, errs: L.errs.slice()}); L.errs.length = 0;
        }
        save(`${sc.id}-${load}-out`, {sc: sc.id, w: W, load, ro, table: await L.table(), res});
        console.log(W, load, sc.id, 'out done', res.length);
      }
    } catch (e) { console.log('FAIL', sc.id, load, e.message.slice(0, 300)); }
  }
  await L.browser.close();
})();
