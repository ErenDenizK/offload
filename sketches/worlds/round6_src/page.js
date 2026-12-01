/* ---------- round 6: wood. One live phone (the slider) and, below, the three passages as rows of stills ----------
   Built for a phone first. What round 5 did that this page does not (see NOTES.md, "the freeze"):
   - one requestAnimationFrame loop for the whole page (round 5 ran two, each painting the light);
   - the live phone's light is drawn straight into its own canvas: no WebGL -> 2D drawImage copy every frame,
     which makes the main thread wait for the GPU;
   - the stills are painted once each, one per frame, never again;
   - the slider only moves a target; the loop reads it once per frame, re-dresses the home only when the value
     moved, and the light's clock is integrated (a slider that changes the speed never scrubs the light);
   - the light stops when the live phone is out of view or the tab is hidden;
   - shaders compile once, at load; nothing is created per input (framebuffers are keyed by size and reused). */
const FW = 390, FULL_H = 844;
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
if (window.PAGE_TITLE) { document.querySelector('.bar-t').textContent = window.PAGE_TITLE; document.title = window.PAGE_TITLE; }
document.querySelector('.bar-h').textContent = 'Kaydırıcıyı sürükle; aşağıda üç geçit, her biri beş noktada.';

/* worlds: full token set, bot shades, the uniforms (the same block as the gallery's page.js, so the export reads
   the same values: design/extract_worlds.js runs that one) */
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

/* one phone: the real home dressed in a world */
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
  const place = (gap = 64) => { home.scrollTop = Math.max(0, ov.offsetTop - gap); };
  return {inner, oli, cv: oli.querySelector('.o-bg-gl'), H, place};
}

/* ---------- a passage: colours in OKLab, numbers linearly; light and floor are the world's (one in wood) ---------- */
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
function at(fam, s) {
  const st = fam.stops.map(byId), n = st.length - 1, x = Math.max(0, Math.min(1, s)) * n, i = Math.min(n - 1, Math.floor(x));
  return mix(st[i], st[i + 1], x - i);
}
const POS = [0, .25, .5, .75, 1];
function checkOf(w) { const r = OKC.check(w.col), st = OKC.states(Object.assign({}, w.col)); return {text: st.text.v, mark: Math.min(r.mark.v, st.mark.v), dmin: r.dmin, pair: r.pair, quiet: st.quietMark}; }

/* ---------- the light renderer. direct: draws into the canvas it is given (the live phone); otherwise into an
   offscreen canvas, copied once into each still ---------- */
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
    let fb = null;   // one light buffer, remade only when the size changes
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
      // paint world w with the light's clock lt (already speed-integrated) into dst (pw x ph), scene 390 x H
      paint(w, lt, dst, H) {
        if (lost) return false;
        const pw = dst.width, ph = dst.height;
        if (!direct && (cv.width < pw || cv.height < ph)) { cv.width = Math.max(cv.width, pw); cv.height = Math.max(cv.height, ph); }
        const lw = Math.max(2, Math.round(pw * .5)), lh = Math.max(2, Math.round(ph * .5)), L = fbOf(lw, lh), u = w.u, c = w.col;
        gl.bindFramebuffer(gl.FRAMEBUFFER, L.f); gl.viewport(0, 0, lw, lh); gl.useProgram(PL.p);
        set(PL, {uRes: [lw, lh], uOrig: [0, 0], uSpan: [FW, H], uT: lt, uSw: u.sw, uSc: u.sc, uListen: 0, uThink: u.think, uSet: [0, 0, -1], uMode: u.mode, uDap: u.dap});
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, pw, ph); gl.useProgram(PC.p);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, L.t); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tile);
        gl.uniform1i(PC.U.uL, 0); gl.uniform1i(PC.U.uTile, 1);
        set(PC, {uRes: [pw, ph], uOrig: [0, 0], uSpan: [FW, H], uT: lt, uMat: w.mat, uWarm: u.warm, uBelow: u.below,
          cTop: hex3(c.top), cMid: hex3(c.mid), cDeep: hex3(c.deep), cLight0: hex3(c.light), cGlow: hex3(c.glow), cSpkA: w.spk3[0], cSpkB: w.spk3[1]});
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        if (!direct) dst.getContext('2d').drawImage(cv, 0, cv.height - ph, pw, ph, 0, 0, pw, ph);
        if (!dst.classList.contains('is-on')) dst.classList.add('is-on');
        return true;
      }
    };
  } catch (e) {
    console.warn('Orman: WebGL yok, oda düz gradyan (' + String(e.message || e).split('\n')[0] + ')');
    return null;
  }
}

