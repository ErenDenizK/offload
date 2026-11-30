/* ---------- round 5: the two controls on a live phone (world picker + "dolgunluk" slider) ----------
   Inside a world the slider moves continuously through its stops: every token is interpolated (colours in
   OKLab, plate knobs, marks, light uniforms, bot). Changing the world morphs the room: tokens move together
   while the light and floor of the old world cross-fade into the new one. Everything follows a critically
   damped spring, so any change can be interrupted at any moment. */
(function () {
  'use strict';
  const FAM = window.FAMILIES || [];
  if (!FAM.length) return;
  const byId = id => WORLDS.find(w => w.id === id);
  const rgbaParse = s => s.match(/[\d.]+/g).map(Number);
  // a mixed world: the same shape as a world (col, u, mat, spk3), so dress() and R.paint() take it
  function mix(A, B, f) {
    if (f <= 0) return A; if (f >= 1) return B;
    const col = {}, ka = A.col, kb = B.col;
    for (const k of new Set([...Object.keys(ka), ...Object.keys(kb)])) {
      const a = ka[k], b = kb[k];
      if (k === 'marks') { col.marks = {}; for (const m of OKC.AREAS) col.marks[m] = OKC.rgbHex(OKC.okRgb(OKC.okMix(OKC.rgbOk(OKC.hexRgb(a[m])), OKC.rgbOk(OKC.hexRgb(b[m])), f)));
        continue; }
      if (a === undefined || b === undefined) { col[k] = f < .5 ? a : b; if (col[k] === undefined) delete col[k]; continue; }
      if (typeof a === 'number') col[k] = a + (b - a) * f;
      else if (Array.isArray(a) || Array.isArray(b)) col[k] = f < .5 ? a : b;
      else if (a.startsWith('rgba')) { const x = rgbaParse(a), y = rgbaParse(b); col[k] = 'rgba(' + x.map((v, i) => +(v + (y[i] - v) * f).toFixed(i < 3 ? 0 : 3)).join(',') + ')'; }
      else col[k] = OKC.rgbHex(OKC.okRgb(OKC.okMix(OKC.rgbOk(OKC.hexRgb(a)), OKC.rgbOk(OKC.hexRgb(b)), f)));
    }
    const u = {};
    for (const k in A.u) u[k] = (k === 'mode') ? (f < .5 ? A.u.mode : B.u.mode) : A.u[k] + (B.u[k] - A.u[k]) * f;
    return {col, u, mat: f < .5 ? A.mat : B.mat, spk3: A.spk3.map((c, i) => c.map((v, j) => v + (B.spk3[i][j] - v) * f)), group: B.group};
  }
  // the world of a family at slider position s (0..1)
  function at(fam, s) {
    const st = fam.stops.map(byId), n = st.length - 1, x = Math.max(0, Math.min(1, s)) * n, i = Math.min(n - 1, Math.floor(x));
    return n === 0 ? st[0] : mix(st[i], st[i + 1], x - i);
  }
  const sameLight = (a, b) => a.u.mode === b.u.mode && a.mat === b.mat;

  /* ---------- the section: the phone and, outside it, the two controls ---------- */
  const sec = document.createElement('section'); sec.className = 'live';
  sec.innerHTML = `<div class="live-ph" id="lph"></div>
    <div class="live-ctl" role="group" aria-label="Prova: ortam ve dolgunluk">
      <div class="live-tag">Uygulamadaki iki ayar</div>
      <div class="live-l">Ortam</div>
      <div class="live-seg" id="lseg">${FAM.map((f, i) => `<button data-i="${i}" aria-pressed="${i === 0}">${f.name}</button>`).join('')}</div>
      <div class="live-l">Dolgunluk <span id="lval"></span></div>
      <input type="range" id="lsl" min="0" max="100" step="1" value="0" aria-label="Dolgunluk">
      <div class="live-stops" id="lstops"></div>
      <div class="live-c" id="lchk"></div>
      <div class="live-k">Kaydırıcı ortamın içinde sürekli ilerler; ortam değişince oda dönüşür. Ok tuşları da olur.</div>
    </div>`;
  document.querySelector('.wrap').prepend(sec);
  const host = document.getElementById('lph'), seg = document.getElementById('lseg'), sl = document.getElementById('lsl'), stops = document.getElementById('lstops'), val = document.getElementById('lval');
  const H = 844, P = makePhone(host, byId(FAM[0].stops[0]), H);
  P.place(64);
  const pos = FAM.map(() => 0);           // the slider remembers its place in each world
  let fi = 0, target = 0, shown = 0, vel = 0;
  // world change: from (a frozen mix) → to, weight m follows a spring 0 → 1
  let from = null, m = 1, mv = 0;
  function showStops() {
    const f = FAM[fi];
    stops.innerHTML = f.stops.map(id => `<span>${byId(id).name}</span>`).join('');
  }
  function setFamily(i) {
    if (i === fi) return;
    from = current();            // the room as it is now, mid-change included
    fi = i; m = 0; mv = 0;
    target = shown = pos[fi]; vel = 0; sl.value = Math.round(target * 100);
    [...seg.children].forEach((b, j) => b.setAttribute('aria-pressed', String(j === fi)));
    showStops(); dirty = true;
  }
  seg.addEventListener('click', e => { const b = e.target.closest('button'); if (b) setFamily(+b.dataset.i); });
  sl.addEventListener('input', () => { target = pos[fi] = sl.value / 100; dirty = true; });
  showStops();

  function current() {
    const to = at(FAM[fi], shown);
    if (!from || m >= .999) return to;
    return Object.assign(mix(from, to, m), {u: sameLight(from, to) ? mix(from, to, m).u : (m < .5 ? from.u : to.u)});
  }
  let dirty = true, last = performance.now(), lastPaint = 0, lastChk = 0, needChk = true;
  const chk = document.getElementById('lchk');
  const t0 = performance.now(), K = 90, D = 2 * Math.sqrt(K);
  function size() {
    const narrow = innerWidth <= 760, s = Math.min(1, (narrow ? innerWidth - 32 : 390) / 390, (innerHeight - (narrow ? 230 : 120)) / H);
    host.style.width = 390 * s + 'px'; host.style.height = H * s + 'px'; host.style.borderRadius = 44 * s + 'px';
    P.inner.style.transform = `scale(${s})`;
    const d = Math.min(2, devicePixelRatio || 1), pw = Math.round(390 * s * d), ph = Math.round(H * s * d);
    if (P.cv.width !== pw || P.cv.height !== ph) { P.cv.width = pw; P.cv.height = ph; }
    dirty = true;
  }
  addEventListener('resize', size); size();
  function frame(now) {
    const dt = Math.min(.05, (now - last) / 1000); last = now;
    // springs: the slider value and the world change
    const a = K * (target - shown) - D * vel; vel += a * dt; shown += vel * dt;
    if (Math.abs(target - shown) < 1e-4 && Math.abs(vel) < 1e-3) { shown = target; vel = 0; } else dirty = true;
    if (m < 1) { const b = K * (1 - m) - D * mv; mv += b * dt; m += mv * dt; if (1 - m < 1e-3 && Math.abs(mv) < 1e-3) { m = 1; from = null; } dirty = true; }
    const w = current();
    if (dirty) { dress(P.oli, w); val.textContent = Math.round(shown * 100); dirty = false; needChk = true; }
    // contrast of the room as it is now (the same check as the table in the notes), once it has settled
    { if (needChk && m >= 1 && now - lastChk > 120) { needChk = false; const r = OKC.check(w.col), st = OKC.states(w.col); lastChk = now;
        chk.textContent = `kontrast: yazı ${st.text.v.toFixed(1)} · işaret ${Math.min(r.mark.v, st.mark.v).toFixed(1)} · en yakın iki işaret ${r.dmin.toFixed(3)}`; window.__chk = {text: st.text.v, mark: Math.min(r.mark.v, st.mark.v), dmin: r.dmin}; } }
    // the light: one picture inside a world; two cross-fading while the world changes between lights
    if (R && now - lastPaint > 32) {
      const t = (now - t0) / 1000, to = at(FAM[fi], shown);
      if (from && m < 1 && !sameLight(from, to)) R.paint(from, t, P.cv, H, to, Math.max(0, Math.min(1, m)));
      else R.paint(w, t, P.cv, H);
      lastPaint = now;
    }
    requestAnimationFrame(frame);
  }
  window.__live = {setFamily, set: v => { target = shown = pos[fi] = v; vel = 0; sl.value = Math.round(v * 100); dirty = true; }, state: () => ({fi, shown, m})};
  requestAnimationFrame(frame);
})();
