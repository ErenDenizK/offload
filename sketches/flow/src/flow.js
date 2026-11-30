/* ======================================================================================================
   İlk karşılaşma: the first-run flow. One phone (390 x 844), one continuous scene: the light, the room and
   the bot carry over from beat to beat; nothing is cut. Everything moves on springs (the skeleton's model:
   response d, bounce b) and every spring is stepped with the same clock, so a tap that hurries a beat
   hurries all of it together, and any beat can be interrupted.
   ====================================================================================================== */
const $ = id => document.getElementById(id);
const cl = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const sm = x => { x = cl(x); return x * x * (3 - 2 * x); };
const f2 = x => (+x).toFixed(2);
const H = 844, GUT = 20, SAFE_B = 34;

/* ---------- springs ---------- */
const SP = {eye: [.15, 0], look: [.34, 0], move: [.42, .1], glide: [.5, .06], soft: [.6, 0], slow: [1.0, 0], heavy: [.55, .2],
  pop: [.5, .24], leave: [.42, 0], wob: [.5, .34], snap: [.2, .05], hop: [.34, 0], carry: [.62, .1], drift: [1.6, 0],
  fade: [.5, 0], quick: [.26, 0], travel: [.62, .12], scene: [.55, 0], arrive: [.56, .16], settle: [.8, .08], bloom: [2.6, 0], gather: [1.5, 0]};