/* ---------- the live phone and, outside it, its test controls ---------- */
const solo = new URLSearchParams(location.search).has('solo');
if (solo) document.body.classList.add('solo');
const recI = Math.max(0, FAMILIES.findIndex(f => f.rec));
const live = document.createElement('section'); live.className = 'live';
live.innerHTML = `<div class="live-ph" id="lph"></div>
  <div class="live-ctl" role="group" aria-label="Prova: geçit ve dolgunluk">
    <div class="live-tag">Prova · telefonun dışında</div>
    <div class="live-l">Geçidin ucu</div>
    <div class="live-seg" id="lseg">${FAMILIES.map((f, i) => `<button data-i="${i}" aria-pressed="${i === recI}">${f.key} · ${f.name}${f.rec ? ' <em>önerim</em>' : ''}</button>`).join('')}</div>
    <div class="live-l">Dolgunluk <span id="lval"></span></div>
    <input type="range" id="lsl" min="0" max="1000" step="1" value="0" aria-label="Dolgunluk">
    <div class="live-stops" id="lstops"></div>
    <div class="live-c" id="lchk"></div>
    <div class="live-k">Sürekli: her renk OKLab'de karışır, ışık hiç kesilmez. Ok tuşları da olur.</div>
  </div>`;
document.querySelector('.wrap').prepend(live);
const host = document.getElementById('lph'), seg = document.getElementById('lseg'), sl = document.getElementById('lsl'), stopsEl = document.getElementById('lstops'), val = document.getElementById('lval'), chk = document.getElementById('lchk');
let fi = recI, target = 0, shown = 0, vel = 0, from = null, m = 1, mv = 0;
const P = makePhone(host, byId(FAMILIES[fi].stops[0]), FULL_H);
P.place(64);
const RL = makeRenderer(P.cv);
function showStops() { stopsEl.innerHTML = FAMILIES[fi].stops.map(id => `<span>${byId(id).name}</span>`).join(''); }
function current() { const to = at(FAMILIES[fi], shown); return from && m < .999 ? mix(from, to, m) : to; }
function setFamily(i) {
  if (i === fi) return;
  from = current(); fi = i; m = 0; mv = 0;
  [...seg.children].forEach((b, j) => b.setAttribute('aria-pressed', String(j === fi)));
  showStops(); dirty = true;
}
seg.addEventListener('click', e => { const b = e.target.closest('button'); if (b) setFamily(+b.dataset.i); });
sl.addEventListener('input', () => { target = sl.value / 1000; dirty = true; });
showStops();

let liveVis = true;
new IntersectionObserver(es => { liveVis = es[0].isIntersecting; }).observe(host);
function sizeLive() {
  const narrow = innerWidth <= 760;
  const s = solo ? 1 : Math.min(1, (narrow ? innerWidth - 32 : 390) / 390, (innerHeight - (narrow ? 300 : 110)) / FULL_H);
  host.style.width = 390 * s + 'px'; host.style.height = FULL_H * s + 'px'; host.style.borderRadius = (solo ? 0 : 44 * s) + 'px';
  P.inner.style.transform = `scale(${s})`;
  const d = Math.min(2, devicePixelRatio || 1), pw = Math.round(390 * s * d), ph = Math.round(FULL_H * s * d);
  if (P.cv.width !== pw || P.cv.height !== ph) { P.cv.width = pw; P.cv.height = ph; }
  dirty = true; needPaint = true;
}

