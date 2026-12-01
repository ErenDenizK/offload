/* ---------- round 8: wood = green ground under a dense canopy, the shadow from his photographs. One live phone
   (the slider), below it the passage as five stills ----------
   The light (built for a phone at 120 Hz; nothing per pixel per frame):
   - a group screened onto the ground holds the sun (room.light at alpha sunA) and, multiplied into it, three depth
     layers of shadow (far: soft and large; canopy: the photograph; near: crisp sprays), a slow local breath, the
     plaster grain, and a soft attenuation behind every text on the ground. A shadow only takes sun away: the
     ground colour IS the shade, the sun is the one brightness.
   - fullness reveals leaves, it never cross-fades pictures: each depth layer is its mask plus a rank map (when each
     leaf cell appears, textures/compose_round8.py). The rank is turned into a soft threshold by a CSS filter
     (brightness, contrast: one linear ramp) and screened onto the mask, so a cell below the threshold shows its
     leaves and one above shows sun. Raising fullness only adds leaves; the ones already there do not move.
   - per frame: one transform per depth layer (slow sums of sines, about the branch base), the breath's transform
     and the sun's opacity. The GL pass draws the ground (gradient, glow, clay grain) only when the slider moved.
   - one requestAnimationFrame loop; it stops when the live phone is out of view or the tab hidden. */
const FW = 390, FULL_H = 844;
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
if (window.PAGE_TITLE) { document.querySelector('.bar-t').textContent = window.PAGE_TITLE; document.title = window.PAGE_TITLE; }
document.querySelector('.bar-h').textContent = 'Kaydırıcıyı sürükle; aşağıda geçiş beş noktada.';

/* worlds: full token set, bot shades (the same block as the gallery's page.js, so the export reads the same values) */
const hex3 = h => OKC.hexRgb(h);
WORLDS.forEach(w => {
  const c = w.col = OKC.derive(w);
  if (!c.botHi) { const b = hex3(c.bot), W = [1, 1, 1]; c.botHi = OKC.rgbHex(b.map((v, i) => v + (W[i] - v) * .5)); c.botHi2 = OKC.rgbHex(b.map((v, i) => v + (W[i] - v) * .22)); c.botLo = OKC.rgbHex(b.map(v => v * .86)); }
  w.u = Object.assign({sw: 1, sc: 1, speed: 1, warm: 0, mode: 0, below: 0, think: 0, dap: 0}, w.u);
  w.spk3 = (w.spk || ['#ffd1a3', '#cbb8ff']).map(hex3);
});

const trip = h => hex3(h).map(v => Math.round(v * 255)).join(',');
function dress(oli, w) {
  const c = w.col, s = oli.style, set = (k, v) => s.setProperty(k, v);
  set('--o-ink', c.ink); set('--o-fg', c.fg); set('--o-fg-2', c.fg2); set('--o-fg-3', c.fg3); set('--o-fg-4', c.fg4);
  set('--o-surface', c.surface); set('--o-surface-2', c.surface2); set('--o-surface-3', c.surface3); set('--o-on', c.on); set('--o-accent', c.accent);
  set('--o-line', `rgba(${trip(c.hi)},.08)`); set('--o-line-2', `rgba(${trip(c.hi)},.15)`);
  set('--o-scrim', `rgba(${trip(c.deep)},.42)`); set('--o-stage-veil', `rgba(${trip(c.deep)},.34)`); set('--o-work-today', c.accent);
  for (const a of OKC.AREAS) set('--o-tag-' + a, c.marks[a]);
  set('--o-tag-peach', c.marks.apricot); set('--o-tag-sage', c.marks.sand);
  set('--o-depth-1', `inset 0 1px 0 rgba(${trip(c.hi)},.065),0 1px 1px rgba(${trip(c.shade)},.45),0 10px 18px -12px rgba(${trip(c.shade)},.8)`);
  set('--o-depth-2', `0 1px 1px rgba(${trip(c.shade)},.5),0 30px 60px -20px rgba(${trip(c.shade)},.85)`);
  set('--o-depth-3', `0 10px 22px -10px rgba(${trip(c.shade)},.7)`);
  set('--w-surface', c.surface); set('--w-deep', c.deep); set('--w-ctl', c.ctl); set('--w-mklo', c.mklo);
  set('--w-shade', trip(c.shade)); set('--w-hi', trip(c.hi)); set('--w-cshade', trip(c.cshade));
  set('--w-cream-a', c.creamA); set('--w-cream-b', c.creamB);
  set('--w-bot', c.bot); set('--w-bot-hi', c.botHi); set('--w-bot-hi2', c.botHi2); set('--w-bot-lo', c.botLo); set('--w-bot-sh', c.botSh); set('--w-bot-eye', c.botEye);
  set('--w-bot-blush', `rgba(${trip(c.botBlush)},.24)`);
  if (c.box) set('--w-box', c.box);
  if (c.rimc) { set('--w-rimc', trip(OKC.toHex(c.rimc))); set('--w-rim-a', c.rimA); }
  if (c.quietBg) set('--w-quiet-bg', c.quietBg);
  if (c.quietRim) set('--w-quiet-rim', c.quietRim);
  s.background = `linear-gradient(180deg,${c.top},${c.mid} 45%,${c.deep})`;
}