const springOf = n => { const [d, b] = Array.isArray(n) ? n : (SP[n] || SP.soft); return {k: Math.pow(2 * Math.PI / d, 2), c: 4 * Math.PI * (1 - b) / d}; };
class Ch {
  constructor(x, n = 'soft') { this.x = this.t = x; this.v = 0; this.set(n); }
  set(n) { const s = springOf(n); this.k = s.k; this.c = s.c; }
  to(t, n) { this.t = t; if (n) this.set(n); return this; }
  step(dt) { for (let s = dt; s > 1e-7; s -= 1 / 240) { const h = Math.min(1 / 240, s), a = -this.k * (this.x - this.t) - this.c * this.v; this.v += a * h; this.x += this.v * h; } }
  snap(x) { this.x = this.t = x; this.v = 0; return this; }
  get still() { return Math.abs(this.x - this.t) < 1e-3 && Math.abs(this.v) < 1e-3; }
}
// the step response of the same spring, for things drawn as a function of time (motes, clay)
function spr(t, d = .5, b = 0) {
  if (t <= 0) return 0;
  const w = 2 * Math.PI / d, z = 1 - b;
  if (z >= 1) return 1 - Math.exp(-w * t) * (1 + w * t);
  const wd = w * Math.sqrt(1 - z * z);
  return 1 - Math.exp(-z * w * t) * (Math.cos(wd * t) + z * w / wd * Math.sin(wd * t));
}
function rng(seed) { return () => { seed |= 0; seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
function noise(seed) { const r = rng(seed), tab = Array.from({length: 64}, r); const n = x => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return tab[i & 63] * (1 - u) + tab[(i + 1) & 63] * u; }; return x => (n(x) * .67 + n(x * 2.1 + 17) * .33) * 2 - 1; }
const hash = k => { const x = Math.sin(k * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };

/* ---------- the clock and the state ---------- */
const S = {beat: 0, bt: 0, T: 0, queue: [], wait: null, speed: 1, seq: 0, speaking: false,
  wpos: new Ch(0, 'scene'), full: [new Ch(0, 'scene'), new Ch(0, 'scene'), new Ch(0, 'scene')], picking: false,
  variant: 'a', perm: null, concept: 1, n: 0, botMode: 'free', besideEl: null, setAge: -1, setAt: [0, 0]};
const FAM = window.FAMILIES;
const oli = $('oli'), phEl = $('ph'), phin = $('phin');
let SCALE = 1;

/* ---------- sound: the skeleton's synth, off by default; two new sounds in the same timbre ---------- */
const SND = {on: false, ac: null, master: null, last: {},
  unlock() {
    if (SND.ac) { if (SND.ac.state === 'suspended') SND.ac.resume().catch(() => {}); return; }
    const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
    try { SND.ac = new AC(); SND.master = SND.ac.createGain(); SND.master.gain.value = SYN.MASTER; SND.master.connect(SND.ac.destination); } catch (e) { SND.ac = null; }
  },
  // never with his speech, never while hurried through, the same sound at most once per 250 ms
  play(name, o = {}) {
    if (!SND.on || S.speaking || S.speed > 1.5 || !SND.ac || SND.ac.state !== 'running') return false;
    const now = performance.now(); if (now - (SND.last[name] || -1e9) < 250) return false; SND.last[name] = now;
    const ac = SND.ac, t0 = ac.currentTime + .01, g = ac.createGain(); g.connect(SND.master);
    if (SYN.RECIPES[name]) {
      g.gain.value = SYN.dB(SYN.PEAK[name]) / SYN.MASTER * SYN.NORM[name];
      SYN.RECIPES[name](ac, g, t0, {pitch: 1, tb: {body: 1, bright: 1, air: 1, decay: 1}, held: [1, .75]});
    } else if (NEW_SOUNDS[name]) { g.gain.value = SYN.dB(NEW_SOUNDS[name].peak) / SYN.MASTER; NEW_SOUNDS[name].make(ac, g, t0, o); }
    return true;
  }};
const osc = (ac, type, f, t0, t1, dest) => { const o = ac.createOscillator(); o.type = type; o.frequency.setValueAtTime(f, t0); o.connect(dest); o.start(t0); o.stop(t1); return o; };
const gainEnv = (ac, t0, peak, att, hold, dec, dest) => { const g = ac.createGain(); g.gain.setValueAtTime(.0001, t0); g.gain.linearRampToValueAtTime(peak, t0 + att);
  if (hold) g.gain.setValueAtTime(peak, t0 + att + hold); g.gain.exponentialRampToValueAtTime(.0001, t0 + att + hold + dec); g.connect(dest); return g; };
const NEW_SOUNDS = {
  // the birth: three warm tones (a fifth and an octave over G) swell in one after another, each sliding up a
  // few cents into tune as the clay comes together, then settle together as the eyes open. Under 3 s.
  birth: {peak: -29, make(ac, out, t0) {
    const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 1050; lp.Q.value = .4; lp.connect(out);
    [[196, 0, .5], [293.7, .5, .36], [392, 1.0, .22]].forEach(([f, at, k]) => [['sine', 1], ['triangle', SYN.dB(-17)]].forEach(([ty, kk]) => {
      const g = gainEnv(ac, t0 + at, k * kk, .85, .25, 2.7 - at - 1.1, lp), o = osc(ac, ty, f * .982, t0 + at, t0 + 2.9, g);
      o.frequency.exponentialRampToValueAtTime(f, t0 + at + 1.2); }));
  }},
  // the world settles: stone low and round; water airy with a faint shimmer; wood dry, a soft knock
  w0: {peak: -33, make(ac, out, t0) {
    const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 640; lp.connect(out);
    [[146.8, 0, .5], [220, .07, .34]].forEach(([f, at, k]) => { const g = gainEnv(ac, t0 + at, k, .05, 0, 1.15, lp); osc(ac, 'sine', f, t0 + at, t0 + at + 1.3, g); });
  }},
  w1: {peak: -34, make(ac, out, t0) {
    const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 2600; lp.connect(out);
    [[329.6, 0, .42], [493.9, .09, .28]].forEach(([f, at, k]) => { const g = gainEnv(ac, t0 + at, k, .12, 0, 1.25, lp); osc(ac, 'sine', f, t0 + at, t0 + at + 1.5, g); });
    const sg = gainEnv(ac, t0 + .1, .05, .3, .2, .9, lp), trem = ac.createGain(); trem.gain.value = .5; trem.connect(sg);
    const o = osc(ac, 'sine', 1318.5, t0 + .1, t0 + 1.6, trem); const lfo = osc(ac, 'sine', 6.5, t0 + .1, t0 + 1.6, ac.createGain()); lfo.disconnect();
    const lg = ac.createGain(); lg.gain.value = .5; lfo.connect(lg).connect(trem.gain); void o;
    const n = ac.createBufferSource(); n.buffer = SYN.noiseBuf(ac, 1.4); const bp = ac.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 3200; bp.Q.value = .7;
    n.connect(bp).connect(gainEnv(ac, t0, .035, .35, 0, .9, out)); n.start(t0); n.stop(t0 + 1.4);
  }},
  w2: {peak: -33, make(ac, out, t0) {
    const bp = ac.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 720; bp.Q.value = 1.3; bp.connect(out);
    [[392, 0, .55], [261.6, .12, .45]].forEach(([f, at, k]) => { const g = gainEnv(ac, t0 + at, k, .004, 0, .34, bp); osc(ac, 'triangle', f, t0 + at, t0 + at + .4, g); });
    const n = ac.createBufferSource(); n.buffer = SYN.noiseBuf(ac, .05); const nb = ac.createBiquadFilter(); nb.type = 'bandpass'; nb.frequency.value = 1300; nb.Q.value = 1;
    n.connect(nb).connect(gainEnv(ac, t0, .16, .002, 0, .035, out)); n.start(t0); n.stop(t0 + .06);
  }}
};

/* ---------- UI elements that arrive and leave with intent (never a plain fade) ---------- */
const UIS = [];
class UI {
  constructor(el, o = {}) {
    this.el = el; this.o = new Ch(0, 'fade'); this.x = new Ch(o.x || 0, 'travel'); this.y = new Ch(o.y || 0, 'travel'); this.ay = new Ch(0, 'arrive'); this.s = new Ch(1, 'arrive');
    this.text = null; this.pend = null; this.ex = 0; this.ey = 0; this.from = o.from || 12; this.max = 1; UIS.push(this);
  }
  place(x, y) { if (this.o.x < .02) { this.x.snap(x); this.y.snap(y); } else { this.x.to(x, 'travel'); this.y.to(y, 'travel'); } return this; }
  in(sp = 'arrive') { if (this.o.x < .02) { this.ay.snap(this.from); this.s.snap(.965); } this.o.to(this.max, 'fade'); this.ay.to(0, sp); this.s.to(1, sp); return this; }
  out(dy = -10) { this.o.to(0, 'quick'); this.ay.to(dy, 'leave'); this.s.to(.985, 'leave'); this.pend = null; return this; }
  say(html) { if (html === this.text && this.pend === null) return this.in(); if (this.o.x < .03) { this.set(html); return this.in(); }
    this.pend = html; this.o.to(0, 'quick'); this.ay.to(-8, 'leave'); return this; }
  set(html) { this.el.innerHTML = html; this.text = html; }
  hidden() { this.o.snap(0); this.pend = null; return this; }
  step(dt) {
    this.o.step(dt); this.x.step(dt); this.y.step(dt); this.ay.step(dt); this.s.step(dt);
    if (this.pend !== null && this.o.x < .05) { const p = this.pend; this.pend = null; this.set(p); this.ay.snap(this.from * .8); this.s.snap(.97); this.o.to(this.max, 'fade'); this.ay.to(0, 'arrive'); this.s.to(1, 'arrive'); }
    const o = cl(this.o.x);
    this.el.style.opacity = f2(o);
    this.el.style.visibility = o < .005 ? 'hidden' : '';
    this.el.style.transform = `translate(${f2(this.x.x + this.ex)}px,${f2(this.y.x + this.ay.x + this.ey)}px) scale(${f2(this.s.x)})`;
  }
}

/* ---------- the bot: the plain clay ball, "Varlık" (slow float, livelier eyes, clear shadow, faint halo,
   one tone lighter), drawn flat: it squashes, stretches, slides and turns in the plane only ---------- */
const CLAY = (() => { const x0 = 6, x1 = 94, y0 = 14, y1 = 96, w = x1 - x0, h = y1 - y0, ty = h * .58, by = h * .42, k = .5523, mx = 50, my = y0 + ty;
  return `M${x0} ${my}C${x0} ${my - ty * k} ${mx - w / 2 * k} ${y0} ${mx} ${y0}C${mx + w / 2 * k} ${y0} ${x1} ${my - ty * k} ${x1} ${my}C${x1} ${my + by * k} ${mx + w * .46 * k} ${y1} ${mx} ${y1}C${mx - w * .46 * k} ${y1} ${x0} ${my + by * k} ${x0} ${my}Z`; })();
const BLOBS = [[200, 66, 23, 0], [330, 60, 21, .14], [92, 72, 18, .28], [142, 54, 17, .4], [24, 50, 18, .52], [265, 46, 15, .62]];
const BOT = (function () {
  const host = $('bot'), NS = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(NS, 'svg'); svg.setAttribute('viewBox', '-30 -30 160 160');
  const g = (o, v, a = 1) => `<stop offset="${o}" style="stop-color:var(${v});stop-opacity:${a}"/>`;
  svg.innerHTML = `<defs>
    <radialGradient id="bc" cx="46%" cy="40%" r="62%">${g(0, '--pb-hi')}${g(.52, '--pb')}${g(1, '--pb-lo')}</radialGradient>
    <radialGradient id="bs" cx="70%" cy="78%" r="60%">${g(0, '--pb-sh', .4)}${g(1, '--pb-sh', 0)}</radialGradient>
    <radialGradient id="bh" cx="32%" cy="22%" r="48%"><stop offset="0" stop-color="#fffaf2" stop-opacity=".46"/><stop offset="1" stop-color="#fffaf2" stop-opacity="0"/></radialGradient>
    <radialGradient id="bgl" gradientUnits="userSpaceOnUse" cx="40" cy="38" r="66">${g(0, '--pb-hi')}${g(.5, '--pb')}${g(1, '--pb-lo')}</radialGradient>
    <radialGradient id="bhalo" cx="50%" cy="50%" r="50%">${g(0, '--pb-hi', .34)}${g(.55, '--pb-hi', .1)}${g(1, '--pb-hi', 0)}</radialGradient>
    <radialGradient id="bsh" cx="50%" cy="50%" r="50%"><stop offset="0" style="stop-color:rgb(var(--w-shade))" stop-opacity=".66"/><stop offset=".6" style="stop-color:rgb(var(--w-shade))" stop-opacity=".3"/><stop offset="1" style="stop-color:rgb(var(--w-shade))" stop-opacity="0"/></radialGradient>
    <filter id="bfz" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="1.1"/></filter>
    <filter id="goo" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur in="SourceGraphic" stdDeviation="4.2" result="b"/>
      <feColorMatrix in="b" mode="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 24 -11" result="m"/><feComposite in="SourceGraphic" in2="m" operator="atop"/></filter>
  </defs>
  <ellipse class="halo" cx="50" cy="54" rx="64" ry="60" fill="url(#bhalo)" opacity="0"/>
  <ellipse class="bsh" cx="50" cy="101" rx="31" ry="4.4" fill="url(#bsh)" opacity="0"/>
  <g class="goo" filter="url(#goo)">${BLOBS.map(() => '<circle fill="url(#bgl)" r="0" cx="50" cy="56"/>').join('')}<circle class="core" fill="url(#bgl)" r="0" cx="50" cy="56"/></g>
  <g class="ball" opacity="0">
    <path d="${CLAY}" fill="url(#bc)"/><path d="${CLAY}" fill="url(#bs)"/><path d="${CLAY}" fill="url(#bh)"/>
    <g class="blush"><ellipse cx="22" cy="66" rx="7" ry="3.6" style="fill:var(--pb-blush)" opacity=".24" filter="url(#bfz)"/><ellipse cx="78" cy="66" rx="7" ry="3.6" style="fill:var(--pb-blush)" opacity=".24" filter="url(#bfz)"/></g>
    <ellipse class="el" style="fill:var(--pb-eye)" rx="5.6"/><ellipse class="er" style="fill:var(--pb-eye)" rx="5.6"/>
    <circle class="cl" r="1.7" fill="rgba(255,246,236,.9)"/><circle class="cr" r="1.7" fill="rgba(255,246,236,.9)"/>
  </g>`;
  host.appendChild(svg);
  const q = s => svg.querySelector(s);
  const E = {halo: q('.halo'), bsh: q('.bsh'), goo: q('.goo'), blobs: [...svg.querySelectorAll('.goo circle')], ball: q('.ball'), el: q('.el'), er: q('.er'), cl: q('.cl'), cr: q('.cr'), blush: q('.blush')};
  const C = {x: new Ch(195, 'travel'), y: new Ch(360, 'travel'), B: new Ch(120, 'travel'), sq: new Ch(0, 'move'), py: new Ch(0, 'move'), rot: new Ch(0, 'move'), grow: new Ch(1, 'move'),
    gx: new Ch(0, 'look'), gy: new Ch(0, 'look'), lid: new Ch(1, 'soft'), op: new Ch(1, 'fade'), form: new Ch(1, 'quick'), hover: new Ch(1, 'slow'), shade: new Ch(1, 'fade'), warm: new Ch(0, 'fade'), voice: new Ch(0, 'eye')};
  const nz = noise(10), nzv = noise(44);
  const st = {awake: true, birth: -1, ambient: 1};
  const P = {
    C, st,
    to(o) { for (const [k, [v, n]] of Object.entries(o)) C[k].to(v, n); },
    kick(o) { for (const [k, v] of Object.entries(o)) { if (k === 'sq') C.sq.set('wob'); if (k === 'py') C.py.set('hop'); C[k].v += v; } },
    snap(o) { for (const [k, v] of Object.entries(o)) C[k].snap(v); },
    nod(d = 1) { C.gy.to(.45 * d + .3, 'eye'); P.kick({sq: 1.35 * d}); later(.34, () => C.gy.to(.1, 'look')); },
    hop() { P.to({sq: [-.05, 'snap'], py: [-3.4, 'snap']}); later(.18, () => P.to({py: [0, 'hop'], sq: [0, 'wob']})); later(.3, () => P.kick({sq: 1})); },
    colors(c) {
      const lift = (h, d) => { const k = OKC.rgbOk(OKC.hexRgb(h)); k[0] = Math.min(.97, k[0] + d); return OKC.rgbHex(OKC.okRgb(k)); };
      const s = svg.style;
      s.setProperty('--pb', lift(c.bot, .03)); s.setProperty('--pb-hi', lift(c.botHi2 || c.bot, .04)); s.setProperty('--pb-lo', lift(c.botLo || c.bot, .02));
      s.setProperty('--pb-sh', c.botSh); s.setProperty('--pb-eye', c.botEye); s.setProperty('--pb-blush', c.botBlush);
    },
    step(dt) { for (const c of Object.values(C)) c.step(dt); },
    draw() {
      const T = S.T, B = C.B.x;
      host.style.transform = `translate(${f2(C.x.x - B / 2)}px,${f2(C.y.x - B / 2)}px) scale(${(B / 100).toFixed(4)})`;
      const amb = st.ambient, br = nz(T * .3) * amb, hv = -4 * C.hover.x * (1 + .4 * nz(T * .19 + 50)) * amb;
      const v = C.voice.x * (.55 + .45 * Math.max(0, nzv(T * 7)));
      const sq = C.sq.x + br * .012 * 1.8, sy = 1 - sq, sx = 1 + sq * .75, gr = C.grow.x;
      const M = new DOMMatrix().translateSelf(50, 96 + Math.min(C.py.x + br * .9, 1.6) + hv).rotateSelf(C.rot.x).scaleSelf((gr + v * .018) * sx, (gr + v * .026) * sy).translateSelf(-50, -96);
      const mat = `matrix(${[M.a, M.b, M.c, M.d, M.e, M.f].map(x => x.toFixed(4)).join(' ')})`;
      E.ball.setAttribute('transform', mat); E.goo.setAttribute('transform', mat);
      const op = cl(C.op.x), form = cl(C.form.x);
      E.ball.setAttribute('opacity', f2(op * form)); E.goo.setAttribute('opacity', f2(op * (1 - form)));
      // eyes: lively saccades on a fixed schedule (so frames are repeatable), a blink every few seconds
      let dgx = 0, dgy = 0, bl = 1;
      if (st.awake) {
        const k = Math.floor(T / 1.7), u = T - k * 1.7, tg = j => hash(j) < .3 ? [0, 0] : [(hash(j + .37) * 2 - 1) * .8, (hash(j + .71) * 2 - 1) * .5];
        const a = tg(k - 1), b = tg(k), e = spr(u, .15);
        dgx = (a[0] + (b[0] - a[0]) * e) * amb; dgy = (a[1] + (b[1] - a[1]) * e) * amb;
        const kb = Math.floor((T + 1.3) / 4.3), tb = kb * 4.3 - 1.3 + hash(kb + 9) * 1.4, w = T - tb;
        if (w >= 0 && w < .2) bl = w < .07 ? 1 - sm(w / .07) : w < .09 ? 0 : sm((w - .09) / .11);
      }
      const gx = C.gx.x + dgx, gy = C.gy.x + dgy, o = Math.max(.07, C.lid.x * bl), cls = nz(T * .06 + 9) * 1.3 * amb;
      [[E.el, E.cl, -1], [E.er, E.cr, 1]].forEach(([el, c, side]) => {
        const cx = 50 + side * 15.5 + gx * 5, ry = 9.6 * o, cy = 47 + gy * 4.5 + 9.6 * (1 - Math.min(1, o)) * .45;
        el.setAttribute('cx', f2(cx)); el.setAttribute('cy', f2(cy)); el.setAttribute('ry', f2(ry));
        c.setAttribute('cx', f2(cx + 1.4 + cls)); c.setAttribute('cy', f2(cy - ry * .45)); c.setAttribute('opacity', f2(cl((o - .3) * 4) * .9));
      });
      E.blush.setAttribute('transform', `translate(${f2(gx * 1.2)} 0)`);
      const lift = -hv, w = 31 * gr * (1 + sq * .75);
      E.bsh.setAttribute('rx', f2(w * (1 - lift * .022) * .9)); E.bsh.setAttribute('opacity', f2(op * cl(C.shade.x) * cl((1 - lift * .035) * 1.4, .25, 1)));
      E.halo.setAttribute('opacity', f2(op * (.3 * cl(C.shade.x) + .7 * cl(C.warm.x))));
      // the clay coming together (birth only): blobs slide in along a slow curve and merge
      if (st.birth >= 0 && form < .999) {
        const t = st.birth;
        BLOBS.forEach(([ang, dist, r, dl], i) => {
          const u = t - dl, e = spr(u, 1.15, .06), a = (ang - (1 - e) * 52) * Math.PI / 180, d = dist * (1 - e);
          const c = E.blobs[i]; c.setAttribute('cx', f2(50 + Math.cos(a) * d)); c.setAttribute('cy', f2(56 + Math.sin(a) * d * .9)); c.setAttribute('r', f2(r * spr(u + .05, .75, .2)));
        });
        E.blobs[BLOBS.length].setAttribute('r', f2(40 * spr(t - .85, .95, .14)));
      }
    }
  };
  return P;
})();

/* ---------- cues on the shared clock ---------- */
const HOLD = 'hold', CHOICE = 'choice', NEXT = 'next', HOLDNEXT = 'holdnext';
function sched(list, base = S.bt) { for (const [t, f] of list) S.queue.push({t: base + t, f, i: S.seq++}); S.queue.sort((a, b) => a.t - b.t || a.i - b.i); }
const later = (dt, f) => sched([[dt, f]]);
function resume() { S.wait = null; }
function runQueue() {
  while (S.queue.length && S.queue[0].t <= S.bt + 1e-9) {
    const c = S.queue.shift();
    if (c.pre && c.f === HOLD) continue;
    if (c.pre && c.f === HOLDNEXT) { goBeat(S.beat + 1); return; }
    if (c.f === HOLD || c.f === CHOICE || c.f === HOLDNEXT) { S.wait = c.f; S.bt = c.t; S.speed = 1; return; }
    if (c.f === NEXT) { goBeat(S.beat + 1); return; }
    c.f();
  }
}
function tap() {
  if (S.wait === HOLD) { resume(); return; }
  if (S.wait === HOLDNEXT) { S.wait = null; goBeat(S.beat + 1); return; }
  if (S.wait === CHOICE) return;
  const nh = S.queue.find(c => c.f === HOLD || c.f === HOLDNEXT || c.f === CHOICE);
  if (nh && nh.f !== CHOICE && nh.t - S.bt < .6) { nh.pre = true; return; }   // a tap just before a pause counts for it
  S.speed = 3.2;   // hurry the beat along: every spring, the light and the clay together
}

/* ---------- layers ---------- */
const U = {sayC: new UI($('sayC')), sayL: new UI($('sayL'), {from: 10}), hint: new UI($('hint'), {from: 6}), wname: new UI($('wname')), wstop: new UI($('wstop'), {from: 8}),
  wrows: new UI($('wrows'), {from: 18}), track: new UI($('track'), {from: 0}), pick: new UI($('pick'), {from: 16}), field: new UI($('field'), {from: 10}),
  lyric: new UI($('lyric'), {from: 0}), kb: new UI($('kb'), {from: 8})};
U.hint.max = .9;
const veil = new Ch(0, 'scene'), listen = new Ch(0, [.7, 0]), think = new Ch(0, [.8, 0]), rev = new Ch(1, 'gather');
const floatSay = document.createElement('p'); floatSay.className = 'o-say is-float'; floatSay.style.cssText = 'transition:none;bottom:133px;right:20px;opacity:0';
oli.appendChild(floatSay); U.float = new UI(floatSay, {from: 8});
const motes = $('motes'), mg = motes.getContext('2d');
// world pieces made from the home's own row (two sample rows, so each world is judged with real content)
function rowHTML(title, area, meta) {
  const d = document.createElement('div'); d.innerHTML = PIECES.anne; const r = d.firstElementChild;
  r.removeAttribute('data-k'); r.style.cssText = `--o-c:var(--o-tag-${area})`;
  r.querySelector('.o-thing-title').textContent = title;
  r.querySelector('.o-thing-meta').innerHTML = `<span class="o-area">${OKC.AREA_NAME[area] === 'Resmi' ? 'Resmi işler' : OKC.AREA_NAME[area]}</span>${meta ? ' · ' + meta : ''}`;
  const dot = r.querySelector('.o-mark-dot'); dot.innerHTML = MARKS[area];
  return r.outerHTML;
}
$('wrows').innerHTML = rowHTML('Annemi ara', 'apricot', '') + rowHTML('Fizik lab raporu', 'lilac', 'cuma');

/* ---------- the home: pieces that arrive as things come ---------- */
const HOME = (function () {
  const flow = $('flow');
  const el = h => { const d = document.createElement('div'); d.innerHTML = h.trim(); return d.firstElementChild; };
  flow.innerHTML = '<div class="o-top" aria-hidden="true"></div>';
  // the header
  const over = el(PIECES.over); flow.appendChild(over);
  const date = over.querySelector('.o-date'), sent = over.querySelector('.o-sentence'), sub = over.querySelector('.o-sub');
  const UO = {date: new UI(date, {from: 6}), sent: new UI(sent, {from: 10}), sub: new UI(sub, {from: 8})};
  UO.date.set('<span class="fl-tx">Cumartesi, 28 Kasım</span>');
  const piece = (key, html, need, imp) => {
    const w = document.createElement('div'); w.className = 'fl-p'; w.dataset.k = key;
    const inn = document.createElement('div'); inn.className = 'fl-in'; inn.appendChild(typeof html === 'string' ? el(html) : html);
    w.appendChild(inn); flow.appendChild(w);
    return {key, w, inn, need, imp, vis: new Ch(0, 'arrive'), at: -1, nat: 0, impEl: null, ox: new Ch(0, 'carry'), oy: new Ch(0, 'carry'), carry: false};
  };
  // the day line: one timed thing
  const day = el(PIECES.shape); day.querySelectorAll('.o-day-tx').forEach((t, i) => { if (i > 1) t.style.opacity = 0; });
  day.setAttribute('aria-label', 'Günün çizgisi: 17:00 Grup toplantısı');
  // the strip: Fizik lab raporu (cuma), later Kira (perşembe)
  const dl = el(PIECES.dl);
  dl.querySelectorAll('.o-dl-card').forEach(c => { const k = c.dataset.k; if (k !== 'dl:fizik' && k !== 'dl:kira') c.remove(); });
  const fz = dl.querySelector('[data-k="dl:fizik"]'), kira = dl.querySelector('[data-k="dl:kira"]');
  fz.querySelector('.o-due-hr').firstChild.textContent = '6 gün'; fz.querySelector('.o-leaf b').textContent = 'CUM'; fz.querySelector('.o-leaf span').textContent = '4';
  fz.parentNode.appendChild(fz);
  dl.querySelectorAll('.o-dl-day').forEach(d => { const k = +d.dataset.d; d.classList.toggle('has', k === 5 || k === 6); d.classList.toggle('in', k < 3); });
  const dlCount = dl.querySelector('.o-dl-label span');
  // today: the label and the first row; the Ev group
  const today = document.createElement('section'); today.className = 'o-section o-today'; today.innerHTML = '<p class="o-label">Bugün</p>' + rowHTML('Annemi ara', 'apricot', '');
  const ev = el(PIECES['stack:g:Ev']); const evNames = ['Çamaşırları as', 'Bulaşık', 'Süt al'];
  ev.querySelectorAll('.o-stack-inner .o-thing-title').forEach((t, i) => t.textContent = evNames[i]);
  const evWrap = document.createElement('div'); evWrap.className = 'o-section'; evWrap.style.marginTop = '8px'; evWrap.appendChild(ev);
  // later days: one thing tomorrow
  const com = el(PIECES.coming); [...com.querySelectorAll(':scope>.o-stack')].slice(1).forEach(s => s.remove());
  const tom = com.querySelector(':scope>.o-stack');
  if (tom) { const items = tom.querySelectorAll('.o-stack-inner>.o-thing'); [...items].slice(1).forEach(s => s.remove());
    const t1 = tom.querySelector('.o-stack-inner .o-thing-title'); if (t1) t1.textContent = 'Koşuya çık';
    const sg = tom.querySelector('.o-stack-sign'); if (sg) { sg.dataset.n = 1; [...sg.children].slice(1).forEach(s => s.remove()); sg.firstElementChild.style.setProperty('--o-c', 'var(--o-tag-sand)'); const m = sg.querySelector('.o-pile-mark'); if (m) m.innerHTML = MARKS.sand; }
    const cnt = tom.querySelector('.o-stack-count'); if (cnt) cnt.textContent = '1';
    tom.style.setProperty('--o-c', 'var(--o-tag-sand)'); }
  const P = [
    piece('day', day, n => n >= 3, 'day'),
    piece('dl', dl, n => n >= 2, 'dl'),
    piece('today', today, n => n >= 1, 'row'),
    piece('ev', evWrap, n => n >= 7, 'stack'),
    piece('coming', com, n => n >= 8, null)
  ];
  const end = document.createElement('div'); end.className = 'o-end'; flow.appendChild(end);
  const kv = new Ch(0, 'arrive'); let kat = -1;
  const c1 = new Ch(1, 'travel'), cv2 = new Ch(0, 'scene');
  const byKey = k => P.find(p => p.key === k);
  // measure each piece at full size once, and draw its impression from where its parts really sit
  function measure() {
    const r0 = oli.getBoundingClientRect();
    P.forEach(p => { p.w.style.height = 'auto'; });
    kira.style.width = ''; kira.style.marginRight = ''; kira.style.display = ''; kira.style.padding = '';
    P.forEach(p => {
      p.nat = p.inn.offsetHeight;
      if (!p.imp) return;
      const wr = p.w.getBoundingClientRect(), rel = e => { const r = e.getBoundingClientRect(); return {x: (r.left - wr.left) / SCALE, y: (r.top - wr.top) / SCALE, w: r.width / SCALE, h: r.height / SCALE}; };
      const dents = [];
      if (p.imp === 'day') { dents.push(['bar', 0, 16, 40, 11], ['bar', 47, 16, 122, 11]); }
      if (p.imp === 'dl') { const lb = rel(dl.querySelector('.o-dl-label')), bx = rel(dl.querySelector('.o-dl-box'));
        dents.push(['bar', lb.x + 2, lb.y + lb.h / 2 - 4, 72, 8], ['', bx.x + 12, bx.y + 12, 152, 100, 16], ['dot', bx.x + 24, bx.y + 24, 36, 40, 9]); }
      if (p.imp === 'row') { const lb = rel(today.querySelector('.o-label')), rw = rel(today.querySelector('.o-thing'));
        dents.push(['bar', lb.x + 2, lb.y + lb.h / 2 - 4, 44, 8], ['', rw.x, rw.y, rw.w, rw.h, 14], ['dot', rw.x + 15, rw.y + rw.h / 2 - 7, 14, 14]); }
      if (p.imp === 'stack') { const sr = rel(ev); dents.push(['', sr.x, sr.y, sr.w, sr.h, 14], ['dot', sr.x + 14, sr.y + sr.h / 2 - 4, 16, 16], ['dot', sr.x + 27, sr.y + sr.h / 2 - 13, 14, 14], ['dot', sr.x + 8, sr.y + sr.h / 2 - 12, 13, 13]); }
      const imp = document.createElement('div'); imp.className = 'fl-imp'; imp.setAttribute('aria-hidden', 'true');
      imp.innerHTML = dents.map(([k, x, y, w, h, r]) => `<i class="fl-dent ${k === 'bar' ? 'is-bar' : k === 'dot' && !r ? 'is-dot' : ''}" style="left:${f2(x)}px;top:${f2(y)}px;width:${f2(w)}px;height:${f2(h)}px;${r ? 'border-radius:' + r + 'px' : ''}"></i>`).join('');
      if (p.impEl) p.impEl.remove(); p.impEl = imp; p.w.insertBefore(imp, p.inn);
    });
    void r0;
  }
  function sentence(n) {
    return n === 0 ? ['Bugün açık.', 'Aklında ne var?'] : n === 1 ? ['Bugün bir şey sende.', ''] : n === 2 ? ['Bugün bir şey sende.', 'Bir teslim de bende.']
      : n < 8 ? ['Bugün iki şey sende.', 'Bir teslim de bende.'] : ['Bugün beş şey sende.', 'Üç şey daha bende.'];
  }
  let shownN = -1;
  const H = {
    P, UO, byKey, fz, measure, c1, cv2,
    // n things: the pieces that are needed arrive one after another in reading order; the rest leave
    setCount(n, o = {}) {
      const up = n > S.n || shownN < 0; S.n = n; shownN = n;
      let k = 0;
      const list = up ? P : [...P].reverse();
      list.forEach(p => { const want = p.need(n) ? 1 : 0; if (p.vis.t !== want) { if (o.instant) { p.vis.snap(want); } else { p.at = S.T + (o.delay || 0) + k * (up ? .3 : .12); k++; p.want = want; } } });
      const kw = n >= 4 ? 1 : 0; if (kv.t !== kw) { if (o.instant) kv.snap(kw); else kat = S.T + (o.delay || 0) + k * .3; }
      const [a, b] = sentence(n);
      const t1 = `<span class="fl-tx">${a}</span>`, t2 = b ? `<span class="fl-tx">${b}</span>` : '';
      if (o.instant) { UO.sent.set(t1); UO.sub.set(t2); } else { UO.sent.say(t1); if (t2) UO.sub.say(t2); else UO.sub.out(4); }
      if (dlCount) dlCount.textContent = n >= 4 ? '2' : '1';
      H.layoutTargets(o.instant);
    },
    setConcept(c, instant) { S.concept = c; H.layoutTargets(instant); },
    layoutTargets(instant) {
      const w1 = S.concept === 1 && S.n === 0 ? 1 : 0, w2 = S.concept === 2 ? 1 : 0;
      if (instant) { c1.snap(w1); cv2.snap(w2); } else { c1.to(w1, 'travel'); cv2.to(w2, 'scene'); }
      UO.date.max = 1; if (w1) UO.date.out(0); else if (H.shown) UO.date.in();
    },
    shown: false,
    show(instant) { H.shown = true; ['date', 'sent', 'sub'].forEach(k => { if (k === 'date' && c1.t > .5) return; if (k === 'sub' && !UO.sub.text) return; instant ? (UO[k].o.snap(1), UO[k].ay.snap(0)) : UO[k].in(); }); },
    hide(instant) { H.shown = false; Object.values(UO).forEach(u => instant ? u.hidden() : u.out(4)); P.forEach(p => instant ? p.vis.snap(0) : p.vis.to(0, 'leave')); },
    // the bot's place at home: concept 1 with nothing yet: larger and low in the middle; else its corner
    botHome() { return S.concept === 1 && S.n === 0 ? {x: 195, y: 618, B: 112} : {x: 390 - GUT - 32.5, y: H_ - SAFE_B - 24 - 32.5, B: 65}; },
    step(dt) {
      c1.step(dt); cv2.step(dt); kv.step(dt);
      if (kat >= 0 && S.T >= kat) { kat = -1; kv.to(S.n >= 4 ? 1 : 0, 'arrive'); }
      P.forEach(p => {
        if (p.at >= 0 && S.T >= p.at) { p.at = -1; p.vis.to(p.want, p.want ? 'arrive' : 'leave'); }
        p.vis.step(dt); p.ox.step(dt); p.oy.step(dt);
        const v = cl(p.vis.x, 0, 1.05), keep = p.imp ? cl(cv2.x) : 0, h = p.nat * (v + (1 - Math.min(1, v)) * keep);
        p.w.style.height = f2(Math.max(0, h)) + 'px';
        p.inn.style.opacity = f2(cl(p.vis.x * 1.5));
        p.inn.style.transform = `translate(${f2(p.ox.x)}px,${f2(p.oy.x + (1 - cl(p.vis.x)) * 14)}px) scale(${f2(.975 + .025 * cl(p.vis.x))})`;
        if (p.impEl) p.impEl.style.opacity = f2(cl(cv2.x) * cl(1 - p.vis.x * 1.4) * (H.shown ? 1 : 0));
      });
      const k = cl(kv.x, 0, 1.05);
      kira.style.display = k < .01 ? 'none' : ''; kira.style.width = f2(152 * k) + 'px'; kira.style.padding = `${f2(10 * Math.min(1, k))}px ${f2(12 * Math.min(1, k))}px`; kira.style.marginRight = f2(-10 * (1 - Math.min(1, k))) + 'px'; kira.style.opacity = f2(cl(k * 1.4 - .2)); kira.style.minWidth = '0'; kira.style.overflow = 'hidden';
      // concept 1, nothing yet: the header line sits low in the middle, above the bot, and rises into the
      // header's place with the first thing (the same element moves; the date joins it)
      const c = cl(c1.x, -.1, 1.1), cw = 350;
      [UO.sent, UO.sub, UO.date].forEach(u => { const sp = u.el.firstElementChild; const w = sp ? sp.offsetWidth : 0; u.ex = c * (cw - w) / 2; u.ey = c * 150; });
    }
  };
  const H_ = 844;
  return H;
})();

/* ---------- the world: position between materials and the fullness inside each ---------- */
let curWorld = null, worldDirty = true, lastFam = 0, wDrag = null;
function worldNow() {
  const p = cl(S.wpos.x, 0, FAM.length - 1), i = Math.min(FAM.length - 2, Math.floor(p)), f = p - i;
  const A = WMIX.at(FAM[i], S.full[i].x), B = WMIX.at(FAM[i + 1], S.full[i + 1].x);
  if (f < .002) return {w: A, A, B: null, f: 0, i}; if (f > .998) return {w: B, A: B, B: null, f: 0, i: i + 1};
  return {w: WMIX.mix(A, B, f), A, B, f, i};
}
const STOPS = {tas: ['Erik ve kayısı', 'Lamba', 'Mücevher'], su: ['Lagün', 'Derin deniz'], orman: ['Zeytinlik', 'Çam gölgesi', 'Yosunlu orman']};
function worldLabels() {
  const p = cl(S.wpos.x, 0, 2), j = Math.round(p), fam = FAM[j], s = S.full[j].x, names = STOPS[fam.id], st = names[Math.round(s * (names.length - 1))];
  const nm = `${fam.name}`;
  if (U.wname.text !== nm && U.wname.pend !== nm && S.picking) U.wname.say(nm);
  if (U.wstop.text !== st && U.wstop.pend !== st && S.picking) U.wstop.say(st);
  $('bead').style.top = f2(100 - S.full[j].x * 100) + '%';
}

/* ---------- the beats ---------- */
const lineHTML = words => words.map(w => `<span class="o-word">${w}</span>`).join(' ');
function lyricSay(text, caught, start, step = .3, pauses = {}) {
  const words = text.split(' ');
  const L = $('lyric'); L.innerHTML = `<div class="o-lyric-line is-current">${lineHTML(words)}</div>`;
  U.lyric.o.snap(1); U.lyric.ay.snap(0); U.lyric.s.snap(1);
  const sp = [...L.querySelectorAll('.o-word')];
  let t = start; const cues = [];
  sp.forEach((s, i) => { cues.push([t, () => { s.classList.add('is-on'); if (S.perm === 'no') { sp.forEach(x => x.classList.remove('fl-typed')); s.classList.add('fl-typed'); } }]); t += step + (pauses[i] || 0);
    if (pauses[i]) cues.push([t - pauses[i] * .6, () => BOT.nod(.7)]); });
  cues.push([t + .05, () => sp.forEach(x => x.classList.remove('fl-typed'))]);
  sched(cues);
  return {end: t, caught: () => { sp.forEach((s, i) => { if (caught.includes(i)) s.classList.add('is-caught'); else s.style.color = 'var(--o-fg-4)'; }); }, rect: () => {
    const ws = sp.filter((s, i) => caught.includes(i)); const r0 = oli.getBoundingClientRect(); const a = ws[0].getBoundingClientRect();
    return {x: (a.left - r0.left) / SCALE, y: (a.top - r0.top) / SCALE}; }};
}
function stageOpen() {
  veil.to(1, 'scene'); oli.dataset.scene = 'stage';
  if (S.perm !== 'no') { listen.to(1); SND.play('listen'); }
  S.botMode = 'free'; BOT.to({x: [GUT + 26, 'travel'], y: [267, 'travel'], B: [52, 'travel'], grow: [1.08, 'heavy'], lid: [1.1, 'look'], gx: [.3, 'look'], gy: [.2, 'look']});
  U.float.out(); U.hint.out(4);
}
function stageThink() { S.speaking = false; listen.to(0); think.to(1); BOT.C.voice.to(0, 'eye'); BOT.to({gx: [-.6, 'eye'], gy: [-1.05, 'eye'], rot: [-6, 'heavy'], grow: [1, 'soft'], lid: [1, 'soft']}); }
function stageClose() { think.to(0); veil.to(0, 'scene'); oli.dataset.scene = 'home'; U.lyric.out(-14); BOT.to({rot: [0, 'move'], gx: [0, 'look'], gy: [0, 'look']}); }
// a thing leaves the words and travels to its place, the bot beside it; it lands with the light gathering there
function carryTo(p, from, el) {
  const target = el || p.inn; const r0 = oli.getBoundingClientRect(), r = target.getBoundingClientRect();
  const nowX = (r.left - r0.left) / SCALE - (el ? (el._cx ? el._cx.x : 0) : p.ox.x), nowY = (r.top - r0.top) / SCALE - (el ? (el._cy ? el._cy.x : 0) : p.oy.x);
  if (el) { el._cx = new Ch(from.x - nowX, 'carry'); el._cy = new Ch(from.y - nowY - 6, 'carry'); el._cx.to(0); el._cy.to(0); CARRIED.push(el); }
  else { p.ox.snap(from.x - nowX - GUT * 0); p.oy.snap(from.y - nowY); p.ox.to(0, 'carry'); p.oy.to(0, 'carry'); }
}
const CARRIED = [];
function landGlow(el) { const r0 = oli.getBoundingClientRect(), r = el.getBoundingClientRect(); S.setAt = [(r.left + r.width * .3 - r0.left) / SCALE, (r.top + r.height / 2 - r0.top) / SCALE]; S.setAge = 0; SND.play('held'); }

const BEATS = [
  {id: 'A', name: 'Doğuş', enter() {
    rev.snap(0); BOT.st.birth = 0; BOT.st.awake = false; BOT.st.ambient = 0;
    BOT.snap({x: 195, y: 360, B: 120, op: 1, form: 0, lid: 0, hover: 0, shade: 0, sq: 0, py: 0, rot: 0, grow: 1, gx: 0, gy: .3, voice: 0});
    S.botMode = 'free';
    sched([
      [1.3, () => rev.to(.13, 'gather')],
      [2.0, () => SND.play('birth')],
      [3.55, () => { BOT.C.form.to(1, 'quick'); BOT.kick({sq: -1.6}); BOT.C.shade.to(1, [1.2, 0]); BOT.C.warm.snap(0).to(1, [.5, 0]); }],
      [4.1, () => BOT.C.warm.to(0, [1.6, 0])],
      [3.7, () => { BOT.C.hover.to(1, [2.2, 0]); BOT.st.ambient = 1; }],
      [4.4, () => BOT.C.lid.to(.32, 'slow')],
      [4.75, () => BOT.to({gx: [-.45, 'eye'], gy: [.15, 'eye']})],
      [5.05, () => { BOT.C.lid.to(1.06, 'look'); BOT.to({gx: [.38, 'eye']}); }],
      [5.45, () => { BOT.to({gx: [0, 'look'], gy: [.05, 'look'], lid: [1, 'soft']}); BOT.st.awake = true; }],
      [5.6, () => BOT.to({sq: [-.05, 'slow'], py: [-3, 'slow'], grow: [1.045, 'slow'], gy: [-.3, 'slow']})],
      [6.4, () => { BOT.to({sq: [.085, 'slow'], py: [.8, 'slow'], grow: [1, 'slow'], gy: [.25, 'slow']}); rev.to(1, 'bloom'); }],
      [7.05, () => BOT.to({sq: [0, 'soft'], py: [0, 'soft'], gy: [0, 'soft']})],
      [7.3, () => U.sayC.place(0, 450).say('Merhaba.<br>Ben buradayım.')],
      [8.5, () => U.hint.say('Dokun')],
      [8.5, HOLDNEXT]]);
  }},
  {id: 'B', name: 'Ortam', enter() {
    U.hint.out(4); U.sayC.out(-12);
    BOT.st.birth = -1; S.botMode = 'free';
    BOT.to({x: [195, 'travel'], y: [326, 'travel'], B: [108, 'travel']});
    sched([
      [.45, () => U.sayC.place(0, 128).say('Burası senin odan.<small>Yana kaydır, oda değişsin.</small>')],
      [.8, () => { S.picking = true; U.wname.set(FAM[Math.round(S.wpos.x)].name); U.wname.in(); }],
      [.92, () => { worldLabels(); U.wstop.in(); }],
      [1.05, () => U.wrows.in()],
      [1.2, () => U.track.in()],
      [1.35, () => { U.pick.in(); $('world').dataset.on = 1; }],
      [1.5, CHOICE]]);
  }, pick() {
    if (S.wait !== CHOICE || S.beat !== 1) return;
    $('world').dataset.on = 0; S.picking = false; resume();
    S.wpos.to(Math.round(S.wpos.x), 'scene');
    U.pick.out(8); later(.06, () => U.track.out(0)); later(.1, () => U.wrows.out(12)); later(.16, () => U.wstop.out(6)); later(.2, () => U.wname.out(6));
    BOT.nod(1); U.sayC.say('Tamam, burası.');
    sched([[1.5, NEXT]]);
  }},
  {id: 'C', name: 'Tanışma', enter() {
    U.sayC.out(-12); S.botMode = 'free';
    BOT.to({x: [GUT + 42, 'travel'], y: [300, 'travel'], B: [84, 'travel']});
    const V = S.variant;
    if (V === 'c') { sched([[.6, () => U.sayL.place(GUT + 94, 268).say('Bir şey sormayacağım.<small>Sen anlat, ben tutayım.</small>')], [2.6, NEXT]]); return; }
    const q = V === 'a' ? 'Bana bir ad koymak ister misin?' : 'Sana nasıl seslenmemi istersin?';
    const opts = V === 'a' ? [['Pamuk', 'name'], ['Lokum', 'name'], ['Kendim yazayım', 'type'], ['Adsız kalsın', 'skip']] : [['Adımı yazayım', 'type'], ['Gerek yok', 'skip']];
    const ask = $('ask'); ask.dataset.on = 0;
    ask.innerHTML = opts.map(([t, k], i) => `<button data-k="${k}" data-i="${i}" class="${k === 'skip' ? 'is-quiet' : ''}">${t}</button>`).join('');
    ASK = [...ask.children].map(b => { const u = new UI(b, {from: 14}); u.hidden(); return u; });
    sched([[.55, () => U.sayL.place(GUT + 94, 276).say(q)], ...ASK.map((u, i) => [.9 + i * .09, () => u.in()]), [1.25, () => { ask.dataset.on = 1; }], [1.3, CHOICE]]);
  }, choose(b) {
    if (S.wait !== CHOICE || S.beat !== 2) return;
    $('ask').dataset.on = 0; resume();
    const k = b.dataset.k, i = +b.dataset.i, V = S.variant;
    ASK.forEach((u, j) => { if (j !== i) later(.04 * Math.abs(j - i), () => u.out(14)); });
    const chosen = ASK[i];
    chosen.s.to(.97, 'snap'); later(.12, () => chosen.s.to(1, 'wob'));
    const named = nm => { BOT.hop(); BOT.to({lid: [.75, 'look'], gy: [-.2, 'look']}); later(.6, () => BOT.to({lid: [1, 'soft'], gy: [0, 'soft']}));
      U.sayL.say(V === 'a' ? `${nm}.<small>Bana böyle seslenebilirsin.</small>` : `Tamam, ${nm}.`); };
    if (k === 'name') { later(.3, () => named(b.textContent)); sched([[1.7, () => chosen.out(10)], [2.6, NEXT]]); }
    else if (k === 'skip') { later(.25, () => { BOT.nod(.8); U.sayL.say(V === 'a' ? 'Olur.<small>İstersen sonra Ayarlar’dan koyarsın.</small>' : 'Olur.'); });
      sched([[1.2, () => chosen.out(10)], [2.6, NEXT]]); }
    else {
      const word = V === 'a' ? 'Bulut' : 'Ada';
      sched([[.2, () => chosen.out(-6)], [.35, () => { $('fieldTx').textContent = ''; U.field.in(); }],
        ...[...word].map((ch, j) => [.75 + j * .16, () => { $('fieldTx').textContent += ch; }]),
        [.95 + word.length * .16, () => named(word)], [2.2 + word.length * .16, () => U.field.out(10)], [3.0 + word.length * .16, NEXT]]);
    }
  }},
  {id: 'D', name: 'Ses', enter() {
    S.botMode = 'free'; U.field.out(10);
    BOT.to({x: [GUT + 42, 'travel'], y: [300, 'travel'], B: [84, 'travel']});
    const sys = $('sys');
    sys.innerHTML = [['“Offload” mikrofonunuza erişmek istiyor', 'Konuştuğunu yazıya dökmek için. Ses telefonda kalır.'],
      ['“Offload” konuşma tanımayı kullanmak istiyor', 'Söylediklerin telefonun içinde yazıya dökülür.']]
      .map(([h, p], i) => `<div class="fl-sys-c" data-i="${i}" role="alertdialog" aria-label="${h}"><h4>${h}</h4><p>${p}</p><div class="fl-sys-b"><button data-a="no">İzin Verme</button><button data-a="yes">Tamam</button></div></div>`).join('');
    sys.insertAdjacentHTML('afterbegin', '<i class="fl-sys-dim"></i>'); SYS = [...sys.querySelectorAll('.fl-sys-c')].map(c => { const u = new UI(c, {from: 0}); u.hidden(); return u; });
    sched([[.5, () => U.sayL.place(GUT + 94, 268).say('Konuşunca dinlerim.<small>Ses telefondan çıkmaz.</small>')],
      [1.9, () => { SYS[0].s.snap(1.08); SYS[0].o.to(1, 'quick'); SYS[0].s.to(1, 'arrive'); SYS[0].el.dataset.on = 1; }], [2.0, CHOICE]]);
  }, answer(i, a) {
    if (S.wait !== CHOICE || S.beat !== 3) return;
    const c = SYS[i]; c.el.dataset.on = 0; c.o.to(0, 'quick'); c.s.to(.96, 'leave'); resume();
    if (a === 'yes' && i === 0) { sched([[.35, () => { SYS[1].s.snap(1.08); SYS[1].o.to(1, 'quick'); SYS[1].s.to(1, 'arrive'); SYS[1].el.dataset.on = 1; }], [.45, CHOICE]]); return; }
    if (a === 'yes') { S.perm = 'yes'; sched([[.25, () => { BOT.nod(1); U.sayL.say('Tamam.<small>Söylediğin an duyarım.</small>'); }], [2.0, NEXT]]); return; }
    S.perm = 'no';
    sched([[.25, () => { U.sayL.say('Olur.<small>Yazarak da anlatabilirsin. Klavye hep burada.</small>'); const h = HOME.botHome(); U.kb.place(390 - GUT - 65 - 12 - 44, 844 - SAFE_B - 24 - 32.5 - 22).in(); BOT.to({gx: [.6, 'look'], gy: [.9, 'look']}); void h; }],
      [1.3, () => $('kb').classList.add('is-on')], [2.0, () => BOT.to({gx: [0, 'look'], gy: [0, 'look']})], [3.0, NEXT]]);
  }},
  {id: 'E', name: 'İlk söz', enter() {
    U.sayL.out(-10); U.field.out(); S.botMode = 'home';
    HOME.setCount(0, {instant: true}); HOME.show(false);
    sched([[.1, () => HOME.show()], [1.3, () => U.hint.say(S.perm === 'no' ? 'Klavyeye dokun, yaz.' : 'Bota dokun, söyle.')], [1.5, HOLD],
      [1.5, () => stageOpen()],
      [1.9, () => { S.speaking = true; BOT.C.voice.to(1, 'eye'); E1 = lyricSay('Annemi aramam lazım, unutmayayım.', [0, 1], 0, .34, {2: .35}); }],
      [4.3, () => stageThink()],
      [5.1, () => { E1.caught(); BOT.to({gx: [.4, 'look'], gy: [.3, 'look'], rot: [0, 'heavy']}); }],
      [5.6, () => { const from = E1.rect(); stageClose(); HOME.setCount(1); const p = HOME.byKey('today'); later(.32, () => carryTo(p, {x: from.x - 20, y: from.y - 20})); S.botMode = 'beside'; S.besideEl = () => p.inn.querySelector('.o-thing'); }],
      [6.75, () => { landGlow(HOME.byKey('today').inn.querySelector('.o-thing')); BOT.nod(1); }],
      [7.5, () => { S.botMode = 'home'; }],
      [8.0, () => U.float.say('Bugüne koydum.')],
      [9.4, () => U.float.say('Başka bir şey var mı?')],
      [10.2, HOLD],
      [10.2, () => stageOpen()],
      [10.6, () => { S.speaking = true; BOT.C.voice.to(1, 'eye'); E2 = lyricSay('Cuma’ya kadar fizik lab raporunu teslim etmem lazım.', [2, 3, 4], 0, .3, {0: .3}); }],
      [13.7, () => stageThink()],
      [14.5, () => { E2.caught(); BOT.to({gx: [.4, 'look'], gy: [.3, 'look'], rot: [0, 'heavy']}); }],
      [15.0, () => { const from = E2.rect(); stageClose(); HOME.setCount(2); later(.36, () => carryTo(null, {x: from.x, y: from.y - 30}, HOME.fz)); S.botMode = 'beside'; S.besideEl = () => HOME.fz; }],
      [16.3, () => { landGlow(HOME.fz); BOT.nod(1); }],
      [17.1, () => { S.botMode = 'home'; }],
      [17.5, () => U.float.say('Teslimlere koydum.<br>Cuma’ya kadar orada.')],
      [19.6, () => U.float.say('Söylemen yeterli.<br>Gerisi bende.')],
      [21.0, HOLDNEXT]]);
  }},
  {id: 'F', name: 'Boş ev', enter() {
    U.float.out(); U.hint.out(); S.botMode = 'home'; HOME.show();
    sched([[.1, () => {}]]);
  }}
];
let ASK = [], SYS = [], E1 = null, E2 = null;

/* ---------- snapping to a beat (the scrubber): the scene as it is when that beat starts ---------- */
function prepare(i) {
  S.queue = []; S.wait = null; S.speed = 1; S.speaking = false; S.picking = false;
  UIS.forEach(u => u.hidden()); veil.snap(0); listen.snap(0); think.snap(0); rev.snap(1); S.setAge = -1; oli.dataset.scene = 'home';
  $('world').dataset.on = 0; $('ask').innerHTML = ''; $('sys').innerHTML = ''; $('kb').classList.remove('is-on'); CARRIED.length = 0; HOME.fz.style.transform = '';
  BOT.st.birth = -1; BOT.st.awake = true; BOT.st.ambient = 1;
  BOT.snap({op: 1, form: 1, lid: 1, hover: 1, shade: 1, sq: 0, py: 0, rot: 0, grow: 1, gx: 0, gy: 0, voice: 0});
  HOME.hide(true); HOME.P.forEach(p => { p.ox.snap(0); p.oy.snap(0); });
  if (i <= 1) S.wpos.snap(0);
  if (i === 1) BOT.snap({x: 195, y: 360, B: 120});
  if (i === 2 || i === 3) BOT.snap({x: 195, y: 326, B: 108});
  if (i >= 4) { BOT.snap({x: GUT + 42, y: 300, B: 84}); if (S.perm === 'no') { U.kb.place(390 - GUT - 65 - 12 - 44, 844 - SAFE_B - 24 - 32.5 - 22); U.kb.o.snap(1); } }
  if (i === 5) { HOME.setCount(S.fN != null ? S.fN : 0, {instant: true}); HOME.show(true); const h = HOME.botHome(); BOT.snap({x: h.x, y: h.y, B: h.B}); }
  if (i === 1) { /* starts after the birth: the room is lit, the line has just been said */ }
}
function goBeat(i, jump) {
  if (i >= BEATS.length) return;
  if (jump) prepare(i);
  S.beat = i; S.bt = 0; S.queue = []; S.wait = null; S.speed = 1;
  BEATS[i].enter();
  renderTools();
}

/* ---------- the frame ---------- */
const R0 = performance.now(); let last = performance.now(), lastPaint = 0, lastBot = null;
function frame(now) {
  const real = Math.min(.05, (now - last) / 1000); last = now;
  if (!window.__paused) simulate(real * S.speed);
  draw(now);
  requestAnimationFrame(frame);
}
function simulate(dt) {
  S.T += dt;
  if (!S.wait) { S.bt += dt; runQueue(); }
  if (!S.wait && !S.queue.length) S.speed = 1;
  // springs
  UIS.forEach(u => u.step(dt));
  [veil, listen, think, rev].forEach(c => c.step(dt));
  if (!wDrag) S.wpos.step(dt); S.full.forEach(c => c.step(dt));
  HOME.step(dt);
  CARRIED.forEach(el => { el._cx.step(dt); el._cy.step(dt); el.style.transform = `translate(${f2(el._cx.x)}px,${f2(el._cy.x)}px)`; });
  if (BOT.st.birth >= 0) BOT.st.birth = Math.max(0, S.bt - 2.0);
  // where the bot wants to be
  if (S.botMode === 'home') { const h = HOME.botHome(); BOT.to({x: [h.x, 'travel'], y: [h.y, 'travel'], B: [h.B, 'travel']}); }
  else if (S.botMode === 'beside' && S.besideEl) { const e = S.besideEl(); if (e) { const r0 = oli.getBoundingClientRect(), r = e.getBoundingClientRect(), z = 65 * .62;
    BOT.to({x: [Math.min(390 - z / 2 - 4, (r.right - r0.left) / SCALE - z * .3), 'travel'], y: [(r.top - r0.top) / SCALE + Math.min(r.height / SCALE / 2, 24), 'travel'], B: [z, 'travel'], gx: [-.7, 'look'], gy: [.4, 'look']}); } }
  BOT.step(dt);
  if (S.setAge >= 0) S.setAge += dt;
  if (S.picking) worldLabels();
  // a world change settles: its own sound, once
  const near = Math.round(S.wpos.x);
  if (S.beat === 1 && S.wpos.still && near !== lastFam && !wDrag) { lastFam = near; SND.play('w' + near); BOT.hop(); }
  worldDirty = true;
}
function draw(now) {
  const W = worldNow();
  if (W.w !== curWorld || worldDirty) { curWorld = W.w; dress(oli, W.w); BOT.colors(W.w.col); worldDirty = false; }
  // the light
  XU.listen = listen.x; XU.think = think.x * .85; XU.rev = cl(rev.x, 0, 1.2); XU.revc = [BOT.C.x.x, BOT.C.y.x];
  XU.set = S.setAge >= 0 && S.setAge < 6 ? [S.setAt[0], S.setAt[1], S.setAge] : [0, 0, -1];
  if (R && now - lastPaint > 30) {
    const t = (now - R0) / 1000, cv = $('gl');
    if (W.B && !(W.A.u.mode === W.B.u.mode && W.A.mat === W.B.mat)) R.paint(W.A, t, cv, H, W.B, W.f); else R.paint(W.w, t, cv, H);
    lastPaint = now;
  }
  $('veil').style.opacity = f2(cl(veil.x));
  BOT.draw();
  drawMotes(W.w.col);
  // the tool's progress line under the current beat
  const bi = $('beats').children[S.beat]; if (bi) { const tot = {0: 8.5, 1: 1.5, 2: 1.3, 3: 2, 4: 21, 5: 1}[S.beat]; bi.querySelector('i').style.width = f2(cl(S.bt / tot) * 100) + '%'; }
}
// the birth's light: motes drifting in on slow curves, gathering into one soft pool where the clay forms
const MOTES = (() => { const r = rng(5); return Array.from({length: 56}, () => ({a: r() * Math.PI * 2, d: 170 + r() * 330, dl: r() * 1.1, sw: .9 + r() * .9, s: .8 + r() * 1.8, b: .35 + r() * .65})); })();
let motesOn = true;
function drawMotes(c) {
  const on = S.beat === 0 && S.bt < 6.6;
  if (!on && !motesOn) return;
  const dpr = Math.min(2, devicePixelRatio || 1), pw = Math.round(390 * SCALE * dpr), ph = Math.round(H * SCALE * dpr);
  if (motes.width !== pw || motes.height !== ph) { motes.width = pw; motes.height = ph; }
  mg.setTransform(1, 0, 0, 1, 0, 0); mg.clearRect(0, 0, pw, ph);
  motesOn = on; if (!on) return;
  const k = pw / 390; mg.setTransform(k, 0, 0, k, 0, 0); mg.globalCompositeOperation = 'lighter';
  const t = S.bt, cx = BOT.C.x.x, cy = BOT.C.y.x, lc = OKC.hexRgb(c.light).map(v => Math.round(v * 255)).join(',');
  MOTES.forEach(m => {
    for (let s = 0; s < 3; s++) {
      const u = t - .45 - m.dl - s * .045, e = spr(u, 1.55, 0); if (u <= 0) continue;
      const a = m.a + m.sw * (1 - e), d = m.d * (1 - e), x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d * .82;
      const al = sm(u / .7) * (1 - sm((e - .82) / .18)) * m.b * (s ? .35 / s : 1);
      if (al < .01) continue;
      const r = m.s * (1 + e * .6) * 3.2, g = mg.createRadialGradient(x, y, 0, x, y, r);
      g.addColorStop(0, `rgba(${lc},${(al * .85).toFixed(3)})`); g.addColorStop(1, `rgba(${lc},0)`);
      mg.fillStyle = g; mg.beginPath(); mg.arc(x, y, r, 0, Math.PI * 2); mg.fill();
    }
  });
  // the pool: grows as the motes arrive, turns into clay as the blobs gather (light becomes matter)
  const pool = sm((t - 1.1) / 1.4) * (1 - .75 * sm((t - 3.0) / .9)) * (1 - sm((t - 5.6) / 1.2));
  if (pool > .005) { const r = 70 + 40 * sm((t - 1.4) / 1.6), g = mg.createRadialGradient(cx, cy, 0, cx, cy, r);
    g.addColorStop(0, `rgba(${lc},${(.42 * pool).toFixed(3)})`); g.addColorStop(.45, `rgba(${lc},${(.14 * pool).toFixed(3)})`); g.addColorStop(1, `rgba(${lc},0)`);
    mg.fillStyle = g; mg.beginPath(); mg.arc(cx, cy, r, 0, Math.PI * 2); mg.fill(); }
  mg.globalCompositeOperation = 'source-over';
}

/* ---------- input: taps, the world swipe (sideways) and fullness (up and down) ---------- */
function toScene(e) { const r = oli.getBoundingClientRect(); return {x: (e.clientX - r.left) / SCALE, y: (e.clientY - r.top) / SCALE}; }
let down = null;
phEl.addEventListener('pointerdown', e => {
  if (e.target.closest('button')) return;
  down = {p: toScene(e), t: performance.now(), axis: null, w0: S.wpos.x, f0: null, id: e.pointerId, last: toScene(e), lt: performance.now(), vx: 0};
  try { phEl.setPointerCapture(e.pointerId); } catch (_) { /* ignore */ }
});
phEl.addEventListener('pointermove', e => {
  if (!down || e.pointerId !== down.id) return;
  const p = toScene(e), dx = p.x - down.p.x, dy = p.y - down.p.y, now = performance.now();
  down.vx = (p.x - down.last.x) / Math.max(1, now - down.lt) * 1000; down.last = p; down.lt = now;
  if (!down.axis && Math.hypot(dx, dy) > 9) down.axis = Math.abs(dx) > Math.abs(dy) ? 'x' : 'y';
  if (!(S.beat === 1 && S.picking)) return;
  if (down.axis === 'x') {
    wDrag = true; let w = down.w0 - dx / 330;
    if (w < 0) w = -Math.pow(-w, .7) * .25; if (w > 2) w = 2 + Math.pow(w - 2, .7) * .25;   // a soft resistance past the last world
    S.wpos.x = w; S.wpos.t = w; S.wpos.v = 0;
    BOT.to({x: [195 + cl(dx * .1, -16, 16), 'move'], gx: [cl(-dx / 120, -1, 1), 'eye']});
  } else if (down.axis === 'y') {
    const j = Math.round(cl(S.wpos.x, 0, 2)); if (down.f0 === null) down.f0 = S.full[j].t;
    S.full[j].to(cl(down.f0 - dy / 220), 'scene'); BOT.to({gy: [cl(dy / 90, -1, 1), 'eye']});
  }
});
const endPtr = e => {
  if (!down || e.pointerId !== down.id) return;
  const d = down; down = null;
  if (wDrag) { wDrag = false; const target = cl(Math.round(S.wpos.x - d.vx / 1400), 0, 2); S.wpos.to(target, 'scene'); BOT.to({x: [195, 'travel'], gx: [0, 'look']}); return; }
  if (d.axis === 'y') { BOT.to({gy: [0, 'look']}); return; }
  if (!d.axis && performance.now() - d.t < 600) tap();
};
phEl.addEventListener('pointerup', endPtr); phEl.addEventListener('pointercancel', e => { if (down) { down = null; if (wDrag) { wDrag = false; S.wpos.to(cl(Math.round(S.wpos.x), 0, 2), 'scene'); } } });
$('pick').addEventListener('click', () => BEATS[1].pick());
$('ask').addEventListener('click', e => { const b = e.target.closest('button'); if (b) BEATS[2].choose(b); });
$('sys').addEventListener('click', e => { const b = e.target.closest('button'); if (b) BEATS[3].answer(+b.closest('.fl-sys-c').dataset.i, b.dataset.a); });
$('kb').addEventListener('click', () => tap());
addEventListener('keydown', e => {
  if (e.target.closest && e.target.closest('input,textarea')) return;
  if (S.beat === 1 && S.picking && (e.key === 'ArrowLeft' || e.key === 'ArrowRight')) { S.wpos.to(cl(Math.round(S.wpos.t) + (e.key === 'ArrowRight' ? 1 : -1), 0, 2), 'scene'); e.preventDefault(); return; }
  if (S.beat === 1 && S.picking && (e.key === 'ArrowUp' || e.key === 'ArrowDown')) { const j = Math.round(S.wpos.t); S.full[j].to(cl(S.full[j].t + (e.key === 'ArrowUp' ? .25 : -.25)), 'scene'); e.preventDefault(); return; }
  if (e.key === ' ' || e.key === 'Enter' || e.key === 'ArrowRight') { if (document.activeElement && document.activeElement.tagName === 'BUTTON') return; tap(); e.preventDefault(); }
});

/* ---------- the tools outside the phone ---------- */
const beatsNav = $('beats');
beatsNav.innerHTML = BEATS.map((b, i) => `<button data-i="${i}" title="${b.name}">${b.id}<span class="nm"> · ${b.name}</span><i></i></button>`).join('');
beatsNav.addEventListener('click', e => { const b = e.target.closest('button'); if (b) goBeat(+b.dataset.i, true); });
$('again').addEventListener('click', () => { S.perm = null; S.fN = null; HOME.setConcept(S.concept, true); goBeat(0, true); });
$('snd').addEventListener('click', () => { SND.on = !SND.on; if (SND.on) SND.unlock(); $('snd').setAttribute('aria-pressed', String(SND.on)); $('snd').textContent = SND.on ? 'Ses açık' : 'Ses kapalı'; });
const nt = $('nt'), nb = $('nb');
const toggleNotes = on => { nt.hidden = !on; nb.setAttribute('aria-pressed', String(on)); };
nb.addEventListener('click', () => toggleNotes(nt.hidden)); $('nx').addEventListener('click', () => toggleNotes(false));
const VARIANTS = {a: 'Botu adlandırır (önerilen)', b: 'Senin adını sorar', c: 'İkisi de yok'};
function setVariant(v) { S.variant = v; renderTools(); document.querySelectorAll('[data-variant]').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.variant === v))); if (S.beat === 2) goBeat(2, true); }
document.querySelectorAll('[data-variant]').forEach(b => b.addEventListener('click', () => setVariant(b.dataset.variant)));
function renderTools() {
  [...beatsNav.children].forEach((b, i) => { b.setAttribute('aria-current', String(i === S.beat)); b.querySelector('i').style.width = i < S.beat ? '100%' : '0'; });
  const ctx = $('ctx'); let h = '';
  if (S.beat === 2) h = '<span>Tanışma:</span>' + Object.entries(VARIANTS).map(([k, t]) => `<button data-v="${k}" aria-pressed="${S.variant === k}">${t}</button>`).join('');
  if (S.beat === 1) h = '<span>yana kaydır: ortam · yukarı-aşağı: dolgunluk · oklar da olur</span>';
  if (S.beat >= 4) h = '<span>Boş ev:</span>' + [[1, '1 · Oda büyür'], [2, '2 · İzler']].map(([k, t]) => `<button data-c="${k}" aria-pressed="${S.concept === k}">${t}${k === 1 ? ' <b>seçimim</b>' : ''}</button>`).join('')
    + (S.beat === 5 ? '<span>şey sayısı:</span>' + [0, 1, 3, 8].map(n => `<button data-n="${n}" aria-pressed="${S.n === n}">${n}</button>`).join('') : '');
  ctx.innerHTML = h;
  size();
}
$('ctx').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.v) setVariant(b.dataset.v);
  if (b.dataset.c) { HOME.setConcept(+b.dataset.c); renderTools(); }
  if (b.dataset.n) { S.fN = +b.dataset.n; HOME.setCount(+b.dataset.n); renderTools(); }
});

