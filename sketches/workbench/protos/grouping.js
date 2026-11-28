/* Prototype: grouping — how the home groups the load without only growing downward,
   and where the fixed schedule (shape, P1) lives. Three logics on the same data:
   A  day rail + bounded groups by time (Today, Deadlines, Whenever, Days) with a nav
   B  the day as a timeline: blocks, collapsed gaps, the bot's suggestions, a tray
   C  groups by life area: bounded cards, one compact shape line, drill-in per area */
(function(){
  const {esc, num, cap, wait} = OL;
  const WD = ['Cumartesi', 'Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma'];
  const NOW = 12 * 60 + 40;                                   // the sketch's "now": Saturday 12:40
  const STALE = {};
  const EASE = 'cubic-bezier(.3,.7,.2,1)';
  const AREAS = ['Okul', 'Ev', 'Alışveriş', 'Kişisel'];

  // ---------- small words ----------
  const toM = s => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
  const fmt = m => String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
  const dur = m => { const h = Math.floor(m / 60), r = m % 60; return h ? `${h} saat${r ? ' ' + r + ' dk' : ''}` : `${r} dk`; };
  const DATE = d => 28 + d <= 30 ? `${28 + d} Kasım` : `${28 + d - 30} Aralık`;
  const dayWord = d => d === 0 ? 'bugün' : d === 1 ? 'yarın' : WD[d];
  const dayTo = d => d === 0 ? 'bugüne' : d === 1 ? 'yarına' : `${WD[d]} gününe`;
  const cd = d => d === 0 ? 'Bugün' : `${WD[d]} · ${d} gün`;  // the countdown
  // locative suffix after a clock time, by how the last number is read ("17:00'de", "16:00'da")
  const LOC = ["'da", "'de", "'de", "'te", "'te", "'te", "'da", "'de", "'de", "'da"], TEN = {0:"'da", 10:"'da", 20:"'de", 30:"'da", 40:"'ta", 50:"'de"};
  const at = hm => { const [h, m] = hm.split(':').map(Number), n = m || h; return hm + (n % 10 ? LOC[n % 10] : TEN[n]); };
  const isFixed = i => i.k === 'fixed';
  const isCard = i => i.k === 'due' || i.subs.length > 0 || !!i.desc;

  // ---------- the model: the same things, the four homes (P3) ----------
  function Model(load){
    const D = OL.data, M = {load, items: D.items(load), arriving: new Set()};
    M.find = id => M.items.find(i => i.id === id);
    M.all = () => M.items.filter(i => !i.dropped && !isFixed(i));            // including things the bot has not placed yet
    M.live = () => M.items.filter(i => !i.dropped && !M.arriving.has(i.id));
    M.open = () => M.live().filter(i => !isFixed(i) && !i.done);
    // a thing shows in a day only if it is planned or due there, or a part of it is (P2)
    const rank = (e, d) => e.i.due === d && !e.part ? 0 : e.part ? 1 : isCard(e.i) ? 2 : e.i.h ? 3 + toM(e.i.h) / 3000 : 4;
    M.entries = d => {
      const out = [];
      M.live().forEach((i, n) => {
        if (isFixed(i)) return;
        const p = i.parts.find(x => x[0] === d);
        if (p) out.push({key: `${i.id}@${d}`, i, d, part: p[1], n, done: i.done || (i._pd || []).includes(d)});
        else if (i.plan === d || i.due === d) out.push({key: i.id, i, d, part: 0, n, done: i.done});
      });
      return out.sort((a, b) => rank(a, d) - rank(b, d) || a.n - b.n);
    };
    M.inToday = i => M.entries(0).some(e => e.i === i);
    M.deadlines = () => M.live().filter(i => !isFixed(i) && i.due != null).sort((a, b) => a.due - b.due);
    const whenP = i => !isFixed(i) && i.due == null && i.plan == null && !i.parts.length;
    M.whenever = () => M.live().filter(whenP);
    M.wheneverAll = () => M.all().filter(whenP);
    // shape: the fixed schedule plus fixed things the bot caught (n5), never ticked (P1)
    M.shape = d => D.shape(d, M.load)
      .concat(M.live().filter(i => isFixed(i) && i.plan === d).map(i => ({h: i.h, end: fmt(toM(i.h) + 30), t: i.t, c: i.c, id: i.id})))
      .sort((a, b) => a.h.localeCompare(b.h));
    M.clash = d => {
      const hs = M.shape(d).map(e => e.h).concat(M.entries(d).filter(e => e.i.h && !e.part && !e.done).map(e => e.i.h));
      return hs.filter((h, n) => hs.indexOf(h) !== n);
    };
    M.held = () => M.open().filter(i => !M.inToday(i)).length;
    M.todayLeft = () => M.entries(0).filter(e => !e.done).length;
    M.planText = i => {
      if (i.parts.length){
        const pd = i._pd || [], left = i.parts.filter(p => !pd.includes(p[0])).reduce((a, p) => a + p[1], 0);
        const p0 = i.parts.find(p => p[0] === 0);
        const head = p0 ? (pd.includes(0) ? 'bugünkü pay bitti' : `bugün ${p0[1]} saat`) : `${dayWord(i.parts[0][0])} ${i.parts[0][1]} saat`;
        return `${head} · ${left} saat kaldı`;
      }
      if (i.due === 0) return i.m || 'bugün';
      if (i.plan != null) return i.plan === 0 ? 'bugüne aldın' : `${dayWord(i.plan)} planlı`;
      return 'gün seçmedik';
    };
    return M;
  }

  // ---------- shared sentences ----------
  function todaySentence(M){
    const t = M.todayLeft(), h = M.held(), cl = M.clash(0);
    return {
      h1: t ? `Bugün ${num(t)} şey sende.` : 'Bugün sende bir şey yok.',
      sub: (h ? `${cap(num(h))} şey daha bende.` : 'Başka bir şey tutmuyorum.') + (cl.length ? ` ${at(cl[0])} iki şey çakışıyor.` : '')
    };
  }
  function shapeWords(M, d){
    const sh = M.shape(d), cls = sh.filter(e => e.c === 'sky').length, other = sh.length - cls, cl = M.clash(d);
    const w = [cls && `${num(cls)} ders`, other && `${num(other)} randevu`].filter(Boolean).join(', ');
    return (w ? cap(w) + ' var.' : 'Sabit bir şey yok.') + (cl.length ? ` ${at(cl[0])} iki şey çakışıyor.` : '');
  }
  const over = (date, h1, sub, oh, pin) => `<header class="over pad"${pin ? ` data-pin="${pin}"` : ''} style="--oh:${oh}"><p class="date">${date}</p><h1>${h1}</h1><p class="sub">${sub}</p></header>`;

  // ---------- shared forms ----------
  const markBtn = (key, i) => `<button class="mark" data-done="${key}" aria-label="${esc(i.t)}: bitti">${OL.tag(i)}</button>`;
  const kindOf = e => e.part ? 'part' : e.i.h ? 'row' : isCard(e.i) ? 'card' : 'pill';
  const doneOf = (S, e) => OL.doneLine({...e.i, id: e.key, t: e.part ? `${e.i.t} · ${e.part} saat` : e.i.t}, S.fresh.has(e.key) || S.fresh.has(e.i.id));
  function form(S, e){
    if (e.done) return doneOf(S, e);
    const i = e.i, c = S.cls(i.id, e.key), k = kindOf(e);
    if (k === 'part') return `<div class="it row part${c}" data-id="${e.key}">${markBtn(e.key, i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span><span class="m">${dayWord(e.d)} ${e.part} saat</span></button></div>`;
    if (k === 'row') return `<div class="it row${c}" data-id="${i.id}">${markBtn(i.id, i)}<button class="body" data-open="${i.id}"><span class="h">${i.h}</span><span class="t">${esc(i.t)}</span>${i.m ? `<span class="m">${esc(i.m)}</span>` : ''}</button></div>`;
    if (k === 'card'){
      const meta = [i.due === e.d ? (e.d === 0 ? i.m || 'bugün teslim' : 'teslim günü') : i.due != null ? `teslim ${WD[i.due]}` : i.m, i.subs.length && `${i.subs.length} adım`].filter(Boolean).join(' · ');
      return `<div class="it card${c}" data-id="${i.id}">${markBtn(i.id, i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${meta ? `<span class="m">${esc(meta)}</span>` : ''}</button></div>`;
    }
    return pillOf(S, e);
  }
  function pillOf(S, e){
    if (e.done) return doneOf(S, e);
    const i = e.i, m = e.part ? `${e.part} saat` : i.due === e.d ? (e.d === 0 && i.m ? i.m : 'teslim günü') : (i.m || i.win);
    return `<div class="it pill${S.cls(i.id, e.key)}" data-id="${e.key}">${markBtn(e.key, i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${m ? `<span class="m">${esc(m)}</span>` : ''}</button></div>`;
  }
  const rowOf = (S, i, m) => i.done ? OL.doneLine(i, S.fresh.has(i.id)) :
    `<div class="it row${S.cls(i.id)}" data-id="${i.id}">${markBtn(i.id, i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${m ? `<span class="m">${esc(m)}</span>` : ''}</button></div>`;
  const dueOf = (S, i) => i.done ? OL.doneLine(i, S.fresh.has(i.id)) :
    `<div class="it gq-due${S.cls(i.id)}" data-id="${i.id}">${markBtn(i.id, i)}<button class="body" data-open="${i.id}"><span class="gq-dt"><span class="t">${esc(i.t)}</span><span class="m">${esc(S.M.planText(i))}</span></span><span class="gq-cd">${cd(i.due)}</span></button></div>`;

  // a bounded group (P8): a few things, an honest count of the rest, opens in place
  const moreBtn = (key, label, pin) => `<button class="gq-more" data-more="${key}"${pin ? ` data-pin="${pin}"` : ''}>${label}</button>`;
  function bounded(S, list, key, limit, unit, pin){
    const open = S.ui.more[key], vis = open ? list : list.slice(0, limit), rest = list.length - vis.length;
    const btn = rest ? moreBtn(key, `${cap(num(rest))} ${unit} daha`, pin) : open && list.length > limit ? moreBtn(key, 'Topla') : '';
    const blocks = vis.filter(e => kindOf(e) !== 'pill').map(e => form(S, e)).join('');
    const pills = vis.filter(e => kindOf(e) === 'pill').map(e => form(S, e));
    if (pills.length % 2 && btn) return blocks + `<div class="pills">${pills.join('')}${btn}</div>`;
    return blocks + (pills.length ? `<div class="pills">${pills.join('')}</div>` : '') + btn;
  }
  function boundedRows(S, list, key, limit, unit, row){
    const open = S.ui.more[key], vis = open ? list : list.slice(0, limit), rest = list.length - vis.length;
    return vis.map(row).join('') + (rest ? moreBtn(key, `${cap(num(rest))} ${unit} daha`) : open && list.length > limit ? moreBtn(key, 'Topla') : '');
  }
  const head = (lab, n, extra = '') => `<div class="gq-head"><span class="lab">${lab}</span>${extra || (n != null ? `<span class="gq-n">${n}</span>` : '')}</div>`;

  // the rail: the shape of a day in clock order, gaps named, compressed when crowded (P1)
  function rail(S, d){
    const M = S.M, cl = M.clash(d);
    const ent = M.shape(d).map(e => ({...e, s: toM(e.h), e2: toM(e.end)}));
    const big = ent.length > 3, open = !big || !!S.ui.rail[d];
    const units = [];
    for (const e of ent){
      const u = units[units.length - 1];
      if (!open && u && e.s - u.e < 60) { u.list.push(e); u.e = Math.max(u.e, e.e2); }
      else units.push({s: e.s, e: e.e2, list: [e]});
    }
    const L = [];
    let c = d === 0 ? NOW : (ent[0] ? ent[0].s : 8 * 60);
    const gap = (a, b) => `<div class="gq-rl gap"><i></i><span class="h">${a}</span><span class="t">${b}</span></div>`;
    if (d === 0) L.push(`<div class="gq-rl now"><i></i><span class="h">${fmt(NOW)}</span><span class="t">şimdi</span></div>`);
    if (!ent.length) L.push(`<div class="gq-rl gap"><i></i><span class="t">${d === 0 ? 'Bugün sabit bir şey yok, gün boş.' : 'Sabit bir şey yok, gün boş.'}</span></div>`);
    for (const u of units){
      if (u.s - c >= 60) L.push(gap(`${fmt(c)}–${fmt(u.s)}`, `boş · ${dur(u.s - c)}`));
      if (u.list.length === 1){
        const e = u.list[0];
        L.push(`<div class="gq-rl fix${cl.includes(e.h) ? ' clash' : ''}${e.id ? S.cls(e.id) : ''}"${e.id ? ` data-id="${e.id}"` : ''}><i style="--c:var(--${e.c})"></i><span class="h">${e.h}</span><span class="t">${esc(e.t)}</span><span class="m">${e.end}</span></div>`);
      } else L.push(`<div class="gq-rl fix span"><i></i><span class="h">${fmt(u.s)}–${fmt(u.e)}</span><span class="t">${u.list.map(x => esc(x.t)).join(', ')}</span></div>`);
      c = Math.max(c, u.e);
    }
    if (ent.length && c < 22 * 60) L.push(gap(fmt(c), 'sonrası boş'));
    return {html: `<div class="gq-rail">${L.join('')}</div>`, big, open};
  }
  // shape density of a day as a tiny strip, 08:00–24:00
  function strip(S, d){
    const A = 8 * 60, B = 24 * 60, P = m => ((m - A) / (B - A) * 100).toFixed(2);
    return `<span class="gq-strip" aria-hidden="true">${S.M.shape(d).map(e => { const s = Math.max(A, toM(e.h)), t = Math.min(B, toM(e.end)); return `<i style="left:${P(s)}%;width:${Math.max(2.5, (t - s) / (B - A) * 100).toFixed(2)}%"></i>`; }).join('')}${d === 0 ? `<b style="left:${P(NOW)}%"></b>` : ''}</span>`;
  }

  // ---------- the core every variant shares: model, paint, touch, sheet, bot, dump ----------
  function core(root, ctx, V){
    root.innerHTML = '<div class="gw"><div class="vw"></div></div><div class="chrome"></div>';
    const wrap = root.querySelector('.gw'), chrome = root.querySelector('.chrome');
    const bot = OL.bot(root); bot.el.dataset.pin = 'bot';
    const stage = OL.stage(root, bot);
    const S = {root, bot, stage, load: ctx.load, M: null, ui: null, gen: 0, busy: false, sheet: null, dumped: false,
      fresh: new Set(), hold: new Set(), tops: {}};
    const cur = () => { const v = wrap.querySelectorAll('.vw:not(.leaving)'); return v[v.length - 1]; };
    S.$ = sel => cur().querySelector(sel) || chrome.querySelector(sel);
    S.$$ = sel => [...cur().querySelectorAll(sel), ...chrome.querySelectorAll(sel), ...root.querySelectorAll(sel.split(',').map(x => `:scope > .sheet ${x}`).join(','))];
    S.cls = (id, key) => (S.hold.has(id) ? ' arriving' : '') + (S.fresh.has(id) || (key && S.fresh.has(key)) ? ' landed' : '');
    S.chk = g => { if (g !== S.gen) throw STALE; };
    const home = () => bot.home(chrome.querySelector('.bot-home'));
    // the bot's short line at the bottom; with a bar (nav, tray) it sits just above it, over the bot
    S.say = text => {
      const b = bot.say(text, {at: 'bottom', ms: 2600}), bar = chrome.firstElementChild;
      if (bar && V.lift) { b.style.bottom = (bar.offsetHeight + 10) + 'px'; b.style.right = '18px'; }
    };

    // re-render; group heights animate from where they were (no abrupt jumps), views slide or fade
    S.paint = (o = {}) => {
      const old = cur(), hs = {};
      [old, chrome].forEach(r => r.querySelectorAll('[data-g]').forEach(e => { hs[e.dataset.g] = e.offsetHeight; }));
      wrap.querySelectorAll('.vw:not(.leaving) [data-sc]').forEach(e => { S.tops[e.dataset.sc] = e.scrollTop; });
      const nv = document.createElement('div'); nv.className = 'vw'; nv.innerHTML = V.view(S);
      chrome.innerHTML = V.chrome(S);
      const slide = o.dir && !OL.reduced;
      if (slide){ old.classList.add('leaving'); wrap.append(nv); }
      else { old.remove(); wrap.append(nv); }
      nv.querySelectorAll('[data-sc]').forEach(e => { if (S.tops[e.dataset.sc]) e.scrollTop = S.tops[e.dataset.sc]; });
      if (slide){
        if (o.dir === 'fade'){
          nv.animate([{opacity: 0, transform: 'translateY(8px)'}, {opacity: 1, transform: 'none'}], {duration: 280, easing: EASE});
          old.animate([{opacity: 1}, {opacity: 0}], {duration: 200, fill: 'forwards'});
        } else if (o.dir === 'in'){
          nv.animate([{transform: 'translateX(100%)'}, {transform: 'none'}], {duration: 340, easing: EASE});
          old.animate([{transform: 'none', opacity: 1}, {transform: 'translateX(-28%)', opacity: 0}], {duration: 340, easing: EASE, fill: 'forwards'});
        } else {
          old.style.zIndex = 2;
          nv.animate([{transform: 'translateX(-28%)', opacity: 0}, {transform: 'none', opacity: 1}], {duration: 340, easing: EASE});
          old.animate([{transform: 'none'}, {transform: 'translateX(100%)'}], {duration: 340, easing: EASE, fill: 'forwards'});
        }
        setTimeout(() => old.remove(), 360);
      } else if (!OL.reduced){
        [nv, chrome].forEach(r => r.querySelectorAll('[data-g]').forEach(e => {
          const h0 = hs[e.dataset.g]; if (h0 == null) return;
          const h1 = e.offsetHeight; if (Math.abs(h1 - h0) < 2) return;
          e.style.overflow = 'hidden';
          const a = e.animate([{height: h0 + 'px'}, {height: h1 + 'px'}], {duration: 300, easing: EASE});
          a.onfinish = a.oncancel = () => { e.style.overflow = ''; };
        }));
      }
      S.fresh.clear();
      if (!S.busy) home();
    };

    // the bot goes to an element: scroll it comfortably into view first (P7)
    S.visit = async (el, g) => {
      const sc = el.closest('[data-sc]');
      if (sc){
        const sr = sc.getBoundingClientRect(), er = el.getBoundingClientRect(), top = er.top - sr.top, H = sc.clientHeight;
        if (top < 90 || top + er.height > H - 140){
          sc.scrollTo({top: Math.max(0, sc.scrollTop + top - H * .4 + er.height / 2), behavior: OL.reduced ? 'auto' : 'smooth'});
          await wait(560); S.chk(g);
        }
      }
      await bot.toEl(el, {side: 'right', scale: .7}); S.chk(g);
    };
    S.press = async (sel, g) => { const b = S.$(sel); if (b) { await S.visit(b, g); bot.nod(); await wait(240); S.chk(g); } };
    // the bot places a thing: either it lands as its own element, or into a group summary (o.at)
    S.land = async (id, g, o = {}) => {
      if (o.at){
        const t = S.$(o.at); if (t) await S.visit(t, g);
        S.M.arriving.delete(id); S.paint();
        const n = S.$(o.at); if (n) { n.classList.remove('arriving', 'bump'); void n.offsetWidth; n.classList.add('bump'); }
        bot.nod(); await wait(460); S.chk(g); return;
      }
      S.M.arriving.delete(id); S.hold.add(id); S.paint();
      const sel = `[data-id="${id}"],[data-id^="${id}@"]`;
      let el = S.$(sel);
      if (!el && o.opener){                                  // hidden behind a count: the bot opens it itself
        const b = S.$(o.opener);
        if (b) { await S.visit(b, g); bot.nod(); await wait(200); o.open(); S.paint(); await wait(320); S.chk(g); el = S.$(sel); }
      }
      if (el) await S.visit(el, g);
      S.hold.delete(id);
      if (el){
        el.classList.remove('arriving');
        for (let p = el.parentElement; p && p !== root; p = p.parentElement) p.classList.remove('arriving');
        el.classList.add('landed');
      }
      bot.nod(); await wait(440); S.chk(g);
    };

    // finishing, bringing back, dropping (P4, P6)
    S.complete = async key => {
      const [id, pd] = key.split('@'), i = S.M.find(id); if (!i) return;
      const sel = pd != null ? `[data-id="${key}"]` : `[data-id="${id}"],[data-id^="${id}@"]`;
      S.$$(sel).forEach(e => e.classList.add('settling'));
      await wait(260);
      if (pd != null) (i._pd = i._pd || []).push(+pd); else { i.done = true; i.subs.forEach(s => { s.done = true; }); }
      S.fresh.add(key); S.paint();
    };
    S.undo = key => {
      const [id, pd] = key.split('@'), i = S.M.find(id); if (!i) return;
      if (pd != null) i._pd = (i._pd || []).filter(x => x !== +pd);
      i.done = false; S.fresh.add(key); S.paint();
    };
    S.drop = async i => {
      S.$$(`[data-id="${i.id}"],[data-id^="${i.id}@"]`).forEach(e => e.classList.add('going'));
      await wait(340); i.dropped = true; S.paint();
      OL.toast(root, 'Vazgeçtin. Kaydını tutuyorum.');
    };
    // Bugün / Sonra from the opened thing: the thing leaves, the bot carries it to its new home (P7)
    S.move = async (i, a) => {
      const g = S.gen; let line = 'Bugüne aldım.';
      if (a === 'today'){
        if (i.parts.length && !i.parts.some(p => p[0] === 0)) { const [, h] = i.parts.shift(); i.parts.unshift([0, h]); }
        i.plan = 0;
      } else {
        const p0 = i.parts.findIndex(p => p[0] === 0);
        if (p0 >= 0){
          const h = i.parts[p0][1]; i.parts.splice(p0, 1);
          if (i.parts.length) { i.parts[0][1] += h; line = `Bugünkü ${h} saati ${dayTo(i.parts[0][0])} ekledim.`; }
        } else line = i.due != null ? 'Teslimlerde tutuyorum.' : 'Sonraya koydum, bende duruyor.';
        i.plan = null;
      }
      S.$$(`[data-id="${i.id}"],[data-id^="${i.id}@"]`).forEach(e => e.classList.add('going'));
      S.busy = true;
      try {
        await wait(300); S.chk(g);
        S.M.arriving.add(i.id); S.paint();
        await V.place(S, i, a, g); S.chk(g);
        S.busy = false; S.paint();
        S.say(line);
      } catch (x) { if (x !== STALE) throw x; }
    };

    // the opened thing: only what it has, plus one row of actions (P5)
    S.open = i => {
      if (!i || S.busy) return;
      const M = S.M, inT = M.inToday(i), acts = [];
      if (!inT) acts.push(['today', 'Bugün']);
      if (inT && i.due !== 0) acts.push(['later', 'Sonra']);
      acts.push(['done', 'Bitti'], ['drop', 'Vazgeç']);
      const meta = [i.h, i.due != null ? (i.due === 0 ? (i.m || 'bugün teslim') : `teslim ${cd(i.due)}`) : i.plan != null ? `${dayWord(i.plan)} planlı` : (i.m || 'günü yok, bende duruyor'),
        i.win && i.win !== i.m ? i.win : '', i.parts.length ? M.planText(i) : ''].filter(Boolean).join(' · ');
      const plan = i.parts.length ? `<span class="plan" style="--c:var(--${i.c})"><span class="did" style="--f:${i.doneHours}">bitti ${i.doneHours}s</span>${i.parts.map(([d, h]) => `<span class="${d === 0 ? 'now' : ''}" style="--f:${h}">${OL.SHORT[d]}${d === 0 ? ' ' + h + 's' : ''}</span>`).join('')}</span>` : '';
      const subs = i.subs.length ? `<div class="sh-subs">${i.subs.map((s, n) => `<button class="sh-sub${s.done ? ' on' : ''}" data-sub="${n}"><span class="mark"><i class="tag"></i></span><span>${esc(s.t)}</span></button>`).join('')}</div>` : '';
      const html = `<div class="sh-head">${OL.tag(i)}<span>${esc(i.t)}</span></div>${meta ? `<p class="sh-meta">${esc(meta)}</p>` : ''}${i.desc ? `<p class="sh-desc">${esc(i.desc)}</p>` : ''}${plan}${subs}<div class="acts">${acts.map(([a, t]) => `<button data-act="${a}"${a === 'drop' ? ' class="quiet"' : ''}>${t}</button>`).join('')}</div>`;
      const lit = () => S.$$(`[data-id="${i.id}"],[data-id^="${i.id}@"]`);
      lit().forEach(e => e.classList.add('lit'));
      const sh = S.sheet = OL.sheet(root, html, {onClose: () => { if (S.sheet === sh) S.sheet = null; lit().forEach(e => e.classList.remove('lit')); }});
      sh.el.addEventListener('click', async ev => {
        const b = ev.target.closest('[data-act],[data-sub]'); if (!b) return;
        if (b.dataset.sub != null){
          const s = i.subs[+b.dataset.sub]; s.done = !s.done; b.classList.toggle('on', s.done);
          if (i.subs.every(x => x.done)) { await wait(250); await sh.close(); S.complete(i.id); }
          return;
        }
        const a = b.dataset.act; await sh.close();
        if (a === 'done') S.complete(i.id);
        else if (a === 'drop') S.drop(i);
        else S.move(i, a);
      });
    };
    // a compact list in a sheet (B: Teslimler, Ne zaman olursa); its rows follow the same touch grammar
    S.list = (title, get, meta) => {
      const html = () => `<div class="sh-head"><span>${title}</span></div><div class="gq-list">${get().map(i => rowOf(S, i, meta(i))).join('') || '<p class="sh-desc">Şu an burada bir şey yok.</p>'}</div>`;
      const sh = S.sheet = OL.sheet(root, html(), {onClose: () => { if (S.sheet === sh) S.sheet = null; }});
      sh.el.addEventListener('click', async ev => {
        const b = ev.target.closest('[data-open],[data-done],[data-undo]'); if (!b) return;
        if (b.dataset.open) { await sh.close(); return S.open(S.M.find(b.dataset.open)); }
        const id = b.dataset.done || b.dataset.undo, i = S.M.find(id);
        if (b.dataset.done) { const r = sh.el.querySelector(`[data-id="${id}"]`); if (r) r.classList.add('settling'); await wait(260); i.done = true; i.subs.forEach(s => { s.done = true; }); }
        else i.done = false;
        S.fresh.add(id); sh.el.innerHTML = html(); S.paint();
      });
    };

    // the scripted brain-dump: the five things land in their groups, the bot visibly takes each one (P7)
    async function dump(){
      const g = S.gen, D = OL.data; S.busy = true;
      try {
        await stage.open(); S.chk(g);
        await stage.speak(D.SCRIPT_DUMP); S.chk(g);
        await stage.think(1700); S.chk(g);
        const fresh = D.dump();
        await stage.heard(fresh, D.WHEN, "Tamam, beşi de bende. Sticker'a acele koymadım."); S.chk(g);
        await wait(2200); S.chk(g);
        S.M.items.push(...fresh); fresh.forEach(i => S.M.arriving.add(i.id));
        V.home(S); S.tops = {}; wrap.querySelectorAll('[data-sc]').forEach(e => { e.scrollTop = 0; }); S.paint();
        await stage.close(); S.chk(g);
        await V.tour(S, g); S.chk(g);
        const sc = cur().querySelector('[data-sc]');
        if (sc && sc.scrollTop > 0) { sc.scrollTo({top: 0, behavior: OL.reduced ? 'auto' : 'smooth'}); await wait(620); S.chk(g); sc.scrollTop = 0; }
        S.busy = false; S.paint(); await wait(650); S.chk(g);
        S.say('Hepsi yerinde.');
      } catch (x) { if (x !== STALE) throw x; }
    }
    bot.el.addEventListener('click', () => {
      if (S.busy) return;
      if (S.sheet) S.sheet.close();
      if (!S.dumped) { S.dumped = true; dump(); }
      else { bot.nod(); OL.toast(root, 'Bu eskizde tek cümlem var. Baştan başlatmak için ↺'); }
    });
    root.addEventListener('click', e => {
      if (S.busy || !(wrap.contains(e.target) || chrome.contains(e.target))) return;
      const t = s => e.target.closest(s); let b;
      if ((b = t('[data-done]'))) return S.complete(b.dataset.done);
      if ((b = t('[data-undo]'))) return S.undo(b.dataset.undo);
      if ((b = t('[data-open]'))) return S.open(S.M.find(b.dataset.open));
      if ((b = t('[data-more]'))) { S.ui.more[b.dataset.more] = !S.ui.more[b.dataset.more]; return S.paint(); }
      V.click(S, t);
    });

    S.reset = () => {
      S.gen++;
      root.querySelectorAll('.sheet,.sheet-scrim').forEach(e => e.remove());
      Object.assign(S, {M: Model(S.load), ui: V.ui(), busy: false, sheet: null, dumped: false, tops: {}});
      wrap.querySelectorAll('[data-sc]').forEach(e => { e.scrollTop = 0; });
      S.fresh.clear(); S.hold.clear();
      stage.el.classList.remove('on'); stage.el.hidden = true;
      bot.state('idle'); bot.hush(); S.paint();
    };
    new ResizeObserver(() => { if (!S.busy) home(); }).observe(root);
    ctx.onLoad(l => { S.load = l; S.reset(); });
    S.reset();
    return {reset: S.reset};
  }

  // =====================================================================
  // A — Gün rayı: overview, the day's rail, then bounded groups by time
  // =====================================================================
  const LOG = [
    ['Dün', 'Cuma, 27 Kasım', [['Fizik ödevi 3', 'sage', 'due'], ['Market', 'peach', 'loose'], ['Spor salonu üyeliği', 'butter', 'loose', 1]]],
    ['Perşembe', '26 Kasım', [['Kargo teslim al', 'sand', 'loose'], ['Lab önlüğü al', 'peach', 'loose'], ['Kuzenine mesaj at', 'butter', 'loose']]],
    ['Çarşamba', '25 Kasım', [['Calculus alıştırmaları', 'sage', 'due']]]
  ];
  const A = {
    lift: true,
    ui: () => ({tab: 'today', day: null, from: 'today', more: {}, rail: {}}),
    home: S => { S.ui.tab = 'today'; S.ui.day = null; },
    view(S){
      if (S.ui.day != null) return A.day(S, S.ui.day);
      return S.ui.tab === 'days' ? A.week(S) : S.ui.tab === 'log' ? A.log(S) : A.today(S);
    },
    railSec(S, d){
      const r = rail(S, d);
      return `<section class="gq-sec pad" data-g="rail${d}">${head('Günün şekli', null, r.big ? `<button class="gq-tog" data-rail="${d}">${r.open ? 'Topla' : 'Hepsi'}</button>` : '')}<div data-pin="rail">${r.html}</div></section>`;
    },
    today(S){
      const M = S.M, s = todaySentence(M), today = M.entries(0), dues = M.deadlines(), dueAll = M.all().some(i => i.due != null);
      const when = M.whenever(), wopen = when.filter(i => !i.done), wAll = M.wheneverAll().length;
      let h = `<div class="sc" data-sc="home">${over('Cumartesi, 28 Kasım', s.h1, s.sub, today.length > 5 ? '24%' : '38%', 'over')}${A.railSec(S, 0)}`;
      h += `<section class="gq-sec pad" data-g="today" data-pin="today">${head('Bugün', today.length ? num(today.filter(e => !e.done).length) : '')}${today.length ? bounded(S, today, 'today', 5, 'şey', 'more') : '<p class="gq-none">Bugün için bir şey yok.</p>'}</section>`;
      if (dueAll) h += `<section class="gq-sec pad${dues.length ? '' : ' arriving'}" data-g="due" data-pin="deadline">${head('Teslimler', num(dues.filter(i => !i.done).length))}${boundedRows(S, dues, 'due', 3, 'teslim', i => dueOf(S, i))}</section>`;
      if (wAll){
        const names = wopen.slice(0, 2).map(i => esc(i.t)).join(', ') + (wopen.length > 2 ? ` +${wopen.length - 2}` : '');
        h += `<section class="gq-sec pad${when.length ? '' : ' arriving'}" data-g="when" data-pin="whenever">${head('Ne zaman olursa', num(wopen.length))}${S.ui.more.when
          ? when.map(i => rowOf(S, i, i.m || i.win)).join('') + moreBtn('when', 'Topla')
          : `<button class="gq-sum" data-more="when"><span class="t">${names || 'Hepsi bitti.'}</span><span class="cv">›</span></button>`}</section>`;
      }
      h += `<section class="gq-sec pad" data-g="days" data-pin="days">${head('Günler')}<div class="gq-days">${[1, 2, 3, 4, 5, 6].map(d => A.dayLine(S, d)).join('')}</div></section>`;
      return h + '<p class="gq-end">Hepsi bu.</p></div>';
    },
    dayLine(S, d){
      const M = S.M, n = M.entries(d).filter(e => !e.done).length, due = M.deadlines().some(i => i.due === d && !i.done);
      return `<button class="gq-dl" data-day="${d}"><span class="gq-dn">${d === 1 ? 'Yarın' : WD[d]}</span>${strip(S, d)}<span class="gq-ld">${due ? '<i class="tag k-due" style="--c:var(--fg-2)"></i>' : ''}${n ? `${num(n)} şey` : ''}</span><span class="cv">›</span></button>`;
    },
    day(S, d){
      const M = S.M, ents = M.entries(d), n = ents.filter(e => !e.done).length;
      return `<div class="sc" data-sc="day${d}"><div class="pad gq-bk"><button class="gq-back" data-back>‹ ${S.ui.from === 'days' ? 'Günler' : 'Bugün'}</button></div>${over(`${WD[d]}, ${DATE(d)}`, n ? `${cap(num(n))} şey planlı.` : 'Planlı bir şey yok.', shapeWords(M, d), '0', '')}${A.railSec(S, d)}
        <section class="gq-sec pad" data-g="day${d}">${head(d === 1 ? 'Yarın' : WD[d], ents.length ? num(n) : '')}${ents.length ? bounded(S, ents, 'd' + d, 5, 'şey') : '<p class="gq-none">Bu güne bir şey koymadık.</p>'}</section><p class="gq-end">Hepsi bu.</p></div>`;
    },
    week(S){
      const M = S.M, mins = d => M.shape(d).reduce((a, e) => a + toM(e.end) - toM(e.h), 0);
      const top = [0, 1, 2, 3, 4, 5, 6].reduce((a, d) => mins(d) > mins(a) ? d : a, 0);
      const dues = M.deadlines().filter(i => !i.done);
      const rows = [0, 1, 2, 3, 4, 5, 6].map(d => {
        const sh = M.shape(d).length, n = M.entries(d).filter(e => !e.done).length, dd = dues.filter(i => i.due === d);
        const words = [sh && `${num(sh)} sabit saat`, n && `${num(n)} şey`].filter(Boolean).join(' · ') || 'boş gün';
        return `<button class="gq-wk" data-day="${d}"><span class="gq-wt"><b>${d === 0 ? 'Bugün' : d === 1 ? 'Yarın' : WD[d]}</b><span>${DATE(d)}</span><span class="cv">›</span></span>${strip(S, d)}<span class="gq-wm">${words}${dd.map(i => ` · <i class="tag k-due" style="--c:var(--fg-2)"></i>${esc(i.t)}`).join('')}</span></button>`;
      }).join('');
      return `<div class="sc" data-sc="week">${over('Bu hafta', mins(top) ? `En dolu gün ${WD[top]}.` : 'Hafta sakin.', dues.length ? `${cap(num(dues.length))} teslim var, en yakını ${dayWord(dues[0].due)}.` : 'Bu hafta teslim yok.', '24%', '')}<section class="gq-sec pad" data-g="week">${rows}</section><p class="gq-end">Sonrası "ne zaman olursa" grubunda.</p></div>`;
    },
    log(S){
      const M = S.M, today = [];
      M.items.forEach(i => {
        (i._pd || []).forEach(d => { if (!i.done) today.push([`${i.t} · ${i.parts.find(p => p[0] === d) ? i.parts.find(p => p[0] === d)[1] + ' saat' : 'pay'}`, i.c, i.k]); });
        if (i.done) today.push([i.t, i.c, i.k]); else if (i.dropped) today.push([i.t, i.c, i.k, 1]);
      });
      const line = ([t, c, k, dropped]) => `<div class="gq-log">${OL.tag({k, c}, 'fill')}<span class="t">${esc(t)}</span>${dropped ? '<span class="m">vazgeçtin</span>' : ''}</div>`;
      const day = (a, b, list) => `<section class="gq-sec pad">${head(`${a} · ${b}`)}${list.length ? list.map(line).join('') : '<p class="gq-none">Bugün kapanan bir şey yok.</p>'}</section>`;
      return `<div class="sc" data-sc="log">${over('Geçmiş', 'Kapanan şeyler.', 'Bitenler ve vazgeçtiklerin, gün gün. Gün bitince bugünküler de buraya gelir.', '24%', '')}${day('Bugün', '28 Kasım', today)}${LOG.map(([a, b, l]) => day(a, b, l)).join('')}<p class="gq-end">Daha eskisi yok, bu bir eskiz.</p></div>`;
    },
    chrome(S){
      const t = S.ui.tab, tab = (k, l) => `<button data-tab="${k}" class="${t === k ? 'on' : ''}">${l}</button>`;
      return `<nav class="gq-nav pad"><div class="gq-tabs" data-pin="nav">${tab('today', 'Bugün')}${tab('days', 'Günler')}${tab('log', 'Geçmiş')}</div><div class="bot-home"></div></nav>`;
    },
    click(S, t){
      let b;
      if ((b = t('[data-rail]'))) { const d = +b.dataset.rail; S.ui.rail[d] = !S.ui.rail[d]; return S.paint(); }
      if ((b = t('[data-day]'))){
        const d = +b.dataset.day;
        if (d === 0) { S.ui.tab = 'today'; return S.paint({dir: 'fade'}); }
        S.ui.from = S.ui.tab; S.ui.day = d; return S.paint({dir: 'in'});
      }
      if (t('[data-back]')) { S.ui.day = null; return S.paint({dir: 'out'}); }
      if ((b = t('[data-tab]'))){
        const k = b.dataset.tab;
        if (k === S.ui.tab && S.ui.day == null) return;
        if (k === S.ui.tab) { S.ui.day = null; return S.paint({dir: 'out'}); }
        S.ui.tab = k; S.ui.day = null; return S.paint({dir: 'fade'});
      }
    },
    async place(S, i, a, g){
      if (S.ui.day != null || S.ui.tab !== 'today') { await S.press('[data-tab="today"]', g); S.ui.tab = 'today'; S.ui.day = null; S.paint({dir: 'fade'}); await wait(320); S.chk(g); }
      if (a === 'today') return S.land(i.id, g, {opener: '[data-more="today"]', open: () => { S.ui.more.today = true; }});
      if (i.due != null) return S.land(i.id, g, {opener: '[data-more="due"]', open: () => { S.ui.more.due = true; }});
      return S.land(i.id, g, S.ui.more.when ? {} : {at: '[data-g="when"]'});
    },
    async tour(S, g){
      await S.land('n2', g, {opener: '[data-more="today"]', open: () => { S.ui.more.today = true; }});
      await S.land('n1', g, {opener: '[data-more="due"]', open: () => { S.ui.more.due = true; }});
      await S.land('n3', g, S.ui.more.when ? {} : {at: '[data-g="when"]'});
      // Monday: the bot opens the day itself, places both, comes back
      await S.press('[data-day="2"]', g);
      S.ui.from = 'today'; S.ui.day = 2; S.paint({dir: 'in'}); await wait(400); S.chk(g);
      await S.land('n5', g, {opener: '[data-rail="2"]', open: () => { S.ui.rail[2] = true; }});
      await S.land('n4', g, {opener: '[data-more="d2"]', open: () => { S.ui.more.d2 = true; }});
      await S.press('[data-back]', g);
      S.ui.day = null; S.paint({dir: 'out'}); await wait(400); S.chk(g);
    }
  };

  // =====================================================================
  // B — Zaman çizgisi: the day as a line from now to midnight
  // =====================================================================
  function timeline(S, d){
    const M = S.M, start = d === 0 ? NOW : 8 * 60, LAST = 23 * 60;
    const ents = M.entries(d);
    const fix = M.shape(d).map(x => ({k: 'fix', s: toM(x.h), e: toM(x.end), x}));
    const own = ents.filter(e => e.i.h && !e.part).map(e => ({k: 'own', s: toM(e.i.h), e: toM(e.i.h) + 120, x: e}));
    const busy = fix.concat(own).filter(b => b.e > start).sort((a, b) => a.s - b.s);
    const free = []; let c = start;
    for (const b of busy) { if (b.s > c) free.push([c, b.s]); c = Math.max(c, b.e); }
    if (c < LAST) free.push([c, LAST]);
    // the bot's suggestions: today's big work goes into the gaps, largest first (P2: planned, not timed)
    const cands = ents.filter(e => !e.i.h && (e.part || e.i.k === 'due')).map((e, n) => ({e, len: e.part ? e.part * 60 : 90, n}))
      .sort((a, b) => b.len - a.len || a.n - b.n);
    const sug = [], left = [];
    for (const k of cands){
      const f = free.find(f => Math.ceil(f[0] / 30) * 30 + k.len <= f[1]);
      if (f) { const s0 = Math.ceil(f[0] / 30) * 30; sug.push({k: 'sug', s: s0, e: s0 + k.len, x: k.e}); f[0] = s0 + k.len; }
      else left.push(k.e);
    }
    const tray = ents.filter(e => !e.i.h && (left.includes(e) || !(e.part || e.i.k === 'due')));
    return {start, evs: busy.concat(sug).sort((a, b) => a.s - b.s), tray};
  }
  const B = {
    lift: true,
    ui: () => ({d: 0, tray: false, more: {}}),
    home: S => { S.ui.d = 0; S.ui.tray = false; },
    view(S){
      const M = S.M, d = S.ui.d, T = timeline(S, d), s = todaySentence(M);
      const n = M.entries(d).filter(e => !e.done).length;
      const date = d === 0 ? `Bugün · ${WD[0]}, ${DATE(0)}` : `${d === 1 ? 'Yarın · ' : ''}${WD[d]}, ${DATE(d)}`;
      const h1 = d === 0 ? s.h1 : n ? `${cap(num(n))} şey planlı.` : 'Planlı bir şey yok.';
      const sub = d === 0 ? (M.clash(0).length ? `${at(M.clash(0)[0])} iki şey çakışıyor.` : s.sub) : shapeWords(M, d);
      const wAll = M.wheneverAll().length, wn = M.whenever().filter(i => !i.done).length;
      const chips = (d > 0 ? '<button class="gb-chip" data-today>Bugüne dön</button>' : '') +
        (wAll ? `<button class="gb-chip${M.whenever().length ? '' : ' arriving'}" data-when data-g="when" data-pin="counter">Ne zaman olursa · ${num(wn)}</button>` : '');
      const arr = (n, ch) => (n < 0 ? d > 0 : d < 6) ? `<button class="gb-arr" data-step="${n}" aria-label="${n < 0 ? 'Önceki gün' : 'Sonraki gün'}">${ch}</button>` : '<span class="gb-arr off"></span>';
      return `<header class="gb-head pad"><div class="gb-top"><p class="gb-date">${date}</p><div class="gb-sw" data-pin="switcher">${arr(-1, '‹')}${arr(1, '›')}</div></div>
        <h1>${h1}</h1><p class="gb-sub">${sub}</p>${chips ? `<div class="gb-chips">${chips}</div>` : ''}</header>
        <div class="sc gb-sc" data-sc="d${d}"><div class="gb-tl">${B.segs(S, d, T)}</div></div>`;
    },
    segs(S, d, T){
      const M = S.M, out = [], END = 24 * 60, groups = [];
      for (const e of T.evs){ const g = groups[groups.length - 1]; if (g && e.s < g.e) { g.list.push(e); g.e = Math.max(g.e, e.e); } else groups.push({s: e.s, e: e.e, list: [e]}); }
      let c = T.start, gapPin = true;
      const seg = (k, tm, body, x = '') => `<div class="gb-seg s-${k}"${x}><span class="tm">${tm}</span><i class="dot"></i><div class="cnt">${body}</div></div>`;
      const gap = (a, b) => { const p = gapPin ? ' data-pin="gap"' : ''; gapPin = false; return seg('gap', '', `<span${p}>boş · ${dur(b - a)}</span>`); };
      if (d === 0) out.push(seg('now', fmt(NOW), '<span class="gb-nowl"></span><span>şimdi</span>', ' data-pin="now"'));
      for (const g of groups){
        if (g.s - c >= 30) out.push(gap(c, g.s));
        const clash = g.list.length > 1;
        const h = Math.round(Math.max(52, Math.min(110, (g.e - g.s) * .5)));
        out.push(seg(clash ? 'grp' : g.list[0].k, fmt(g.s), `<div class="gb-grp"${clash ? ' data-pin="clash"' : ''} style="--h:${h}px">${g.list.map(e => B.ev(S, e, clash)).join('')}</div>`));
        c = Math.max(c, g.e);
      }
      if (END - c >= 30) out.push(gap(c, END));
      const ahead = M.deadlines().filter(i => i.due > d && !i.done), days = [...new Set(ahead.map(i => i.due))];
      const marks = days.length ? `<button class="gb-marks" data-marks aria-label="Teslimler">${days.slice(0, 4).map(x => `<span class="gb-mk"><i class="tag k-due" style="--c:var(--fg-2)"></i>${OL.SHORT[x]} →</span>`).join('')}${days.length > 4 ? `<span class="gb-mk">+${days.length - 4}</span>` : ''}</button>` : '';
      out.push(seg('end', '24:00', `<span class="gb-endt">gün biter</span>${marks}`, ` data-g="marks"${marks ? ' data-pin="marks"' : ''}`));
      return out.join('');
    },
    ev(S, e, clash){
      const span = `${fmt(e.s)}–${fmt(e.e)}`;
      if (e.k === 'fix'){
        const x = e.x;
        return `<div class="gb-ev fix${clash ? ' clash' : ''}${x.id ? S.cls(x.id) : ''}"${x.id ? ` data-id="${x.id}"` : ''}><span class="gb-b"><span class="t">${esc(x.t)}</span><span class="m">${x.h}–${x.end}</span></span></div>`;
      }
      const en = e.x, i = en.i;
      if (en.done) return doneOf(S, en);
      const m = e.k === 'sug' ? `öneri · ${span}${i.due === en.d ? (en.d === 0 && i.m ? ' · teslim ' + i.m.replace('bu gece ', '') : ' · teslim günü') : ''}` : [i.h, i.m].filter(Boolean).join(' · ');
      return `<div class="it gb-ev ${e.k}${S.cls(i.id, en.key)}" data-id="${en.key}"${e.k === 'sug' ? ' data-pin="sugg"' : ''}>${markBtn(en.key, i)}<button class="body gb-b" data-open="${i.id}"><span class="t">${esc(i.t)}${e.k === 'sug' && en.part ? ` · ${en.part} saat` : ''}</span><span class="m">${esc(m)}</span></button></div>`;
    },
    chrome(S){
      const d = S.ui.d, T = timeline(S, d), open = T.tray.filter(e => !e.done), o = S.ui.tray;
      const lab = `${d === 0 ? 'Bugün' : d === 1 ? 'Yarın' : WD[d]}, saati yok`;
      const names = open.map(e => esc(e.i.t)).join(', ') || 'Saati olmayan bir şey yok.';
      return `<div class="gb-bar pad"><div class="gb-tray${o ? ' open' : ''}" data-g="tray" data-pin="tray">
        <button class="gb-th" data-tray aria-expanded="${o}"><span class="gb-t1"><span class="lab">${lab}</span><span class="gb-n">${num(open.length)}</span><span class="cv">${o ? '⌄' : '⌃'}</span></span>${o ? '' : `<span class="gb-names">${names}</span>`}</button>
        ${o ? `<div class="gb-tp" data-sc="tray">${T.tray.length ? `<div class="pills">${T.tray.map(e => pillOf(S, e)).join('')}</div>` : '<p class="gq-none">Saati olmayan bir şey yok.</p>'}</div>` : ''}</div><div class="bot-home"></div></div>`;
    },
    step(S, n){ S.ui.d = Math.max(0, Math.min(6, S.ui.d + n)); S.paint({dir: n > 0 ? 'in' : 'out'}); },
    click(S, t){
      let b;
      if ((b = t('[data-step]'))) return B.step(S, +b.dataset.step);
      if (t('[data-today]')) { S.ui.d = 0; return S.paint({dir: 'out'}); }
      if (t('[data-tray]')) { S.ui.tray = !S.ui.tray; return S.paint(); }
      if (t('[data-marks]')) return S.list('Teslimler', () => S.M.deadlines(), i => cd(i.due));
      if (t('[data-when]')) return S.list('Ne zaman olursa', () => S.M.whenever(), i => i.m || i.win);
    },
    async place(S, i, a, g){
      if (S.ui.d !== 0) { await S.press('[data-today]', g); S.ui.d = 0; S.paint({dir: 'out'}); await wait(400); S.chk(g); }
      if (a === 'today') return S.land(i.id, g, {opener: '[data-tray]', open: () => { S.ui.tray = true; }});
      return S.land(i.id, g, {at: i.due != null ? '[data-g="marks"]' : '[data-g="when"]'});
    },
    async tour(S, g){
      await S.land('n2', g);
      await S.land('n1', g, {at: '[data-g="marks"]'});
      await S.land('n3', g, {at: '[data-g="when"]'});
      // Monday: the bot turns the days itself, places both, and returns to today
      for (let k = 0; k < 2; k++) { await S.press('[data-step="1"]', g); B.step(S, 1); await wait(400); S.chk(g); }
      await S.land('n5', g);
      await S.land('n4', g, S.ui.tray ? {} : {at: '[data-g="tray"]'});
      await S.press('[data-today]', g);
      S.ui.d = 0; S.paint({dir: 'out'}); await wait(400); S.chk(g);
    }
  };

  // =====================================================================
  // C — Alanlar: the load grouped by life area, as bounded cards
  // =====================================================================
  const C = {
    ui: () => ({area: null, rail: false, more: {}}),
    home: S => { S.ui.area = null; S.ui.rail = false; },
    view(S){ return S.ui.area ? C.area(S, S.ui.area) : C.home2(S); },
    shapeText(S){
      const M = S.M, xs = M.shape(0).map(e => ({h: e.h, t: e.t})).concat(M.entries(0).filter(e => e.i.h && !e.part && !e.done).map(e => ({h: e.i.h, t: e.i.t})))
        .sort((a, b) => a.h.localeCompare(b.h));
      const gs = [];
      xs.forEach(x => { const g = gs[gs.length - 1]; if (g && g[0].h === x.h) g.push(x); else gs.push([x]); });
      return gs.map(g => g.length > 1 ? `${at(g[0].h)} ${num(g.length)} şey var` : `${g[0].h} ${esc(g[0].t)}`).join(' · ') || 'Bugün sabit bir şey yok';
    },
    home2(S){
      const M = S.M, s = todaySentence(M), o = S.ui.rail;
      const week = [1, 2, 3, 4, 5, 6].map(d => `<div class="gc-wk"><span class="d">${OL.SHORT[d]}</span><span class="x">${M.shape(d).map(e => `<span${e.id ? ` data-id="${e.id}" class="gc-x${S.cls(e.id)}"` : ''}>${e.h} ${esc(e.t)}</span>`).join(' · ') || '<span class="none">sabit bir şey yok</span>'}</span></div>`).join('');
      const box = o ? `<div class="gc-box">${rail(S, 0).html}<p class="lab gc-wl">Bu hafta</p>${week}</div>` : '';
      return `<div class="sc" data-sc="home">${over('Cumartesi, 28 Kasım', s.h1, s.sub, M.todayLeft() > 5 ? '30%' : '42%', 'over')}
        <section class="gq-sec pad gc-shape" data-g="rail"><button class="gc-line${o ? ' on' : ''}" data-rail data-pin="shapeline" aria-expanded="${o}"><i class="tag k-fixed" style="--c:var(--fg-3)"></i><span class="t">${C.shapeText(S)}</span><span class="cv">${o ? 'Topla' : '›'}</span></button>${box}</section>
        <section class="gq-sec pad" data-g="grid"><div class="gc-grid">${C.cards(S)}</div></section><p class="gq-end">Alanları bot seçiyor.</p></div>`;
    },
    cards(S){
      const M = S.M;
      return AREAS.filter(a => M.all().some(i => i.area === a)).map(a => {
        const open = M.open().filter(i => i.area === a);
        const today = M.entries(0).filter(e => e.i.area === a && !e.done);
        const dl = M.deadlines().find(i => i.area === a && !i.done);
        const any = M.live().some(i => !isFixed(i) && i.area === a);
        const li = today.slice(0, 2).map(e => `<span class="gc-li">${OL.tag(e.i)}<span>${esc(e.i.t)}${e.part ? ` · ${e.part} saat` : ''}</span></span>`).join('');
        return `<button class="gc-card${any ? '' : ' arriving'}" data-area="${a}" data-pin="card"><span class="gc-top"><span class="gc-name">${a}</span><span class="gc-n">${open.length ? num(open.length) : 'bitti'}</span></span>
          <span class="gc-list">${li || '<span class="gc-li none">Bugün bir şey yok</span>'}${today.length > 2 ? `<span class="gc-li more">+${today.length - 2} bugün</span>` : ''}</span>${dl ? `<span class="gc-chip" data-pin="chip">${OL.tag(dl)}<span>${dl.due ? `${OL.SHORT[dl.due]} · ${dl.due} gün` : 'Bugün'}</span></span>` : ''}</button>`;
      }).join('');
    },
    area(S, a){
      const M = S.M, mine = i => i.area === a;
      const today = M.entries(0).filter(e => mine(e.i));
      const due = M.deadlines().filter(mine);
      const plan = M.live().filter(i => mine(i) && !isFixed(i) && i.due == null && !i.parts.length && i.plan > 0).sort((x, y) => x.plan - y.plan);
      const when = M.whenever().filter(mine);
      const t = today.filter(e => !e.done).length, dn = due.filter(i => !i.done).length, wn = when.filter(i => !i.done).length;
      const sub = cap([t && `bugün ${num(t)} şey`, dn && `${num(dn)} teslim`, plan.length && `${num(plan.length)} planlı`, wn && `${num(wn)} şey ne zaman olursa`].filter(Boolean).join(', ')) || 'Burada bir şey kalmadı';
      const sec = (k, lab, n, body) => body ? `<section class="gq-sec pad" data-g="a-${k}">${head(lab, n)}${body}</section>` : '';
      return `<div class="sc" data-sc="area-${a}" data-pin="area"><div class="pad gq-bk"><button class="gq-back" data-back>‹ Alanlar</button></div>${over('Alan', a, sub + '.', '0', '')}
        ${sec('today', 'Bugün', num(t), today.length ? bounded(S, today, 'today', 4, 'şey') : '')}
        ${sec('due', 'Teslimler', num(dn), boundedRows(S, due, 'due', 4, 'teslim', i => dueOf(S, i)))}
        ${sec('plan', 'Planlı', num(plan.length), boundedRows(S, plan, 'plan', 4, 'şey', i => rowOf(S, i, OL.cap(dayWord(i.plan)))))}
        ${sec('when', 'Ne zaman olursa', num(wn), boundedRows(S, when, 'when', 4, 'şey', i => rowOf(S, i, i.m || i.win)))}<p class="gq-end">Hepsi bu.</p></div>`;
    },
    chrome: () => '<div class="gc-bar pad"><div class="bot-home"></div></div>',
    click(S, t){
      let b;
      if (t('[data-rail]')) { S.ui.rail = !S.ui.rail; return S.paint(); }
      if ((b = t('[data-area]'))) { S.ui.area = b.dataset.area; S.ui.more = {}; return S.paint({dir: 'in'}); }
      if (t('[data-back]')) { S.ui.area = null; return S.paint({dir: 'out'}); }
    },
    async place(S, i, a, g){
      if (!S.ui.area) { S.ui.area = i.area; S.paint({dir: 'in'}); await wait(400); S.chk(g); }
      const k = a === 'today' ? 'today' : i.due != null ? 'due' : 'when';
      return S.land(i.id, g, {opener: `[data-more="${k}"]`, open: () => { S.ui.more[k] = true; }});
    },
    async tour(S, g){
      for (const [id, a] of [['n2', 'Okul'], ['n1', 'Okul'], ['n4', 'Alışveriş'], ['n3', 'Alışveriş']]) await S.land(id, g, {at: `[data-area="${a}"]`});
      // the Monday appointment is shape: the bot opens the shape line, places it in the week, closes it
      await S.press('[data-rail]', g); S.ui.rail = true; S.paint(); await wait(340); S.chk(g);
      await S.land('n5', g);
      await wait(500); S.chk(g);
      await S.press('[data-rail]', g); S.ui.rail = false; S.paint(); await wait(340); S.chk(g);
    }
  };

  // ---------- the module ----------
  OL.proto({
    id: 'grouping',
    title: 'Gruplama',
    question: 'Ana ekran aşağı doğru uzamadan nasıl gruplanır ve ders programı nerede durur?',
    note: `<p>Akış netti ama yük arttıkça yalnızca aşağı uzuyordu; bu da yapılacaklar listesinin kaygısını geri getirir. Üç varyant aynı veriyi üç farklı mantıkla sınırlıyor: <b>A</b> zamana göre evler (bugün, teslimler, ne zaman olursa, günler), <b>B</b> takvim gibi saatin kendisi, <b>C</b> hayatın alanları.</p>
<p>Üçünde de ders programı iş değil, şekil: işareti yok, tiklenmiyor, yalnızca geçiyor (P1). Cuma teslimli iş Cuma'da yaşamıyor; teslimlerde geri sayımla duruyor ve yalnızca planlandığı ya da teslim olduğu günde görünüyor (P2). Her grup birkaç şey ve dürüst bir sayı gösteriyor, büyüme sayıya gidiyor, sayfanın boyuna değil (P8).</p>
<p>Denemek için: hafif güne, sonra dolu haftaya bak. Dönem projesini bul. Lineer cebir quiz'ini aç ve "Bugün" de, nereye geldiğini izle. Sonra bota dokun ve botun beş yeni şeyi nereye koyduğunu takip et.</p>`,
    ask: [
      {id: 'grouping-1', q: 'Dolu haftada hangisi sana en az yük gibi geldi, neden?'},
      {id: 'grouping-2', q: 'Ders programını ana ekranda görmek istiyor musun, yoksa yalnızca plan yapılırken mi lazım?'}
    ],
    css: `
.p-grouping .gw{position:absolute;inset:0;overflow:hidden}
.p-grouping .vw{position:absolute;inset:0;display:flex;flex-direction:column;background:var(--ink)}
.p-grouping .vw.leaving{pointer-events:none}
.p-grouping .sc{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;padding-bottom:120px;scrollbar-width:none}
.p-grouping .sc::-webkit-scrollbar{display:none}
.p-grouping .sc>*{flex:none}
.p-grouping .over{padding-top:24px}
.p-grouping .arriving{opacity:0}
.p-grouping .gq-sec,.p-grouping .gq-rl,.p-grouping .gc-card,.p-grouping .gb-chip,.p-grouping .gc-x{transition:opacity .35s var(--ease)}
.p-grouping .landed:not(.it){animation:land .5s var(--spring)}
.p-grouping .bump{animation:gq-bump .5s var(--spring)}
@keyframes gq-bump{from{transform:scale(1.035)}}
.p-grouping .cv{flex:none;color:var(--fg-3);font-size:13px;font-weight:600}

/* sections and heads */
.p-grouping .gq-sec{display:flex;flex-direction:column;gap:8px;margin-top:24px}
.p-grouping .gq-head{display:flex;align-items:center;justify-content:space-between;min-height:20px}
.p-grouping .gq-n{font-size:12px;font-weight:650;color:var(--fg-3)}
.p-grouping .gq-none{color:var(--fg-3);font-size:14px;padding-block:4px}
.p-grouping .gq-end{text-align:center;color:var(--fg-3);font-size:13px;padding:24px 18px 0}
.p-grouping .gq-tog{min-height:44px;margin:-12px -10px;padding:0 10px;font-size:12px;font-weight:650;color:var(--fg-2)}
.p-grouping .pill .body{align-items:stretch}
.p-grouping .gq-more{width:100%;min-height:44px;border-radius:14px;border:1px dashed var(--line-2);color:var(--fg-2);font-size:14px;font-weight:600;text-align:center;padding:0 12px}
.p-grouping .pills .gq-more{min-height:46px}
@media (hover:hover){.p-grouping .gq-more:hover,.p-grouping .gq-sum:hover,.p-grouping .gq-dl:hover,.p-grouping .gq-wk:hover{background:var(--fill-2)}}
.p-grouping .gq-bk{padding-top:12px}
.p-grouping .gq-back{min-height:44px;padding-right:16px;font-size:15px;font-weight:650;color:var(--fg-2)}
.p-grouping .gq-bk+.over{padding-top:8px}
.p-grouping .gq-list{display:flex;flex-direction:column;gap:8px}

/* the rail (A, C): the day's shape, quiet, in clock order */
.p-grouping .gq-rail{position:relative;display:flex;flex-direction:column}
.p-grouping .gq-rail::before{content:"";position:absolute;left:5px;top:16px;bottom:16px;width:1px;background:var(--line-2)}
.p-grouping .gq-rl{position:relative;display:flex;align-items:center;gap:10px;min-height:32px;padding-left:24px;font-size:14px;font-weight:600;color:var(--fg-2);min-width:0}
.p-grouping .gq-rl>i{position:absolute;left:1px;top:50%;width:9px;height:9px;margin-top:-4.5px;border-radius:2px;background:var(--c,var(--fg-3))}
.p-grouping .gq-rl .h{flex:none;font-variant-numeric:tabular-nums;font-weight:700;color:var(--fg-2)}
.p-grouping .gq-rl .t{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gq-rl .m{margin-left:auto;flex:none;font-size:12px;color:var(--fg-3);font-variant-numeric:tabular-nums}
.p-grouping .gq-rl.gap{color:var(--fg-3);font-weight:500}
.p-grouping .gq-rl.gap .h{color:var(--fg-3);font-weight:600}
.p-grouping .gq-rl.gap>i{background:var(--ink);border:1px solid var(--fg-4);border-radius:50%}
.p-grouping .gq-rl.now{color:var(--fg)}
.p-grouping .gq-rl.now .h{color:var(--fg)}
.p-grouping .gq-rl.now>i{background:var(--fg);border-radius:50%}
.p-grouping .gq-rl.clash>i{box-shadow:0 0 0 2px var(--ink),0 0 0 3.5px var(--butter)}
.p-grouping .gq-rl.span>i{background:var(--fg-3)}

/* deadline rows: the countdown on the right */
.p-grouping .gq-due{display:flex;align-items:center;min-height:56px;border-radius:14px;background:var(--fill-2);border:1px solid var(--line);padding-right:14px}
.p-grouping .gq-dt{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px;padding-block:8px}
.p-grouping .gq-due .t{font-size:15px;font-weight:650}
.p-grouping .gq-due .m{font-size:12.5px}
.p-grouping .gq-cd{flex:none;font-size:13px;font-weight:650;color:var(--fg-2);font-variant-numeric:tabular-nums;white-space:nowrap}

/* whenever summary, day lines, week rows (A) */
.p-grouping .gq-sum{display:flex;align-items:center;gap:10px;width:100%;min-height:48px;padding:0 14px;border-radius:14px;border:1px solid var(--line);background:var(--fill-2);font-size:14px;font-weight:600;color:var(--fg-2)}
.p-grouping .gq-sum .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gq-days{display:flex;flex-direction:column}
.p-grouping .gq-dl{display:grid;grid-template-columns:96px 72px minmax(0,1fr) 12px;align-items:center;gap:12px;width:100%;min-height:44px;border-top:1px solid var(--line);border-radius:0;padding-inline:2px}
.p-grouping .gq-dl:first-child{border-top:0}
.p-grouping .gq-dn{font-size:15px;font-weight:650}
.p-grouping .gq-ld{display:flex;align-items:center;justify-content:flex-end;gap:8px;font-size:13px;font-weight:600;color:var(--fg-2);white-space:nowrap;overflow:hidden}
.p-grouping .gq-ld .tag,.p-grouping .gq-wm .tag{width:8px;height:8px;display:inline-block}
.p-grouping .gq-strip{position:relative;display:block;height:8px}
.p-grouping .gq-strip::before{content:"";position:absolute;left:0;right:0;top:50%;height:1px;background:var(--line-2)}
.p-grouping .gq-strip i{position:absolute;top:0;bottom:0;border-radius:2px;background:var(--fg-3)}
.p-grouping .gq-strip b{position:absolute;top:-3px;bottom:-3px;width:2px;margin-left:-1px;border-radius:1px;background:var(--fg)}
.p-grouping .gq-wk{display:flex;flex-direction:column;gap:8px;width:100%;padding:12px 2px 14px;border-top:1px solid var(--line);border-radius:0}
.p-grouping .gq-wk:first-child{border-top:0}
.p-grouping .gq-wt{display:flex;align-items:baseline;gap:8px}
.p-grouping .gq-wt b{font-size:16px;font-weight:700}
.p-grouping .gq-wt span{font-size:13px;color:var(--fg-3)}
.p-grouping .gq-wt .cv{margin-left:auto}
.p-grouping .gq-wk .gq-strip{height:10px}
.p-grouping .gq-wm{font-size:13px;font-weight:550;color:var(--fg-2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.p-grouping .gq-wm .tag{margin:0 4px 0 2px;vertical-align:1px}
.p-grouping .gq-log{display:flex;align-items:center;gap:14px;min-height:36px;padding-left:16px;color:var(--fg-3);font-size:14px}
.p-grouping .gq-log .tag{width:10px;height:10px;opacity:.55}
.p-grouping .gq-log .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gq-log .m{font-size:12px;color:var(--fg-4)}

/* nav (A) */
.p-grouping .gq-nav{position:absolute;left:0;right:0;bottom:0;z-index:5;display:flex;align-items:center;justify-content:space-between;gap:12px;padding-block:12px 16px;background:var(--ink);border-top:1px solid var(--line)}
.p-grouping .gq-tabs{display:flex;gap:4px;padding:4px;border-radius:26px;background:var(--raise);border:1px solid var(--line);min-width:0}
.p-grouping .gq-tabs button{min-height:44px;padding:0 16px;border-radius:22px;font-size:14px;font-weight:650;color:var(--fg-2);white-space:nowrap;transition:background .25s var(--ease),color .25s}
.p-grouping .gq-tabs button.on{background:var(--fill-3);color:var(--fg)}
@container (max-width:370px){.p-grouping .gq-tabs button{padding:0 13px}.p-grouping .gq-dl{grid-template-columns:88px 64px minmax(0,1fr) 12px}}

/* B: header, switcher, timeline, tray */
.p-grouping .gb-head{flex:none;display:flex;flex-direction:column;padding-top:12px;padding-bottom:12px;border-bottom:1px solid var(--line)}
.p-grouping .gb-top{display:flex;align-items:center;gap:12px;min-height:44px}
.p-grouping .gb-date{flex:1;min-width:0;font-size:13px;font-weight:600;color:var(--fg-3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.p-grouping .gb-sw{display:flex;gap:8px}
.p-grouping .gb-arr{width:44px;height:44px;border-radius:50%;background:var(--fill);display:grid;place-items:center;text-align:center;font-size:22px;line-height:1;color:var(--fg)}
.p-grouping .gb-arr.off{background:none}
.p-grouping .gb-head h1{margin-top:4px;font-size:26px;line-height:1.12;font-weight:700;letter-spacing:-.02em;text-wrap:balance}
.p-grouping .gb-sub{margin-top:6px;color:var(--fg-2);font-size:15px}
.p-grouping .gb-chips{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}
.p-grouping .gb-chip{min-height:36px;padding:0 14px;border-radius:18px;background:var(--fill);border:1px solid var(--line);font-size:13px;font-weight:650;color:var(--fg-2)}
.p-grouping .gb-sc{padding-top:12px}
.p-grouping .gb-tl{position:relative;padding:0 18px;display:flex;flex-direction:column;gap:8px}
.p-grouping .gb-tl::before{content:"";position:absolute;left:71px;top:8px;bottom:12px;width:1px;background:var(--line-2)}
.p-grouping .gb-seg{position:relative;display:grid;grid-template-columns:44px 20px minmax(0,1fr);align-items:start}
.p-grouping .gb-seg .tm{padding-top:4px;text-align:right;font-size:12px;font-weight:700;color:var(--fg-3);font-variant-numeric:tabular-nums}
.p-grouping .gb-seg .dot{justify-self:center;margin-top:9px;width:7px;height:7px;border-radius:2px;background:var(--fg-3)}
.p-grouping .gb-seg .cnt{min-width:0;padding-left:8px}
.p-grouping .s-now .tm{color:var(--fg)}
.p-grouping .s-now .dot{background:var(--fg);border-radius:50%;width:9px;height:9px;margin-top:8px}
.p-grouping .s-now .cnt{display:flex;align-items:center;gap:8px;min-height:24px;font-size:12px;font-weight:700;color:var(--fg)}
.p-grouping .gb-nowl{flex:1;height:1px;background:var(--fg-3);order:2}
.p-grouping .s-gap{min-height:28px}
.p-grouping .s-gap .dot{width:1px;height:28px;margin-top:0;border-radius:0;background:var(--ink);border-left:1px dashed var(--fg-3)}
.p-grouping .s-gap .cnt{padding-top:5px;font-size:13px;color:var(--fg-3);font-weight:500}
.p-grouping .s-end .dot{border-radius:50%;background:var(--ink);border:1px solid var(--fg-3)}
.p-grouping .s-end .cnt{display:flex;align-items:flex-start;justify-content:space-between;gap:8px;flex-wrap:wrap}
.p-grouping .gb-endt{padding-top:4px;font-size:13px;color:var(--fg-3)}
.p-grouping .gb-marks{display:flex;flex-wrap:wrap;justify-content:flex-end;gap:6px;min-height:44px;margin-top:-10px;padding-top:8px;border-radius:12px}
.p-grouping .gb-mk{display:inline-flex;align-items:center;gap:6px;height:28px;padding:0 10px;border-radius:14px;background:var(--fill);border:1px solid var(--line);font-size:12px;font-weight:650;color:var(--fg-2)}
.p-grouping .gb-mk .tag{width:8px;height:8px}
.p-grouping .gb-grp{display:flex;gap:6px;min-height:var(--h)}
.p-grouping .gb-grp>*{flex:1;min-width:0}
.p-grouping .gb-ev{display:flex;align-items:stretch;min-height:var(--h);border-radius:14px;border:1px solid var(--line);background:var(--fill-2)}
.p-grouping .gb-ev.fix{border-style:dashed;padding-left:14px;color:var(--fg-2)}
.p-grouping .gb-ev.fix.clash{border-color:var(--butter)}
.p-grouping .gb-ev.sug{border-style:dashed;border-color:var(--line-2);background:none}
.p-grouping .gb-ev .mark{align-self:flex-start;min-height:48px}
.p-grouping .it .gb-b,.p-grouping .gb-b{flex:1;min-width:0;display:flex;flex-direction:column;align-items:stretch;justify-content:flex-start;gap:2px;padding:12px 12px 10px 0}
.p-grouping .gb-b .t{font-size:14px;font-weight:650;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gb-b .m{font-size:12px;color:var(--fg-3);font-weight:550;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gb-ev.sug .m{color:var(--fg-2)}
.p-grouping .gb-bar{position:absolute;left:0;right:0;bottom:0;z-index:5;display:flex;align-items:flex-end;gap:12px;padding-block:12px 16px;background:var(--ink);border-top:1px solid var(--line)}
.p-grouping .gb-tray{flex:1;min-width:0;display:flex;flex-direction:column;border-radius:20px;background:var(--raise);border:1px solid var(--line)}
.p-grouping .gb-th{display:flex;flex-direction:column;justify-content:center;gap:2px;width:100%;min-height:58px;padding:8px 16px}
.p-grouping .gb-t1{display:flex;align-items:center;gap:8px}
.p-grouping .gb-t1 .lab{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.p-grouping .gb-n{font-size:12px;font-weight:700;color:var(--fg-2)}
.p-grouping .gb-names{font-size:14px;font-weight:600;color:var(--fg-2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.p-grouping .gb-tp{max-height:min(46vh,300px);overflow-y:auto;padding:0 8px 8px;scrollbar-width:none}
.p-grouping .gb-tp .gq-none{padding:0 8px 8px}
.p-grouping .gb-tp .pills{gap:6px;grid-template-columns:repeat(2,minmax(0,1fr))}

/* C: shape line, area cards, area view */
.p-grouping .gc-shape{gap:0}
.p-grouping .gc-line{display:flex;align-items:center;gap:12px;width:100%;min-height:48px;padding:0 14px;border-radius:14px;background:var(--fill-2);border:1px solid var(--line);font-size:14px;font-weight:600;color:var(--fg-2)}
.p-grouping .gc-line .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gc-line .tag{width:9px;height:9px}
.p-grouping .gc-box{padding:12px 2px 4px;animation:gq-open .3s var(--ease)}
@keyframes gq-open{from{opacity:0;transform:translateY(-4px)}}
.p-grouping .gc-wl{margin:16px 0 6px}
.p-grouping .gc-wk{display:grid;grid-template-columns:36px minmax(0,1fr);gap:8px;padding-block:5px;font-size:13px;line-height:1.4;color:var(--fg-2)}
.p-grouping .gc-wk .d{font-weight:700;color:var(--fg-3)}
.p-grouping .gc-wk .none{color:var(--fg-4)}
.p-grouping .gc-x{display:inline-block}
.p-grouping .gc-grid{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.p-grouping .gc-card{display:flex;flex-direction:column;gap:10px;min-width:0;min-height:148px;padding:14px;border-radius:18px;background:var(--fill);border:1px solid var(--line)}
@media (hover:hover){.p-grouping .gc-card:hover{background:var(--fill-3)}.p-grouping .gc-line:hover{background:var(--fill)}}
.p-grouping .gc-top{display:flex;align-items:baseline;justify-content:space-between;gap:8px}
.p-grouping .gc-name{font-size:17px;font-weight:700;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gc-n{flex:none;font-size:12px;font-weight:650;color:var(--fg-3)}
.p-grouping .gc-list{display:flex;flex-direction:column;gap:6px}
.p-grouping .gc-li{display:flex;align-items:center;gap:8px;min-width:0;font-size:13.5px;font-weight:600;color:var(--fg)}
.p-grouping .gc-li>span{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gc-li .tag{width:9px;height:9px}.p-grouping .gc-li .k-block{width:13px}
.p-grouping .gc-li.none,.p-grouping .gc-li.more{color:var(--fg-3);font-weight:500}
.p-grouping .gc-chip{margin-top:auto;align-self:flex-start;display:inline-flex;align-items:center;gap:8px;max-width:100%;height:26px;padding:0 10px;border-radius:13px;background:var(--fill-2);border:1px solid var(--line);font-size:12px;font-weight:650;color:var(--fg-2)}
.p-grouping .gc-chip>span{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-grouping .gc-chip .tag{width:8px;height:8px}
.p-grouping .gc-bar{position:absolute;right:0;bottom:0;z-index:5;display:flex;justify-content:flex-end;padding-block:12px 16px;pointer-events:none}
`,
    variants: [
      {
        id: 'a', name: 'Gün rayı',
        bet: 'Zamanla ilgili dört ev (bugün, teslimler, ne zaman olursa, şekil) her yükte aynı kalır. Büyüme sayılara gider, ana ekran en fazla iki ekran olur.',
        plus: [
          'Dolu haftada bile ana ekran iki ekranı geçmiyor; her grup kendi boyunu söylüyor.',
          'Teslim, plan ve şekil ayrı yerlerde, birbirine karışmıyor (P1, P2).',
          'Başka bir gün aynı düzende açılıyor; bir kez öğreniyorsun.',
          'Günler ve Geçmiş gerçek yerler, nav süs için değil.'
        ],
        minus: [
          'Dört blok alt alta: kısa ama yine bir liste hissi var.',
          'Bugün sınırlı olunca bazı küçük şeyler bir dokunuşun arkasında kalıyor.',
          'Ray ve Günler çubukları aynı bilgiyi iki ayrı biçimde söylüyor.'
        ],
        pins: {
          over: {t: 'Genel bakış', b: 'Ekran işlerle değil durumla başlıyor: bugün kaç şey sende, gerisi bende mi, çakışma var mı. Hafif günde yüksek ve ferah, dolu günde kısalıyor ama kaybolmuyor.', d: ''},
          rail: {t: 'Günün şekli', b: 'Dersler ve randevular iş değil, saat sırasıyla ince bir rayda duruyor (P1). Şimdi işareti ve boş aralıklar adıyla yazıyor: "12:40–17:00 boş". Üçten fazla sabit saat varsa birbirine yakın olanlar tek satıra iniyor, "Hepsi" ile açılıyor.', d: 'Boş aralıkların yazılması plan yapmana yardım ediyor mu, yoksa fazladan bir katman mı?'},
          today: {t: 'Bugün, sınırlı', b: 'Bugüne planlı ya da bugün teslim olan şeyler (P2). En fazla beşi görünüyor. Dönem projesi burada bütün haliyle değil, bugünkü 3 saatlik payıyla duruyor; soldaki işaret yalnızca bu payı bitiriyor.', d: 'Beş doğru sınır mı? Küçük bir hap da bir kart kadar yer sayılıyor.'},
          more: {t: 'Dürüst sayı', b: '"Üç şey daha" sakladığını söylüyor. Dokununca aynı yerde açılıyor, "Topla" ile kapanıyor. Bot gizli kısma bir şey koyacaksa önce burayı kendisi açıyor (P7).', d: ''},
          deadline: {t: 'Teslimler', b: 'Teslimi olan her şey burada, en yakın üçü geri sayımla: "Pazar · 1 gün". Altında bir gün seçilip seçilmediği yazıyor. Cuma teslimli proje Cuma\'da değil burada yaşıyor. Birini açıp "Bugün" dersen Bugün grubuna da geliyor.', d: '"Gün seçmedik" cümlesi sana baskı gibi mi okunuyor, yoksa sakin bir bilgi mi?'},
          whenever: {t: 'Ne zaman olursa', b: 'Günü olmayan şeyler tek satır: sayı ve iki isim. Dokununca yerinde açılıyor. Bot bunları hafif günlerde önerecek.', d: ''},
          days: {t: 'Günler', b: 'Önümüzdeki günler birer satır. Çubuk o günün şeklinin ne kadar dolu olduğunu gösteriyor, sağda kaç şey planlı, teslim varsa küçük bir elmas. Dokununca o gün aynı düzende açılıyor, geri dönüş solda üstte.', d: 'Çubuk tek bakışta okunuyor mu, yoksa "üç ders" yazmak daha mı net?'},
          nav: {t: 'Gezinme', b: 'Üç gerçek yer: Bugün, Günler (haftanın şekli ve yükü yan yana) ve Geçmiş (biten ve vazgeçilen şeyler, gün gün, toplam yok). Botun evi sağda, başparmağın altında.', d: 'Günler sekmesi ana ekrandaki Günler bloğuyla örtüşüyor. İkisi birden gerekli mi?'},
          bot: {t: 'Bot', b: 'Yeni şeyleri tek tek gruplarına götürüyor. Pazartesiye bir şey koyacaksa o güne kendisi giriyor, sıkışık rayı açıyor, koyuyor ve geri dönüyor.', d: 'Pazartesi için gidip gelmesi uzun mu sürüyor?'}
        },
        mount: (root, ctx) => core(root, ctx, A)
      },
      {
        id: 'b', name: 'Zaman çizgisi',
        bet: 'Önce takvimin gücü: günü saatiyle görmek, işlerin nereye sığacağını kendiliğinden söyler. Boşluklar katlandığı için hafif gün boş bir ızgaraya dönmez.',
        plus: [
          'Ders programı ve boş saatler tek bakışta, gerçek bir takvim gibi.',
          'Bot büyük işleri boşluklara öneri olarak koyuyor; "ne zaman yapacağım" sorusu cevabıyla geliyor.',
          'Saati olmayan şeyler botun yanında, başparmağın altında.',
          'Başka güne geçmek kaydırmak değil, sayfa çevirmek; sayfa hiç uzamıyor.'
        ],
        minus: [
          'Teslimler ve "ne zaman olursa" ikinci planda kalıyor; haftanın toplu resmi yok.',
          'Öneri bir söz gibi görünebilir; yapamazsan saat geçtiğinde suçluluk riski var.',
          'Süreyi bot tahmin ediyor; tahmin yanlışsa düzen kayıyor.',
          'Tepsi açılınca zaman çizgisinin altını örtüyor.'
        ],
        pins: {
          switcher: {t: 'Gün değiştirici', b: 'Başka günler aşağıda uzayan bir listede değil, sayfa gibi çevriliyor. Bugünde değilsen "Bugüne dön" tek dokunuşla geri getiriyor.', d: 'Haftaya toplu bakmanın yolu yok. Eksikliğini hissediyor musun?'},
          now: {t: 'Şimdi', b: 'Çizgi şimdiden başlıyor, geçmiş saatler yer kaplamıyor. Başka günlerde sabahtan başlıyor.', d: ''},
          sugg: {t: 'Botun önerisi', b: 'Bugüne planlı ama saati olmayan büyük işleri bot boşluklara koyuyor, kesik çizgiyle ve "öneri" diye. Yine bir iş: soldan biter, dokununca açılır, Sonra ile taşınır.', d: 'Öneriyi kendin onaylamak mı istersin, yoksa sessizce durması yeter mi?'},
          gap: {t: 'Katlanan boşluk', b: 'Boş saatler ızgara olarak çizilmiyor, tek etiketli satıra iniyor: "boş · 1 saat". Bu yüzden hafif gün boş bir takvim gibi görünmüyor.', d: ''},
          clash: {t: 'Çakışma', b: 'Aynı saatte iki sabit şey yan yana, sarı kenarla duruyor. Kırmızı yok; üstteki cümle de söylüyor.', d: ''},
          marks: {t: 'Teslim işaretleri', b: 'Günün sonunda ileriyi gösteren küçük işaretler: hangi günlere teslim düşüyor. Dokununca kısa bir Teslimler listesi açılıyor, oradan bir şeyi bugüne alabilirsin.', d: 'Günün en altında kalıyorlar. Yaklaşan bir teslimi buradan fark eder misin?'},
          counter: {t: 'Ne zaman olursa', b: 'Günü olmayan şeyler sessiz bir sayının arkasında. Dokununca liste açılıyor.', d: ''},
          tray: {t: 'Tepsi', b: 'O günün saati olmayan şeyleri, botun hemen yanında. Kapalıyken sayı ve isimler; dokununca yukarı doğru açılıyor, işaretle bitiyor.', d: 'Tepside duran şeyler unutulmuş gibi mi hissettiriyor?'},
          bot: {t: 'Bot', b: 'Saatli yeni işi çizgiye koyuyor, teslimi işaretlere, sticker\'ı sayaca. Pazartesi randevusu için günleri kendisi çeviriyor ve seni bugüne geri getiriyor.', d: ''}
        },
        mount: (root, ctx) => core(root, ctx, B)
      },
      {
        id: 'c', name: 'Alanlar',
        bet: 'İnsan işlerini çoğu zaman zamanla değil anlamla düşünür: okul, ev, alışveriş. Alanlar az ve sabit olduğu için ekran yükle uzamaz; yalnızca kartların içi değişir.',
        plus: [
          'Ana ekran her yükte tek ekran: bir şekil satırı ve en fazla dört kart.',
          'Göz bir listeyi taramıyor, bir alan seçiyor; iki sütun aşağı uzamayı yarıya indiriyor.',
          'Alanı bot seçiyor, sen hiç karar vermiyorsun.',
          'Senin eskizindeki gruplu kartlara en yakın olan bu.'
        ],
        minus: [
          '"Bugün ne yapacağım" dağınık: bugünkü şeyler dört kartın içine bölünmüş.',
          'Ana ekranda işaret yok; bir şeyi bitirmek için önce alana girmek gerekiyor.',
          'Bir şey iki alana ait olabilir (okul için alışveriş); bot yanlış seçerse bulmak zor.',
          'Ders programı tek satıra sıkışıyor; plan yaparken açman gerekiyor.'
        ],
        pins: {
          over: {t: 'Genel bakış', b: 'A ile aynı cümle: bugün kaç şey sende, gerisi bende. Kartlar az olduğu için burada daha çok yer kalıyor.', d: ''},
          shapeline: {t: 'Şekil satırı', b: 'Bugünün sabit saatleri ve saatli işler tek satır: "17:00\'de iki şey var · 19:00 Coffs\'ta çalış". Dokununca bugünün rayı ve haftanın dersleri yerinde açılıyor.', d: 'Ders programı burada fazla mı gizli kalıyor?'},
          card: {t: 'Alan kartı', b: 'Alan adı, kaç şey olduğu, bugün önemli olan bir iki şey ve en yakın teslim. Kart sınırlı; ne kadar çok şey olursa olsun boyu değişmiyor (P8). Dokununca alan açılıyor.', d: 'Dört alan doğru sayı mı? "Kişisel" her şeyin çekmecesine dönebilir.'},
          chip: {t: 'En yakın teslim', b: 'Kartın altında o alandaki en yakın teslimin günü ve kalan süresi. Dönem projesi Okul kartında "Bugün" değil, Fizik raporunun arkasında sırasını bekliyor.', d: ''},
          area: {t: 'Alanın içi', b: 'Açılan alanda şeyler aynı sorularla diziliyor: bugün, teslimler, planlı, ne zaman olursa. Her biri en fazla dördü gösteriyor, gerisi sayıda. Bugün dediğin şey bu alanın Bugün grubuna geliyor.', d: 'Alanın içinde zaman gruplaması tekrar ediyor. Bu iki katman yorucu mu?'},
          bot: {t: 'Bot', b: 'Yeni şeyleri kartlarına götürüyor; kart yoksa kartı o açıyor. Pazartesi randevusu şekil olduğu için şekil satırını açıp haftaya koyuyor ve kapatıyor.', d: ''}
        },
        mount: (root, ctx) => core(root, ctx, C)
      }
    ]
  });
})();