/* ---------- the light: textures, layers, how they move ---------- */
const TX = 'textures/';
// the layer region (pt, in the 390 x 844 scene): 20 pt of margin all round, so a swaying layer never shows an edge
const REG = {x: -20, y: -24, w: 430, h: 892};
// depth layers: mask, rank map, the threshold's softness (rank units), the pivot of the sway (pt, scene) and the
// motion (sums of sines: [amplitude pt or deg, period s, phase]). Near moves most and fastest, far least and slowest
const LAYERS = {
  far: {mask: 'w8_far.jpg', rank: 'w8_far_rank.png', soft: .2, pivot: [195, -200],
    tx: [[2.6, 17.3, 0]], ty: [[1.6, 23.1, 1]], rot: []},
  can: {mask: 'w8_canopy.jpg', rank: 'w8_canopy_rank.png', soft: .12, pivot: [-40, -60],
    tx: [[1.2, 8.3, .4]], ty: [[.8, 10.7, 2]], rot: [[.22, 11.3, 0]]},
  near: {mask: 'w8_near.jpg', rank: 'w8_near_rank.png', soft: .1, pivot: [440, -40],
    tx: [[1, 5.9, .7]], ty: [[.6, 7.7, 0]], rot: [[.38, 7.1, 1.3], [.14, 4.3, 0]]}
};
const GUST = 31;   // the wind's own slow breath: every amplitude x (.75 .. 1)
const BREATH = {r: 22, p: 13.1, sunP: 11.3, sunA: .06};   // the local breath: a soft field drifting on a 22 pt circle; the sun +-6 %
const wave = (W, t) => { let v = 0; for (const [a, p, ph] of W) v += a * Math.sin(2 * Math.PI * t / p + ph); return v; };
const IMGS = Object.values(LAYERS).flatMap(L => [L.mask, L.rank]).concat('w8_grain.jpg');
const loaded = Promise.all(IMGS.map(n => { const im = new Image(); im.src = TX + n; return im.decode().catch(() => { throw new Error('texture missing: ' + n); }); }));

