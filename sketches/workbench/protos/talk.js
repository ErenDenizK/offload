/* Prototype: talk — how you talk and type, and where the bot's questions and the conversation log live.
   Three answers on the same home: A a dated log behind the bot (Eren's proposal), B listening at once
   with the recent past above the live line, C hold the bot to talk while the home stays in view.
   Everything is scripted: the speech plays by itself, "örnek yaz" types for you. */
(function(){
  const {wait, esc} = OL, D = OL.data;
  const GX = 44, STALE = {};                       // bot centre x in the log's left gutter
  const SCRIPT_PROJ = [[['Dönem projesine', 'sage'], ['bugün başlasam', 'sage'], ['mı ya?']]];
  const SCRIPT_YES = [[['Koy,', 'sage'], ['olur.']]];
  const OPTS = [['koy', 'Koy'], ['yarin', 'Yarından başlat'], ['sen', 'Sen karar ver']];
  const ASK = 'Bugün 3 saat koyayım mı?';
  const LIMIT = 'Bu eskizde iki konuşma var. ↺ ile baştan.';

  // ---------- words ----------
  const norm = w => w.toLocaleLowerCase('tr').replace(/[.,?!«»"]/g, '');
  const words = segs => segs.flatMap(([t, c]) => t.split(' ').map(w => [w, c || null]));
  const plain = script => script.map(l => l.map(s => s[0]).join(' ')).join(' ');
  const PAST_SAID = {
    d1: [[['Kargoyu aldım,', 'sand'], ['faturayı da ödedim.', 'butter']]],
    d2: [[['Yarın'], ['duş alayım,', 'sky'], ['bir de'], ['masayı toplarım.', 'sand']]],
    d3: [[['Pasaportu', 'sand'], ['bir ara'], ['yenilemem lazım.', 'sand']]]
  };
  // the spans the app knows how to catch, so typed words light up like spoken ones
  const PHR = [...D.SCRIPT_DUMP, ...SCRIPT_PROJ, ...SCRIPT_YES]
    .flatMap(l => l.filter(s => s[1]).map(([t, c]) => ({w: t.split(' ').map(norm), c})));
  // typed text → lines of [word, color]; a sentence is a line
  function textLines(text){
    return text.trim().split(/(?<=[.?!])\s+/).filter(Boolean).map(s => {
      const ws = s.split(/\s+/).filter(Boolean).map(w => [w, null]), n = ws.map(x => norm(x[0]));
      for (const p of PHR) for (let i = 0; i + p.w.length <= n.length; i++)
        if (p.w.every((w, k) => n[i + k] === w)) for (let k = 0; k < p.w.length; k++) ws[i + k][1] = p.c;
      return ws;
    });
  }
  const quote = lines => lines.map(l => l.map(([w, c]) => c ? `<span class="w mk" style="--c:var(--${c})">${esc(w)}</span>` : esc(w)).join(' ')).join(' ');
  const rowOf = (i, when) => ({k: i.k, c: i.c, t: i.t, when});
  const rowHTML = r => `<div class="r">${OL.tag(r)}<span class="t">${esc(r.t)}</span><span class="m">${esc(r.when)}</span></div>`;
  const el = (tag, cls, html = '') => { const e = document.createElement(tag); e.className = cls; e.innerHTML = html; return e; };
  const TX = '<form class="tx" data-pin="tx"><input type="text" placeholder="Yaz, ben tutayım" autocomplete="off" enterkeyhint="send" aria-label="Yaz"><button class="send" type="submit" disabled>Gönder</button></form>';

  // fake history: yesterday's exchanges (no real tasks)
  const PAST = () => [
    {id: 'd1', day: 1, time: '18:05', said: PAST_SAID.d1.map(words), line: 'İkisini kapattım.',
      did: {label: '2 şeyi kapattı', rows: [{k: 'loose', c: 'sand', t: 'Kargoyu al', when: 'bitti'}, {k: 'due', c: 'butter', t: 'Faturayı öde', when: 'bitti'}]}},
    {id: 'd2', day: 1, time: '21:40', said: PAST_SAID.d2.map(words), line: 'İkisini yarına koydum.',
      did: {label: '2 şey ekledi', rows: [{k: 'now', c: 'sky', t: 'Duş', when: 'yarın'}, {k: 'now', c: 'sand', t: 'Masayı topla', when: 'yarın'}]}},
    {id: 'd3', day: 1, time: '22:15', said: PAST_SAID.d3.map(words), ask: 'Bir tarih koyayım mı?', answer: 'Acelesi yok', line: 'Tarihsiz tutuyorum.',
      did: {label: '1 şey ekledi', rows: [{k: 'loose', c: 'sand', t: 'Pasaport yenile', when: 'acelesi yok'}]}}
  ];

  // things: the kit's fake week, with Dönem projesi not yet planned (it waits on its Friday)
  function items(load){
    const its = D.items(load);
    let p = its.find(i => i.id === 'p17');
    if (!p) { p = D.items('packed').find(i => i.id === 'p17'); its.push(p); }
    Object.assign(p, {plan: null, parts: [], m: 'Cuma teslim · 14 saat kaldı'});
    return its;
  }

  // ---------- the lyric: live words, newest bright and large, older smaller and faded ----------
  function Lyric(host){
    host.classList.add('ly'); host.innerHTML = '<div class="fl"></div>';
    const fl = host.firstChild; let said = [];
    // offsetHeight, not scrollHeight: the words' entry motion must not count as overflow
    const fit = () => { const over = fl.offsetHeight - host.clientHeight; fl.style.transform = over > 0 ? `translateY(${-over}px)` : ''; host.classList.toggle('shift', over > 0); };
    const age = () => { const ls = [...fl.children]; ls.forEach((l, n) => { const k = ls.length - 1 - n; l.classList.toggle('cur', !k); l.style.opacity = k ? ([1, .72, .5, .36][k] ?? .26) : ''; }); };
    const word = (w, c) => { const s = el('span', 'w'); s.textContent = w; if (c) s.style.setProperty('--c', `var(--${c})`); return s; };
    return {
      host, get said(){ return said.filter(l => l.length); },
      // a script is lines of [[text, color?], …]; ctl.rush plays the rest at once, ctl.stop ends it
      async speak(script, ctl, onMark){
        host.classList.remove('typed');
        for (const segs of script){
          if (ctl.stop) return;
          const l = el('div', 'line'); fl.append(l); age();
          const line = []; said.push(line); const marks = [];
          for (const [w, c] of words(segs)){
            if (ctl.stop) return;
            const s = word(w, c); l.append(s); line.push([w, c]); if (c) marks.push(s); fit();
            if (!ctl.rush) await wait(190 + Math.random() * 130);
          }
          // understanding arrives a beat after the words
          if (!ctl.rush) await wait(260);
          marks.forEach(s => s.classList.add('mk')); if (marks.length && onMark) onMark();
          if (!ctl.rush) await wait(380);
        }
      },
      // typing mirror: the same typography; caught spans light up after a pause
      show(text, marks){
        host.classList.add('typed');
        said = textLines(text); fl.innerHTML = '';
        const lit = [];
        said.forEach(line => { const l = el('div', 'line'); line.forEach(([w, c]) => { const s = word(w, c); l.append(s); if (c && marks) lit.push(s); }); fl.append(l); });
        age(); fit();
        if (lit.length) requestAnimationFrame(() => lit.forEach(s => s.classList.add('mk')));
      },
      text(){ return said.map(l => l.map(x => x[0]).join(' ')).join(' ').trim(); },
      dim(on){ host.classList.toggle('dim', on); }
    };
  }

  // replace a block with another, animating the height between them
  async function swap(old, neu){
    const h0 = old.offsetHeight;
    old.style.transition = 'opacity .2s'; old.style.opacity = 0; await wait(200);
    old.replaceWith(neu);
    const h1 = neu.offsetHeight;
    Object.assign(neu.style, {height: h0 + 'px', overflow: 'hidden', opacity: 0});
    void neu.offsetWidth;
    Object.assign(neu.style, {transition: 'height .35s var(--ease), opacity .3s .08s', height: h1 + 'px', opacity: 1});
    await wait(370);
    Object.assign(neu.style, {height: '', overflow: '', transition: ''});
  }

  // ---------- shared core: the home, the bot, the log, the exchange, landing and undo ----------
  function core(root, load, G){
    root.innerHTML = '<div class="tk"><div class="home"></div></div>';
    const W = root.firstChild, home = W.firstChild;
    const bot = OL.bot(W); bot.el.dataset.pin = 'bot';
    const S = {load, items: items(load), log: PAST(), step: 0, eid: 0, busy: false, arriving: new Set(), pad: 0};
    const check = g => { if (g !== G.gen) throw STALE; };
    const find = id => S.items.find(i => i.id === id);
    const sc = () => home.querySelector('.scroll');
    const anchor = () => home.querySelector('.bot-home');

    // home (static: this prototype is about talking, not touching)
    const dayOf = i => i.plan ?? i.due ?? 9;
    const on = d => S.items.filter(i => dayOf(i) === d);
    const kind = i => i.h ? 'row' : (i.k === 'due' || i.parts.length || i.subs.length || i.desc) ? 'card' : 'pill';
    const cls = i => S.arriving.has(i.id) ? ' arriving' : '';
    const mk = i => `<span class="mark">${OL.tag(i)}</span>`;
    const meta = i => i.m ? `<span class="m">${esc(i.m)}</span>` : '';
    function clashAt(){
      const hs = D.shape(0, S.load).map(e => e.h).concat(on(0).filter(i => i.h).map(i => i.h));
      return hs.find((h, n) => hs.indexOf(h) !== n) || '';
    }
    function overview(){
      const t = on(0).length, h = S.items.length - t, clash = clashAt();
      let sub = h ? `${OL.cap(OL.num(h))} şey daha bende.` : 'Başka bir şey tutmuyorum.';
      if (clash) sub += ` ${clash}'de iki şey çakışıyor.`;
      return `<header class="over pad" style="--oh:${t > 5 ? 30 : 40}%"><p class="date">Cumartesi, 28 Kasım</p><h1>${t ? `Bugün ${OL.num(t)} şey sende.` : 'Bugün sende bir şey yok.'}</h1><p class="sub">${sub}</p></header>`;
    }
    const shapeRow = (e, clash) => `<div class="it row shape${e.h === clash ? ' clash' : ''}"><span class="mark">${OL.tag({k: 'fixed', c: e.c})}</span><span class="body"><span class="h">${e.h}</span><span class="t">${esc(e.t)}</span><span class="m">${e.end}</span></span></div>`;
    const row = (i, clash, mini) => `<div class="it row${mini ? ' mini' : ''}${i.h && i.h === clash ? ' clash' : ''}${cls(i)}" data-id="${i.id}">${mk(i)}<span class="body">${i.h ? `<span class="h">${i.h}</span>` : ''}<span class="t">${esc(i.t)}</span>${meta(i)}</span></div>`;
    const card = i => `<div class="it card${cls(i)}" data-id="${i.id}">${mk(i)}<span class="body"><span class="t">${esc(i.t)}</span>${meta(i)}</span></div>`;
    const pill = i => `<div class="it pill${cls(i)}" data-id="${i.id}">${mk(i)}<span class="body"><span class="t">${esc(i.t)}</span>${meta(i)}</span></div>`;
    function today(){
      const its = on(0), clash = clashAt();
      const timed = its.filter(i => kind(i) === 'row').map(i => ({h: i.h, html: row(i, clash)}))
        .concat(D.shape(0, S.load).map(e => ({h: e.h, html: shapeRow(e, clash)})))
        .sort((a, b) => a.h.localeCompare(b.h)).map(x => x.html).join('');
      const pills = its.filter(i => kind(i) === 'pill');
      const body = timed + its.filter(i => kind(i) === 'card').map(card).join('') + (pills.length ? `<div class="pills">${pills.map(pill).join('')}</div>` : '');
      return `<section class="sec pad">${body || '<p class="lab">Bugün için bir şey yok.</p>'}</section>`;
    }
    function later(){
      return [1, 2, 3, 4, 5, 6, 9].map(d => {
        const its = on(d).sort((a, b) => (a.h || '99').localeCompare(b.h || '99'));
        return its.length ? `<section class="sec pad later"><p class="lab">${OL.DAY[d]}</p>${its.map(i => row(i, '', true)).join('')}</section>` : '';
      }).join('');
    }
    function render(keep){
      const top = keep && sc() ? sc().scrollTop : 0;
      home.innerHTML = `<div class="scroll floatfade"${S.pad ? ` style="padding-bottom:${S.pad}px"` : ''}>${overview()}${today()}${later()}<p class="end">Hepsi bu.</p></div><nav class="nav pad"><div class="bot-home"><i class="ring"></i></div></nav>`;
      if (keep) sc().scrollTop = top;
    }

    // the bot in a log: it stands in the left gutter beside an element and follows it when the log scrolls
    let fol = null, travel = 0;
    const go = (x, y, s) => { travel = Date.now() + 650; return bot.to(x, y, s); };
    function place(instant){
      if (!fol || !fol.el.isConnected) return;
      const r = OL.rel(W, fol.el); let y = r.y + fol.off;
      if (fol.sc){ const b = OL.rel(W, fol.sc); y = Math.max(b.y + 24, Math.min(b.y + b.h - 24, y)); }
      if (!instant || Date.now() < travel) return bot.to(GX, y, .8);
      bot.el.style.transition = 'none'; bot.to(GX, y, .8); void bot.el.offsetWidth; bot.el.style.transition = '';
    }
    const follow = (e, scroller, off = 14) => { fol = {el: e, sc: scroller, off}; travel = Date.now() + 650; return place(false); };
    const unfollow = () => { fol = null; };

    // the log, grouped by day, newest at the bottom; undo only on the bot's latest action
    const latestUndo = () => [...S.log].reverse().find(e => e.undo && !e.undone);
    function entHTML(e, latest){
      const ask = e.ask ? `<p class="bl ask">${esc(e.ask)}</p><p class="reply"><span>Sen</span>${esc(e.answer)}</p>` : '';
      const did = e.did ? `<div class="did"><p class="lab">${e.did.label}</p><div class="rr">${e.did.rows.map(rowHTML).join('')}</div></div>` : '';
      const tail = e.undone ? '<p class="undone">Geri aldın.</p>' : latest ? '<button class="undo" type="button" data-undo data-pin="undo">Geri al</button>' : '';
      return `<article class="ent${e.undone ? ' was' : ''}" data-pin="entry"><span class="tm">${e.time}</span><p class="q">${quote(e.said)}</p>${ask}<p class="bl">${esc(e.line)}</p>${did}${tail}</article>`;
    }
    function logHTML(){
      let out = '', day = null; const latest = latestUndo();
      for (const e of S.log){
        if (e.day !== day){ day = e.day; out += `<h3 class="dh" data-d="${day}" data-pin="day">${day ? 'Dün' : 'Bugün'}</h3>`; }
        out += entHTML(e, e === latest);
      }
      return out;
    }
    // a new live exchange at the bottom of a log (the day header goes to hdr, the list that holds the past)
    function liveEnt(list, hdr = list){
      let h = null;
      if (!S.log.some(e => e.day === 0) && !hdr.querySelector('.dh[data-d="0"]')) { h = el('h3', 'dh', 'Bugün'); h.dataset.d = 0; h.dataset.pin = 'day'; hdr.append(h); }
      const time = '14:' + (20 + S.step * 4);
      const a = el('article', 'ent live', `<span class="tm">${time}</span><div class="lyh"></div><div class="rest"></div>`);
      a.dataset.pin = 'live'; list.append(a);
      return {a, h, time, ly: Lyric(a.querySelector('.lyh')), rest: a.querySelector('.rest')};
    }
    const discard = L => { if (!L) return; L.a.remove(); if (L.h) L.h.remove(); };
    const script = () => S.step === 0 ? D.SCRIPT_DUMP : SCRIPT_PROJ;
    const sample = asking => asking ? 'Koy' : plain(script());

    // after the words: calm thinking, then the bot's short sentence and what it understood.
    // H = {g, beside(el, off), toBottom(), asking(on), orSay}. Returns what to do at home.
    async function answer(L, H){
      const g = H.g, step = S.step;
      L.ly.dim(true); bot.state('think'); await wait(step ? 1400 : 1700); check(g); bot.state('idle');
      const said = L.ly.said.length ? L.ly.said : [[['…', null]]];
      const e = {id: 'e' + (++S.eid), day: 0, time: L.time, said, line: '', ask: '', answer: '', did: null, undo: null, undone: false};
      await swap(L.ly.host, el('p', 'q', quote(said))); check(g);
      L.a.style.minHeight = '0px'; L.a.classList.add('settled');
      let apply;
      if (step === 0){
        const fresh = D.dump();
        e.line = "Tamam, beşi de bende. Sticker'a acele koymadım.";
        e.did = {label: '5 şey ekledi', rows: fresh.map(i => rowOf(i, D.WHEN[i.id]))};
        e.undo = {kind: 'add', ids: fresh.map(i => i.id)};
        apply = {add: fresh, say: 'Hepsi yerinde.'};
      } else {
        // a choice question: big options, answer by tap or voice
        const ask = el('p', 'bl ask big', `${esc(ASK)}<small>Cumaya 14 saat kaldı.</small>`);
        L.rest.append(ask); H.beside(ask, 14); bot.nod(); H.toBottom();
        await wait(380); check(g);
        const box = L.box = el('div', 'askbox', `<div class="opts" data-pin="opts">${OPTS.map(([k, t]) => `<button class="opt" type="button" data-opt="${k}">${t}</button>`).join('')}</div><p class="oh">${H.orSay}</p>`);
        L.rest.append(box); L.toBottom = H.toBottom; H.asking(true); H.toBottom();
        const pick = await new Promise(res => {
          L.choose = k => { L.choose = null; res(k); };
          box.addEventListener('click', ev => { const b = ev.target.closest('[data-opt]'); if (b && L.choose) L.choose(b.dataset.opt); });
        });
        check(g);
        box.querySelector(`[data-opt="${pick}"]`).classList.add('picked');
        box.querySelectorAll('.opt:not(.picked)').forEach(b => b.classList.add('off'));
        await wait(320); check(g);
        H.asking(false); ask.classList.remove('big');
        const label = OPTS.find(o => o[0] === pick)[1];
        await swap(box, el('p', 'reply', `<span>Sen</span>${esc(label)}`)); check(g);
        const p = find('p17'), before = {plan: p.plan, m: p.m}, clash = !!clashAt();
        const plan = pick === 'koy' ? 0 : pick === 'yarin' ? 1 : clash ? 1 : 0;
        e.line = pick === 'koy' ? 'Bugüne 3 saat koydum. Cumaya 11 saat kalıyor.'
          : pick === 'yarin' ? 'Yarına 3 saat koydum. Bugüne dokunmadım.'
          : clash ? "Bugün 17:00'de çakışma var. Yarına 3 saat koydum." : 'Bugün boşsun, 3 saat koydum.';
        const to = {plan, m: `Cuma teslim · ${plan ? 'yarın' : 'bugün'} 3 saat`};
        e.ask = ASK; e.answer = label;
        e.did = {label: '1 şeyi taşıdı', rows: [rowOf(p, plan ? 'yarın 3 saat' : 'bugün 3 saat')]};
        e.undo = {kind: 'move', id: 'p17', before};
        apply = {move: {id: 'p17', to}, say: plan ? 'Yarına koydum.' : 'Bugüne koydum.'};
      }
      const bl = el('p', 'bl', esc(e.line)); L.rest.append(bl); H.beside(bl, 11); bot.nod(); H.toBottom();
      await wait(420); check(g);
      const d = el('div', 'did', `<p class="lab">${e.did.label}</p><div class="rr"></div>`); L.rest.append(d);
      for (const r of e.did.rows){ d.lastChild.insertAdjacentHTML('beforeend', rowHTML(r)); H.toBottom(); await wait(140); check(g); }
      S.log.push(e); S.step++;
      return apply;
    }
    async function voiceAnswer(L){
      if (!L || !L.choose || L.voicing) return; const g = G.gen; L.voicing = true;
      const host = el('div', 'va'); L.box.append(host);
      bot.state('listen'); L.toBottom();
      const keep = setInterval(L.toBottom, 250);
      await Lyric(host).speak(SCRIPT_YES, {}, () => bot.nod()); clearInterval(keep); if (g !== G.gen) return;
      await wait(300); if (L.choose) L.choose('koy');
    }
    function typedAnswer(L, v){
      const n = norm(v.trim()).split(' ')[0];
      const o = OPTS.find(([, t]) => norm(t).split(' ')[0] === n);
      if (!o || !L || !L.choose) { OL.toast(W, 'Seçeneklerden birini yaz ya da dokun.'); return false; }
      L.choose(o[0]); return true;
    }

    // the tour: the bot visits each change, keeping it inside the visible band
    async function tour(ids, act, band, stay){
      const s0 = sc();
      for (const id of ids){
        const e = home.querySelector(`[data-id="${id}"]`); if (!e) continue;
        const s = OL.rel(W, s0), r = OL.rel(W, e);
        const vt = Math.max(s.y, band ? band.top : 0) + 24, vb = Math.min(s.y + s.h - 96, band ? band.bottom : 1e9) - 16;
        if (r.y < vt || r.y + r.h > vb){
          s0.scrollTo({top: Math.max(0, s0.scrollTop + r.y + r.h / 2 - (vt + vb) / 2), behavior: OL.reduced ? 'auto' : 'smooth'});
          await wait(650);
        }
        go(0, 0); bot.toEl(e, {side: 'right', scale: .7}); await wait(480);
        if (act) act(e);
        bot.nod(); await wait(440);
      }
      if (!stay && s0.scrollTop > 0){ s0.scrollTo({top: 0, behavior: OL.reduced ? 'auto' : 'smooth'}); await wait(620); }
    }
    async function arrive(ids, band, g){
      ids.forEach(id => S.arriving.add(id)); render(true);
      await tour(ids, e => { e.classList.remove('arriving'); e.classList.add('landed'); }, band); check(g);
      S.arriving.clear(); render(true);
    }
    // a thing changes place: the bot visits where it was, then where it went (P7)
    async function relocate(id, to, band, g){
      await tour([id], e => e.classList.add('going'), band, true); check(g);
      await wait(260); check(g);
      Object.assign(find(id), to); await arrive([id], band, g);
    }
    async function land(apply, band, pad = 0){
      const g = G.gen; S.busy = true; S.pad = pad; unfollow();
      try {
        if (apply.add){ S.items.push(...apply.add); await arrive(apply.add.map(i => i.id), band, g); }
        else await relocate(apply.move.id, apply.move.to, band, g);
        S.pad = 0; render(true);
        await bot.home(anchor()); check(g);
        S.busy = false; bot.say(apply.say, {at: 'bottom', ms: 2600});
      } catch (x) { if (x !== STALE) throw x; }
    }
    async function undo(band, pad = 0){
      const e = latestUndo(); if (!e || S.busy) return;
      const g = G.gen; S.busy = true; S.pad = pad; e.undone = true; unfollow();
      try {
        if (e.undo.kind === 'add'){
          render(true);
          await tour(e.undo.ids, x => x.classList.add('going'), band); check(g);
          S.items = S.items.filter(i => !e.undo.ids.includes(i.id));
        } else await relocate(e.undo.id, e.undo.before, band, g);
        S.pad = 0; render(true);
        await bot.home(anchor()); check(g);
        S.busy = false; bot.say(e.undo.kind === 'add' ? 'Geri aldım. Beşini de çıkardım.' : 'Geri aldım, eski yerinde.', {at: 'bottom', ms: 2600});
      } catch (x) { if (x !== STALE) throw x; }
    }

    // a text field that mirrors into a live entry; o = {live, start, asking, send}
    function typer(form, demo, o){
      const inp = form.querySelector('input'), send = form.querySelector('.send');
      let mt = 0, dt = 0;
      const sync = () => {
        const v = inp.value; send.disabled = !v.trim();
        if (o.asking()) return;
        const L = o.live() || (v.trim() ? o.start() : null); if (!L) return;
        L.ly.show(v, false); clearTimeout(mt);
        mt = setTimeout(() => { if (inp.value === v && v.trim() && o.live() === L) L.ly.show(v, true); }, 600);
      };
      inp.addEventListener('input', e => { if (e.isTrusted) clearInterval(dt); sync(); });
      form.addEventListener('submit', e => { e.preventDefault(); clearInterval(dt); const v = inp.value.trim(); if (v) o.send(v); });
      demo.addEventListener('click', () => {
        clearInterval(dt); const text = sample(o.asking()); let n = 0; inp.value = ''; sync();
        dt = setInterval(() => { if (!inp.isConnected) return clearInterval(dt); inp.value = text.slice(0, ++n); sync(); if (n >= text.length) clearInterval(dt); }, 22);
      });
      const api = {
        inp,
        clear(){ clearInterval(dt); clearTimeout(mt); inp.value = ''; send.disabled = true; },
        set(v){ inp.value = v; send.disabled = !v.trim(); },
        focus(){ if (matchMedia('(hover:hover)').matches) inp.focus({preventScroll: true}); }
      };
      return api;
    }

    render(); bot.home(anchor());
    return {W, home, bot, S, check, render, sc, anchor, go, follow, unfollow, place, logHTML, liveEnt, discard, script,
      answer, voiceAnswer, typedAnswer, land, undo, latestUndo, typer};
  }

  // ---------- A: Günlük — tap the bot, a dated log opens; Klavye and a large Konuş at the bottom ----------
  function setupA(C, G){
    const {W, bot, S} = C, q = s => W.querySelector(s);
    W.insertAdjacentHTML('beforeend', `<section class="sf" aria-label="Konuşma">
      <header class="sf-top"><p class="lab">Son konuşmalar</p><button class="close" type="button" data-pin="close">Kapat</button></header>
      <div class="sf-log"><div class="log"></div></div>
      <div class="sf-bar"><button class="demo" type="button">örnek yaz</button>
        <div class="kb" data-pin="kb"><button class="kb-b" type="button">Klavye</button>${TX}</div>
        <button class="talk" type="button" data-pin="talk"><span class="tl"><b>Konuş</b><small>dinlemeye hazırım</small></span><span class="dock"></span></button>
      </div></section>`);
    const sf = q('.sf'), lg = q('.sf-log'), list = q('.sf-log .log'), talk = q('.talk'), dock = q('.dock');
    const U = {open: false, ph: 'idle', mode: 'talk', L: null, ctl: null};
    const setPh = p => { U.ph = p; sf.dataset.ph = p; };
    const label = (b, s) => { talk.querySelector('b').textContent = b; talk.querySelector('small').textContent = s; };
    const toDock = () => { C.unfollow(); const r = OL.rel(W, dock); return C.go(r.x + r.w / 2, r.y + r.h / 2, .72); };
    const bottom = smooth => lg.scrollTo({top: lg.scrollHeight, behavior: smooth && !OL.reduced ? 'smooth' : 'auto'});
    const origin = () => { const r = OL.rel(W, C.anchor()); sf.style.setProperty('--ox', r.x + r.w / 2 + 'px'); sf.style.setProperty('--oy', r.y + r.h / 2 + 'px'); };
    // the live entry takes the top of the log while it listens; the past waits above
    const stretch = L => { L.a.style.minHeight = (lg.clientHeight - 48) + 'px'; L.ly.host.style.setProperty('--lyh', (lg.clientHeight - 110) + 'px'); };
    const H = g => ({g, beside: (e, off) => C.follow(e, lg, off), toBottom: () => bottom(true), orSay: 'ya da söyle',
      asking: on => { sf.classList.toggle('asking', on); if (on) { setPh('ask'); label('Söyle', 'ya da bir seçeneğe dokun'); talk.classList.add('on'); } else talk.classList.remove('on'); }});
    lg.addEventListener('scroll', () => C.place(true));

    function setMode(m){
      U.mode = m; sf.classList.toggle('typing', m === 'type');
      setTimeout(() => { if (U.open && !U.L) toDock(); }, 360);
    }
    async function open(){
      if (U.open || S.busy) return;
      U.open = true; origin(); list.innerHTML = C.logHTML(); setMode('talk'); setPh('idle'); label('Konuş', 'dinlemeye hazırım');
      bot.hush(); sf.classList.add('on'); bottom(false);
      await wait(80); if (U.open && !U.L) toDock();
    }
    async function close(){
      if (!U.open) return;
      U.open = false; C.unfollow(); bot.hush(); bot.state('idle');
      if (U.L && U.ph === 'idle') { C.discard(U.L); U.L = null; }
      tx.clear(); origin();
      const p = bot.home(C.anchor()); await wait(140);
      sf.classList.remove('on', 'asking'); sf.classList.remove('typing'); U.mode = 'talk';
      await p;
    }
    async function startTalk(){
      if (S.step >= 2){ bot.nod(); return OL.toast(W, LIMIT); }
      const g = G.gen; setPh('listen'); label('Dinliyorum', 'bitirmek için dokun'); talk.classList.add('on');
      const L = U.L || (U.L = C.liveEnt(list));
      stretch(L); bottom(false); bot.state('listen'); C.follow(L.ly.host, lg, 14);
      await wait(650); if (g !== G.gen || U.ph !== 'listen') return;
      const ctl = U.ctl = {};
      await L.ly.speak(C.script(), ctl, () => bot.nod());
      if (g !== G.gen || ctl.stop) return;
      U.ctl = null;
      if (!ctl.rush) await wait(700);                 // a short silence ends it
      if (g !== G.gen || U.ph !== 'listen') return;
      process();
    }
    async function process(){
      const g = G.gen; setPh('think'); talk.classList.remove('on'); label('Konuş', 'düşünüyorum');
      try {
        const apply = await C.answer(U.L, H(g)); C.check(g);
        U.L = null; setPh('done'); label('Konuş', 'yerlerine koyuyorum');
        await wait(2200); C.check(g);
        await close(); C.check(g);
        setPh('idle'); C.land(apply);
      } catch (x) { if (x !== STALE) throw x; }
    }
    function onTalk(){
      if (!U.open) return open();
      if (U.ph === 'idle'){
        if (U.mode === 'type'){ setMode('talk'); if (U.L && !U.L.ly.said.length) { C.discard(U.L); U.L = null; } tx.clear(); }
        return startTalk();
      }
      if (U.ph === 'listen'){ if (U.ctl) U.ctl.rush = true; return; }
      if (U.ph === 'ask') return C.voiceAnswer(U.L);
      bot.nod();
    }
    const tx = C.typer(q('.kb .tx'), q('.sf-bar .demo'), {
      live: () => U.L,
      start: () => {
        if (S.step >= 2 || U.ph !== 'idle') return null;
        const L = U.L = C.liveEnt(list); stretch(L); bottom(false); C.follow(L.ly.host, lg, 14); return L;
      },
      asking: () => U.ph === 'ask',
      send: v => {
        if (U.ph === 'ask'){ if (C.typedAnswer(U.L, v)) tx.clear(); return; }
        if (S.step >= 2) return OL.toast(W, LIMIT);
        if (U.ph !== 'idle' || !U.L) return;
        U.L.ly.show(v, true); tx.clear(); setPh('think'); setTimeout(() => process(), 450);
      }
    });

    bot.el.addEventListener('click', onTalk);
    talk.addEventListener('click', onTalk);
    q('.kb-b').addEventListener('click', () => {
      if (!U.open) return;
      if (U.ph === 'listen'){
        // keep what was said: it moves into the field
        if (U.ctl) U.ctl.stop = true; U.ctl = null;
        setPh('idle'); talk.classList.remove('on'); label('Konuş', 'dinlemeye hazırım'); bot.state('idle');
        tx.set(U.L ? U.L.ly.text() : '');
      } else if (U.ph !== 'idle' && U.ph !== 'ask') return;
      setMode('type'); tx.focus();
    });
    q('.close').addEventListener('click', () => { if (U.ph === 'idle') close(); });
    list.addEventListener('click', async e => {
      if (!e.target.closest('[data-undo]') || U.ph !== 'idle') return;
      const g = G.gen; await close(); if (g === G.gen) C.undo();
    });
    G.onResize = () => { if (U.open) { if (U.L) C.place(true); else toDock(); } else if (!S.busy) bot.home(C.anchor()); };
  }

  // ---------- B: Hemen dinle — one tap and it listens; the recent past continues above the live line ----------
  function setupB(C, G){
    const {W, bot, S} = C, q = s => W.querySelector(s), TOP = 120;
    W.insertAdjacentHTML('beforeend', `<section class="st" aria-label="Dinleme">
      <div class="st-scroll"><div class="log past" data-pin="past"></div><div class="livebox"><div class="log now"></div></div></div>
      <div class="st-foot"><button class="key" type="button" data-pin="key">Klavye</button><p class="hint"></p>${TX}
        <button class="demo dy" type="button">örnek yaz</button><button class="demo ds" type="button">örnek söyle</button></div></section>`);
    const st = q('.st'), sc = q('.st-scroll'), past = q('.past'), now = q('.now'), box = q('.livebox'), key = q('.key'), hintEl = q('.st-foot .hint');
    const U = {ph: 'closed', mode: 'talk', L: null, ctl: null, speaking: null, spoken: false, waiting: false, pre: 0};
    const hint = t => { hintEl.textContent = t; };
    const atBottom = () => sc.scrollHeight - sc.scrollTop - sc.clientHeight < 8;
    const fit = () => {
      box.style.minHeight = (sc.clientHeight - TOP) + 'px'; past.style.paddingTop = TOP + 'px';
      if (U.L) U.L.ly.host.style.setProperty('--lyh', (sc.clientHeight - TOP - 120) + 'px');
    };
    const H = g => ({g, beside: (e, off) => C.follow(e, sc, off), toBottom: () => sc.scrollTo({top: sc.scrollHeight, behavior: OL.reduced ? 'auto' : 'smooth'}), orSay: 'ya da söyle',
      asking: on => { st.classList.toggle('asking', on); if (on) { U.ph = 'ask'; bot.state('listen'); hint(''); } }});
    sc.addEventListener('scroll', () => { C.place(true); if (U.waiting && atBottom()) trySpeak(G.gen); });

    function setMode(m){
      U.mode = m; st.classList.toggle('typing', m === 'type'); key.textContent = m === 'type' ? 'Ses' : 'Klavye';
      bot.state(m === 'type' ? 'idle' : U.ph === 'listen' || U.ph === 'ask' ? 'listen' : 'idle');
      if (m === 'type') tx.focus(); else tx.clear();
    }
    async function open(){
      if (U.ph !== 'closed' || S.busy) return;
      U.ph = 'listen'; U.spoken = false; U.ctl = null; U.waiting = false;
      past.innerHTML = C.logHTML(); now.innerHTML = '';
      bot.hush(); st.classList.add('on');
      U.L = C.liveEnt(now, past); fit(); sc.scrollTop = sc.scrollHeight;
      bot.state('listen'); C.follow(U.L.ly.host, sc, 14);
      setMode('talk');
      hint(S.step >= 2 ? LIMIT : 'Dinliyorum. Bitince bana dokun.');
      if (S.step < 2) preroll();
    }
    function preroll(){ clearTimeout(U.pre); const g = G.gen; U.pre = setTimeout(() => trySpeak(g), 1500); }
    async function trySpeak(g){
      if (g !== G.gen || U.ph !== 'listen' || U.mode !== 'talk' || U.ctl || U.spoken) return;
      if (!atBottom()) { U.waiting = true; return; }        // reading the past: the words wait
      U.waiting = false; st.classList.add('speaking');
      const ctl = U.ctl = {};
      U.speaking = U.L.ly.speak(C.script(), ctl, () => bot.nod());
      await U.speaking; if (g !== G.gen) return;
      st.classList.remove('speaking');
      if (ctl.stop) return;
      U.spoken = true; U.ctl = null;
    }
    async function finish(){
      if (U.ph !== 'listen') return;
      U.ph = 'finishing'; clearTimeout(U.pre); U.waiting = false;
      const g = G.gen;
      if (U.ctl){ U.ctl.rush = true; await U.speaking; if (g !== G.gen) return; }
      if (U.L && U.L.ly.said.length) return process();
      close();                                          // nothing said: just leave
    }
    async function process(){
      const g = G.gen; U.ph = 'think'; hint(''); if (U.mode === 'type') setMode('talk');
      try {
        const apply = await C.answer(U.L, H(g)); C.check(g);
        U.ph = 'done'; await wait(2200); C.check(g);
        await close(); C.check(g); C.land(apply);
      } catch (x) { if (x !== STALE) throw x; }
    }
    async function close(){
      U.ph = 'closing'; clearTimeout(U.pre); U.waiting = false; C.unfollow(); bot.state('idle'); tx.clear();
      const p = bot.home(C.anchor()); await wait(120);
      st.classList.remove('on', 'typing', 'asking', 'speaking'); key.textContent = 'Klavye'; U.mode = 'talk';
      await p; U.ph = 'closed'; U.L = null;
    }
    function onBot(){
      if (U.ph === 'closed') return open();
      if (U.mode === 'type' && (U.ph === 'listen' || U.ph === 'ask')) return toTalk();
      if (U.ph === 'listen') return finish();
      bot.nod();
    }
    function toType(){
      if (U.ctl){ U.ctl.stop = true; U.ctl = null; U.spoken = true; st.classList.remove('speaking'); }   // what was said stays
      clearTimeout(U.pre); U.waiting = false;
      setMode('type'); if (U.ph === 'listen') tx.set(U.L.ly.text());
    }
    function toTalk(){ setMode('talk'); if (U.ph === 'listen' && !U.spoken && S.step < 2) preroll(); }
    const tx = C.typer(q('.st-foot .tx'), q('.dy'), {
      live: () => U.L, start: () => null, asking: () => U.ph === 'ask',
      send: v => {
        if (U.ph === 'ask'){ if (C.typedAnswer(U.L, v)) tx.clear(); return; }
        if (U.ph !== 'listen') return;
        if (S.step >= 2) return OL.toast(W, LIMIT);
        U.L.ly.show(v, true); U.ph = 'finishing'; setTimeout(() => process(), 450);
      }
    });

    bot.el.addEventListener('click', onBot);
    key.addEventListener('click', () => {
      if (U.ph !== 'listen' && U.ph !== 'ask') return;
      if (U.mode === 'talk') toType(); else toTalk();
    });
    q('.ds').addEventListener('click', () => { if (U.ph === 'ask') C.voiceAnswer(U.L); });
    past.addEventListener('click', async e => {
      if (!e.target.closest('[data-undo]') || U.ph !== 'listen' || U.ctl) return;
      const g = G.gen; await close(); if (g === G.gen) C.undo();
    });
    G.onResize = () => { if (U.ph !== 'closed') { fit(); C.place(true); } else if (!S.busy) bot.home(C.anchor()); };
  }

  // ---------- C: Bas konuş — hold the bot to talk; a compact panel grows from it; tap it to type ----------
  function setupC(C, G){
    const {W, bot, S} = C, q = s => W.querySelector(s);
    W.classList.add('vc');
    W.insertAdjacentHTML('beforeend', `<section class="cp" data-pin="panel"><header class="cp-head"><p class="cp-hint"></p><button class="demo" type="button">örnek yaz</button></header>
      <div class="cp-log"><div class="log"></div></div>${TX}</section>`);
    const cp = q('.cp'), lg = q('.cp-log'), list = q('.cp-log .log'), hintEl = q('.cp-hint');
    const U = {ph: 'idle', L: null, ctl: null, released: false, spoke: false};
    const P = {down: false};
    const HOLD = 'Bırakınca işlerim. Kaydırırsan iptal.';
    const hint = t => { hintEl.textContent = t; cp.classList.toggle('nohint', !t); };
    const bottom = smooth => lg.scrollTo({top: lg.scrollHeight, behavior: smooth && !OL.reduced ? 'smooth' : 'auto'});
    const setMode = m => cp.classList.toggle('talkm', m === 'talk');
    const H = g => ({g, beside: () => {}, toBottom: () => bottom(true), orSay: 'ya da botu basılı tut, söyle',
      asking: on => { if (on) { U.ph = 'ask'; hint('Seç ya da söyle.'); } else hint(''); }});
    bot.el.style.touchAction = 'none';
    bot.el.setAttribute('aria-label', 'Asistan: basılı tut, konuş; dokun, yaz');

    async function closePanel(){
      cp.classList.remove('on'); W.classList.remove('listening');
      if (U.L && U.ph === 'log') C.discard(U.L);
      U.L = null; tx.clear(); U.ph = 'idle'; await wait(330);
    }
    function openLog(){
      setMode('log'); list.innerHTML = C.logHTML(); hint(''); U.ph = 'log';
      cp.classList.add('on'); bottom(false); tx.focus();
    }
    function holdStart(){
      if (U.ph === 'ask'){                              // the voice answer to a question
        W.classList.add('listening'); C.voiceAnswer(U.L).then(() => W.classList.remove('listening'));
        return;
      }
      if (U.L) { C.discard(U.L); U.L = null; }
      U.ph = 'listen'; U.released = false; U.spoke = false; W.classList.add('listening');
      setMode('talk'); cp.classList.add('on'); bot.home(C.anchor(), .9);
      if (S.step >= 2){ hint(LIMIT); return; }
      hint(HOLD); bot.state('listen');
      const L = U.L = C.liveEnt(list); L.ly.host.style.setProperty('--lyh', '180px'); bottom(false);
      const ctl = U.ctl = {}, g = G.gen;
      L.ly.speak(C.script(), ctl, () => bot.nod()).then(() => { if (g !== G.gen || ctl.stop) return; U.spoke = true; go(); });
    }
    function release(){
      if (U.ph !== 'listen') return;
      U.released = true; W.classList.remove('listening'); bot.home(C.anchor(), .8);
      if (!U.L) { closePanel(); return; }               // nothing to say in this sketch
      go();
    }
    function cancelHold(){
      if (U.ph !== 'listen') { W.classList.remove('listening', 'armed'); return; }
      if (U.ctl) U.ctl.stop = true;
      W.classList.remove('listening', 'armed'); bot.state('idle'); bot.home(C.anchor(), .8);
      const L = U.L; if (L) { L.a.classList.add('leaving'); }
      cp.classList.remove('on'); U.ph = 'idle';
      setTimeout(() => { if (L) C.discard(L); }, 330); U.L = null;
      OL.toast(W, 'Vazgeçtin. Bir şey kaydetmedim.');
    }
    function go(){ if (U.released && U.spoke && U.ph === 'listen') process(); }
    async function process(){
      const g = G.gen; U.ph = 'think'; hint('');
      try {
        const apply = await C.answer(U.L, H(g)); C.check(g);
        U.L = null; U.ph = 'done'; hint('Yerlerine koyuyorum.');
        await wait(1100); C.check(g);
        const top = OL.rel(W, cp).y;
        await C.land(apply, {top: 0, bottom: top - 8}, W.clientHeight - top + 40); C.check(g);
        await wait(1200); C.check(g);
        await closePanel(); hint('');
      } catch (x) { if (x !== STALE) throw x; }
    }
    function tap(){
      if (S.busy) return bot.nod();
      if (U.ph === 'idle') return openLog();
      if (U.ph === 'log') return closePanel();
      bot.nod();
    }
    const tx = C.typer(q('.cp .tx'), q('.cp .demo'), {
      live: () => U.L,
      start: () => { if (S.step >= 2 || U.ph !== 'log') return null; const L = U.L = C.liveEnt(list); L.ly.host.style.setProperty('--lyh', '160px'); bottom(false); return L; },
      asking: () => U.ph === 'ask',
      send: v => {
        if (U.ph === 'ask'){ if (C.typedAnswer(U.L, v)) tx.clear(); return; }
        if (S.step >= 2) return OL.toast(W, LIMIT);
        if (U.ph !== 'log' || !U.L) return;
        U.L.ly.show(v, true); tx.clear(); U.ph = 'think'; setTimeout(() => process(), 450);
      }
    });

    // hold ≥ 300 ms talks, a short tap opens the log with the field; moving away and releasing cancels
    bot.el.addEventListener('contextmenu', e => e.preventDefault());
    bot.el.addEventListener('pointerdown', e => {
      if (e.button > 0 || P.down) return;
      if (S.busy || !['idle', 'log', 'ask'].includes(U.ph)) { bot.nod(); return; }
      Object.assign(P, {down: true, x: e.clientX, y: e.clientY, hold: false, armed: false});
      try { bot.el.setPointerCapture(e.pointerId); } catch (x) { /* synthetic pointer */ }
      W.classList.add('held');
      P.t = setTimeout(() => { P.hold = true; holdStart(); }, 300);
    });
    bot.el.addEventListener('pointermove', e => {
      if (!P.down) return;
      const d = Math.hypot(e.clientX - P.x, e.clientY - P.y);
      if (!P.hold){ if (d > 24) { clearTimeout(P.t); P.down = false; W.classList.remove('held'); } return; }
      const armed = d > 64;
      if (armed !== P.armed && U.ph === 'listen'){ P.armed = armed; W.classList.toggle('armed', armed); hint(armed ? 'Bırakırsan iptal.' : HOLD); }
    });
    const up = cancelled => {
      if (!P.down) return; P.down = false; clearTimeout(P.t); W.classList.remove('held');
      if (!P.hold) return cancelled ? null : tap();
      if (P.armed || cancelled) return cancelHold();
      release();
    };
    bot.el.addEventListener('pointerup', () => up(false));
    bot.el.addEventListener('pointercancel', () => up(true));
    bot.el.addEventListener('click', e => { if (e.detail === 0) tap(); });   // keyboard
    C.home.addEventListener('click', () => { if (U.ph === 'log') closePanel(); });
    list.addEventListener('click', e => {
      if (!e.target.closest('[data-undo]') || U.ph !== 'log' || S.busy) return;
      const top = OL.rel(W, cp).y;
      C.undo({top: 0, bottom: top - 8}, W.clientHeight - top + 40).then(() => { if (U.ph === 'log') { list.innerHTML = C.logHTML(); bottom(false); } });
    });
    G.onResize = () => { if (!S.busy) bot.home(C.anchor(), U.ph === 'listen' ? .9 : .8); };
  }

  // mount: a fresh world on every reset or load switch; stale async steps stop at their next check
  const mountWith = setup => (root, ctx) => {
    const G = {gen: 0, onResize: null}; let load = ctx.load;
    const build = () => { G.gen++; G.onResize = null; setup(core(root, load, G), G); };
    new ResizeObserver(() => { if (G.onResize) G.onResize(); }).observe(root);
    ctx.onLoad(l => { load = l; build(); });
    build();
    return {reset: build};
  };

  OL.proto({
    id: 'talk',
    title: 'Konuşma ve yazma',
    question: 'Nasıl konuşur ve yazarım; botun soruları ve konuşma günlüğü nerede durur?',
    note: `<p>Aynı ev ekranında, aynı iki konuşmayla üç yolu karşılaştırıyorum. Önce kafandakileri boşaltıyorsun, sonra bot sana bir seçim soruyor. Üçünde de yazmak konuşmayla aynı sonuca varıyor ve evde "Yaz" düğmesi yok.</p>
<p><b>A senin önerin:</b> bota dokununca tarihli bir günlük açılıyor, altta Klavye ve büyük bir Konuş. <b>B tasarım özetindeki fikir:</b> tek dokunuşla dinliyor, günlük canlı satırın üstünde, yukarı kaydırınca geçmişe doğru sönerek devam ediyor. <b>C ikisinden de farklı:</b> botu basılı tutunca dinliyor, ev görünür kalıyor, kısa dokunuş yazma kapısı.</p>
<p>Asıl ölçtüğüm üç şey: dinlenmeye kaç dokunuşla ulaşıyorsun, günlük ne kadar önüne çıkıyor, bot iş yaparken değişikliği görebiliyor musun. Dinleme sahte: konuşma kendiliğinden akıyor, "örnek yaz" senin yerine yazıyor.</p>`,
    ask: [
      {id: 'talk-1', q: 'Konuşmaya başlamak için hangisi sana doğal geldi? İki dokunuş (A) seni yavaşlatıyor mu?'},
      {id: 'talk-2', q: 'Günlüğü ne zaman açarsın: her konuşmada mı, yoksa yalnızca bir şey ters gittiğinde mi?'}
    ],
    css: `
.p-talk .tk{position:absolute;inset:0}
.p-talk .home{position:absolute;inset:0;display:flex;flex-direction:column}
.p-talk .scroll{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;gap:8px;padding-block:22px 120px;scrollbar-width:none}
.p-talk .scroll::-webkit-scrollbar{display:none}
.p-talk .sec{display:flex;flex-direction:column;gap:8px}
.p-talk .later{margin-top:12px;gap:6px}
.p-talk .later .lab{padding:4px 0 2px}
.p-talk .row.mini{min-height:40px;font-size:14px;background:none;border-color:transparent}
.p-talk .row.mini .h{margin-right:2px}
.p-talk .it .mark,.p-talk .row.shape .mark{cursor:default}
.p-talk .end{text-align:center;padding-top:20px;color:var(--fg-3);font-size:13px}
.p-talk .nav{position:absolute;left:0;right:0;bottom:0;display:flex;justify-content:flex-end;padding-block:12px 16px;pointer-events:none}
.p-talk .bot-home{position:relative}
.p-talk .ring{position:absolute;inset:-7px;border-radius:50%;border:2px solid var(--fg-3);opacity:0;transform:scale(.8);transition:transform .3s linear,opacity .15s,border-color .2s}
.p-talk .tk.held .ring{opacity:1;transform:scale(1)}
.p-talk .tk.listening .ring{opacity:1;border-color:var(--fg-2);animation:pt-ring 1.4s ease-in-out infinite}
.p-talk .tk.armed .ring{border-style:dashed;border-color:var(--fg-4);animation:none;transform:scale(1)}
@keyframes pt-ring{0%,100%{transform:scale(1.08)}50%{transform:scale(1.2);opacity:.55}}

/* the log, shared by the three variants */
.p-talk .log{display:flex;flex-direction:column;padding:4px 20px 12px 0}
.p-talk .dh{position:sticky;top:0;z-index:2;display:flex;align-items:center;gap:12px;margin:0;padding:12px 0 8px 20px;background:var(--sfbg,#101011);font-size:12px;font-weight:700;letter-spacing:.04em;color:var(--fg-3);transition:filter .3s,opacity .3s}
.p-talk .dh::after{content:"";flex:1;height:1px;background:var(--line)}
.p-talk .ent{position:relative;display:flex;flex-direction:column;gap:8px;padding:8px 0 20px var(--cl,84px);transition:min-height .45s var(--ease),filter .3s,opacity .3s}
.p-talk .ent .tm{position:absolute;left:20px;top:10px;font-size:12px;font-weight:600;color:var(--fg-3);font-variant-numeric:tabular-nums;transition:opacity .3s}
.p-talk .ent.live:not(.settled) .tm{opacity:0}
.p-talk .q{font-size:15px;line-height:1.45;color:var(--fg-2);display:-webkit-box;-webkit-line-clamp:4;-webkit-box-orient:vertical;overflow:hidden}
.p-talk .q .w.mk{color:var(--fg);box-shadow:inset 0 -.14em 0 var(--c);-webkit-box-decoration-break:clone;box-decoration-break:clone}
.p-talk .bl{font-size:16px;font-weight:650;line-height:1.35;color:var(--fg);text-wrap:pretty;transition:font-size .3s var(--ease)}
.p-talk .bl.ask.big{font-size:21px;line-height:1.25;font-weight:700}
.p-talk .bl.ask small{display:block;margin-top:4px;font-size:14px;font-weight:550;color:var(--fg-2)}
.p-talk .bl.ask:not(.big) small{display:none}
.p-talk .reply{display:flex;align-items:baseline;gap:8px;font-size:14px;font-weight:650}
.p-talk .reply span{font-size:12px;font-weight:600;color:var(--fg-3)}
.p-talk .did{display:flex;flex-direction:column;gap:6px;margin-top:2px}
.p-talk .rr{display:flex;flex-direction:column;gap:4px}
.p-talk .r{display:grid;grid-template-columns:20px minmax(0,1fr) auto;align-items:center;gap:8px;min-height:36px;padding:0 12px 0 8px;border-radius:10px;background:var(--fill-2);border:1px solid var(--line);font-size:14px;font-weight:600;animation:ol-word .4s var(--ease) both}
.p-talk .log:not(.now) .r,.p-talk .ent:not(.live) .r{animation:none}
.p-talk .r .tag{justify-self:center;width:10px;height:10px}
.p-talk .r .k-block{width:15px}
.p-talk .r .t{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-talk .r .m{color:var(--fg-2);font-size:12px;font-weight:500;white-space:nowrap}
.p-talk .undo{align-self:flex-start;min-height:36px;margin:0 0 0 -12px;padding:0 12px;border-radius:18px;font-size:13px;font-weight:650;color:var(--fg-2);transition:background .2s,opacity .2s}
@media (hover:hover){.p-talk .undo:hover{background:var(--fill)}}
.p-talk .undone{font-size:13px;color:var(--fg-3)}
.p-talk .ent.was .bl,.p-talk .ent.was .rr{opacity:.45}
.p-talk .ent.leaving{opacity:0;transform:translateY(6px);transition:opacity .25s,transform .25s var(--ease)}
.p-talk .asking .ent:not(.live),.p-talk .asking .dh{filter:blur(2px);opacity:.25}

/* the lyric: newest line bright and large, older smaller and faded (as the kit stage) */
.p-talk .ly{position:relative;overflow:hidden;max-height:var(--lyh,260px);transition:opacity .4s}
.p-talk .ly.shift{-webkit-mask-image:linear-gradient(transparent,#000 30%);mask-image:linear-gradient(transparent,#000 30%)}
.p-talk .ly.dim{opacity:.35}
.p-talk .ly .fl{display:flex;flex-direction:column;gap:10px;transition:transform .5s var(--ease)}
.p-talk .ly .line{font-weight:750;font-size:18px;line-height:1.2;letter-spacing:-.01em;color:var(--fg-3);transition:font-size .45s var(--ease),opacity .45s,color .45s}
.p-talk .ly .line.cur{font-size:24px;line-height:1.16;color:var(--fg-2)}
.p-talk .ly .w{display:inline-block;margin-right:.26em;animation:ol-word .32s var(--ease) both;transition:color .5s,box-shadow .5s}
.p-talk .ly.typed .w{animation:none}
.p-talk .ly .w.mk{color:var(--fg);box-shadow:inset 0 -.14em 0 var(--c)}
.p-talk .ly .line:not(.cur) .w.mk{color:var(--fg-2)}

/* choice question: big, clear options */
.p-talk .askbox{display:flex;flex-direction:column;gap:8px;margin-top:4px}
.p-talk .opts{display:flex;flex-direction:column;gap:8px}
.p-talk .opt{display:flex;align-items:center;height:56px;padding:0 18px;border-radius:16px;background:var(--fill);border:1px solid var(--line-2);font-size:18px;font-weight:700;overflow:hidden;transition:background .2s,height .3s var(--ease),opacity .25s,border-color .2s,transform .15s var(--ease)}
@media (hover:hover){.p-talk .opt:hover{background:var(--fill-3)}}
.p-talk .opt:active{transform:scale(.98)}
.p-talk .opt.picked{border-color:var(--fg-3);background:var(--fill-3)}
.p-talk .opt.off{opacity:0;height:0;border-width:0;margin-top:-8px}
.p-talk .oh{font-size:13px;color:var(--fg-3);padding-left:2px}
.p-talk .va{margin-top:4px;--lyh:80px}

/* text field (all variants) and the demo chip that types or speaks for you */
.p-talk .tx{display:flex;align-items:center;gap:6px;min-width:0}
.p-talk .tx input{flex:1;min-width:0;height:100%;background:none;border:0;outline:0;color:var(--fg);font:500 16px var(--ui);padding:0 0 0 20px}
.p-talk .tx input::placeholder{color:var(--fg-3)}
.p-talk .tx .send{flex:none;min-height:44px;padding:0 16px;margin-right:9px;border-radius:22px;background:var(--fill-3);font-size:14px;font-weight:650;transition:opacity .2s}
.p-talk .tx .send:disabled{opacity:.35;cursor:default}
.p-talk .demo{font-size:12px;font-weight:600;color:var(--fg-2);border:1px dashed var(--line-2);border-radius:14px;padding:0 12px;min-height:28px;transition:opacity .2s}

/* A: the log surface, opened from the bot */
.p-talk .sf{--sfbg:#101011;position:absolute;inset:0;z-index:25;background:var(--sfbg);display:flex;flex-direction:column;clip-path:circle(0px at var(--ox,90%) var(--oy,94%));visibility:hidden;transition:clip-path .45s var(--ease),visibility 0s .45s}
.p-talk .sf.on{clip-path:circle(150% at var(--ox,90%) var(--oy,94%));visibility:visible;transition:clip-path .5s var(--ease),visibility 0s}
.p-talk .sf-top{flex:none;display:flex;align-items:center;justify-content:space-between;height:56px;padding:8px 12px 0 20px}
.p-talk .close{min-height:44px;padding:0 16px;border-radius:22px;font-size:14px;font-weight:650;color:var(--fg-2);transition:opacity .2s}
@media (hover:hover){.p-talk .close:hover{background:var(--fill)}}
.p-talk .sf:not([data-ph="idle"]) .close{opacity:0;pointer-events:none}
.p-talk .sf-log{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;scrollbar-width:none}
.p-talk .sf-log::-webkit-scrollbar{display:none}
.p-talk .sf-log .log{margin-top:auto}
.p-talk .sf-bar{position:relative;flex:none;display:flex;gap:8px;padding:12px 16px 16px}
.p-talk .sf-bar .demo{position:absolute;left:16px;top:-28px}
.p-talk .sf:not(.typing) .sf-bar .demo,.p-talk .sf[data-ph="ask"] .sf-bar .demo{opacity:0;pointer-events:none}
.p-talk .kb,.p-talk .talk{position:relative;height:64px;border-radius:32px;background:var(--raise-2);border:1px solid var(--line);transition:flex-grow .35s var(--ease),border-color .3s}
.p-talk .kb{flex:.0001 0 64px}
.p-talk .talk{flex:1 0 64px;display:flex;align-items:center;padding-left:24px;overflow:hidden}
.p-talk .kb-b{position:absolute;inset:0;border-radius:inherit;text-align:center;font-size:12px;font-weight:650;color:var(--fg-2);transition:opacity .2s}
.p-talk .kb .tx{position:absolute;inset:0;opacity:0;pointer-events:none;transition:opacity .2s}
.p-talk .typing .kb{flex-grow:1}
.p-talk .typing .talk{flex-grow:.0001}
.p-talk .typing .kb-b{opacity:0;pointer-events:none}
.p-talk .typing .kb .tx{opacity:1;pointer-events:auto;transition-delay:.15s}
.p-talk .talk .tl{display:flex;flex-direction:column;gap:1px;white-space:nowrap;transition:opacity .2s}
.p-talk .talk .tl b{font-size:17px;font-weight:700}
.p-talk .talk .tl small{font-size:12px;font-weight:550;color:var(--fg-3)}
.p-talk .typing .talk .tl{opacity:0}
.p-talk .talk .dock{position:absolute;right:3px;top:3px;width:56px;height:56px}
/* the ear: a ring that breathes while it is ready, and moves faster while it listens */
.p-talk .talk::after{content:"";position:absolute;right:7px;top:7px;width:48px;height:48px;border-radius:50%;box-shadow:0 0 0 1.5px var(--line-2);animation:pt-ear 3.2s ease-in-out infinite}
.p-talk .talk.on{border-color:var(--line-2)}
.p-talk .talk.on::after{animation-duration:1.3s;box-shadow:0 0 0 1.5px var(--fg-3)}
.p-talk .sf[data-ph="think"] .talk,.p-talk .sf[data-ph="done"] .talk{opacity:.5}
.p-talk .sf[data-ph="think"] .talk,.p-talk .sf[data-ph="done"] .talk,.p-talk .sf[data-ph="think"] .kb,.p-talk .sf[data-ph="done"] .kb{pointer-events:none}
@keyframes pt-ear{0%,100%{transform:scale(1.1);opacity:.5}50%{transform:scale(1.28);opacity:1}}

/* B: the stage; the recent past continues above the live line */
.p-talk .st{--sfbg:#101011;position:absolute;inset:0;z-index:20;background:var(--sfbg);opacity:0;visibility:hidden;transition:opacity .45s var(--ease),visibility 0s .45s}
.p-talk .st.on{opacity:1;visibility:visible;transition:opacity .45s var(--ease),visibility 0s}
.p-talk .st-scroll{position:absolute;inset:0 0 76px;overflow-y:auto;overscroll-behavior:contain;scrollbar-width:none;-webkit-mask-image:linear-gradient(transparent,#000 120px);mask-image:linear-gradient(transparent,#000 120px)}
.p-talk .st-scroll::-webkit-scrollbar{display:none}
.p-talk .st .dh{position:static;background:none}
.p-talk .st .past{padding-bottom:0}
.p-talk .st .past .ent{opacity:.8}
.p-talk .st .past .ent:last-child{padding-bottom:28px}
.p-talk .st.speaking .undo{opacity:.3;pointer-events:none}
.p-talk .st .now{padding-top:0}
.p-talk .st-foot{position:absolute;left:0;right:0;bottom:0;height:76px;display:flex;align-items:center;gap:8px;padding:0 16px 12px}
.p-talk .key{flex:none;min-height:44px;padding:0 14px;border-radius:22px;font-size:13px;font-weight:650;color:var(--fg-3);border:1px solid var(--line)}
@media (hover:hover){.p-talk .key:hover{color:var(--fg-2)}}
.p-talk .st-foot .hint{flex:1;min-width:0;text-align:right;font-size:13px;color:var(--fg-3);padding-right:4px}
.p-talk .st-foot .tx{display:none;flex:1;height:52px;border-radius:26px;background:var(--raise-2);border:1px solid var(--line)}
.p-talk .st.typing .st-foot .tx{display:flex;animation:ol-word .3s var(--ease) both}
.p-talk .st.typing .st-foot .hint{display:none}
.p-talk .st-foot .demo{position:absolute;right:16px;top:-30px}
.p-talk .st:not(.typing) .dy,.p-talk .st.asking .dy,.p-talk .st:not(.asking) .ds{display:none}

/* C: the compact panel grows from the bot and leaves the home in view */
.p-talk .cp{--sfbg:var(--raise);--cl:64px;position:absolute;left:12px;right:12px;bottom:92px;z-index:26;display:flex;flex-direction:column;height:50%;background:var(--raise);border:1px solid var(--line);border-radius:22px;overflow:hidden;
  transform-origin:calc(100% - 36px) calc(100% + 46px);transform:scale(.12);opacity:0;visibility:hidden;transition:transform .32s var(--ease),opacity .22s,visibility 0s .32s}
.p-talk .cp.on{transform:none;opacity:1;visibility:visible;transition:transform .32s var(--ease),opacity .22s,visibility 0s}
.p-talk .cp.talkm{height:auto;max-height:46%}
.p-talk .cp-head{flex:none;display:flex;align-items:center;justify-content:space-between;gap:8px;min-height:40px;padding:8px 10px 0 16px}
.p-talk .cp-hint{font-size:12px;font-weight:600;color:var(--fg-3)}
.p-talk .cp.talkm.nohint .cp-head{display:none}
.p-talk .cp.talkm.nohint .cp-log .log{padding-top:12px}
.p-talk .cp-log{flex:1 1 auto;min-height:0;overflow-y:auto;-webkit-mask-image:linear-gradient(transparent,#000 20px);mask-image:linear-gradient(transparent,#000 20px);overscroll-behavior:contain;display:flex;flex-direction:column;scrollbar-width:none}
.p-talk .cp-log::-webkit-scrollbar{display:none}
.p-talk .cp-log .log{margin-top:auto;padding-right:16px}
.p-talk .cp .dh{padding-left:16px}
.p-talk .cp .ent .tm{left:16px}
.p-talk .cp .ent.live .tm{opacity:1}
.p-talk .cp .q{-webkit-line-clamp:3}
.p-talk .cp .tx{flex:none;height:52px;margin:4px 10px 10px;border-radius:26px;background:var(--fill);border:1px solid var(--line)}
.p-talk .cp.talkm .log > :not(.live),.p-talk .cp.talkm .tx,.p-talk .cp.talkm .demo{display:none}
.p-talk .cp.talkm .ent.live{padding-bottom:12px}
.p-talk .tk.vc .toast{top:16px;bottom:auto}
`,
    variants: [{
      id: 'a',
      name: 'Günlük',
      bet: 'Konuşma bir yer olmalı: bota dokununca tarihli günlük açılır, konuşmak ve yazmak altta iki kapı. Dinlenmeye iki dokunuş: bot, sonra Konuş.',
      plus: [
        'Ne söylediğin ve botun ne yaptığı her zaman aynı yerde, günlere bağlı duruyor.',
        'Konuş büyük ve bot onun içinde oturuyor; mikrofon simgesine gerek kalmıyor.',
        'Klavye ile Konuş yer değiştiriyor; yazınca aynı satırlar aynı yazıyla akıyor.'
      ],
      minus: [
        'Konuşmak için iki dokunuş. Aklındakini hemen bırakmak istediğinde ilk dokunuş araya giriyor.',
        'Günlük her seferinde önüne geliyor; çoğu zaman bakmak istemeyeceğin bir şey.',
        'Konuşma bitince yüzey kendiliğinden kapanıyor; ne zaman kapanacağı sana kalmıyor.'
      ],
      pins: {
        bot: {t: 'Botun evi', b: 'Evde yazma düğmesi yok. Bota dokununca günlük, botun durduğu yerden büyüyerek açılıyor. Kapanınca yine ona toplanıyor.', d: ''},
        talk: {t: 'Konuş', b: 'Mikrofon simgesi yok. Botun kendisi bu düğmenin içinde oturuyor, çevresindeki halka yavaşça nefes alıyor: dinlemeye hazırım demek bu. Dokununca bot yeni satırın başına geçiyor, halka hızlanıyor.', d: 'Sessizlik olunca kendisi bitiriyor. Yanlış anda keserse? Bitirmek için düğmeye dokunmak da mümkün.'},
        kb: {t: 'Klavye', b: 'Konuş ile yer değiştiriyor: yazı alanı büyüyor, Konuş botla birlikte küçük bir daireye iniyor. Yazdıkların konuşmayla aynı yerde, aynı büyük yazıyla akıyor. Konuşurken Klavye\'ye geçersen söylediklerin yazı alanına taşınıyor.', d: '"örnek yaz" yalnızca bu eskiz için.'},
        live: {t: 'Canlı satır', b: 'Konuşunca günlüğün en altında yeni bir kayıt açılıyor ve tepeye çıkıyor. En yeni satır parlak ve büyük, eskiler küçülüp sönüyor. Bot bu kaydın solunda, ilk satırla aynı hizada.', d: ''},
        day: {t: 'Gün başlığı', b: 'Günlük günlere bağlı: Dün, Bugün. Kaydırırken başlık üstte kalıyor, nerede olduğunu biliyorsun.', d: 'Kaç gün geriye gitmeli? Ben bir hafta derim, sonrası Geçmiş\'e.'},
        entry: {t: 'Bir konuşma', b: 'Üstte senin söylediğin, kısa bir alıntı; yakalanan yerler hâlâ altı çizili. Altında botun cümlesi ve yaptıkları küçük satırlar olarak. Soru sorduysa senin cevabın da burada.', d: ''},
        opts: {t: 'Seçenekler', b: 'Bot sorunca günlüğün geri kalanı bulanıklaşıyor ve üç büyük seçenek çıkıyor. Dokunabilir ya da Söyle\'ye basıp sesle cevap verebilirsin. Seçtiğin cevap kayıtta kalıyor.', d: ''},
        undo: {t: 'Geri al', b: 'Yalnızca botun son işinde. Dokununca günlük kapanıyor, bot evde o şeylere gidip geri alıyor, kayıtta "Geri aldın" kalıyor.', d: 'Günlükten çıkmadan geri almak daha rahat olurdu, ama o zaman değişikliği görmezsin (P7).'},
        close: {t: 'Kapat', b: 'Önce bot evine dönüyor, yüzey onun arkasından ona doğru toplanıyor. Bir konuşma bitince bunu kendisi yapıyor ve yeni şeyleri yerlerine koyuyor.', d: ''}
      },
      mount: mountWith(setupA)
    }, {
      id: 'b',
      name: 'Hemen dinle',
      bet: 'Tek dokunuşla dinlenmek: bota dokun, dinliyor. Yakın geçmiş canlı satırın devamı olarak yukarıda. Dinlenmeye bir dokunuş.',
      plus: [
        'En hızlı yol: bir dokunuş ve konuşuyorsun.',
        'Geçmiş ile şimdi tek bir tasarım; yukarı kaydırınca aynı satırlar sönerek devam ediyor.',
        'Yazmak aynı sahnenin içinde küçük bir anahtar; sahne değişmiyor.'
      ],
      minus: [
        'Yalnızca geçmişe bakmak istesen bile açınca dinlemeye başlıyor.',
        'Bitirmek için bota yeniden dokunman gerekiyor; unutulabilir.',
        'Klavye anahtarı küçük ve sessiz; sessiz bir yerde ilk seferde bulunmayabilir.',
        'Sesle cevap bu eskizde "örnek söyle" ile taklit ediliyor.'
      ],
      pins: {
        bot: {t: 'Bota bir dokunuş', b: 'Dokununca bot sol üste, ilk satırın hizasına uçuyor ve hemen dinliyor. Bitince yeniden ona dokunuyorsun; hiçbir şey demediysen sahne kapanıyor.', d: 'Açınca dinlemesi her zaman doğru mu? Geçmişe bakmak için açtığında da mikrofon açık.'},
        live: {t: 'Canlı satır', b: 'Satırlar büyük ve parlak başlıyor, eskiler küçülüp sönüyor. Yakalanan yerler kendi cümlende renkli bir alt çizgiyle yanıyor.', d: ''},
        past: {t: 'Yukarıda geçmiş', b: 'Canlı satırın hemen üstünde, sönerek. Yukarı kaydırınca dünkü ve bugünkü konuşmalar geliyor: ne dedin, bot ne yaptı. Yalnızca yakın geçmiş, kalıcı bir arşiv yok.', d: 'Eskizde yukarıdayken senaryo bekliyor, aşağı dönünce başlıyor. Gerçekte o sırada konuşursan yine duyar.'},
        day: {t: 'Gün başlığı', b: 'Dün ve Bugün ayrı, sessiz başlıklar. Daha eskisi burada tutulmuyor.', d: ''},
        key: {t: 'Klavye anahtarı', b: 'Sahnenin alt kenarında küçük ve sessiz. Dokununca aynı sahne yazmaya geçiyor; yazdıkların aynı yerde, aynı yazıyla çıkıyor. Konuşurken basarsan söylediklerin yazı alanına geçiyor.', d: 'Bu kadar sessiz olması bulunmasını zorlaştırıyor mu?'},
        opts: {t: 'Seçenekler', b: 'Bot sorunca geçmiş bulanıklaşıyor, üç büyük seçenek çıkıyor. Dokun ya da söyle; bot zaten dinliyor.', d: 'Eskizde sesli cevabı "örnek söyle" taklit ediyor.'},
        undo: {t: 'Geri al', b: 'Botun son işinde. Geçmişe kaydırıp dokununca sahne kapanıyor ve bot evde geri alıyor.', d: 'Geri almak için dinleyen bir sahneye girmek tuhaf.'}
      },
      mount: mountWith(setupB)
    }, {
      id: 'c',
      name: 'Bas konuş',
      bet: 'Evden ayrılma: botu basılı tutunca dinliyor, küçük bir panel ondan yukarı büyüyor, yeni şeylerin yerine indiğini canlı görüyorsun. Dinlenmeye bir basılı tutuş.',
      plus: [
        'Konuşurken işlerin görünür kalıyor; neyin nereye indiğini kaçırmıyorsun.',
        'Ayrı bir klavye düğmesi yok: kısa dokunuş yazmak, basılı tutmak konuşmak.',
        'Parmağı kaydırıp bırakınca iptal; yanlışlıkla başlayan konuşma iz bırakmıyor.'
      ],
      minus: [
        'Basılı tutmak uzun düşünceler için yorucu; serbest konuşmayı kısaltabilir.',
        'Basılı tutmak gizli bir hareket; ilk seferde bilinmez.',
        'P4 ile çelişiyor: orada "bota dokun, konuş" diyor, burada dokunmak yazmak oluyor.',
        'Panel küçük; dolu haftada yarım ekranı alınca ev yine sıkışıyor.'
      ],
      pins: {
        bot: {t: 'Basılı tut', b: 'Basınca botun çevresinde bir halka dolmaya başlıyor; 300 ms sonra dinliyor ve panel ondan yukarı açılıyor. Bırakınca işliyor. Parmağını uzağa kaydırınca halka kesik çizgiye dönüyor; orada bırakırsan iptal.', d: 'Eskizde basılı tutmak zor olduğu için 300 ms sonra senaryo sonuna kadar akıyor, erken bıraksan da.'},
        panel: {t: 'Küçük panel', b: 'Bottan yukarı büyüyor ama evi kapatmıyor. Konuşurken üstte işlerin duruyor; anlaşılanlar panelde, bot da evde onları yerlerine koyuyor.', d: 'Dolu haftada panel ekranın yarısını alınca ev yine sıkışıyor.'},
        live: {t: 'Canlı satır', b: 'Aynı yazı, daha küçük bir alanda. Yakalanan yerler cümlenin içinde yanıyor.', d: ''},
        tx: {t: 'Yazı alanı', b: 'Bota kısa dokununca panel günlük olarak açılıyor, yazı alanı hazır. Ayrı bir klavye düğmesi hiçbir yerde yok.', d: 'Kısa dokunuşun yazmak olduğunu nasıl öğrenirsin? Bir kerelik bir ipucu gerekebilir.'},
        entry: {t: 'Günlük', b: 'Kısa dokunuşta yazı alanının üstünde son konuşmalar duruyor, günlere bağlı.', d: ''},
        day: {t: 'Gün başlığı', b: 'Panel küçük olduğu için başlık kaydırırken üstte kalıyor.', d: ''},
        opts: {t: 'Seçenekler', b: 'Panelin içinde üç büyük seçenek. Dokun ya da botu basılı tutup söyle.', d: ''},
        undo: {t: 'Geri al', b: 'Panel açık kalıyor, bot evde o şeye gidip geri alıyor. Değişikliği panelin üstünden görüyorsun.', d: ''}
      },
      mount: mountWith(setupC)
    }]
  });
})();
