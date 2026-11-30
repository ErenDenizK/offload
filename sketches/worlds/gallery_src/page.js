/* ---------- the gallery: one tile per world, one shared WebGL context paints every tile ---------- */
const TILE_H = 1150, FULL_H = 844, FW = 390;
const NEW_LIGHT = {1: 'yeni ışık: sis bankları', 2: 'yeni ışık: ışık ağı', 3: 'yeni ışık: kıvrık ağ', 4: 'yeni ışık: yaprak gölgesi'};
const FLOOR = {1: 'düz kil', 2: 'kum', 5: 'kadife'};
const SECTIONS = window.SECTIONS || {'çıta': ['Deniz ve çıta', 'Lagün iki ışıkla yan yana; sonra çıta ve derin deniz'], 'deniz': null, 'gri': ['Gri yön', 'dört ayrı fikir'],
  'sıcak': ['Sıcak yön', 'dört ayrı fikir'], 'diğer': ['Diğerleri', 'inandıklarım ve şüphelerim']};
if (window.PAGE_TITLE) { document.querySelector('.bar-t').textContent = window.PAGE_TITLE; document.title = window.PAGE_TITLE; }
const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

/* worlds: full token set, bot shades, the uniforms, the contrast check */
const hex3 = h => OKC.hexRgb(h);
WORLDS.forEach(w => {
  const c = w.col = OKC.derive(w);
  if (!c.botHi) { const b = hex3(c.bot), W = [1, 1, 1]; c.botHi = OKC.rgbHex(b.map((v, i) => v + (W[i] - v) * .5)); c.botHi2 = OKC.rgbHex(b.map((v, i) => v + (W[i] - v) * .22)); c.botLo = OKC.rgbHex(b.map(v => v * .86)); }
  w.u = Object.assign({sw: 1, sc: 1, speed: 1, warm: 0, mode: 0, below: 0, think: 0, dap: 0}, w.u);
  w.spk3 = (w.spk || ['#ffd1a3', '#cbb8ff']).map(hex3);
  w.chk = OKC.check(c);
  w.newLight = [w.u.mode ? NEW_LIGHT[w.u.mode] : '', w.u.below ? 'yeni ışık: alttan parıltı' : ''].filter(Boolean);
});
window.__worlds = WORLDS.map(w => ({id: w.id, chk: w.chk, newLight: w.newLight}));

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
  // container knobs (round 4), only when a world sets them
  if (c.box) set('--w-box', c.box);
  if (c.rimc) { set('--w-rimc', trip(OKC.toHex(c.rimc))); set('--w-rim-a', c.rimA); }
  if (c.quietBg) set('--w-quiet-bg', c.quietBg);
  if (c.quietRim) set('--w-quiet-rim', c.quietRim);
  // before the light is painted (and if WebGL is missing) the room is its own gradient: no black flash
  s.background = `linear-gradient(180deg,${c.top},${c.mid} 45%,${c.deep})`;
}

/* one phone: the real home dressed in a world; frame height H (the tile is taller than a phone so all six
   area marks show without scrolling; the full view is a real 390 x 844 phone and scrolls) */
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
  // open at the date line (call once the phone is in the document)
  if (window.OPEN_WAIT) { const st = oli.querySelector('.o-stack-wait'); if (st) { st.classList.add('is-open'); st.querySelector('.o-stack-title').setAttribute('aria-expanded', 'true'); } }
  const anchor = (window.PLACE_AT && H === TILE_H && oli.querySelector(window.PLACE_AT)) || ov;
  const place = (gap = 64) => { home.scrollTop = Math.max(0, (anchor === ov ? ov.offsetTop : anchor.offsetTop) - (anchor === ov ? gap : 24)); };
  return {inner, oli, cv: oli.querySelector('.o-bg-gl'), H, place};
}