/* ---------- size: the phone fits the window, 16 px from the edges ---------- */
function size() {
  const tb = document.querySelector('.tb').offsetHeight;
  const s = Math.min(1, (innerWidth - 32) / 390, (innerHeight - tb - 36) / H);
  SCALE = Math.max(.4, s);
  phEl.style.width = 390 * SCALE + 'px'; phEl.style.height = H * SCALE + 'px'; phEl.style.borderRadius = 44 * SCALE + 'px';
  phin.style.transform = `scale(${SCALE})`;
  const d = Math.min(2, devicePixelRatio || 1), cv = $('gl'), pw = Math.round(390 * SCALE * d), ph = Math.round(H * SCALE * d);
  if (cv.width !== pw || cv.height !== ph) { cv.width = pw; cv.height = ph; }
}
addEventListener('resize', () => { size(); HOME.measure(); });
size();
HOME.measure();
HOME.setCount(0, {instant: true});
HOME.layoutTargets(true);
goBeat(0, true);
requestAnimationFrame(frame);

/* ---------- a test hook (Playwright): jump to a beat and run its clock forward ---------- */
window.__flow = {
  S, go(i) { goBeat(i, true); }, run(sec, step = 1 / 60) { for (let t = 0; t < sec; t += step) simulate(step); draw(performance.now() + 1e5); },
  tap, pick: () => BEATS[1].pick(), choose: i => BEATS[2].choose($('ask').children[i]), answer: (i, a) => BEATS[3].answer(i, a),
  world: w => { S.wpos.snap(w); }, full: (j, v) => S.full[j].snap(v), concept: c => { HOME.setConcept(c, true); renderTools(); }, count: n => { S.fN = n; HOME.setCount(n); renderTools(); },
  variant: setVariant
};