/* one phone: the real home dressed in a world, the light in its background (under the plates) */
const TPL = document.getElementById('tpl').innerHTML;
let uid = 0;
function makePhone(host, w, H) {
  const k = '-' + (++uid);
  const inner = document.createElement('div'); inner.className = 'ph-in'; inner.style.height = H + 'px';
  inner.innerHTML = TPL.replaceAll('__K__', k);
  host.appendChild(inner);
  const oli = inner.querySelector('.oli');
  oli.style.setProperty('--o-h', H + 'px'); oli.style.setProperty('--o-w', FW + 'px');
  dress(oli, w);
  oli.querySelector('.o-bot').style.transform = `translate(${FW - 72}px, ${H - 80}px)`;
  const home = oli.querySelector('.o-home'), ov = oli.querySelector('.o-overview');
  const lf = document.createElement('div'); lf.className = 'lf';
  lf.innerHTML = '<div class="lf-sun"><i></i></div>' + Object.keys(LAYERS).map(n => `<div class="lf-g" data-l="${n}"><i></i><i class="lf-r"></i></div>`).join('')
    + '<div class="lf-br"></div><div class="lf-gr"></div><div class="lf-tx"></div>';
  oli.querySelector('.o-bg').appendChild(lf);
  const g = {};
  lf.querySelectorAll('.lf-g').forEach(el => {
    const L = LAYERS[el.dataset.l]; g[el.dataset.l] = el;
    el.style.transformOrigin = `${L.pivot[0] - REG.x}px ${L.pivot[1] - REG.y}px`;
    el.children[0].style.backgroundImage = `url(${TX + L.mask})`; el.children[1].style.backgroundImage = `url(${TX + L.rank})`;
  });
  const P = {inner, oli, home, cv: oli.querySelector('.o-bg-gl'), H, lf, sun: lf.querySelector('.lf-sun>i'), br: lf.querySelector('.lf-br'), tx: lf.querySelector('.lf-tx'), g, scroll0: 0};
  P.place = (gap = 64) => { home.scrollTop = Math.max(0, ov.offsetTop - gap); textShade(P); };
  home.addEventListener('scroll', () => { P.tx.style.transform = `translateY(${P.scroll0 - home.scrollTop}px)`; }, {passive: true});
  return P;
}
/* behind text on the ground the sun is turned down (x textK), softly: one blurred rounded box per text run on the
   ground (the header's lines, the section labels), and a broad vertical band over the header block. They follow
   the home's scroll. No box is visible: only the sun under the text is lower, so the leaves read there too, flatter */
function textShade(P) {
  const o = P.oli.getBoundingClientRect(), s = o.width / FW, runs = [];
  P.oli.querySelectorAll('.o-date,.o-sentence,.o-sub,.o-shape,.o-label').forEach(el => {
    if (el.closest('.o-thing')) return;
    const r = el.getBoundingClientRect(); if (!r.width) return;
    // the text's own width (a block's box is the column's): measure its line boxes
    const rg = document.createRange(); rg.selectNodeContents(el); const t = rg.getBoundingClientRect();
    runs.push({x: (t.left - o.left) / s, y: (t.top - o.top) / s, w: t.width / s, h: t.height / s});
  });
  P.scroll0 = P.home.scrollTop; P.tx.style.transform = 'translateY(0)';
  const top = Math.min(...runs.map(r => r.y)), hb = runs.filter(r => r.y < top + 240), bot = Math.max(...hb.map(r => r.y + r.h));
  P.tx.innerHTML = `<b class="lf-band" style="top:${(top - 70).toFixed(0)}px;height:${(bot - top + 140).toFixed(0)}px"></b>`
    + runs.map(r => `<b style="left:${(r.x - 14).toFixed(0)}px;top:${(r.y - 10).toFixed(0)}px;width:${(r.w + 28).toFixed(0)}px;height:${(r.h + 20).toFixed(0)}px"></b>`).join('');
}

// the parts that follow the slider: sun colour and strength, the thresholds, the far crown's strength, the text shade
const ramp = (f, w) => { f = Math.max(w / 2 + .005, f); return `brightness(${(1 / (2 * f)).toFixed(4)}) contrast(${(2 * f / w).toFixed(4)})`; };
function lightSet(P, w) {
  const u = w.u;
  P.sun.style.backgroundColor = `rgb(${trip(w.col.light)})`; P.sunA = u.sunA;
  P.g.far.children[1].style.filter = ramp(u.farF, LAYERS.far.soft);
  P.g.can.children[1].style.filter = ramp(u.canF, LAYERS.can.soft);
  P.g.near.children[1].style.filter = ramp(u.nearF, LAYERS.near.soft);
  P.g.far.style.opacity = u.farA.toFixed(3);
  const k = Math.round(255 * u.textK), kb = Math.round(255 * Math.sqrt(u.textK));
  P.tx.style.setProperty('--tk', `rgb(${k},${k},${k})`); P.tx.style.setProperty('--tb', `rgb(${kb},${kb},${kb})`);
}
// the parts that follow the clock
function lightMotion(P, w, t) {
  const g = w.u.sway * (.875 + .125 * Math.sin(2 * Math.PI * t / GUST));
  for (const n in LAYERS) { const L = LAYERS[n];
    P.g[n].style.transform = `translate(${(g * wave(L.tx, t)).toFixed(2)}px,${(g * wave(L.ty, t)).toFixed(2)}px) rotate(${(g * wave(L.rot, t)).toFixed(3)}deg)`; }
  const a = 2 * Math.PI * t / BREATH.p;
  P.br.style.transform = `translate(${(BREATH.r * Math.cos(a)).toFixed(1)}px,${(BREATH.r * Math.sin(a)).toFixed(1)}px)`;
  P.sun.style.opacity = (P.sunA * (1 + BREATH.sunA * Math.sin(2 * Math.PI * t / BREATH.sunP))).toFixed(4);
}

