// usage: node run.js <w> <load|scenario-load> <mode: style|pixel> [scenarioFilter] [variantFilter] [--reduced]
const {launch, decodePNG, FRAME, sleep} = require('./lib');
const {S, K} = require('./scenarios');
const fs = require('fs'), path = require('path');
const args = process.argv.slice(2).filter(a => !a.startsWith('--')), flags = process.argv.slice(2).filter(a => a.startsWith('--'));
const W = +args[0] || 390, MODE = args[1] || 'style', SF = args[2] || '', VF = args[3] || '', REDUCED = flags.includes('--reduced'), LOADF = (flags.find(f => f.startsWith('--load=')) || '').slice(7), TOPF = (flags.find(f => f.startsWith('--top=')) || '').slice(6);
const PIXEL = MODE === 'pixel';
const OUT = path.join(__dirname, '..', 'results', 'pops'); fs.mkdirSync(OUT, {recursive: true});
const tag = (REDUCED ? 'red-' : '') + (TOPF ? 'top' + TOPF + '-' : '');

async function main() {
  const L = await launch({w: W, reduced: REDUCED});
  L.pace = 0;
  const ro = await L.ev(() => { const b = document.querySelector('.oli').getBoundingClientRect(); return [b.left, b.top, b.width, b.height]; });
  const P = PIXEL ? 170 : 70; await L.rate(FRAME / P); const pad = async t0 => { const d = P - (Date.now() - t0); if (d > 0) await sleep(d); };
  const pxHome = [ro[0] + 6, ro[1] + 110];
  const out = (name, o) => fs.writeFileSync(path.join(OUT, `${W}-${tag}${name}.json`), JSON.stringify(o));
  const centerOutside = () => [ro[0] + 10, ro[1] + 22];
  // colour probe points for a rect (viewport coords): top-middle, right-middle, plus bottom-middle
  const ptsRect = (x, y, w, h) => [[x + w * .5, y + 4], [x + w - 14, y + h / 2], [x + w * .5, y + h - 4]];
  async function px(points) { const img = decodePNG(await L.shot(null)); return points.map(p => img.patch(p[0], p[1])); }
  // sample frames; in pixel mode also take colour patches at the thing's place (card if present else src)
  async function frames(n, spec, srcSel, hooks = {}) {
    const refresh = async () => { const r = await L.rect(srcSel); return r; };
    const fr = [];
    const mk = async (i, f) => {
      if (PIXEL) { const c = f.els.card, hd = f.els.head; let rect;
        if (c && c[10] > .05 && c[4] > 8) rect = [f.ro[0] + c[0], f.ro[1] + c[1], c[2], Math.min(c[4], hd ? hd[3] : c[4])];
        else { const r = f.srcRect; rect = r ? [r.x, r.y, r.w, r.h] : null; }
        if (rect) { f.px = await px(ptsRect(...rect)); f.pxHome = (await px([pxHome]))[0]; f.pxOn = (c && c[10] > .05 && c[4] > 8) ? 'card' : 'src'; }
      }
    };
    for (let i = 0; i < n; i++) {
      if (hooks[i]) { await hooks[i](i); if (i === 0) { const s0 = await L.sampleOnce(spec); s0.i = -1; s0.t = 0; s0.srcRect = await refresh(); await mk(-1, s0); fr.push(s0); } }
      const tf = Date.now(); await L.step(1, 0); const s = await L.sampleOnce(spec); s.i = i; s.t = (i + 1) * FRAME; s.srcRect = await refresh(); await mk(i, s); fr.push(s); s.real = Date.now() - tf; await pad(tf);
      if (hooks.each) await hooks.each(i, s);
    }
    return fr;
  }
  const snapshotShots = async (name, fr, T) => { /* shots taken inline by caller */ };
  async function prepare(sc, load) {
    await L.load(load); L.errs.length = 0;
    if (sc.setup) await sc.setup(L);
    const top = TOPF ? +TOPF : sc.top;
    if (top != null) { const sel = sc.srcSel || K(sc.key); await L.place(sel, top); }
    else await L.settle(300);
  }
  const closeAct = async (how) => { if (how === 'head') return L.tap('.o-pop-head, .o-pop-card'); const [x, y] = centerOutside(); return L.tapAt(x, y); };
  const openAct = async sc => { if (sc.tapPt) { const [x, y] = await sc.tapPt(L); return L.tapAt(x, y); } return L.tap(sc.tapSel); };
  const srcSelOf = sc => sc.srcSel || K(sc.key);
  // time to rest: last frame whose card geometry moves more than .15
  const settleIdx = fr => { let last = 0; for (let i = 1; i < fr.length; i++) { const a = fr[i - 1].els.card, b = fr[i].els.card; if (!a && !b) continue; if (!a || !b) { last = i; continue; } if (Math.abs(a[0] - b[0]) > .15 || Math.abs(a[1] - b[1]) > .15 || Math.abs(a[4] - b[4]) > .15 || Math.abs(a[5] - b[5]) > .15 || Math.abs(a[3] - b[3]) > .15) last = i; } return last; };
  async function base(sc, load, variant) {
    await prepare(sc, load);
    const srcSel = srcSelOf(sc), spec = {targets: Object.assign({src: srcSel, pin: K('pin:donem'), pinb: K('pin:donem#b'), pinshare: K('share:donem'), dlbox: K('dl:box')}, sc.targets || {})};
    const R = {sc: sc.id, w: W, load, variant, mode: MODE, reduced: REDUCED, ro, phases: {}, shots: []};
    R.dom0 = await L.dom(); R.pre = await L.sampleOnce(spec); R.src0 = await L.rect(srcSel); R.srcCls0 = await L.ev(s => { const e = document.querySelector('.oli ' + s); return e ? e.className.toString() : null; }, srcSel);
    R.table = null;
    if (PIXEL) { R.pxSrc0 = await px(ptsRect(R.src0.x, R.src0.y, R.src0.w, R.src0.h)); R.shots0 = await L.shot(`${W}-${tag}${sc.id}-${load}-home`).then(() => 1); }
    const shotAt = new Map();
    const N = 40;
    // OPEN
    const hooksOpen = {0: async () => { R.openTapRes = await openAct(sc); }};
    let T = 24; const openFr = await frames(N, spec, srcSel, hooksOpen); R.phases.open = openFr; T = settleIdx(openFr) + 1; R.Topen = T;
    if (PIXEL) { // screenshots at 0/25/50/75/100 % of the open motion: re-run is costly, so take them on the interrupt-free replays below
    }
    await L.settle(900);
    R.rest = await L.sampleOnce(spec); R.rest.srcRect = await L.rect(srcSel);
    if (PIXEL) { const c = R.rest.els.card; R.pxRest = c ? await px(ptsRect(R.rest.ro[0] + c[0], R.rest.ro[1] + c[1], c[2], Math.min(c[4], R.rest.els.head ? R.rest.els.head[3] : c[4]))) : null; await L.shot(`${W}-${tag}${sc.id}-${load}-open-rest`); }
    // sub-menu / extra steps while open
    if (sc.during) { R.during = await sc.during(L, frames, spec, srcSel); }
    // CLOSE
    const hooksClose = {0: async () => { R.closeTapRes = await closeAct(variant === 'head' ? 'head' : 'outside'); }};
    const closeFr = await frames(N + 6, spec, srcSel, hooksClose); R.phases.close = closeFr; R.Tclose = settleIdx(closeFr) + 1;
    await L.settle(1600);
    R.after = await L.sampleOnce(spec); R.src1 = await L.rect(srcSel); R.srcCls1 = await L.ev(s => { const e = document.querySelector('.oli ' + s); return e ? e.className.toString() : null; }, srcSel);
    R.dom1 = await L.dom(); R.state1 = await L.ev(() => ({scene: window.oli.state.scene, pop: document.querySelector('.oli').dataset.pop || '', popHidden: document.querySelector('.o-pop').hidden, ghosts: document.querySelectorAll('.o-ghosts > *').length, lifted: document.querySelectorAll('.is-lifted').length}));
    if (PIXEL) R.pxSrc1 = await px(ptsRect(R.src1.x, R.src1.y, R.src1.w, R.src1.h));
    R.table = await L.table(); R.errs = L.errs.slice();
    return R;
  }
  // screenshots at 0/25/50/75/100% of open and close, by stepping to those frames (pixel mode only)
  async function shots(sc, load) {
    await prepare(sc, load); const srcSel = srcSelOf(sc);
    const spec = {targets: sc.targets || {}};
    // find T from a style-only pass
    const o = [];
    const fr = await frames(40, spec, srcSel, {0: async () => { await openAct(sc); }});
    const T = settleIdx(fr) + 1; await L.settle(900); await closeAct('outside'); await L.settle(1800);
    if (sc.top != null) await L.place(srcSel, TOPF ? +TOPF : sc.top);
    // re-run with shots
    const P4 = [0, 25, 50, 75, 100], pts = P4.map(p => Math.round(p / 100 * T)), shotDir = d => `${W}-${tag}${sc.id}-${load}-${d}`;
    await openAct(sc);
    for (let i = 0; i <= T; i++) { const k = pts.indexOf(i); if (k >= 0) await L.shot(`${shotDir('open')}-${P4[k]}`); const tf = Date.now(); await L.step(1, 0); await pad(tf); }
    await L.settle(900);
    await closeAct('outside');
    for (let i = 0; i <= T; i++) { const k = pts.indexOf(i); if (k >= 0) await L.shot(`${shotDir('close')}-${P4[k]}`); const tf = Date.now(); await L.step(1, 0); await pad(tf); }
    await L.settle(1400);
  }
  const list = Object.values(S).filter(s => !SF || s.id === SF || (SF.endsWith('*') && s.id.startsWith(SF.slice(0, -1))));
  for (const sc of list) {
    const loads = LOADF ? [LOADF] : (sc.loads || (sc.load === 'light' ? ['light', 'packed'] : [sc.load]));
    for (const load of loads) {
      if (VF && VF !== 'base' && VF !== 'shots') continue;
      try {
        if (VF === 'shots') { await shots(sc, load); continue; }
        const R = await base(sc, load, 'base'); out(`${sc.id}-${load}-${MODE}-base`, R);
        console.log(W, load, sc.id, 'Topen', R.Topen, 'Tclose', R.Tclose, 'errs', R.errs.length, 'state', JSON.stringify(R.state1));
      } catch (e) { console.log('FAIL', sc.id, load, e.message.slice(0, 200)); out(`${sc.id}-${load}-${MODE}-base`, {crash: e.message, sc: sc.id, load}); }
    }
  }
  await L.browser.close();
}
main().catch(e => { console.error(e); process.exit(1); });