/* ---------- the shared light renderer ---------- */
const R = (function () {
  const cv = document.createElement('canvas'); cv.width = 2; cv.height = 2;
  let gl;
  try {
    gl = cv.getContext('webgl', {alpha: false, antialias: false, premultipliedAlpha: false, preserveDrawingBuffer: false});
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
    const fbs = {};
    const fbOf = (w, h) => { const key = w + 'x' + h; if (fbs[key]) return fbs[key];
      const t = tex(w, h, null, gl.LINEAR, gl.CLAMP_TO_EDGE), f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      return (fbs[key] = {t, f}); };
    const set = (pr, vals) => { for (const [n, v] of Object.entries(vals)) { if (!(n in pr.U)) pr.U[n] = gl.getUniformLocation(pr.p, n); const l = pr.U[n]; if (!l) continue;
      if (typeof v === 'number') gl.uniform1f(l, v); else if (v.length === 2) gl.uniform2fv(l, v); else gl.uniform3fv(l, v); } };
    let lost = false;
    cv.addEventListener('webglcontextlost', e => { e.preventDefault(); lost = true; });
    return {
      // paint world w at time t into the 2D canvas `dst` whose drawing buffer is pw x ph, scene span 390 x H
      // paint world w; with w2 and f, w2 is drawn over it at weight f (a world change: each keeps its own
      // light and floor, the picture cross-fades while the tokens move)
      paint(w, t, dst, H, w2, f) {
        if (lost) return false;
        const pw = dst.width, ph = dst.height;
        if (cv.width < pw || cv.height < ph) { cv.width = Math.max(cv.width, pw); cv.height = Math.max(cv.height, ph); }
        const lw = Math.max(2, Math.round(pw * .5)), lh = Math.max(2, Math.round(ph * .5));
        const one = (w, fb, alpha) => {
          const u = w.u, c = w.col, lt = t * u.speed + 14;
          gl.disable(gl.BLEND);
          gl.bindFramebuffer(gl.FRAMEBUFFER, fb.f); gl.viewport(0, 0, lw, lh); gl.useProgram(PL.p);
          set(PL, {uRes: [lw, lh], uOrig: [0, 0], uSpan: [FW, H], uT: lt, uSw: u.sw, uSc: u.sc, uListen: 0, uThink: u.think, uSet: [0, 0, -1], uMode: u.mode, uDap: u.dap});
          gl.drawArrays(gl.TRIANGLES, 0, 3);
          gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, pw, ph); gl.useProgram(PC.p);
          gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, fb.t); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tile);
          if (!PC.U.uL) { PC.U.uL = gl.getUniformLocation(PC.p, 'uL'); PC.U.uTile = gl.getUniformLocation(PC.p, 'uTile'); }
          gl.uniform1i(PC.U.uL, 0); gl.uniform1i(PC.U.uTile, 1);
          set(PC, {uRes: [pw, ph], uOrig: [0, 0], uSpan: [FW, H], uT: t, uMat: w.mat, uWarm: u.warm, uBelow: u.below,
            cTop: hex3(c.top), cMid: hex3(c.mid), cDeep: hex3(c.deep), cLight0: hex3(c.light), cGlow: hex3(c.glow), cSpkA: w.spk3[0], cSpkB: w.spk3[1]});
          if (alpha < 1) { gl.enable(gl.BLEND); gl.blendColor(0, 0, 0, alpha); gl.blendFunc(gl.CONSTANT_ALPHA, gl.ONE_MINUS_CONSTANT_ALPHA); }
          gl.drawArrays(gl.TRIANGLES, 0, 3);
          gl.disable(gl.BLEND);
        };
        one(w, fbOf(lw, lh), 1);
        if (w2 && f > .001) one(w2, fbOf(lw + 1, lh), f);   // its own light buffer (a different key, one pixel wider)
        const g = dst.getContext('2d');
        g.drawImage(cv, 0, cv.height - ph, pw, ph, 0, 0, pw, ph);
        if (!dst.classList.contains('is-on')) dst.classList.add('is-on');
        return true;
      }
    };
  } catch (e) {
    console.warn('Ortam galerisi: WebGL yok, odalar düz gradyan (' + String(e.message || e).split('\n')[0] + ')');
    return null;
  }
})();