/* ---------- a passage: colours in OKLab, numbers linearly ---------- */
const byId = id => WORLDS.find(w => w.id === id);
const rgbaParse = s => s.match(/[\d.]+/g).map(Number);
const okHex = (a, b, f) => OKC.rgbHex(OKC.okRgb(OKC.okMix(OKC.rgbOk(OKC.hexRgb(a)), OKC.rgbOk(OKC.hexRgb(b)), f)));
function mix(A, B, f) {
  if (f <= 0) return A; if (f >= 1) return B;
  const col = {}, ka = A.col, kb = B.col;
  for (const k of new Set([...Object.keys(ka), ...Object.keys(kb)])) {
    const a = ka[k], b = kb[k];
    if (k === 'marks') { col.marks = {}; for (const m of OKC.AREAS) col.marks[m] = okHex(a[m], b[m], f); continue; }
    if (a === undefined || b === undefined) { col[k] = f < .5 ? a : b; if (col[k] === undefined) delete col[k]; continue; }
    if (typeof a === 'number') col[k] = a + (b - a) * f;
    else if (a.startsWith('rgba')) { const x = rgbaParse(a), y = rgbaParse(b); col[k] = 'rgba(' + x.map((v, i) => +(v + (y[i] - v) * f).toFixed(i < 3 ? 0 : 3)).join(',') + ')'; }
    else col[k] = okHex(a, b, f);
  }
  const u = {};
  for (const k in A.u) u[k] = k === 'mode' ? A.u.mode : A.u[k] + (B.u[k] - A.u[k]) * f;
  return {col, u, mat: A.mat, spk3: A.spk3.map((c, i) => c.map((v, j) => v + (B.spk3[i][j] - v) * f))};
}
const FAM = FAMILIES[0];
function at(s) {
  const st = FAM.stops.map(byId), n = st.length - 1, x = Math.max(0, Math.min(1, s)) * n, i = Math.min(n - 1, Math.floor(x));
  return mix(st[i], st[i + 1], x - i);
}
const POS = [0, .25, .5, .75, 1];
// the Okul plate's colour (surface 88 % + lilac 12 %, the theme's recipe): its OKLCH hue, to keep it out of mauve
function okulHue(c) { const p = OKC.okMix(OKC.rgbOk(hex3(c.surface)), OKC.rgbOk(hex3(c.marks.lilac)), .12); return {h: (Math.atan2(p[2], p[1]) * 180 / Math.PI + 360) % 360, C: Math.hypot(p[1], p[2])}; }
function checkOf(w) {
  const r = OKC.check(w.col), st = OKC.states(Object.assign({}, w.col));
  return {text: st.text.v, mark: Math.min(r.mark.v, st.mark.v), dmin: r.dmin, pair: r.pair, okul: okulHue(w.col)};
}

/* ---------- the GL renderer: the ground (the skeleton's composite: gradient, glow, clay grain; the light pass is
   empty). direct: draws into the canvas it is given (the live phone); otherwise offscreen, copied once ---------- */
