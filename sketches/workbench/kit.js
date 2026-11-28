/* Offload kit: shared helpers for every prototype. Exposes window.OL. */
(function(){
  const OL = window.OL = window.OL || {};
  OL.protos = [];

  // register a prototype; its css is injected once
  OL.proto = def => {
    if (def.css) { const s = document.createElement('style'); s.dataset.proto = def.id; s.textContent = def.css; document.head.appendChild(s); }
    OL.protos.push(def);
  };

  const NUM = ['hiç','bir','iki','üç','dört','beş','altı','yedi','sekiz','dokuz'], TENS = ['','on','yirmi','otuz'];
  OL.num = n => n < 10 ? NUM[n] : n < 40 ? (TENS[Math.floor(n / 10)] + (n % 10 ? ' ' + NUM[n % 10] : '')) : String(n);
  OL.cap = s => s ? s[0].toLocaleUpperCase('tr') + s.slice(1) : s;
  OL.wait = ms => new Promise(r => setTimeout(r, ms));
  OL.DAY = {0:'Bugün', 1:'Yarın', 2:'Pazartesi', 3:'Salı', 4:'Çarşamba', 5:'Perşembe', 6:'Cuma', 9:'Sonra'};
  OL.SHORT = ['Cmt','Paz','Pzt','Sal','Çar','Per','Cum'];
  OL.reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const esc = s => String(s).replace(/[&<>"]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
  OL.esc = esc;

  // the kind+color mark
  OL.tag = (item, extra = '') => `<i class="tag k-${item.k}${extra ? ' ' + extra : ''}" style="--c:var(--${item.c})"></i>`;
  // the complete target: 44px hit area around the tag (P4)
  OL.mark = item => `<button class="mark" data-done="${item.id}" aria-label="${esc(item.t)}: bitti">${OL.tag(item)}</button>`;
  // a finished thing, settled where it stood (P6); tap brings it back
  OL.doneLine = (item, fresh) => `<button class="done-line${fresh ? ' fresh' : ''}" data-id="${item.id}" data-undo="${item.id}" aria-label="${esc(item.t)}: geri al"><span class="mark">${OL.tag(item, 'fill')}</span><span class="t">${esc(item.t)}</span></button>`;

  // position of el relative to root
  OL.rel = (root, el) => { const r = el.getBoundingClientRect(), d = root.getBoundingClientRect(); return {x:r.left - d.left, y:r.top - d.top, w:r.width, h:r.height}; };

  // a short quiet line; o.at 'bottom' (default, 96px up) or 'top', o.bottom = px from the bottom
  OL.toast = (root, text, o = {}) => {
    let e = root.querySelector(':scope > .toast');
    if (!e) { e = document.createElement('div'); e.setAttribute('role', 'status'); root.appendChild(e); }
    e.className = 'toast' + (o.at === 'top' ? ' top' : '') + (e.classList.contains('on') ? ' on' : '');
    e.style.bottom = o.at !== 'top' && o.bottom != null ? o.bottom + 'px' : '';
    e.textContent = text; void e.offsetWidth; e.classList.add('on');
    clearTimeout(e._t); e._t = setTimeout(() => e.classList.remove('on'), 2800);
  };

  // the opened thing: a pop-up card that grows out of the element that opened it (opts.from) and
  // shrinks back into it on close; without from it grows from the centre. The home behind dims and blurs lightly.
  OL.sheet = (root, html, opts = {}) => {
    const scrim = document.createElement('div'); scrim.className = 'sheet-scrim';
    const el = document.createElement('div'); el.className = 'sheet veil'; el.setAttribute('role', 'dialog'); el.innerHTML = html;
    const x = document.createElement('button'); x.className = 'sheet-x'; x.dataset.sheetX = ''; x.setAttribute('aria-label', 'Kapat'); x.textContent = '×';
    el.prepend(x);
    // a prototype may rewrite el.innerHTML: keep the close control
    const mo = new MutationObserver(() => { if (!x.isConnected) el.prepend(x); });
    mo.observe(el, {childList: true});
    root.append(scrim, el);
    const EASE = 'cubic-bezier(.3,.7,.2,1)';
    // the transform that puts the card (centred in root) over rect r
    const over = r => {
      const W = root.clientWidth, H = root.clientHeight, w = el.offsetWidth, h = el.offsetHeight;
      if (!r || r.w < 2 || r.h < 2) return 'translate(0px, calc(-50% + 0px)) scale(.92, .92)';
      const dx = r.x + r.w / 2 - W / 2, dy = r.y + r.h / 2 - H / 2;
      return `translate(${dx}px, calc(-50% + ${dy}px)) scale(${Math.max(.06, r.w / w)}, ${Math.max(.04, r.h / h)})`;
    };
    const rectOf = () => opts.from && opts.from.isConnected && opts.from.getClientRects().length ? OL.rel(root, opts.from) : null;
    const REST = 'translate(0px, calc(-50% + 0px)) scale(1, 1)';
    let anim = null;
    const play = (frames, ms, fill = 'none') => { if (anim) anim.cancel(); anim = el.animate(frames, {duration: OL.reduced ? 1 : ms, easing: EASE, fill}); return anim.finished.catch(() => {}); };
    scrim.getBoundingClientRect();
    scrim.classList.add('on'); el.classList.add('on');
    const from = over(rectOf());
    play([{transform: from, opacity: .35, borderRadius: '16px'}, {transform: REST, opacity: 1, borderRadius: '24px'}], 320);
    setTimeout(() => el.classList.remove('veil'), OL.reduced ? 0 : 130);
    let closed = false;
    const close = async () => {
      if (closed) return; closed = true;
      mo.disconnect();
      el.classList.add('veil'); scrim.classList.remove('on');
      // it stays visible while it shrinks, and fades only as it reaches the object
      if (!OL.reduced) el.animate([{opacity: 1}, {opacity: 1, offset: .5}, {opacity: 0}], {duration: 280, fill: 'forwards'});
      await play([{transform: REST}, {transform: over(rectOf())}], 280, 'forwards');
      scrim.remove(); el.remove();
      if (opts.onClose) opts.onClose();
    };
    scrim.addEventListener('click', close);
    x.addEventListener('click', e => { e.stopPropagation(); close(); });
    return {el, close};
  };

  // ---------- the bot ----------
  OL.bot = root => {
    const el = document.createElement('button');
    el.className = 'bot'; el.setAttribute('aria-label', 'Asistan: dokun, dinlesin');
    el.innerHTML = '<svg viewBox="0 0 56 56" aria-hidden="true"><circle class="face" cx="28" cy="28" r="24"/><rect class="eye" x="20" y="20" width="5" height="12" rx="2.5"/><rect class="eye" x="31" y="20" width="5" height="12" rx="2.5"/></svg>';
    const bub = document.createElement('p'); bub.className = 'bub'; bub.setAttribute('aria-live', 'polite');
    root.append(bub, el);
    const pos = {x:0, y:0, s:1};
    let st = 'idle', hushT = 0, near = null;
    const cls = () => el.className = 'bot' + (st === 'idle' ? '' : ' ' + st);
    const api = {
      el,
      get pos(){ return {...pos}; },
      to(x, y, s = 1){ near = null; Object.assign(pos, {x, y, s}); el.style.transform = `translate(${x - 28}px,${y - 28}px) scale(${s})`; return OL.wait(650); },
      // stand beside el. side 'right' (default): centred on its right edge; 'left': on its left edge;
      // 'after': just past its right edge (o.gap px between, default 8), so short text stays readable; 'before': mirrored.
      // o.gap also nudges 'right' / 'left' outward. The bot's next say() keeps clear of el.
      toEl(target, o = {}){
        const r = OL.rel(root, target), s = o.scale ?? .7, w = root.clientWidth, R = 28 * s;
        let x;
        if (o.side === 'after') x = r.x + r.w + (o.gap ?? 8) + R;
        else if (o.side === 'before') x = r.x - (o.gap ?? 8) - R;
        else if (o.side === 'left') x = r.x + 2 - (o.gap ?? 0);
        else x = r.x + r.w - 2 + (o.gap ?? 0);
        const p = api.to(Math.max(24, Math.min(x, w - 24)), r.y + r.h / 2, s);
        near = target;
        return p;
      },
      // rest on an anchor element (the bot's home), without travel on first call
      home(anchor, s = .8){
        if (!anchor) return OL.wait(0);
        near = null;
        const r = OL.rel(root, anchor);
        const first = !el.style.transform;
        if (first) el.style.transition = 'none';
        const p = api.to(r.x + r.w / 2, r.y + r.h / 2, s);
        if (first) { void el.offsetWidth; el.style.transition = ''; }
        return p;
      },
      state(s){ st = s || 'idle'; cls(); },
      nod(){ el.classList.remove('nod'); void el.offsetWidth; el.classList.add('nod'); },
      // at:'bot' (default) = a line beside the bot, level with it, on the side with more room.
      // at:'bottom' = a bubble beside the bot's home at the bottom (falls back to the bottom right corner).
      // o.above = an element the line must sit above (e.g. a bottom bar); o.avoid = an element it must not cover.
      // After toEl(el) the line avoids el by itself. o.ms = hide after ms.
      say(text, o = {}){
        clearTimeout(hushT);
        bub.textContent = text; bub.style.cssText = '';
        const w = root.clientWidth, h = root.clientHeight, r = 28 * pos.s;
        const box = e => e && e.isConnected && e.getClientRects().length ? OL.rel(root, e) : null;
        const above = box(o.above), avoid = box(o.avoid) || (o.avoid === undefined ? box(near) : null);
        if (o.at === 'bottom') {
          bub.className = 'bub at-bottom';
          const low = pos.y > h * .7;
          let bottom = low ? Math.max(14, h - pos.y - r) : 26;
          if (low && pos.x < w / 2) bub.style.left = Math.max(12, pos.x + r + 10) + 'px';
          else bub.style.right = (low ? Math.max(12, w - pos.x + r + 10) : 92) + 'px';
          if (above) bottom = Math.max(bottom, h - above.y + 10);
          bub.style.bottom = bottom + 'px';
        } else {
          bub.className = 'bub at-bot';
          const roomR = w - (pos.x + r + 14), roomL = pos.x - r - 14;
          if (roomR >= roomL) { bub.style.left = (pos.x + r + 14) + 'px'; bub.style.right = '24px'; bub.style.textAlign = 'left'; }
          else { bub.style.right = (w - pos.x + r + 14) + 'px'; bub.style.left = '24px'; bub.style.textAlign = 'right'; }
          let top = Math.max(8, Math.min(h - 60, pos.y - 12));
          if (above) top = Math.min(top, above.y - bub.offsetHeight - 10);
          bub.style.top = Math.max(8, top) + 'px';
        }
        // keep clear of an element: move above it, or below when there is no room above
        if (avoid) {
          const bx = bub.offsetLeft, by = bub.offsetTop, bw = bub.offsetWidth, bh = bub.offsetHeight;
          const hit = bx < avoid.x + avoid.w && bx + bw > avoid.x && by < avoid.y + avoid.h && by + bh > avoid.y;
          if (hit) {
            const up = avoid.y - bh - 10, down = avoid.y + avoid.h + 10;
            const top = up >= 8 && (up >= h - down - bh || down + bh > h - 8) ? up : Math.min(down, h - bh - 8);
            bub.style.bottom = ''; bub.style.top = Math.max(8, top) + 'px';
          }
        }
        void bub.offsetWidth; bub.classList.add('on');
        if (o.ms) hushT = setTimeout(api.hush, o.ms);
        return bub;
      },
      hush(){ clearTimeout(hushT); bub.classList.remove('on'); },
      bubble: bub
    };
    return api;
  };

  // ---------- the dictation stage ----------
  // The bot sits at the top left, level with the first line of the transcript.
  OL.stage = (root, bot, opts = {}) => {
    const TOP = opts.top ?? 96, BX = 49, BS = .9;
    const st = document.createElement('div'); st.className = 'stage'; st.hidden = true;
    st.innerHTML = '<div class="lines"><div class="flow"></div></div><div class="heard"></div>';
    root.appendChild(st);
    const lines = st.querySelector('.lines'), flow = st.querySelector('.flow'), heard = st.querySelector('.heard');
    const fit = () => {
      lines.style.top = TOP + 'px';
      lines.style.height = Math.max(200, root.clientHeight - TOP - 150) + 'px';
      const over = flow.offsetHeight - lines.clientHeight;   // offsetHeight: a word still rising does not count
      flow.style.transform = over > 0 ? `translateY(${-over}px)` : '';
      lines.classList.toggle('shift', over > 0);
    };
    const W = OL.wait;
    return {
      el: st,
      async open(){
        bot.hush(); flow.innerHTML = ''; flow.style.transform = ''; heard.innerHTML = ''; lines.className = 'lines';
        st.hidden = false; fit(); await W(20); st.classList.add('on');
        bot.to(BX, TOP + 16, BS); bot.state('listen'); await W(650);
      },
      // a script is an array of lines; a line is [[text, color?], …]. Colored spans are what the app catches.
      async speak(script){
        bot.state('listen');
        for (const segs of script){
          const prev = [...flow.children];
          prev.forEach((l, n) => { l.classList.remove('cur'); l.style.opacity = [1, .72, .5, .36][prev.length - n] ?? .26; });
          const l = document.createElement('div'); l.className = 'line cur'; flow.append(l);
          const marks = [];
          for (const [text, c] of segs){
            // a caught span wraps its words in one .mks so the underline runs unbroken under all of them
            let host = l;
            if (c) { host = document.createElement('span'); host.className = 'mks'; host.style.setProperty('--c', `var(--${c})`); l.append(host); marks.push(host); }
            for (const w of text.split(' ')){
              if (!w) continue;
              const s = document.createElement('span'); s.className = 'w'; s.textContent = w;
              // inside a caught span the words are spaced by real spaces, so the underline never runs past a line end
              if (c && host.firstChild) host.append(' ');
              host.append(s);
              fit(); await W(190 + Math.random() * 130);
            }
          }
          // understanding arrives a beat after the words
          await W(260); marks.forEach(s => s.classList.add('mk')); if (marks.length) bot.nod();
          await W(380);
        }
      },
      async think(ms = 1500){
        bot.state('think'); lines.classList.add('dim');
        await W(Math.max(1300, Math.min(1800, ms)));
        bot.state('idle');
      },
      // understood things as equal-width rows; whenText: function(item) or {id: text}; line: what the bot says
      async heard(items, whenText = OL.data && OL.data.WHEN, line = ''){
        const when = typeof whenText === 'function' ? whenText : (i => (whenText && whenText[i.id]) || i.m || '');
        lines.classList.add('gone');
        let top = TOP + 64;
        if (line) { const b = bot.say(line, {at:'bot'}); bot.nod(); top = Math.max(top, b.offsetTop + b.offsetHeight + 24); }
        heard.style.top = top + 'px'; heard.innerHTML = '';
        for (const i of items){
          heard.insertAdjacentHTML('beforeend', `<div class="hrow">${OL.tag(i)}<span class="t">${esc(i.t)}</span><span class="m">${esc(when(i))}</span></div>`);
          await W(140);
        }
        await W(260);
      },
      async close(){
        bot.hush(); st.classList.remove('on'); await W(450); st.hidden = true; bot.state('idle');
      }
    };
  };

  // ---------- the tour: the bot takes you to each change ----------
  // opts: top / bottom = the visible band in px from the scroller's top and bottom edge (default 120 / 130);
  // reveal(id) = async hook called before each visit, e.g. to open a collapsed group so the thing exists;
  // side / gap / scale = how the bot stands beside the thing (see toEl); back = scroll to the top at the end (default true)
  OL.tour = async (root, bot, scroller, ids, act, opts = {}) => {
    const T = opts.top ?? 120, B = opts.bottom ?? 130;
    for (const id of ids){
      if (opts.reveal) await opts.reveal(id);
      const e = root.querySelector(`[data-id="${id}"]`); if (!e) continue;
      const sr = scroller.getBoundingClientRect(), er = e.getBoundingClientRect();
      const top = er.top - sr.top, H = scroller.clientHeight;
      if (top < T || top + er.height > H - B){
        const mid = opts.top == null && opts.bottom == null ? H * .42 : T + (H - T - B) / 2;
        scroller.scrollTo({top: Math.max(0, scroller.scrollTop + top - mid + er.height / 2), behavior: OL.reduced ? 'auto' : 'smooth'});
        await OL.wait(650);
      }
      bot.toEl(e, {side: opts.side || 'right', gap: opts.gap, scale: opts.scale ?? .7}); await OL.wait(480);
      if (act) act(e);
      bot.nod(); await OL.wait(440);
    }
    if (opts.back !== false) { scroller.scrollTo({top:0, behavior: OL.reduced ? 'auto' : 'smooth'}); await OL.wait(620); }
  };
})();