/* ---------- the grid ---------- */
const grid = document.getElementById('grid'), tiles = [];
let lastGroup = null, box = grid;
// round 3b: window.ROWS puts each group in one row of tiles (the bar first); window.SWATCH adds a palette
// strip above each tile; window.BARS = {group: worldId} names the bar each variant is compared with
const ROWS = !!window.ROWS, BARS = window.BARS || {};
if (ROWS) document.body.classList.add('rows');
const byId = id => WORLDS.find(x => x.id === id);
const clay = c => `background:radial-gradient(circle at 34% 28%,rgba(255,250,242,.55),rgba(255,250,242,0) 45%),radial-gradient(circle at 70% 90%,rgba(0,0,0,.28),rgba(0,0,0,0) 60%),${c}`;
function swatch(w) {
  const c = w.col;
  const dots = OKC.AREAS.map(a => `<u style="${clay(c.marks[a])}" title="${OKC.AREA_NAME[a]}"></u>`).join('');
  const chip = (bg, t) => `<i><b style="background:${bg}"></b>${t}</i>`;
  return `<div class="swb"><div class="swd">${dots}</div><div class="swc">${chip(`linear-gradient(180deg,${c.top},${c.mid} 55%,${c.deep})`, 'zemin')}${chip(c.surface, 'plaka')}${chip(`linear-gradient(180deg,${c.creamA},${c.creamB})`, 'krem')}${chip(c.light, 'ışık')}${chip(c.bot, 'bot')}</div></div>`;
}
WORLDS.forEach((w, i) => {
  const sec = SECTIONS[w.group];
  if (w.group !== lastGroup) {
    if (sec) { const h = document.createElement('div'); h.className = 'sec'; h.innerHTML = `${sec[0]}<span>${sec[1]}</span>`; grid.appendChild(h); }
    if (ROWS) { box = document.createElement('div'); box.className = 'row'; box.style.setProperty('--n', WORLDS.filter(x => x.group === w.group).length); grid.appendChild(box); }
  }
  lastGroup = w.group;
  const art = document.createElement('article'); art.className = 'tile';
  const ph = document.createElement('div'); ph.className = 'ph'; ph.tabIndex = 0; ph.setAttribute('role', 'button'); ph.setAttribute('aria-label', w.name + ': tam boy aç');
  if (window.SWATCH) art.insertAdjacentHTML('beforeend', swatch(w));
  art.appendChild(ph);
  const P = makePhone(ph, w, TILE_H);
  const chk = w.chk, warn = chk.fail.length ? `<i class="warn">kontrast: ${chk.fail.join(', ')}</i>` : '';
  const sw = OKC.AREAS.map(a => `<u style="background:${w.col.marks[a]}" title="${OKC.AREA_NAME[a]}"></u>`).join('');
  const cap = document.createElement('div'); cap.className = 'cap';
  cap.innerHTML = `<div class="cap-n"><b>${w.name}</b><span class="cap-r" data-rank></span></div><p class="cap-f">${w.feel}</p>
    <div class="tags"><i>${FLOOR[w.mat]}</i>${w.newLight.map(t => `<i class="new">${t}</i>`).join('')}${warn}<i class="sw">${sw}</i></div>`;
  art.appendChild(cap);
  box.appendChild(art);
  P.place();
  const T = {w, i, art, ph, P, vis: false, last: -1, painted: false};
  tiles.push(T);
  ph.addEventListener('click', () => openFull(T));
  ph.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openFull(T); } });
});
// ranks from the notes (one place decides the order)
const RANK = (document.getElementById('rank') || {}).dataset;
if (RANK && RANK.order) RANK.order.split(',').forEach((id, n) => { const t = tiles.find(x => x.w.id === id); if (t) t.art.querySelector('[data-rank]').textContent = 'sıra ' + (n + 1); });