function makeRenderer(direct) {
  const cv = direct || document.createElement('canvas');
  if (!direct) { cv.width = 2; cv.height = 2; }
  let gl;
  try {
    gl = cv.getContext('webgl', {alpha: false, antialias: false, premultipliedAlpha: false, preserveDrawingBuffer: false, powerPreference: 'low-power'});
    if (!gl) throw new Error('no webgl');
    const sh = (t, src) => { const x = gl.createShader(t); gl.shaderSource(x, src); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    const prog = fs => { const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0.0,1.0);}')); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, fs));
      gl.bindAttribLocation(p, 0, 'a'); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p)); return {p, U: {}}; };
    const PL = prog(SH_LIGHT), PC = prog(SH_COMP);
    const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    const tex = (w, h, data, filt, wrap) => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, data);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filt); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filt); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, wrap); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, wrap); return t; };
    const tile = tex(512, 512, makeTile(), gl.NEAREST, gl.REPEAT);
    let fb = null;
    const fbOf = (w, h) => { if (fb && fb.w === w && fb.h === h) return fb;
      if (fb) { gl.deleteFramebuffer(fb.f); gl.deleteTexture(fb.t); }
      const t = tex(w, h, null, gl.LINEAR, gl.CLAMP_TO_EDGE), f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      return (fb = {t, f, w, h}); };
    const set = (pr, vals) => { for (const [n, v] of Object.entries(vals)) { if (!(n in pr.U)) pr.U[n] = gl.getUniformLocation(pr.p, n); const l = pr.U[n]; if (!l) continue;
      if (typeof v === 'number') gl.uniform1f(l, v); else if (v.length === 2) gl.uniform2fv(l, v); else gl.uniform3fv(l, v); } };
    PC.U.uL = gl.getUniformLocation(PC.p, 'uL'); PC.U.uTile = gl.getUniformLocation(PC.p, 'uTile');
    let lost = false;
    cv.addEventListener('webglcontextlost', e => { e.preventDefault(); lost = true; });
    return {
      paint(w, dst, H) {
        if (lost) return false;
        const pw = dst.width, ph = dst.height;
        if (!direct && (cv.width < pw || cv.height < ph)) { cv.width = Math.max(cv.width, pw); cv.height = Math.max(cv.height, ph); }
        const lw = Math.max(2, Math.round(pw * .25)), lh = Math.max(2, Math.round(ph * .25)), L = fbOf(lw, lh), u = w.u, c = w.col;
        gl.bindFramebuffer(gl.FRAMEBUFFER, L.f); gl.viewport(0, 0, lw, lh); gl.useProgram(PL.p);
        set(PL, {uRes: [lw, lh], uOrig: [0, 0], uSpan: [FW, H], uT: 0, uSw: u.sw, uSc: u.sc, uListen: 0, uThink: u.think, uSet: [0, 0, -1], uMode: u.mode, uDap: u.dap});
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, pw, ph); gl.useProgram(PC.p);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, L.t); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tile);
        gl.uniform1i(PC.U.uL, 0); gl.uniform1i(PC.U.uTile, 1);
        set(PC, {uRes: [pw, ph], uOrig: [0, 0], uSpan: [FW, H], uT: 0, uMat: w.mat, uWarm: u.warm, uBelow: u.below,
          cTop: hex3(c.top), cMid: hex3(c.mid), cDeep: hex3(c.deep), cLight0: hex3(c.light).map(v => v * u.glowA), cGlow: hex3(c.glow), cSpkA: w.spk3[0], cSpkB: w.spk3[1]});
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        if (!direct) dst.getContext('2d').drawImage(cv, 0, cv.height - ph, pw, ph, 0, 0, pw, ph);
        if (!dst.classList.contains('is-on')) dst.classList.add('is-on');
        return true;
      }
    };
  } catch (e) {
    console.warn('Ağaç: WebGL yok, zemin düz gradyan (' + String(e.message || e).split('\n')[0] + ')');
    return null;
  }
}

/* ---------- the live phone and, outside it, its test controls ---------- */
const Q = new URLSearchParams(location.search), solo = Q.has('solo');
if (solo) document.body.classList.add('solo');
const live = document.createElement('section'); live.className = 'live';
live.innerHTML = `<div class="live-ph" id="lph"></div>
  <div class="live-ctl" role="group" aria-label="Prova: dolgunluk">
    <div class="live-tag">Prova · telefonun dışında</div>
    <div class="live-l">Dolgunluk <span id="lval"></span></div>
    <input type="range" id="lsl" min="0" max="1000" step="1" value="0" aria-label="Dolgunluk">
    <div class="live-stops">${FAM.stops.map(id => `<span>${byId(id).name}</span>`).join('')}</div>
    <div class="live-c" id="lchk"></div>
    <div class="live-k">Sürekli: renkler OKLab'de karışır; yapraklar yerinde kalır, aralarına yenileri gelir. Ok tuşları da olur.</div>
  </div>`;