/* ---------- the three passages, five points each: stills, built when they come near the view ---------- */
const RS = solo ? null : makeRenderer(null), stills = [];
const grid = document.getElementById('grid');
const pct = p => Math.round(p * 100);
FAMILIES.forEach((f, i) => {
  const end = byId(f.stops[2]);
  const sec = document.createElement('section'); sec.className = 'pas' + (f.rec ? ' is-rec' : ''); sec.id = 'pas-' + f.key;
  sec.innerHTML = `<div class="pas-h"><b>${f.key} · Çam gölgesi → Yosun → ${end.name}</b>${f.rec ? '<i>önerim</i>' : ''}<p>${end.feel}</p></div><div class="pas-row"></div>`;
  grid.appendChild(sec);
  const row = sec.querySelector('.pas-row');
  const io = new IntersectionObserver(es => { if (!es[0].isIntersecting) return; io.disconnect();
    POS.forEach(p => {
      const w = at(f, p), r = checkOf(w), cell = document.createElement('figure'); cell.className = 'pt';
      const ph = document.createElement('div'); ph.className = 'pt-ph'; cell.appendChild(ph);
      const nm = p === 0 ? byId(f.stops[0]).name : p === .5 ? byId(f.stops[1]).name : p === 1 ? end.name : '';
      cell.insertAdjacentHTML('beforeend', `<figcaption><b>${pct(p)}</b>${nm ? ' · ' + nm : ''}<span>yazı ${r.text.toFixed(1)} · işaret ${r.mark.toFixed(1)} · ΔE ${r.dmin.toFixed(3)}</span></figcaption>`);
      row.appendChild(cell);
      const PP = makePhone(ph, w, FULL_H); PP.place(64);
      stills.push({w, P: PP, ph, done: false});
    });
    sizeStills();
  }, {rootMargin: '600px'});
  io.observe(sec);
});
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
  let h = '<table><tr><th>geçit</th>' + POS.map(p => `<th>${pct(p)}</th>`).join('') + '</tr>';
  FAMILIES.forEach(f => {
    const rs = POS.map(p => checkOf(at(f, p)));
    h += `<tr><td>${f.key} yazı</td>${rs.map(r => `<td${lo(r.text, 4.5)}>${r.text.toFixed(1)}</td>`).join('')}</tr>`;
    h += `<tr><td>${f.key} işaret</td>${rs.map(r => `<td${lo(r.mark, 3)}>${r.mark.toFixed(1)}</td>`).join('')}</tr>`;
  });
  // the closest pair along each passage, sampled every 1 %
  const d = FAMILIES.map(f => { let b = {d: 9}; for (let k = 0; k <= 100; k++) { const r = OKC.check(at(f, k / 100).col); if (r.dmin < b.d) b = {d: r.dmin, pair: r.pair, at: k}; } return b; });
  h += `<tr><td>en yakın iki işaret</td><td colspan="5" style="text-align:left">${d.map((b, i) => `${FAMILIES[i].key}: ${b.d.toFixed(3)} (${b.pair})`).join(' · ')}</td></tr>`;
  el.innerHTML = h + '</table>';
  window.__dmin = Math.min(...d.map(b => b.d));
})();
if (new URLSearchParams(location.search).has('notes')) toggleNotes(true);

/* ---------- the one loop ---------- */
const K = 90, D = 2 * Math.sqrt(K);
let dirty = true, needPaint = true, last = performance.now(), lastPaint = 0, lastChk = 0, needChk = true, clock = 14, frames = 0, paints = 0, dressed = -1, liveW = null;
function frame(now) {
  frames++;
  const dt = Math.min(.05, (now - last) / 1000); last = now;
  const a = K * (target - shown) - D * vel; vel += a * dt; shown += vel * dt;
  if (Math.abs(target - shown) < 1e-4 && Math.abs(vel) < 1e-3) { shown = target; vel = 0; } else dirty = true;
  if (m < 1) { const b = K * (1 - m) - D * mv; mv += b * dt; m += mv * dt; if (1 - m < 1e-3 && Math.abs(mv) < 1e-3) { m = 1; from = null; } dirty = true; }
  if (dirty || !liveW) {
    const key = Math.round(shown * 4000) + ':' + fi + ':' + Math.round(m * 1000);
    if (key !== dressed) { liveW = current(); dress(P.oli, liveW); dressed = key; val.textContent = Math.round(shown * 100); needChk = true; }
    dirty = false;
  }
  if (needChk && m >= 1 && vel === 0 && now - lastChk > 150) {
    needChk = false; lastChk = now; const r = checkOf(liveW);
    chk.textContent = `yazı ${r.text.toFixed(1)} · işaret ${r.mark.toFixed(1)} · en yakın iki işaret ${r.dmin.toFixed(3)} (${r.pair})`; window.__chk = r;
  }
  // the light: 30 fps while in view; its clock runs at the world's speed, integrated, so the slider never jumps it
  if (RL && liveVis && !document.hidden && (now - lastPaint > 32 || needPaint)) {
    if (!reduce && lastPaint) clock += Math.min(.1, (now - lastPaint) / 1000) * liveW.u.speed;
    RL.paint(liveW, clock, P.cv, FULL_H); lastPaint = now; needPaint = false; paints++;
  }
  // one still per frame, once
  if (RS) { const S = stills.find(x => !x.done && x.ph.clientWidth); if (S) { RS.paint(S.w, 40, S.P.cv, FULL_H); S.done = true; } }
  requestAnimationFrame(frame);
}
addEventListener('resize', () => { sizeLive(); sizeStills(); });
sizeLive();
window.__live = {setFamily, set: v => { target = shown = v; vel = 0; sl.value = Math.round(v * 1000); dirty = true; }, state: () => ({fi, shown, m, frames, paints, clock})};
window.__ready = () => (!RL || paints > 0);
window.__stillsDone = () => stills.length > 0 && stills.every(S => S.done);
requestAnimationFrame(frame);