let dpr = 1;
function size() {
  dpr = Math.min(2, devicePixelRatio || 1);
  for (const T of tiles) {
    const s = Math.min(.8, T.art.clientWidth / FW);
    T.art.style.setProperty('--s', s);
    T.ph.style.width = FW * s + 'px'; T.ph.style.height = TILE_H * s + 'px';
    T.P.inner.style.transform = `scale(${s})`;
    const pw = Math.round(FW * s * dpr), ph = Math.round(TILE_H * s * dpr);
    if (T.P.cv.width !== pw || T.P.cv.height !== ph) { T.P.cv.width = pw; T.P.cv.height = ph; T.painted = false; }
  }
  if (full) sizeFull();
}

/* only tiles in view move; the rest keep their last still */
const io = new IntersectionObserver(es => es.forEach(e => { const T = tiles.find(x => x.ph === e.target); if (T) T.vis = e.isIntersecting; }), {rootMargin: '120px'});
tiles.forEach(T => io.observe(T.ph));

/* ---------- the full view ---------- */
const ov = document.getElementById('ov'), ovph = document.getElementById('ovph'), ovcap = document.getElementById('ovcap');
let full = null, closeTimer = 0;
function sizeFull() {
  const narrow = innerWidth <= 760, s = Math.min(1, (innerHeight - (narrow ? 96 : 40)) / FULL_H, (innerWidth - 32) / FW);
  ovph.style.width = FW * s + 'px'; ovph.style.height = FULL_H * s + 'px'; ovph.style.borderRadius = 44 * s + 'px';
  full.P.inner.style.transform = `scale(${s})`;
  const pw = Math.round(FW * s * dpr), ph = Math.round(FULL_H * s * dpr);
  if (full.P.cv.width !== pw || full.P.cv.height !== ph) { full.P.cv.width = pw; full.P.cv.height = ph; }
}
function openFull(T) {
  clearTimeout(closeTimer);
  if (!full || full.w !== T.w) {
    ovph.textContent = '';
    full = {w: T.w, cur: T.w, P: makePhone(ovph, T.w, FULL_H), from: T};
    full.P.place(64);
    const w = T.w, bar = BARS[w.group] && BARS[w.group] !== w.id ? byId(BARS[w.group]) : null;
    full.bar = bar;
    ovcap.innerHTML = `<b>${w.name}</b>${w.feel}${bar ? `<button class="hold" id="hold">Basılı tut: ${bar.name}</button>` : ''}<div class="k">${FLOOR[w.mat]}${w.newLight.map(t => ' · ' + t).join('')}<br>${w.why}<br><br>${bar ? 'B tuşu da olur. ' : ''}Dokun ya da Esc: geri.</div>`;
    const hb = document.getElementById('hold');
    if (hb) {
      const on = e => { e.preventDefault(); e.stopPropagation(); showBar(true); }, off = e => { if (e) e.stopPropagation(); showBar(false); };
      hb.addEventListener('pointerdown', on); hb.addEventListener('pointerup', off); hb.addEventListener('pointercancel', off); hb.addEventListener('pointerleave', off);
      hb.addEventListener('click', e => e.stopPropagation());
    }
  }
  sizeFull();
  ov.classList.add('is-open'); ov.setAttribute('aria-hidden', 'false');
  ovph.tabIndex = 0; ovph.focus({preventScroll: true});
}
// flip the full view between the variant and its bar, in place (same phone, same scroll)
function showBar(on) {
  if (!full || !full.bar) return;
  const w = on ? full.bar : full.w; if (full.cur === w) return;
  full.cur = w; dress(full.P.oli, w); full.painted = false;
  const hb = document.getElementById('hold'); if (hb) hb.classList.toggle('is-on', on);
}
function closeFull() {
  showBar(false);
  if (!full || !ov.classList.contains('is-open')) return;
  ov.classList.remove('is-open'); ov.setAttribute('aria-hidden', 'true'); ovph.tabIndex = -1;
  const back = full.from;
  closeTimer = setTimeout(() => { ovph.textContent = ''; full = null; }, 360);
  back.ph.focus({preventScroll: true});
}
ov.addEventListener('click', closeFull);
addEventListener('keyup', e => { if (e.key === 'b' || e.key === 'B') showBar(false); });
addEventListener('keydown', e => {
  if ((e.key === 'b' || e.key === 'B') && full && ov.classList.contains('is-open')) { showBar(true); return; }
  if (e.key === 'Escape') { if (ov.classList.contains('is-open')) closeFull(); else if (!nt.hidden) toggleNotes(false); }
  else if ((e.key === 'Enter' || e.key === ' ') && document.activeElement === ovph) { e.preventDefault(); closeFull(); }
});