document.querySelector('.wrap').prepend(live);
const host = document.getElementById('lph'), sl = document.getElementById('lsl'), val = document.getElementById('lval'), chk = document.getElementById('lchk');
let target = 0, shown = 0, vel = 0;
const P = makePhone(host, byId(FAM.stops[0]), FULL_H);
const RL = makeRenderer(P.cv);
sl.addEventListener('input', () => { target = sl.value / 1000; dirty = true; kick(); });

let liveVis = true;
new IntersectionObserver(es => { liveVis = es[0].isIntersecting; kick(); }).observe(host);
document.addEventListener('visibilitychange', kick);
function sizeLive() {
  const narrow = innerWidth <= 760;
  const s = solo ? 1 : Math.min(1, (narrow ? innerWidth - 32 : 390) / 390, (innerHeight - (narrow ? 250 : 110)) / FULL_H);
  host.style.width = 390 * s + 'px'; host.style.height = FULL_H * s + 'px'; host.style.borderRadius = (solo ? 0 : 44 * s) + 'px';
  P.inner.style.transform = `scale(${s})`;
  const d = Math.min(2, devicePixelRatio || 1), pw = Math.round(390 * s * d), ph = Math.round(FULL_H * s * d);
  if (P.cv.width !== pw || P.cv.height !== ph) { P.cv.width = pw; P.cv.height = ph; }
  P.place(64);
  dirty = true; needPaint = true; kick();
}

/* ---------- the passage, five points: stills, built when they come near the view ---------- */
const RS = solo ? null : makeRenderer(null), stills = [];
const grid = document.getElementById('grid');
const pct = p => Math.round(p * 100);
{
  const st = FAM.stops.map(byId);
  const sec = document.createElement('section'); sec.className = 'pas is-rec';
  sec.innerHTML = `<div class="pas-h"><b>${st.map(s => s.name).join(' → ')}</b><p>${FAM.feel}</p></div><div class="pas-row"></div>`;
  grid.appendChild(sec);
  const row = sec.querySelector('.pas-row');
  const io = new IntersectionObserver(es => { if (!es[0].isIntersecting) return; io.disconnect();
    POS.forEach(p => {
      const w = at(p), r = checkOf(w), cell = document.createElement('figure'); cell.className = 'pt';
      const ph = document.createElement('div'); ph.className = 'pt-ph'; cell.appendChild(ph);
      const nm = p === 0 ? st[0].name : p === .5 ? st[1].name : p === 1 ? st[2].name : '';
      cell.insertAdjacentHTML('beforeend', `<figcaption><b>${pct(p)}</b>${nm ? ' · ' + nm : ''}<span>plaka yazı ${r.text.toFixed(1)} · işaret ${r.mark.toFixed(1)} · ΔE ${r.dmin.toFixed(3)}</span></figcaption>`);
      row.appendChild(cell);
      const PP = makePhone(ph, w, FULL_H);
      stills.push({w, P: PP, ph, done: false});
    });
    sizeStills(); kick();
  }, {rootMargin: '600px'});
  io.observe(sec);
}
function sizeStills() {
  for (const S of stills) {
    const s = S.ph.clientWidth / FW; if (!s) continue;
    S.ph.style.height = FULL_H * s + 'px'; S.ph.style.borderRadius = 26 * s + 'px'; S.P.inner.style.transform = `scale(${s})`;
    const d = Math.min(2, devicePixelRatio || 1), pw = Math.round(FW * s * d), ph = Math.round(FULL_H * s * d);
    if (S.P.cv.width !== pw || S.P.cv.height !== ph) { S.P.cv.width = pw; S.P.cv.height = ph; S.done = false; }
  }
}

