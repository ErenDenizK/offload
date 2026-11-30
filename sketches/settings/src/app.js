/* Settings, a concept. Feeling: "my room, my bot, and what it knows about me; a few things, nothing to manage".
   One element morphs from where it was opened into the sheet (frame, radius and fill on one spring, reversible
   mid-flight); the bot itself travels into the sheet's head and looks at what he touches; changing the world
   changes the room behind the sheet, the sheet and the bot together. All motion is in the plane. */
(function () {
  'use strict';
  const W = 390, H = 844;
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
  const lerp = (a, b, f) => a + (b - a) * f;
  const phone = $('#phone'), phin = $('#phin'), oli = $('.oli', phin);
  oli.style.setProperty('--o-h', H + 'px'); oli.style.setProperty('--o-w', W + 'px');
  const cv = $('.o-bg-gl', oli), home = $('.o-home', oli), flow = $('.o-flow', oli), bot = $('.o-bot', oli);
  const BASE = Math.max(0, $('.o-overview', oli).offsetTop - 64);   // the home rests like the skeleton: the overview near the top
  home.scrollTop = BASE;

  /* ---------- springs: one tiny engine, everything retargets mid-flight ---------- */
  const live = new Set();
  const spr = (v, k = 170, z = .86, eps = .001) => ({v, t: v, vel: 0, k, z, eps});
  function to(s, t) { s.t = t; live.add(s); }
  function jump(s, v) { s.v = s.t = v; s.vel = 0; live.delete(s); }
  function stepSprings(dt) {
    for (const s of live) {
      const d = 2 * Math.sqrt(s.k) * s.z, a = s.k * (s.t - s.v) - d * s.vel;
      s.vel += a * dt; s.v += s.vel * dt;
      if (Math.abs(s.t - s.v) < s.eps && Math.abs(s.vel) < s.eps * 10) { s.v = s.t; s.vel = 0; live.delete(s); }
    }
  }

  /* ---------- worlds: the round-5 families, mixed along the fullness (from sketches/worlds live.js) ---------- */
  const FAM = window.FAMILIES, byId = id => WORLDS.find(w => w.id === id);
  const rgbaParse = s => s.match(/[\d.]+/g).map(Number);
  function mix(A, B, f) {
    if (f <= 0) return A; if (f >= 1) return B;
    const col = {}, ka = A.col, kb = B.col;
    for (const k of new Set([...Object.keys(ka), ...Object.keys(kb)])) {
      const a = ka[k], b = kb[k];
      if (k === 'marks') { col.marks = {}; for (const m of OKC.AREAS) col.marks[m] = OKC.rgbHex(OKC.okRgb(OKC.okMix(OKC.rgbOk(OKC.hexRgb(a[m])), OKC.rgbOk(OKC.hexRgb(b[m])), f))); continue; }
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
  function at(fam, s) {
    const st = fam.stops.map(byId), n = st.length - 1, x = clamp(s) * n, i = Math.min(n - 1, Math.floor(x));
    return n === 0 ? st[0] : mix(st[i], st[i + 1], x - i);
  }
  const sameLight = (a, b) => a.u.mode === b.u.mode && a.mat === b.mat;
  const stopName = (fam, s) => byId(fam.stops[Math.round(clamp(s) * (fam.stops.length - 1))]).name;
  const pos = [0, 0, .5];            // the fullness remembers its place in each world
  let fi = 0, from = null;
  const full = spr(0, 90, 1, 1e-4), morphW = spr(1, 90, 1, 1e-3);
  function room() {
    const t = at(FAM[fi], full.v);
    if (!from || morphW.v >= .999) return t;
    return Object.assign(mix(from, t, morphW.v), {u: sameLight(from, t) ? mix(from, t, morphW.v).u : (morphW.v < .5 ? from.u : t.u)});
  }
  const pebOf = c => `radial-gradient(circle at 36% 24%,${c.light}d9 0,${c.light}00 48%),radial-gradient(circle at 72% 88%,rgba(0,0,0,.34),rgba(0,0,0,0) 60%),linear-gradient(165deg,${c.top},${c.mid} 62%,${c.deep})`;

  /* ---------- the sheet and its parts (built here so the home stays the frozen copy) ---------- */
  const FACTS = ['Akşamları daha rahat çalışıyorsun.', 'Sabahlara iş koymamı istemiyorsun.', 'Ayşe, grup projesindeki arkadaşın.',
    '“Coffs”, perşembe akşamki buluşma.', '“mat ödev”, matematik ödevi demek.', 'Pazar akşamları dinleniyorsun.'];
  const sec = (k, t, body) => `<div class="sx-sw" data-k="${k}"><section class="sx-st"><button class="sx-st-h" aria-expanded="false"><span class="sx-st-t">${t}</span><span class="sx-st-v"></span></button><div class="sx-st-b"><div class="sx-st-in">${body}</div></div></section></div>`;
  const sw = (id, on, label) => `<button class="sx-sw-c" role="switch" id="${id}" aria-checked="${on}" aria-label="${label}"></button>`;
  const layer = document.createElement('div');
  layer.className = 'sx'; layer.dataset.layout = 'page'; layer.dataset.profile = 'none';
  layer.innerHTML = `
  <div class="sx-scrim" id="scrim"></div>
  <div class="sx-pull" id="pull">Bırak: ayarlar</div>
  <div class="sx-pop" id="pop"><p>Ne yapalım?</p><div class="sx-hrow"><button class="sx-pill" id="popTalk">Konuşalım</button><button class="sx-pill is-ink" id="popSet">Ayarlar</button></div></div>
  <div class="sx-bub" id="bub"></div>
  <div class="sx-sheet" id="sheet" role="dialog" aria-label="Ayarlar">
    <div class="sx-skin" id="skin"></div>
    <div class="sx-cnt" id="cnt">
      <div class="sx-grab" id="grab" aria-hidden="true"></div>
      <div class="sx-head" id="head">
        <div class="sx-prof"><div class="sx-av">A</div><div class="sx-pt"><b>Ada Yılmaz</b><span>Kasım 2026'dan beri</span></div></div>
        <div class="sx-say" id="say"></div>
        <div class="sx-hrow"><button class="sx-pill" id="name">Ad ver</button><input class="sx-name-in" id="nameIn" maxlength="16" placeholder="Bir ad" hidden enterkeyhint="done" autocomplete="off">
          <button class="sx-pill" id="undo" hidden>Geri al</button><button class="sx-pill" id="back" hidden>Geri</button></div>
      </div>
      <div class="sx-scroll" id="scroll">
        ${sec('ortam', 'Ortam', `
          <div class="sx-worlds" id="worlds"><div class="sx-wsel" id="wsel"></div>${FAM.map((f, i) => `<button class="sx-w" data-i="${i}" aria-pressed="${i === 0}"><span class="sx-peb"></span>${f.name}</button>`).join('')}</div>
          <div class="sx-fl"><b>Dolgunluk</b><span class="sx-m" id="stop"></span></div>
          <div class="sx-track" id="track" role="slider" aria-label="Dolgunluk" tabindex="0"><div class="sx-groove" id="groove"><div class="sx-fill" id="fill"></div></div><div class="sx-knob" id="knob"></div></div>
          <div class="sx-ends"><span>Sade</span><span>Dolgun</span></div>`)}
        ${sec('bil', 'Bildiklerim', `
          <p class="sx-p">Senden duyduklarım. Yanlış ya da eski olanı unuttur.</p>
          <div id="facts">${FACTS.map(f => `<div class="sx-fact"><div class="sx-fact-in"><span>${f}</span><button class="sx-x">Unut</button></div></div>`).join('')}</div>
          <div class="sx-heard" id="heard"></div>
          <div class="sx-hrow"><button class="sx-pill" id="add">Söyleyerek ekle</button></div>
          <div class="sx-gap"></div>
          <p class="sx-p" id="loadP">Bir de ne kadar yüklü olduğunu genel olarak tutarım: saate ve haftaya göre. Bunu sana söylemem; sadece daha az öneririm.</p>
          <div class="sx-hrow"><button class="sx-pill" id="load">Bunu tutma</button></div>`)}
        ${sec('bild', 'Bildirimler', `
          <div class="sx-row"><span>Sana sorabilirim</span>${sw('ask', false, 'Sana sorabilirim')}</div>
          <p class="sx-p">Sadece senin yerine karar veremediğim bir şey olunca. Böyle sorarım:</p>
          <div class="sx-exs is-off" id="exs">
            <div class="sx-ex"><span class="sx-m">Offload · 18:40</span><p>Burs formu cuma. Bu akşama küçük bir parçasını koyayım mı?</p><div class="sx-chips"><span class="sx-chip">Koy</span><span class="sx-chip">Sonra</span></div></div>
            <div class="sx-ex"><span class="sx-m">Offload · 08:55</span><p>Fizik lab raporu bugün 23:59. Akşamki boşluğa alayım mı?</p><div class="sx-chips"><span class="sx-chip">Al</span><span class="sx-chip">Kalsın</span></div></div>
          </div>`)}
        ${sec('ses', 'Ses ve dil', `
          <div class="sx-row"><span>Konuştuğun dil</span><div class="sx-chips" id="lang"><button class="sx-chip" aria-pressed="true">Türkçe</button><button class="sx-chip" aria-pressed="false">English</button></div></div>
          <p class="sx-p">Arada başka dilden kelimeler söylersen onları da anlarım.</p>
          <div class="sx-row"><span>Sesler</span>${sw('snd', true, 'Sesler')}</div>
          <div class="sx-row"><span>Titreşim</span>${sw('hap', true, 'Titreşim')}</div>`)}
        ${sec('veri', 'Verin', `
          <p class="sx-p">Her şey bu telefonda durur. Söylediğin cümle, anlamak için bir an dışarı çıkar.</p>
          <div class="sx-row"><span>Hepsini bir dosyaya al</span><button class="sx-pill" id="exp">Dışa aktar</button></div>
          <div class="sx-row"><span>Bütün verileri sil</span><button class="sx-pill" id="delB">Sil</button></div>
          <div class="sx-del" id="del"><p class="sx-p">Bu telefondaki her şey silinir: şeyler, günler, bildiklerim ve bu ayarlar. Geri getiremem. Uygulama ilk günkü gibi açılır.</p>
            <div class="sx-hold" id="hold"><div class="sx-hold-f" id="holdF"></div><span>Silmek için basılı tut</span></div></div>`)}
        ${sec('dev', 'Geliştirici', `
          <div class="sx-row"><span>Anahtar</span><span class="sx-m">sk-ant-…7Qx2</span></div>
          <div class="sx-row"><span>Model</span><span class="sx-m">Sonnet 5.5 · deneme</span></div>
          <div class="sx-row"><span>Bu ay</span><span class="sx-m">212 tur · 1,84 $</span></div>
          <div class="sx-row"><span>Tam kayıt</span>${sw('log', true, 'Tam kayıt')}</div>
          <div class="sx-row"><span>Örnek gün</span><button class="sx-pill" id="sample">Yükle</button></div>`)}
      </div>
    </div>
  </div>
  <div class="sys" id="sysAlert"><div class="sys-dim"></div><span class="sys-tag">iOS'un kendi penceresi</span><div class="sys-alert"><h4>“Offload” Size Bildirim Göndermek İstiyor</h4>
    <p>Bildirimler uyarılar, sesler ve simge işaretleri içerebilir.</p><div class="sys-bt"><button id="sysNo">İzin Verme</button><button id="sysYes">İzin Ver</button></div></div></div>
  <div class="sys" id="sysShare"><div class="sys-dim" id="shareDim"></div><span class="sys-tag">iOS'un paylaşım sayfası</span><div class="sys-sheet"><div class="sys-file"><i></i><div><b>Offload verileri.json</b><span>184 KB</span></div></div>
    <div class="sys-apps"><div><i></i>AirDrop</div><div><i></i>Dosyalar</div><div><i></i>Mail</div><div><i></i>Notlar</div></div><button class="sys-close" id="shareX">Kapat</button></div></div>`;
  oli.appendChild(layer);
  const sheet = $('#sheet'), skin = $('#skin'), cnt = $('#cnt'), scrim = $('#scrim'), scroll = $('#scroll'), sayEl = $('#say'), head = $('#head');
  const peb = document.createElement('button');
  peb.className = 'sx-peb-h'; peb.setAttribute('aria-label', 'Ayarlar'); peb.innerHTML = '<span class="sx-peb"></span>';
  $('.o-overview', oli).appendChild(peb);
  $$('.sx-st-v', layer)[0].innerHTML = '<span class="sx-peb"></span><span id="ortV"></span>';

  /* ---------- dress: the room, the sheet, the bot and every pebble from one world ---------- */
  function dressAll(w) {
    dress(oli, w);
    oli.style.setProperty('--peb', pebOf(w.col));
  }
  function dressPebbles() {
    $$('.sx-w', layer).forEach((b, i) => { b.firstChild.style.setProperty('--peb', pebOf(at(FAM[i], pos[i]).col)); });
  }

  /* ---------- the phone's size, and pointer positions in phone pixels ---------- */
  let scale = 1;
  function size() {
    const narrow = innerWidth <= 760;
    scale = narrow ? innerWidth / W : Math.min(1, (innerHeight - 40) / H);
    phone.style.width = W * scale + 'px'; phone.style.height = H * scale + 'px';
    if (!narrow) phone.style.borderRadius = 44 * scale + 'px'; else phone.style.borderRadius = '';
    phin.style.transform = `scale(${scale})`;
    const d = Math.min(2, devicePixelRatio || 1), pw = Math.round(W * scale * d), ph = Math.round(H * scale * d);
    if (cv.width !== pw || cv.height !== ph) { cv.width = pw; cv.height = ph; }
  }
  addEventListener('resize', size); size();
  const ppos = e => { const r = oli.getBoundingClientRect(); return {x: (e.clientX - r.left) / scale, y: (e.clientY - r.top) / scale}; };
  const rectOf = el => { const r = el.getBoundingClientRect(), o = oli.getBoundingClientRect(); return {x: (r.left - o.left) / scale, y: (r.top - o.top) / scale, w: r.width / scale, h: r.height / scale}; };

  /* ---------- the bot: travels, looks, blinks, squashes (in the plane only) ---------- */
  const rig = {body: $('.o-rig-body', bot), el: $('.el', bot), er: $('.er', bot), cl: $('.cl', bot), cr: $('.cr', bot)};
  const bx = spr(W - 72, 120, .8, .05), by = spr(H - 80, 120, .8, .05), bs = spr(1, 120, .8, 1e-4);
  const gx = spr(-.2, 60, .9, 1e-3), gy = spr(.1, 60, .9, 1e-3), sq = spr(0, 260, .32, 1e-4);
  let blinkAt = -9;
  let look = null, lookAt = 0, nextBlink = 2;
  function botLook(x, y) { look = {x, y}; lookAt = performance.now(); }
  function botNod(n = 1) { sq.vel += 1.6 * n; live.add(sq); }
  oli.addEventListener('pointermove', e => { const p = ppos(e); botLook(p.x, p.y); }, {passive: true});
  oli.addEventListener('pointerdown', e => { const p = ppos(e); botLook(p.x, p.y); }, {passive: true});
  function drawBot(t) {
    if (t > nextBlink) { blinkAt = t; nextBlink = t + 3 + Math.random() * 3.5; }
    const bk = (t - blinkAt) / .16, blinkV = bk < 1 ? 1 - .88 * Math.sin(Math.PI * bk) : 1;
    const s = bs.v, cx = bx.v + 28 * s, cy = by.v + 30 * s;
    if (look && performance.now() - lookAt < 2200) { const dx = look.x - cx, dy = look.y - cy, d = Math.hypot(dx, dy) || 1, m = clamp(d / 140); to(gx, dx / d * m); to(gy, dy / d * m); }
    else { to(gx, Math.sin(t * .23) * .25); to(gy, .12); }
    bot.style.transform = `translate(${bx.v}px,${by.v}px) scale(${s})`;
    const q = sq.v, bob = reduce ? 0 : Math.sin(t * 1.7) * .5;
    rig.body.setAttribute('transform', `translate(0 ${bob.toFixed(2)}) translate(50 92) scale(${(1 + q).toFixed(4)} ${(1 - q).toFixed(4)}) translate(-50 -92)`);
    const ex = gx.v * 3.4, ey = gy.v * 2.6, ry = (9.6 * blinkV).toFixed(2);
    rig.el.setAttribute('cx', (33.58 + ex).toFixed(2)); rig.er.setAttribute('cx', (64.58 + ex).toFixed(2));
    rig.el.setAttribute('cy', (47.46 + ey).toFixed(2)); rig.er.setAttribute('cy', (47.46 + ey).toFixed(2));
    rig.el.setAttribute('ry', ry); rig.er.setAttribute('ry', ry);
    rig.cl.setAttribute('cx', (34.98 + ex).toFixed(2)); rig.cr.setAttribute('cx', (65.98 + ex).toFixed(2));
    rig.cl.setAttribute('cy', (43.14 + ey).toFixed(2)); rig.cr.setAttribute('cy', (43.14 + ey).toFixed(2));
    const op = blinkV > .4 ? 1 : 0; rig.cl.setAttribute('opacity', op); rig.cr.setAttribute('opacity', op);
  }

  /* ---------- what the bot says ---------- */
  let sayT = 0, bubT = 0;
  function say(text) {
    clearTimeout(sayT);
    if (sayEl.textContent === text) return;
    sayEl.classList.add('is-out');
    sayT = setTimeout(() => { sayEl.textContent = text; sayEl.classList.remove('is-out'); }, 150);
  }
  function bubble(text) {
    const b = $('#bub'); clearTimeout(bubT);
    b.textContent = text; b.classList.add('is-on'); botNod(.6);
    bubT = setTimeout(() => b.classList.remove('is-on'), 2600);
  }
  let botName = '';
  const restLine = () => layer.dataset.layout === 'menu' ? 'Neye bakalım?' : 'Burada az şey var.';

  /* ---------- the morph: one element, frame + radius + fill on one spring ---------- */
  const HALF = 412, FULL = 58, SX = 8, SW = 374, BOTTOM = 836, SR = 30;
  const P = spr(0, 150, .9, 1e-4), top = spr(HALF, 170, .88, .05);
  let origin = null, isOpen = false, opener = 'peb';
  function open(o, kind) {
    if (isOpen) return;
    opener = kind;
    origin = o; isOpen = true;
    if (P.v < .02) { jump(top, HALF); scroll.scrollTop = 0; say(restLine()); }
    else if (top.t > HALF) to(top, HALF);
    skin.style.background = kind === 'peb' ? 'var(--peb)' : 'var(--w-surface)';
    sheet.style.visibility = 'visible'; scrim.classList.add('is-on');
    to(P, 1); botNod(.8);
  }
  function close() {
    if (!isOpen) return;
    isOpen = false; scrim.classList.remove('is-on');
    if (document.activeElement && layer.contains(document.activeElement)) document.activeElement.blur();
    if (opener === 'peb') origin = rectOf(peb.firstChild);
    to(P, 0); botNod(.5);
  }
  const detentFor = k => (k === null || k === 'ortam') ? HALF : FULL;
  function drawSheet() {
    const p = P.v, e = clamp(p, 0, 1.04), o = origin || {x: 330, y: 60, w: 26, h: 26};
    const ty = top.v, th = BOTTOM - ty;
    const x = lerp(o.x, SX, e), y = lerp(o.y, ty, e), w = lerp(o.w, SW, e), h = lerp(o.h, th, e);
    const r = lerp(Math.min(o.w, o.h) / 2, SR, clamp(e));
    sheet.style.transform = `translate(${x}px,${y}px)`; sheet.style.width = w + 'px'; sheet.style.height = h + 'px'; sheet.style.borderRadius = r + 'px';
    skin.style.opacity = 1 - clamp(p / .5);
    cnt.style.height = th + 'px';
    cnt.style.opacity = clamp((p - .45) / .45);
    cnt.style.transform = `translate(${(1 - clamp(p)) * -10}px,${(1 - clamp(p)) * 14}px)`;
    scrim.style.opacity = clamp(p) * (1 - clamp((ty - HALF) / 400)) * .9;
    if (p < .003 && !isOpen) sheet.style.visibility = 'hidden';
    // the bot: home corner ↔ the sheet's head, on its own heavier spring so it arrives a beat later
    const card = layer.dataset.profile === 'card';
    const hx = card ? x + w - 7 - 46 : x + 7, hy = y + 26;
    const f = clamp(p);
    to(bx, lerp(W - 72, hx, f)); to(by, lerp(H - 80, hy, f)); to(bs, lerp(1, 46 / 56, f));
  }
  peb.addEventListener('click', () => { if (isOpen) close(); else open(rectOf(peb.firstChild), 'peb'); });
  scrim.addEventListener('click', close);
  addEventListener('keydown', e => { if (e.key === 'Escape') { if (!$('#nt').hidden) toggleNotes(false); else if (sysOn()) sysClose(); else close(); } });

  /* drag the head down: back to half, or away */
  let drag = null;
  function dragStart(e) {
    if (e.target.closest('button,input')) return;
    drag = {y0: ppos(e).y, t0: top.v, last: ppos(e).y, lt: performance.now(), v: 0};
    e.currentTarget.setPointerCapture(e.pointerId);
  }
  function dragMove(e) {
    if (!drag) return;
    const y = ppos(e).y, now = performance.now();
    drag.v = (y - drag.last) / Math.max(1, now - drag.lt) * 1000; drag.last = y; drag.lt = now;
    let t = drag.t0 + (y - drag.y0); if (t < FULL) t = FULL - (FULL - t) * .3;
    jump(top, t);
  }
  function dragEnd() {
    if (!drag) return;
    const t = top.v + drag.v * .18; drag = null;
    if (t > HALF + 150) { to(top, HALF); close(); }
    else to(top, Math.abs(t - FULL) < Math.abs(t - HALF) ? FULL : HALF);
  }
  for (const el of [$('#grab'), head]) { el.addEventListener('pointerdown', dragStart); el.addEventListener('pointermove', dragMove); el.addEventListener('pointerup', dragEnd); el.addEventListener('pointercancel', dragEnd); }

  /* ---------- sections: stacks that open like the home's groups, one at a time ---------- */
  const S = $$('.sx-sw', layer).map(wrap => ({k: wrap.dataset.k, wrap, st: $('.sx-st', wrap), h: $('.sx-st-h', wrap), b: $('.sx-st-b', wrap), in: $('.sx-st-in', wrap), v: $('.sx-st-v', wrap), s: spr(0, 170, .9, .1)}));
  const byK = k => S.find(x => x.k === k);
  let openK = null;
  function setOpen(k) {
    openK = k;
    for (const x of S) {
      const on = x.k === k;
      x.st.classList.toggle('is-open', on); x.h.setAttribute('aria-expanded', String(on));
      to(x.s, on ? x.in.scrollHeight : 0);
      x.wrap.classList.toggle('is-gone', layer.dataset.layout === 'menu' && k !== null && !on);
    }
    $('#back').hidden = !(layer.dataset.layout === 'menu' && k !== null);
    to(top, detentFor(k));
    if (k && layer.dataset.layout !== 'menu') {
      // where the section will sit once the others have closed; scroll only as far as needed to show it whole
      const x = byK(k); let y = 0;
      for (const o of S) { if (o === x) break; if (o.wrap.style.display !== 'none') y += o.h.offsetHeight + 8; }
      const viewH = scroll.clientHeight + (top.v - detentFor(k)), need = x.h.offsetHeight + x.in.scrollHeight + 8;
      scrollTo(Math.max(0, Math.min(y - 4, y + need - viewH + 10)));
    }
    else if (layer.dataset.layout === 'menu') scrollTo(0);
  }
  const sc = spr(0, 140, 1, .5);
  function scrollTo(y) { sc.v = scroll.scrollTop; sc.vel = 0; to(sc, Math.max(0, Math.min(y, scroll.scrollHeight - scroll.clientHeight))); scrolling = true; }
  let scrolling = false;
  scroll.addEventListener('wheel', () => { scrolling = false; }, {passive: true});
  scroll.addEventListener('touchstart', () => { scrolling = false; }, {passive: true});
  function relayout() { const x = openK && byK(openK); if (x) to(x.s, x.in.scrollHeight); }
  const LINES = {ortam: 'Odayı değiştir; ben de değişirim.', bil: 'Bunları senden duydum.', bild: 'Kendiliğimden yazmam. İstersen sorarım.',
    ses: 'Seni hangi dilde dinleyeyim?', veri: 'Hepsi burada, bu telefonda.', dev: 'Bu kısım sadece deneme için.'};
  S.forEach(x => x.h.addEventListener('click', () => {
    if (openK === x.k) { if (layer.dataset.layout === 'menu') return; setOpen(null); say(restLine()); return; }
    setOpen(x.k); say(LINES[x.k]); botNod(.5);
  }));
  $('#back').addEventListener('click', () => { setOpen(null); say(restLine()); });

  /* ---------- Ortam: the room picker and the fullness ---------- */
  const wsel = spr(0, 200, .8, .002);
  const WORLD_LINE = ['Taş. Akşam gibi.', 'Su. Biraz daha serin.', 'Orman. Gölgede gibi.'];
  function setFamily(i) {
    if (i === fi) return;
    from = room(); fi = i; jump(morphW, 0); to(morphW, 1);
    full.v = full.t = pos[fi]; full.vel = 0;
    $$('.sx-w', layer).forEach((b, j) => b.setAttribute('aria-pressed', String(j === fi)));
    to(wsel, i); botNod(1.2); say(WORLD_LINE[i]);
  }
  $$('.sx-w', layer).forEach(b => b.addEventListener('click', () => setFamily(+b.dataset.i)));
  const track = $('#track'), groove = $('#groove');
  let sliding = false;
  function slideAt(e) { const r = groove.getBoundingClientRect(); pos[fi] = clamp((e.clientX - r.left) / r.width); to(full, pos[fi]); }
  track.addEventListener('pointerdown', e => { sliding = true; track.setPointerCapture(e.pointerId); slideAt(e); });
  track.addEventListener('pointermove', e => { if (sliding) slideAt(e); });
  const endSlide = () => { if (!sliding) return; sliding = false; botNod(.5); dressPebbles(); };
  track.addEventListener('pointerup', endSlide); track.addEventListener('pointercancel', endSlide);
  track.addEventListener('keydown', e => { const d = e.key === 'ArrowRight' ? .05 : e.key === 'ArrowLeft' ? -.05 : 0; if (d) { e.preventDefault(); pos[fi] = clamp(pos[fi] + d); to(full, pos[fi]); } });
  function drawOrtam() {
    const f = full.v, fam = FAM[fi];
    $('#knob').style.left = `calc(14px + (100% - 28px) * ${f})`;
    $('#fill').style.width = (f * 100) + '%';
    const n = fam.stops.length - 1;
    if (groove.dataset.n !== String(n)) { groove.dataset.n = n; $$('.sx-tick', groove).forEach(t => t.remove()); for (let i = 0; i <= n; i++) { const t = document.createElement('i'); t.className = 'sx-tick'; t.style.left = (i / n * 100) + '%'; groove.appendChild(t); } }
    const name = stopName(fam, f);
    $('#stop').textContent = name; $('#ortV').textContent = fam.name + ' · ' + name;
    $('#wsel').style.transform = `translateX(${wsel.v * 100}%)`;
  }

  /* ---------- the bot's name (in its own place: the head) ---------- */
  const nameB = $('#name'), nameIn = $('#nameIn');
  nameB.addEventListener('click', () => { nameB.hidden = true; nameIn.hidden = false; nameIn.value = botName; nameIn.focus(); say('Bir ad ver; adsız da olur.'); });
  function nameDone() {
    if (nameIn.hidden) return;
    botName = nameIn.value.trim(); nameIn.hidden = true; nameB.hidden = false;
    nameB.textContent = botName || 'Ad ver'; botNod(1);
    say(botName ? 'Tamam. Bana böyle seslenebilirsin.' : 'Adsız da olur.');
  }
  nameIn.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); nameDone(); } else if (e.key === 'Escape') { e.stopPropagation(); nameIn.value = botName; nameDone(); } });
  nameIn.addEventListener('blur', nameDone);

  /* ---------- Bildiklerim: remove one by one, undo, add by saying ---------- */
  const factsEl = $('#facts');
  let lastGone = null, undoT = 0;
  function factH(row, on, after) {
    const s = row._s || (row._s = spr(on ? 0 : row.scrollHeight, 200, .9, .1));
    row._on = on; to(s, on ? row.firstChild.scrollHeight : 0); row._after = after;
  }
  factsEl.addEventListener('click', e => {
    const b = e.target.closest('.sx-x'); if (!b) return;
    const row = b.closest('.sx-fact');
    if (lastGone && lastGone !== row) lastGone.remove();
    lastGone = row; row.style.pointerEvents = 'none';
    factH(row, false); say('Unuttum.'); botNod(.7);
    $('#undo').hidden = false; clearTimeout(undoT); undoT = setTimeout(() => { $('#undo').hidden = true; if (lastGone && !lastGone._on) { lastGone.remove(); lastGone = null; relayout(); } }, 6000);
  });
  $('#undo').addEventListener('click', () => {
    if (!lastGone) return; clearTimeout(undoT);
    lastGone.style.pointerEvents = ''; factH(lastGone, true); lastGone = null; $('#undo').hidden = true; say('Geri koydum.'); botNod(.6);
  });
  let listening = 0;
  const HEARD = 'Salı akşamları yüzmeye gidiyorum.';
  $('#add').addEventListener('click', () => {
    const add = $('#add'), heard = $('#heard');
    if (listening) { clearInterval(listening); listening = 0; heard.textContent = ''; add.textContent = 'Söyleyerek ekle'; add.classList.remove('is-ink'); say('Tamam, eklemedim.'); relayout(); return; }
    add.textContent = 'Vazgeç'; add.classList.add('is-ink'); say('Dinliyorum.'); relayout();
    let i = 0;
    listening = setInterval(() => {
      i += 2; heard.textContent = HEARD.slice(0, i);
      if (i >= HEARD.length + 14) {
        clearInterval(listening); listening = 0; heard.textContent = ''; add.textContent = 'Söyleyerek ekle'; add.classList.remove('is-ink');
        const row = document.createElement('div'); row.className = 'sx-fact is-new';
        row.innerHTML = `<div class="sx-fact-in"><span>Salı akşamları yüzmeye gidiyorsun.</span><button class="sx-x">Unut</button></div>`;
        row.style.height = '0px'; factsEl.appendChild(row); factH(row, true); say('Tuttum.'); botNod(1);
        setTimeout(() => row.classList.remove('is-new'), 2600);
      }
    }, 45);
  });
  $('#load').addEventListener('click', () => {
    const b = $('#load'), off = b.textContent === 'Bunu tutma';
    b.textContent = off ? 'Yeniden tut' : 'Bunu tutma';
    $('#loadP').textContent = off ? 'Ne kadar yüklü olduğunu artık tutmuyorum. Tuttuklarımı da sildim.' : 'Bir de ne kadar yüklü olduğunu genel olarak tutarım: saate ve haftaya göre. Bunu sana söylemem; sadece daha az öneririm.';
    say(off ? 'Tamam, tutmuyorum.' : 'Yeniden tutuyorum.'); botNod(.5); relayout();
  });

  /* ---------- Bildirimler: off by default; turning on asks iOS ---------- */
  const ask = $('#ask'), sysA = $('#sysAlert'), sysS = $('#sysShare');
  const sysOn = () => sysA.classList.contains('is-on') || sysS.classList.contains('is-on');
  function sysClose() { sysA.classList.remove('is-on'); sysS.classList.remove('is-on'); }
  function setAsk(on) { ask.setAttribute('aria-checked', String(on)); $('#exs').classList.toggle('is-off', !on); }
  ask.addEventListener('click', () => {
    if (ask.getAttribute('aria-checked') === 'true') { setAsk(false); say('Sormam. Sen açınca buradayım.'); botNod(.4); return; }
    sysA.classList.add('is-on');
  });
  $('#sysYes').addEventListener('click', () => { sysClose(); setAsk(true); say('Sadece gerektiğinde sorarım.'); botNod(.8); });
  $('#sysNo').addEventListener('click', () => { sysClose(); say('Tamam. Sen açınca buradayım.'); });
  for (const id of ['snd', 'hap', 'log']) $('#' + id).addEventListener('click', e => {
    const b = e.currentTarget, on = b.getAttribute('aria-checked') !== 'true'; b.setAttribute('aria-checked', String(on));
    say({snd: on ? 'Sesler açık.' : 'Sessizim.', hap: on ? 'Titreşim açık.' : 'Titreşmem.', log: on ? 'Her turu tutuyorum.' : 'Kayıt kapalı.'}[id]); botNod(.4);
  });
  $('#lang').addEventListener('click', e => {
    const b = e.target.closest('.sx-chip'); if (!b) return;
    $$('.sx-chip', $('#lang')).forEach(c => c.setAttribute('aria-pressed', String(c === b)));
    say(b.textContent === 'English' ? 'I will listen in English.' : 'Türkçe dinliyorum.'); botNod(.4); S[3].v.textContent = b.textContent;
  });
  $('#sample').addEventListener('click', () => { say('Örnek gün hazır.'); botNod(.6); });

  /* ---------- Verin: export (iOS share sheet), delete everything (a sentence and a hold) ---------- */
  $('#exp').addEventListener('click', () => sysS.classList.add('is-on'));
  $('#shareX').addEventListener('click', sysClose); $('#shareDim').addEventListener('click', sysClose);
  const delS = spr(0, 170, .9, .1), holdS = spr(0, 120, 1, 1e-3);
  let delOpen = false, holding = false, holdStart = 0;
  $('#delB').addEventListener('click', () => {
    delOpen = !delOpen; to(delS, delOpen ? $('#del').scrollHeight : 0);
    $('#delB').textContent = delOpen ? 'Vazgeç' : 'Sil';
    say(delOpen ? 'Önce ne olacağını oku.' : 'Hiçbir şeye dokunmadım.'); botNod(.4);
    setTimeout(relayout, 10);
  });
  const hold = $('#hold');
  hold.addEventListener('pointerdown', e => { holding = true; holdStart = performance.now(); hold.setPointerCapture(e.pointerId); say('Bırakırsan hiçbir şey olmaz.'); });
  const holdEnd = () => { if (!holding) return; holding = false; to(holdS, 0); };
  hold.addEventListener('pointerup', holdEnd); hold.addEventListener('pointercancel', holdEnd);
  function drawHold(now) {
    if (holding) { jump(holdS, clamp((now - holdStart) / 1800)); if (holdS.v >= 1) { holding = false; to(holdS, 0); say('Bu bir prova; hiçbir şey silinmedi.'); botNod(1); } }
    $('#holdF').style.transform = `scaleX(${holdS.v})`;
    $('#del').style.height = delS.v + 'px';
  }

  /* ---------- entry a: the bot's own menu ---------- */
  const pop = $('#pop'), popS = spr(0, 220, .78, 1e-3);
  let popOpen = false;
  function setPop(on) { popOpen = on; to(popS, on ? 1 : 0); if (on) pop.style.visibility = 'visible'; }
  bot.addEventListener('click', () => {
    if (isOpen) { botNod(1); say(botName ? 'Buradayım.' : 'Buradayım. Adım yok; istersen ver.'); return; }
    if (entry === 'a') { setPop(!popOpen); botNod(.7); return; }
    bubble(entry === 'b' ? 'Bu provada konuşmuyorum. Ayarlar sağ üstte.' : 'Bu provada konuşmuyorum. Yukarıdan çek.');
  });
  $('#popTalk').addEventListener('click', () => { setPop(false); bubble('Bu provada sadece ayarlar var.'); });
  $('#popSet').addEventListener('click', () => { const r = rectOf(pop); setPop(false); jump(popS, 0); open(r, 'pop'); });

  /* ---------- entry c: pull the home down from the top ---------- */
  const pullS = spr(0, 200, .9, .1);
  let pull = null;
  const pullStart = y => { if (entry !== 'c' || isOpen || home.scrollTop > BASE + 1) return; pull = {y0: y}; };
  const pullMove = (y, e) => { if (!pull) return; const d = y - pull.y0; if (d <= 0) { jump(pullS, 0); return; } if (e && e.cancelable) e.preventDefault(); jump(pullS, Math.min(150, d * .5)); };
  const pullEnd = () => { if (!pull) return; pull = null; if (pullS.v > 64) { open({x: SX, y: 10, w: SW, h: pullS.v + 20}, 'pull'); } to(pullS, 0); };
  home.addEventListener('pointerdown', e => { if (e.pointerType === 'mouse') { pullStart(ppos(e).y); if (pull) home.setPointerCapture(e.pointerId); } });
  home.addEventListener('pointermove', e => { if (e.pointerType === 'mouse') pullMove(ppos(e).y); });
  home.addEventListener('pointerup', e => { if (e.pointerType === 'mouse') pullEnd(); });
  home.addEventListener('touchstart', e => pullStart(ppos(e.touches[0]).y), {passive: true});
  home.addEventListener('touchmove', e => pullMove(ppos(e.touches[0]).y, e), {passive: false});
  home.addEventListener('touchend', pullEnd); home.addEventListener('touchcancel', pullEnd);

  /* ---------- the test bench (outside the phone) ---------- */
  let entry = 'b';
  oli.dataset.entry = entry;
  const HINT = {a: 'Bota dokun: küçük menüsünde “Ayarlar”.', b: 'Sağ üstteki küçük taşa dokun.', c: 'Evin en üstünden aşağı çek ve bırak.'};
  $$('.t-tiles').forEach(g => g.addEventListener('click', e => {
    const b = e.target.closest('.t-tile'); if (!b) return;
    $$('.t-tile', g).forEach(x => x.setAttribute('aria-pressed', String(x === b)));
    const v = b.dataset.v, kind = g.dataset.g;
    if (kind === 'entry') { entry = v; oli.dataset.entry = v; close(); setPop(false); $('#tHint').textContent = HINT[v]; }
    if (kind === 'layout') { layer.dataset.layout = v; setOpen(null); say(restLine()); if (!isOpen) openFromEntry(); }
    if (kind === 'profile') { layer.dataset.profile = v; if (!isOpen) openFromEntry(); }
  }));
  function openFromEntry() {
    if (entry === 'a') { const r = rectOf(bot); open({x: r.x, y: r.y, w: r.w, h: r.h}, 'pop'); }
    else if (entry === 'c') open({x: SX, y: 10, w: SW, h: 80}, 'pull');
    else open(rectOf(peb.firstChild), 'peb');
  }
  $('#tOpen').addEventListener('click', () => { if (isOpen) close(); else openFromEntry(); });
  const devB = $('#tDev');
  function setDev(on) { devB.setAttribute('aria-pressed', String(on)); byK('dev').wrap.style.display = on ? '' : 'none'; if (!on && openK === 'dev') setOpen(null); }
  devB.addEventListener('click', () => setDev(devB.getAttribute('aria-pressed') !== 'true'));
  setDev(false);
  const nt = $('#nt');
  function toggleNotes(on) { nt.hidden = !on; $('#tNotes').setAttribute('aria-pressed', String(on)); }
  $('#tNotes').addEventListener('click', () => toggleNotes(nt.hidden));
  $('#ntX').addEventListener('click', () => toggleNotes(false));
  if (new URLSearchParams(location.search).has('notes')) toggleNotes(true);

  /* ---------- summaries of the closed stacks ---------- */
  S[1].v.textContent = 'Altı şey'; S[2].v.textContent = 'Sormam'; S[3].v.textContent = 'Türkçe'; S[4].v.textContent = 'Bu telefonda'; S[5].v.textContent = 'Sonnet 5.5';
  const words = ['Hiçbir şey', 'Bir şey', 'İki şey', 'Üç şey', 'Dört şey', 'Beş şey', 'Altı şey', 'Yedi şey', 'Sekiz şey', 'Dokuz şey'];
  new MutationObserver(() => { S[2].v.textContent = ask.getAttribute('aria-checked') === 'true' ? 'Sorabilirim' : 'Sormam'; }).observe(ask, {attributes: true});

  /* ---------- the loop ---------- */
  const t0 = performance.now();
  let last = t0, lastPaint = 0, lastKey = '';
  function frame(now) {
    const dt = Math.min(.05, (now - last) / 1000); last = now;
    stepSprings(dt);
    const t = (now - t0) / 1000;
    // room
    const key = fi + ':' + full.v.toFixed(4) + ':' + morphW.v.toFixed(4);
    if (key !== lastKey) { dressAll(room()); lastKey = key; if (morphW.v >= .999) from = null; }
    if (typeof R !== 'undefined' && R && now - lastPaint > 32) {
      const tt = reduce ? 0 : t, target = at(FAM[fi], full.v);
      if (from && morphW.v < 1 && !sameLight(from, target)) R.paint(from, tt, cv, H, target, clamp(morphW.v)); else R.paint(room(), tt, cv, H);
      lastPaint = now;
    }
    // the parts
    drawSheet(); drawOrtam(); drawHold(now); drawBot(t);
    for (const x of S) x.b.style.height = x.s.v + 'px';
    for (const row of factsEl.children) if (row._s) { row.style.height = row._s.v + 'px'; row.style.opacity = clamp(row._s.v / (row.firstChild.scrollHeight || 1)); row.style.transform = `translateX(${(1 - clamp(row._s.v / (row.firstChild.scrollHeight || 1))) * -18}px)`; }
    S[1].v.textContent = words[[...factsEl.children].filter(r => r._on !== false).length] || 'Birçok şey';
    if (live.size) relayoutSoft();
    if (scrolling && live.has(sc)) scroll.scrollTop = sc.v; else scrolling = false;
    pop.style.transform = `scale(${Math.max(0, popS.v)})`; pop.style.opacity = clamp(popS.v * 1.6); if (popS.v < .002 && !popOpen) pop.style.visibility = 'hidden';
    flow.style.transform = pullS.v > .1 ? `translateY(${pullS.v}px)` : ''; $('#pull').style.opacity = clamp((pullS.v - 30) / 34);
    requestAnimationFrame(frame);
  }
  // while rows move, the open section follows their height (no jump at the end)
  function relayoutSoft() { const x = openK && byK(openK); if (x && !live.has(x.s) && Math.abs(x.s.v - x.in.scrollHeight) > .5) to(x.s, x.in.scrollHeight); else if (x && live.has(x.s) && x.s.t !== 0) x.s.t = x.in.scrollHeight; }
  dressAll(room()); dressPebbles(); say(restLine());
  requestAnimationFrame(frame);

  /* hooks for the screenshot script */
  window.__S = {open: openFromEntry, close, setFamily, setFull: v => { pos[fi] = v; to(full, v); dressPebbles(); }, openSec: k => { setOpen(k); say(LINES[k]); },
    tile: (g, v) => $(`.t-tiles[data-g="${g}"] .t-tile[data-v="${v}"]`).click(), setDev, state: () => ({P: P.v, top: top.v, live: live.size})};
})();