/* ---------- notes ---------- */
const nt = document.getElementById('nt'), nb = document.getElementById('nb');
function toggleNotes(on) { nt.hidden = !on; nb.setAttribute('aria-pressed', String(on)); }
nb.addEventListener('click', () => toggleNotes(nt.hidden));
document.getElementById('nx').addEventListener('click', () => toggleNotes(false));
(function contrastTable() {
  const el = document.getElementById('nc'); if (!el) return;
  const f = (x, lim) => `<td class="${x < lim ? 'lo' : ''}">${x.toFixed(1)}</td>`;
  let h = '<table><tr><th></th><th>işaret</th><th>ad</th><th>fg</th><th>fg-2</th><th>fg-3</th><th>ΔE</th></tr>';
  WORLDS.forEach(w => { const r = w.chk;
    h += `<tr><td>${w.name}</td>${f(r.mark.v, 3)}${f(r.name.v, 4.5)}${f(r.fg.v, 4.5)}${f(r.fg2.v, 4.5)}${f(r.fg3.v, 3)}<td class="${r.dmin < .07 ? 'lo' : ''}">${r.dmin.toFixed(3)}</td></tr>`;
    h += `<tr><td colspan="7" style="text-align:left;color:rgba(160,175,190,.6)">en zayıf işaret: ${OKC.AREA_NAME[r.mark.a]} · en yakın iki: ${r.pair}${r.fail.length ? ' · <span class="lo">' + r.fail.join(', ') + '</span>' : ''}</td></tr>`;
    if (window.OPEN_WAIT) { const st = OKC.states(w.col), lo = (x, l) => x < l ? ' class="lo"' : '';
      h += `<tr><td colspan="7" style="text-align:left;color:rgba(160,175,190,.6)">kap durumları: yazı en az <span${lo(st.text.v, 4.5)}>${st.text.v.toFixed(1)}</span> (${st.text.k}) · işaret en az <span${lo(st.mark.v, 3)}>${st.mark.v.toFixed(1)}</span> (${st.mark.k}, ${st.mark.a}) · sessiz işaret ${st.quietMark.toFixed(1)}</td></tr>`; }
  });
  el.innerHTML = h + '</table>';
})();

/* ---------- the loop: the full view every frame (30 fps), else visible tiles in turn, each about 15 fps ---------- */
const t0 = performance.now();
let lastFull = 0;
function loop(now) {
  const t = reduce ? 0 : (now - t0) / 1000;
  if (R) {
    if (full && ov.classList.contains('is-open')) {
      if (now - lastFull > 32 || !full.painted) { R.paint(full.cur, t, full.P.cv, FULL_H); full.painted = true; lastFull = now; }
    } else {
      // first fill every tile once (stills), then move only what is in view
      const todo = tiles.find(T => !T.painted && T.vis) || tiles.find(T => !T.painted);
      if (todo) { R.paint(todo.w, t, todo.P.cv, TILE_H); todo.painted = true; todo.last = now; }
      else if (!reduce) {
        const due = tiles.filter(T => T.vis && now - T.last > 66).sort((a, b) => a.last - b.last).slice(0, 2);
        for (const T of due) { R.paint(T.w, t, T.P.cv, TILE_H); T.last = now; }
      }
    }
  }
  requestAnimationFrame(loop);
}
addEventListener('resize', size);
size();
if (new URLSearchParams(location.search).has('notes')) toggleNotes(true);
window.__ready = () => tiles.every(T => T.painted) || !R;
window.__openFull = i => openFull(tiles[i]);
window.__closeFull = closeFull;
window.__showBar = showBar;
requestAnimationFrame(loop);