/* ---------- notes ---------- */
const nt = document.getElementById('nt'), nb = document.getElementById('nb');
function toggleNotes(on) { nt.hidden = !on; nb.setAttribute('aria-pressed', String(on)); }
nb.addEventListener('click', () => toggleNotes(nt.hidden));
document.getElementById('nx').addEventListener('click', () => toggleNotes(false));
addEventListener('keydown', e => { if (e.key === 'Escape' && !nt.hidden) toggleNotes(false); });
(function table() {
  const el = document.getElementById('nc'); if (!el) return;
  const lo = (x, l) => x < l ? ' class="lo"' : '';
  const rs = POS.map(p => checkOf(at(p)));
  let h = '<table><tr><th></th>' + POS.map(p => `<th>${pct(p)}</th>`).join('') + '</tr>';
  h += `<tr><td>plaka yazı</td>${rs.map(r => `<td${lo(r.text, 4.5)}>${r.text.toFixed(1)}</td>`).join('')}</tr>`;
  h += `<tr><td>işaret plakada</td>${rs.map(r => `<td${lo(r.mark, 3)}>${r.mark.toFixed(1)}</td>`).join('')}</tr>`;
  h += `<tr><td>Okul plakası tonu</td>${rs.map(r => `<td${lo(r.okul.h, 55)}>${r.okul.h.toFixed(0)}°</td>`).join('')}</tr>`;
  let b = {d: 9};
  for (let k = 0; k <= 100; k++) { const r = OKC.check(at(k / 100).col); if (r.dmin < b.d) b = {d: r.dmin, pair: r.pair, at: k}; }
  h += `<tr><td>en yakın iki işaret</td><td colspan="5" style="text-align:left">${b.d.toFixed(3)} (${b.pair}), kaydırıcının her yüzdesinde</td></tr>`;
  el.innerHTML = h + '</table>';
  window.__dmin = b.d;
})();
if (Q.has('notes')) toggleNotes(true);

/* ---------- the one loop ---------- */
const K = 90, D = 2 * Math.sqrt(K);
let dirty = true, needPaint = true, last = 0, running = false, needChk = true, lastChk = 0, clock = 0, frames = 0, paints = 0, moves = 0, dressed = -1, liveW = null, ready = false;
function busy() { return dirty || vel !== 0 || (ready && stills.some(S => !S.done && S.ph.clientWidth)) || (liveVis && !document.hidden && !reduce); }
function kick() { if (!running) { running = true; last = performance.now(); requestAnimationFrame(frame); } }
function frame(now) {
  frames++;
  const dt = Math.min(.05, (now - last) / 1000); last = now;
  const a = K * (target - shown) - D * vel; vel += a * dt; shown += vel * dt;
  if (Math.abs(target - shown) < 1e-4 && Math.abs(vel) < 1e-3) { shown = target; vel = 0; } else dirty = true;
  if (dirty || !liveW) {
    const key = Math.round(shown * 4000);
    if (key !== dressed) { liveW = at(shown); dress(P.oli, liveW); lightSet(P, liveW); dressed = key; val.textContent = Math.round(shown * 100); needChk = true; needPaint = true; }
    dirty = false;
  }
  if (needChk && vel === 0 && now - lastChk > 150) {
    needChk = false; lastChk = now; const r = checkOf(liveW);
    chk.textContent = `plaka yazı ${r.text.toFixed(1)} · işaret ${r.mark.toFixed(1)} · en yakın iki işaret ${r.dmin.toFixed(3)} (${r.pair}) · Okul plakası ${r.okul.h.toFixed(0)}°`; window.__chk = r;
  }
  const vis = liveVis && !document.hidden;
  if (RL && vis && needPaint) { RL.paint(liveW, P.cv, FULL_H); needPaint = false; paints++; }
  // the light: transforms on the integrated clock (a slider never jumps it)
  if (vis) { if (!reduce) clock += dt * liveW.u.speed; lightMotion(P, liveW, clock); moves++; }
  // one still per frame, once; its light stands still at the clock's zero
  const S = ready && stills.find(x => !x.done && x.ph.clientWidth);
  if (S) { if (RS) RS.paint(S.w, S.P.cv, FULL_H); S.P.place(64); lightSet(S.P, S.w); lightMotion(S.P, S.w, 0); S.P.lf.classList.add('is-on'); S.done = true; }
  if (busy()) requestAnimationFrame(frame); else running = false;
}
addEventListener('resize', () => { sizeLive(); sizeStills(); kick(); });
sizeLive();
window.__live = {set: v => { target = shown = v; vel = 0; sl.value = Math.round(v * 1000); dirty = true; kick(); }, state: () => ({shown, frames, paints, moves, clock, running, liveVis})};
loaded.then(() => { ready = true; P.lf.classList.add('is-on'); kick(); }, e => console.error(String(e.message || e)));
window.__ready = () => ready && (!RL || paints > 0);
window.__stillsDone = () => stills.length > 0 && stills.every(S => S.done);
kick();
