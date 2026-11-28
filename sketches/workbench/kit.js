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

  OL.toast = (root, text) => {
    let e = root.querySelector(':scope > .toast');
    if (!e) { e = document.createElement('div'); e.className = 'toast'; e.setAttribute('role', 'status'); root.appendChild(e); }
    e.textContent = text; e.classList.add('on');
    clearTimeout(e._t); e._t = setTimeout(() => e.classList.remove('on'), 2800);
  };

  // the opened thing: a sheet rising from the bottom of the device
  OL.sheet = (root, html, opts = {}) => {
    const scrim = document.createElement('div'); scrim.className = 'sheet-scrim';
    const el = document.createElement('div'); el.className = 'sheet'; el.setAttribute('role', 'dialog'); el.innerHTML = html;
    root.append(scrim, el);
    requestAnimationFrame(() => requestAnimationFrame(() => { scrim.classList.add('on'); el.classList.add('on'); }));
    let closed = false;
    const close = async () => {
      if (closed) return; closed = true;
      scrim.classList.remove('on'); el.classList.remove('on');
      await OL.wait(300); scrim.remove(); el.remove();
      if (opts.onClose) opts.onClose();
    };
    scrim.addEventListener('click', close);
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
    let st = 'idle', hushT = 0;
    const cls = () => el.className = 'bot' + (st === 'idle' ? '' : ' ' + st);
    const api = {
      el,
      get pos(){ return {...pos}; },
      to(x, y, s = 1){ Object.assign(pos, {x, y, s}); el.style.transform = `translate(${x - 28}px,${y - 28}px) scale(${s})`; return OL.wait(650); },
      // stand beside el: on its right edge (default) or left edge
      toEl(target, o = {}){
        const r = OL.rel(root, target), s = o.scale ?? .7, w = root.clientWidth;
        const x = o.side === 'left' ? Math.max(r.x + 2, 24) : Math.min(r.x + r.w - 2, w - 24);
        return api.to(x, r.y + r.h / 2, s);
      },
      // rest on an anchor element (the bot's home), without travel on first call
      home(anchor, s = .8){
        if (!anchor) return OL.wait(0);
        const r = OL.rel(root, anchor);
        const first = !el.style.transform;
        if (first) el.style.transition = 'none';
        const p = api.to(r.x + r.w / 2, r.y + r.h / 2, s);
        if (first) { void el.offsetWidth; el.style.transition = ''; }
        return p;
      },
      state(s){ st = s || 'idle'; cls(); },
      nod(){ el.classList.remove('nod'); void el.offsetWidth; el.classList.add('nod'); },
      // at:'bot' = a line beside the bot, level with it; at:'bottom' = a bubble beside a bot home in the bottom right corner
      say(text, o = {}){
        clearTimeout(hushT);
        bub.textContent = text; bub.style.cssText = '';
        const w = root.clientWidth, h = root.clientHeight;
        if (o.at === 'bottom') { bub.className = 'bub at-bottom'; bub.style.right = '92px'; bub.style.bottom = '26px'; }
        else {
          bub.className = 'bub at-bot';
          const r = 28 * pos.s;
          if (pos.x < w / 2) { bub.style.left = (pos.x + r + 14) + 'px'; bub.style.right = '24px'; bub.style.textAlign = 'left'; }
          else { bub.style.right = (w - pos.x + r + 14) + 'px'; bub.style.left = '24px'; bub.style.textAlign = 'right'; }
          bub.style.top = Math.max(8, Math.min(h - 60, pos.y - 12)) + 'px';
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
      const over = flow.scrollHeight - lines.clientHeight;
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
          for (const [text, c] of segs) for (const w of text.split(' ')){
            const s = document.createElement('span'); s.className = 'w'; s.textContent = w; l.append(s);
            if (c) { s.style.setProperty('--c', `var(--${c})`); marks.push(s); }
            fit(); await W(190 + Math.random() * 130);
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
  OL.tour = async (root, bot, scroller, ids, act) => {
    for (const id of ids){
      const e = root.querySelector(`[data-id="${id}"]`); if (!e) continue;
      const sr = scroller.getBoundingClientRect(), er = e.getBoundingClientRect();
      const top = er.top - sr.top, H = scroller.clientHeight;
      if (top < 120 || top + er.height > H - 130){
        scroller.scrollTo({top: Math.max(0, scroller.scrollTop + top - H * .42 + er.height / 2), behavior: OL.reduced ? 'auto' : 'smooth'});
        await OL.wait(650);
      }
      bot.toEl(e, {side:'right', scale:.7}); await OL.wait(480);
      if (act) act(e);
      bot.nod(); await OL.wait(440);
    }
    scroller.scrollTo({top:0, behavior: OL.reduced ? 'auto' : 'smooth'}); await OL.wait(620);
  };
})();
