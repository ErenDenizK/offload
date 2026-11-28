/* Prototype: touch — what happens when you touch a thing: open, edit, finish, drop, undo.
   One home, the same in all three variants; only the touch behaviour differs.
   A: open in place, change everything by hand. B: open in place, few actions, "talk about this".
   C: tap shows a small detail, hold the thing and the bot comes to it and listens. */
(function(){
  const {esc, tag, num, cap, wait, DAY, SHORT} = OL;
  const EASE = 'cubic-bezier(.3,.7,.2,1)';

  // ---------- local data: the same home for every variant ----------
  function things(load){
    const P = OL.data.items('packed'), D = OL.data.dump();
    const by = id => P.find(i => i.id === id) || D.find(i => i.id === id);
    const p1 = by('p1'); p1.dueNote = 'bu gece 23:59';
    // a thing whose deadline has passed, stated plainly (not in the shared data)
    const late = Object.assign(by('p16'), {id: 'x1', t: 'Burs formu', c: 'butter', due: -6, m: '', area: 'Okul'});
    if (load === 'light') return [p1, late, by('p17'), by('l1'), by('p4')];
    return [by('n2'), p1, late, by('p17'), by('l1'), by('l2'), by('p4'), by('p5'), by('p6'), by('n3')];
  }
  // fake past for the log peek (no totals, no streaks)
  const EARLY = [['Çöpü çıkar', 'now', 'sand', 'done']];
  const PAST = [
    ['Dün', [['Market', 'loose', 'peach', 'done'], ['Lineer cebir ödevi', 'due', 'sage', 'done'], ['Spor salonu üyeliği', 'loose', 'butter', 'drop']]],
    ['Perşembe', [['Fizik ön çalışma', 'due', 'sage', 'done'], ['Annemi ara', 'loose', 'butter', 'done']]]
  ];

  // ---------- time words ----------
  const dayOf = i => i.plan != null ? i.plan : i.due != null ? Math.max(i.due, 0) : 9;
  const dayName = d => DAY[d] || 'Sonra';
  const dueMeta = i => i.due == null ? (i.undated ? 'tarihsiz' : '') : i.due < 0 ? 'Pazar geçti' : i.due === 0 ? (i.dueNote || 'bugün teslim') : `${DAY[i.due]} teslim`;
  const partOn = (i, d) => (i.parts.find(p => p[0] === d) || [])[1];
  const stepsMeta = i => { const n = i.subs.length, k = i.subs.filter(s => s.done).length; return n ? (k ? `${k}/${n} adım` : `${n} adım`) : ''; };
  function cardMeta(i){
    const h = partOn(i, 0);
    return [dueMeta(i) || i.m, h && `bugün ${h} saat`, !i.parts.length && stepsMeta(i)].filter(Boolean).join(' · ');
  }
  function laterMeta(i){
    const a = [];
    if (i.plan != null || i.due == null) a.push(dayName(i.plan != null ? i.plan : 9));
    const dm = dueMeta(i) || i.m; if (dm) a.push(dm);
    return a.join(' · ');
  }
  function whereWord(d){ return d === 0 ? 'bugüne' : d === 1 ? 'yarına' : d === 9 ? 'sonraya' : `${DAY[d]} gününe`; }

  // scripted speech for B and C, chosen by the thing. A line is [[text, color?], …]
  function script(i){
    if (i.id === 'x1') return {
      words: [['Bunu'], ['yetiştiremedim.', 'butter']],
      ask: 'Tamam. Bununla ne yapalım?',
      options: [['new', 'Yeni tarih'], ['keep', 'Hâlâ lazım, tarihsiz kalsın'], ['drop', 'Vazgeç']],
      pick(ch){
        if (ch === 'new') return {changes: [['due', () => { i.due = 3; i.plan = null; }]], line: 'Salıya koydum. İstersen açıp değiştir.'};
        if (ch === 'keep') return {changes: [['due', () => { i.due = null; i.undated = true; i.plan = null; }]], line: 'Tarihsiz tutuyorum, aşağıda duruyor.'};
        return {changes: [], line: 'Bıraktım. Geçmişte duruyor.', after: 'drop'};
      }
    };
    if (i.id === 'p17' && dayOf(i) === 0) return {
      words: [['Bunu'], ['yarına al,', 'sage'], ['bir de'], ['kaynakça adımı', 'sage'], ['ekle.']],
      changes: [['plan', () => { i.plan = 1; }], ['step', () => { i.subs.push({t: 'Kaynakça', done: false, nw: true}); }]],
      line: 'Yarına aldım, kaynakçayı da ekledim.'
    };
    if (i.id === 'p1') {
      const n = i.subs.findIndex(s => !s.done);
      if (n >= 0) {
        const last = i.subs.filter(s => !s.done).length === 1;
        return {
          words: n === 0 ? [['Grafikleri', 'sage'], ['çizdim.']] : [['Sonuç bölümünü', 'sage'], ['de yazdım.']],
          changes: [['step', () => { i.subs[n].done = true; }, n]],
          line: last ? 'İkisi de tamam, raporu kapatıyorum.' : 'Grafikleri işaretledim. Bir adım kaldı.',
          after: last ? 'done' : ''
        };
      }
    }
    if (i.id === 'n2') {
      const late8 = i.h === '20:00';
      return {words: [['Bunu'], [late8 ? 'yediye al.' : 'sekize al.', i.c]], changes: [['plan', () => { i.h = late8 ? '19:00' : '20:00'; }]], line: late8 ? 'Yediye aldım.' : 'Sekize aldım.'};
    }
    if (dayOf(i) === 0) return {words: [['Bunu'], ['yarına bırak.', i.c]], changes: [['plan', () => { i.plan = 1; }]], line: 'Yarına koydum.'};
    return {words: [['Bunu'], ['bugüne al.', i.c]], changes: [['plan', () => { i.plan = 0; }]], line: 'Bugüne aldım.'};
  }

  const BOT_LINE = {
    a: 'Bu denemede işlerin üstünde çalışıyoruz. Bir işe dokun.',
    b: 'Bir işi aç, sonra “Bunun hakkında söyle”ye dokun.',
    c: 'Bir işi basılı tut, onu dinlerim.'
  };
  const RING = '<svg class="ring" viewBox="0 0 32 32" aria-hidden="true"><circle cx="16" cy="16" r="14"/></svg>';

  // ---------- one home, three behaviours ----------
  function mount(root, ctx, V){
    const q = s => root.querySelector(s);
    root.innerHTML = '<div class="home"><div class="sc"><div class="list"></div></div><nav class="nav pad"><div class="bot-home"></div></nav></div>';
    const sc = q('.sc'), list = q('.list'), anchor = q('.bot-home');
    const bot = OL.bot(root); bot.el.dataset.pin = 'bot';
    const S = {load: ctx.load, items: [], open: null, pick: null, log: false, talk: null, talkEl: null, choose: null,
      closed: [], fresh: new Set(), pend: new Set(), gen: 0, tg: 0, first: true, eat: false, botAt: 'home', final: new Map(), finalTop: 0};
    const find = id => S.items.find(i => i.id === id);
    const elOf = id => list.querySelector(`[data-k="${id}"]`);
    const form = i => i.h ? 'row' : (i.k === 'due' || i.parts.length || i.subs.length || i.desc) ? 'card' : 'pill';
    const live = i => !i.done && !i.dropped;

    // ----- forms -----
    const doneHTML = i => OL.doneLine(i, S.fresh.has(i.id)).replace('<button ', `<button data-k="${i.id}" data-pin="done" `);
    const dropHTML = i => `<button class="done-line drop${S.fresh.has(i.id) ? ' fresh' : ''}" data-k="${i.id}" data-undo="${i.id}" data-pin="drop" aria-label="${esc(i.t)}: geri al"><span class="mark"><i class="dm"></i></span><span class="t">${esc(i.t)}</span><span class="w">bırakıldı</span></button>`;
    const planBar = i => i.parts.length ? `<span class="plan" style="--c:var(--${i.c})"><span class="did" style="--f:${i.doneHours}">bitti ${i.doneHours}s</span>${i.parts.map(([d, h]) => `<span class="${d === dayOf(i) ? 'now' : ''}" style="--f:${h}">${SHORT[d]}${d === dayOf(i) ? ' ' + h + 's' : ''}</span>`).join('')}</span>` : '';
    const hid = i => V === 'c' ? ` data-hid="${i.id}"` : '';

    function collapsed(i, later){
      const k = `data-k="${i.id}"${hid(i)}`;
      if (later) return `<div class="it row lt" ${k}>${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span><span class="m">${esc(laterMeta(i))}</span></button></div>`;
      const f = form(i);
      if (f === 'row') return `<div class="it row" ${k}>${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="h">${i.h}</span><span class="t">${esc(i.t)}</span>${i.m ? `<span class="m">${esc(i.m)}</span>` : ''}</button></div>`;
      if (f === 'card') { const m = cardMeta(i); return `<div class="it card${i.due < 0 ? ' late' : ''}" ${k}${i.due < 0 ? ' data-pin="late"' : ''}>${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${m ? `<span class="m">${esc(m)}</span>` : ''}${planBar(i)}</button></div>`; }
      return `<div class="it pill" ${k}>${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${i.m ? `<span class="m">${esc(i.m)}</span>` : ''}</button></div>`;
    }

    function acts(i){
      const d = dayOf(i), a = [];
      if (d !== 0) a.push(['today', 'Bugün']);
      if (d === 0 && i.due !== 0) a.push(['later', 'Sonra']);
      a.push(['done', 'Bitti'], ['drop', 'Vazgeç']);
      return `<div class="acts">${a.map(([x, t]) => `<button data-act="${x}"${x === 'drop' ? ' class="quiet"' : ''}>${t}</button>`).join('')}</div>`;
    }
    const steps = (i, add) => (i.subs.length || add) ? `<div class="sts" data-pin="steps">${i.subs.map((s, n) => `<div class="st${s.done ? ' on' : ''}${s.nw ? ' nw' : ''}"><button class="mark" data-step="${n}" aria-label="${esc(s.t)}: ${s.done ? 'geri al' : 'bitti'}"><i class="sm"></i></button><span>${esc(s.t)}</span></div>`).join('')}${add ? `<label class="st add"><span class="mark"><i class="plus"></i></span><input class="addin" placeholder="adım ekle" enterkeyhint="done" autocomplete="off"></label>` : ''}</div>` : '';

    // A: the times as tappable chips
    function chips(i){
      const d = dayOf(i), other = d !== 0 && d !== 1;
      const c = (x, t, on) => `<button class="chip${on ? ' on' : ''}" data-chip="${x}">${t}</button>`;
      let h = `<div class="tm" data-pin="chips"><span class="fl">Gün</span><div class="chips">${c('plan:0', 'Bugün', d === 0)}${c('plan:1', 'Yarın', d === 1)}${c('pick:plan', other ? dayName(d) : 'Gün seç…', other)}</div>`;
      if (S.pick === 'plan') h += `<span></span><div class="chips pk">${[2, 3, 4, 5, 6, 9].map(x => c('plan:' + x, x === 9 ? 'Sonra' : SHORT[x], d === x)).join('')}</div>`;
      if (i.due != null) {
        h += `<span class="fl">Teslim</span><div class="chips">${c('pick:due', esc(dueMeta(i).replace(/ teslim$/, '')), S.pick === 'due')}</div>`;
        if (S.pick === 'due') h += `<span></span><div class="chips pk">${[0, 1, 2, 3, 4, 5, 6].map(x => c('due:' + x, x < 2 ? DAY[x] : SHORT[x], i.due === x)).join('')}${c('due:none', 'Tarihsiz', false)}</div>`;
      }
      return h + '</div>';
    }
    // B, C: the times as one read-only line
    function metaLine(i){
      const a = [];
      if (i.plan != null || i.due == null) a.push(`<span data-f="plan">${dayName(i.plan != null ? i.plan : 9)}${i.h ? ' ' + i.h : ''}</span>`);
      const dm = dueMeta(i); if (dm) a.push(`<span data-f="due">${esc(dm)}</span>`);
      else if (i.m) a.push(`<span>${esc(i.m)}</span>`);
      return `<p class="om">${a.join('<span class="sep"> · </span>')}</p>`;
    }

    function opened(i){
      const talking = S.talk && S.talk.id === i.id;
      const x = '<button class="x" data-close aria-label="Kapat"></button>';
      const head = V === 'a'
        ? `<div class="oh">${OL.mark(i)}<input class="ti" value="${esc(i.t)}" aria-label="Başlık" enterkeyhint="done" autocomplete="off">${x}</div>`
        : `<div class="oh">${OL.mark(i)}<button class="tt" data-close>${esc(i.t)}</button>${x}</div>`;
      const pb = planBar(i);
      const body = V === 'a'
        ? chips(i) + (pb ? `<div class="pb">${pb}</div>` : '') + (i.desc ? `<textarea class="nt" rows="1" aria-label="Not">${esc(i.desc)}</textarea>` : '') + steps(i, true)
        : metaLine(i) + (pb ? `<div class="pb">${pb}</div>` : '') + (i.desc ? `<p class="od">${esc(i.desc)}</p>` : '') + steps(i, false);
      let foot = '';
      if (V === 'a') foot = acts(i);
      if (V === 'b') foot = acts(i) + (talking ? '<div class="tslot"></div>' : '<button class="say" data-say data-pin="say"><i class="dot"></i>Bunun hakkında söyle</button>');
      if (V === 'c') foot = talking ? '<div class="tslot"></div>' : acts(i) + '<p class="hint">Basılı tutarsan bunu dinlerim.</p>';
      return `<div class="it open${talking ? ' talking' : ''}" data-k="${i.id}"${hid(i)} data-pin="open">${head}<div class="ob">${body}</div>${foot}</div>`;
    }

    function thing(i, later){
      if (i.done) return doneHTML(i);
      if (i.dropped) return dropHTML(i);
      if (S.open === i.id) return opened(i);
      return collapsed(i, later);
    }

    function overview(){
      const t = S.items.filter(i => live(i) && dayOf(i) === 0).length, h = S.items.filter(i => live(i) && dayOf(i) !== 0).length;
      const sub = h ? `${cap(num(h))} şey daha bende, aşağıda duruyor.` : 'Başka bir şey tutmuyorum.';
      return `<header class="over pad" data-k="over"><p class="date">Cumartesi, 28 Kasım</p><h1>${t ? `Bugün ${num(t)} şey sende.` : 'Bugün sende bir şey kalmadı.'}</h1><p class="sub">${sub}</p></header>`;
    }

    function logHTML(){
      const n = EARLY.length + S.closed.length;
      const row = ([t, k, c, st]) => `<li>${st === 'drop' ? '<i class="dm"></i>' : `<i class="tag k-${k} fill" style="--c:var(--${c})"></i>`}<span class="lt">${esc(t)}</span><span class="w">${st === 'drop' ? 'bırakıldı' : 'bitti'}</span></li>`;
      const today = S.closed.slice().reverse().map(id => { const i = find(id); return [i.t, i.k, i.c, i.dropped ? 'drop' : 'done']; }).concat(EARLY);
      const panel = S.log ? `<div class="logp" data-k="logp"><p class="lab">Bugün</p><ul>${today.map(row).join('')}</ul>${PAST.map(([d, rs]) => `<p class="lab">${d}</p><ul>${rs.map(row).join('')}</ul>`).join('')}</div>` : '';
      return `<button class="logl${S.log ? ' on' : ''}" data-log data-k="logl" data-pin="log">Bugün ${num(n)} şey kapandı<span class="sep">·</span><b>Geçmiş</b><i class="cv"></i></button>${panel}`;
    }

    function html(){
      // an opened thing stays where it was until you close it; then it moves to its new place
      const gd = i => S.open === i.id && i.d0 != null ? i.d0 : dayOf(i);
      const today = S.items.filter(i => gd(i) === 0), later = S.items.filter(i => gd(i) !== 0).sort((a, b) => gd(a) - gd(b));
      const rows = today.filter(i => form(i) === 'row').sort((a, b) => a.h.localeCompare(b.h)), cards = today.filter(i => form(i) === 'card'), pills = today.filter(i => form(i) === 'pill');
      const top = rows.concat(cards).map(i => thing(i)).join('') + (pills.length ? `<div class="pills">${pills.map(i => thing(i)).join('')}</div>` : '');
      return overview()
        + `<section class="grp pad">${top || '<p class="empty">Bugün için bir şey kalmadı.</p>'}</section>`
        + (later.length ? `<section class="grp pad"><p class="lab ll" data-k="ll" data-pin="later">Bugünden sonra</p>${later.map(i => thing(i, true)).join('')}</section>` : '')
        + `<section class="grp pad gl">${logHTML()}</section>`;
    }

    // render with FLIP: every keyed element animates from where it was to where it is (P7)
    function render(){
      const before = new Map();
      if (!S.first) for (const e of list.querySelectorAll('[data-k]')) before.set(e.dataset.k, e.getBoundingClientRect());
      commitStep();
      S.rendering = true;
      list.innerHTML = html();
      S.rendering = false;
      const slot = list.querySelector('.tslot'); if (slot && S.talkEl) slot.replaceWith(S.talkEl);
      const m = list.querySelector('.mark[data-done]'); if (m) m.dataset.pin = 'mark';
      if (V === 'c') { const b = list.querySelector('.card .body') || list.querySelector('.it .body'); if (b) b.dataset.pin = 'hold'; }
      S.items.forEach(i => i.subs.forEach(s => delete s.nw));
      list.querySelectorAll('.nt').forEach(grow);
      S.final.clear(); S.finalTop = sc.scrollTop;
      const els = [...list.querySelectorAll('[data-k]')];
      els.forEach(e => S.final.set(e.dataset.k, e.getBoundingClientRect()));
      const first = S.first; S.first = false; S.fresh.clear();
      if (first || OL.reduced) return;
      for (const e of els){
        const b = before.get(e.dataset.k), a = S.final.get(e.dataset.k);
        if (!b) { e.animate([{opacity: 0}, {opacity: 1}], {duration: 260, easing: EASE}); continue; }
        const dx = b.left - a.left, dy = b.top - a.top, dw = b.width - a.width, dh = b.height - a.height;
        const moved = Math.abs(dx) > .5 || Math.abs(dy) > .5, sized = Math.abs(dw) > .5 || Math.abs(dh) > .5;
        if (!moved && !sized) continue;
        // a fresh done line plays the kit's settle in place; only its position is animated here
        const settle = e.classList.contains('fresh');
        const k0 = {transform: `translate(${dx}px,${dy}px)`}, k1 = {transform: 'translate(0,0)'};
        if (sized && !settle) { Object.assign(k0, {width: b.width + 'px', height: b.height + 'px'}); Object.assign(k1, {width: a.width + 'px', height: a.height + 'px'}); }
        if (settle && !moved) continue;
        e.style.overflow = 'hidden';
        const an = e.animate([k0, k1], {duration: 320, easing: EASE});
        an.onfinish = an.oncancel = () => { e.style.overflow = ''; };
      }
    }
    // final layout rect of a keyed element (ignoring running animations), adjusted for scroll since render
    function finalRect(id){
      const r = S.final.get(id); if (!r) return null;
      const d = S.finalTop - sc.scrollTop; return {top: r.top + d, bottom: r.bottom + d};
    }
    function inView(id){
      const r = finalRect(id); if (!r) return false;
      const s = sc.getBoundingClientRect(); return r.top >= s.top + 8 && r.bottom <= s.bottom - 92;
    }
    function ensureVisible(id){
      const r = finalRect(id); if (!r) return wait(0);
      const s = sc.getBoundingClientRect(), lo = s.top + 16, hi = s.bottom - 104;
      let d = 0;
      if (r.bottom > hi) d = r.bottom - hi;
      if (r.top - d < lo) d = r.top - lo;
      if (Math.abs(d) < 4) return wait(0);
      sc.scrollBy({top: d, behavior: OL.reduced ? 'auto' : 'smooth'});
      return wait(420);
    }
    // scroll so a live element is fully in view (used once its animation has ended)
    function reveal(el){
      if (!el || !el.isConnected) return wait(0);
      const s = sc.getBoundingClientRect(), r = el.getBoundingClientRect(), lo = s.top + 16, hi = s.bottom - 104;
      let d = 0;
      if (r.top < lo) d = r.top - lo;
      else if (r.bottom > hi) d = Math.min(r.bottom - hi, r.top - lo);
      if (Math.abs(d) < 4) return wait(0);
      sc.scrollBy({top: d, behavior: OL.reduced ? 'auto' : 'smooth'});
      return wait(420);
    }
    const grow = t => { t.style.height = 'auto'; t.style.height = t.scrollHeight + 'px'; };

    // ----- A: typing -----
    function commitStep(){
      const inp = list.querySelector('.addin'); if (!inp) return false;
      const w = inp.closest('[data-k]'), v = inp.value.trim(), i = w && find(w.dataset.k); if (!v || !i) return false;
      i.subs.push({t: v, done: false, nw: true}); inp.value = ''; return true;
    }

    // ----- finishing, dropping, bringing back (P6) -----
    async function close(){
      if (S.talk) endTalk(true);
      const i = find(S.open); if (!i) return;
      const moved = dayOf(i) !== i.d0;
      S.open = null; S.pick = null; render();
      if (moved) told(i);
    }
    // a thing left where you were looking: a short line says where it went
    async function told(i){
      await wait(340);
      if (live(i) && !inView(i.id)) {
        const r = finalRect(i.id), below = r && r.top > sc.getBoundingClientRect().top;
        OL.toast(root, `${i.t} ${whereWord(dayOf(i))} geçti, ${below ? 'aşağıda' : 'yukarıda'}.`);
      }
    }
    async function finish(id, how, prev){
      const i = find(id); if (!i || !live(i) || S.pend.has(id)) return;
      if (S.talk) endTalk(true);
      S.pend.add(id); const g = S.gen;
      const e = elOf(id); if (e) e.classList.add('settling');
      await wait(240); S.pend.delete(id); if (g !== S.gen || !live(i)) return;
      if (how === 'done') { i.prev = prev || i.subs.map(s => s.done); i.done = true; i.subs.forEach(s => s.done = true); }
      else i.dropped = true;
      if (S.open === id) { S.open = null; S.pick = null; }
      S.closed.push(id); S.fresh.add(id); render();
    }
    function undo(id){
      const i = find(id); if (!i) return;
      if (i.done) { i.done = false; if (i.prev) i.subs.forEach((s, n) => s.done = !!i.prev[n]); }
      i.dropped = false;
      S.closed = S.closed.filter(x => x !== id); render();
    }
    function tick(id, n){
      const i = find(id); if (!i || !live(i) || S.pend.has(id)) return;
      const prev = i.subs.map(s => s.done);
      i.subs[n].done = !i.subs[n].done; render();
      if (i.subs.every(s => s.done)) setTimeout(() => finish(id, 'done', prev), 320);
    }
    function openThing(id){
      const i = find(id); if (!i || !live(i) || S.pend.has(id)) return;
      if (S.talk) endTalk(true);
      if (S.open && S.open !== id) { const o = find(S.open); if (o && dayOf(o) !== o.d0) setTimeout(() => told(o), 0); }
      S.open = id; S.pick = null; i.d0 = dayOf(i); render();
      ensureVisible(id);
    }
    function act(a){
      const id = S.open, i = find(id); if (!i) return;
      if (a === 'done') return finish(id, 'done');
      if (a === 'drop') return finish(id, 'drop');
      i.plan = a === 'today' ? 0 : 9;
      close();
    }
    function chip(x){
      const i = find(S.open); if (!i) return;
      const [k, v] = x.split(':');
      if (k === 'pick') S.pick = S.pick === v ? null : v;
      else if (k === 'plan') { i.plan = +v; S.pick = null; }
      else if (k === 'due') { if (v === 'none') { i.due = null; i.undated = true; } else { i.due = +v; i.undated = false; } S.pick = null; }
      render();
    }

    // ----- B, C: talking about one thing -----
    function botSpot(){
      if (!S.talkEl || !S.talkEl.isConnected) return;
      const r = OL.rel(root, S.talkEl); S.botAt = 'spot';
      return bot.to(r.x + r.w - 26, r.y + 26, .6);
    }
    async function speak(words){
      const tw = S.talkEl.querySelector('.tw'); tw.innerHTML = '';
      const marks = [];
      for (const [text, c] of words) for (const w of text.split(' ')){
        const s = document.createElement('span'); s.className = 'w'; s.textContent = w; tw.append(s);
        if (c) { s.style.setProperty('--c', `var(--${c})`); marks.push(s); }
        await wait(190 + Math.random() * 130);
      }
      await wait(260); marks.forEach(s => s.classList.add('mk')); bot.nod(); await wait(360);
    }
    async function talk(id){
      const i = find(id); if (!i || !live(i) || S.pend.has(id)) return;
      if (S.talk) endTalk(true);
      const tg = ++S.tg, g = S.gen, ok = () => tg === S.tg && g === S.gen;
      if (S.open && S.open !== id) S.open = null;
      S.talk = {id, wasOpen: S.open === id};
      if (!S.talk.wasOpen) i.d0 = dayOf(i);
      S.open = id; S.pick = null;
      const t = S.talkEl = document.createElement('div');
      t.className = 'talk'; t.dataset.pin = 'talk';
      t.innerHTML = '<p class="tw"><span class="ph">Dinliyorum…</span></p><p class="tr"></p><div class="tq" data-pin="choice"></div>';
      bot.hush(); render();
      await wait(340); if (!ok()) return;
      await ensureVisible(id); if (!ok()) return;
      await reveal(t); if (!ok()) return;
      bot.state('listen'); await botSpot(); if (!ok()) return;
      const sp = script(i);
      await speak(sp.words); if (!ok()) return;
      bot.state('think'); t.classList.add('dim');
      await wait(1500); if (!ok()) return;
      bot.state('idle'); t.classList.remove('dim');
      let plan = sp;
      if (sp.ask) {
        t.querySelector('.tr').textContent = sp.ask; bot.nod();
        const tq = t.querySelector('.tq');
        tq.innerHTML = sp.options.map(([k, l]) => `<button class="ch" data-ch="${k}">${l}</button>`).join('');
        reveal(t);
        const ch = await new Promise(r => { S.choose = r; });
        if (!ok() || !ch) return;
        S.choose = null; tq.innerHTML = ''; t.querySelector('.tr').textContent = '';
        plan = sp.pick(ch);
      }
      // the bot goes to each change and makes it there
      for (const [f, fn, n] of plan.changes){
        const e = list.querySelector(`[data-k="${id}"] ` + (f === 'step' ? (n != null ? `.st:nth-child(${n + 1})` : '.st:last-child') : `[data-f="${f}"]`)) || elOf(id);
        await reveal(e); if (!ok()) return;
        S.botAt = 'visit'; await visit(e); if (!ok()) return;
        fn(); render(); bot.nod();
        const ne = list.querySelector(`[data-k="${id}"] ` + (f === 'step' ? (n != null ? `.st:nth-child(${n + 1})` : '.st:last-child') : `[data-f="${f}"]`));
        if (ne) { ne.classList.add('flash'); await wait(340); if (!ok()) return; visit(ne); }
        await wait(560); if (!ok()) return;
      }
      await reveal(t); if (!ok()) return;
      await botSpot(); if (!ok()) return;
      t.querySelector('.tr').textContent = plan.line; bot.nod();
      await reveal(t); if (!ok()) return;
      await wait(2200); if (!ok()) return;
      endTalk(false, plan.after);
    }
    function endTalk(cancel, after){
      const tk = S.talk; if (!tk) return;
      S.tg++; S.talk = null; S.talkEl = null;
      if (S.choose) { const c = S.choose; S.choose = null; c(null); }
      const i = find(tk.id);
      bot.state('idle');
      if (after) { finish(tk.id, after === 'done' ? 'done' : 'drop'); goHome(); return; }
      if (!tk.wasOpen && S.open === tk.id) S.open = null;
      render();
      if (cancel || !i || S.open) { goHome(); return; }
      // the thing went back to its place: the bot shows where, then goes home
      followHome(i);
    }
    async function followHome(i){
      const tg = S.tg, g = S.gen;
      await wait(340); if (tg !== S.tg || g !== S.gen) return;
      if (dayOf(i) !== i.d0) {
        if (inView(i.id)) { const e = elOf(i.id); if (e) { await visit(e); if (tg !== S.tg || g !== S.gen) return; bot.nod(); await wait(300); } }
        else told(i);
      }
      if (tg === S.tg && g === S.gen && !S.talk) goHome();
    }
    // the bot stands just after the thing it changes, never on top of its text
    function visit(e){
      const r = OL.rel(root, e), w = root.clientWidth;
      // a wide thing: sit on its top right corner; a short span: just after its last word
      if (r.w > w * .6) return bot.to(r.x + r.w - 20, r.y + 2, .5);
      return bot.to(Math.min(r.x + r.w + 22, w - 24), r.y + r.h / 2, .5);
    }
    function goHome(){ S.botAt = 'home'; bot.state('idle'); bot.home(anchor); }

    // ----- input -----
    list.addEventListener('click', e => {
      if (S.eat) { S.eat = false; return; }
      const t = s => e.target.closest(s); let b;
      if (t('.talk')) { if ((b = t('[data-ch]')) && S.choose) { const c = S.choose; S.choose = null; c(b.dataset.ch); } return; }
      if ((b = t('[data-done]'))) return finish(b.dataset.done, 'done');
      if ((b = t('[data-undo]'))) return undo(b.dataset.undo);
      if ((b = t('[data-step]'))) return tick(b.closest('[data-k]').dataset.k, +b.dataset.step);
      if ((b = t('[data-act]'))) return act(b.dataset.act);
      if ((b = t('[data-chip]'))) return chip(b.dataset.chip);
      if ((b = t('[data-say]'))) return talk(S.open);
      if ((b = t('[data-close]'))) return close();
      if ((b = t('[data-open]'))) return openThing(b.dataset.open);
      if ((b = t('[data-log]'))) {
        if (S.talk) endTalk(true);
        S.log = !S.log; render(); if (S.log) ensureVisible('logp'); return;
      }
      if (t('input,textarea,.open')) return;
      if (S.talk) return endTalk(true);
      if (S.open) close();
    });
    // A: inline editing writes straight into the thing
    list.addEventListener('input', e => {
      const i = find(S.open); if (!i) return;
      if (e.target.matches('.ti')) { if (e.target.value.trim()) i.t = e.target.value.trim(); }
      if (e.target.matches('.nt')) { i.desc = e.target.value; grow(e.target); }
    });
    list.addEventListener('keydown', e => {
      if (e.key !== 'Enter' || e.isComposing) return;
      if (e.target.matches('.ti')) { e.preventDefault(); e.target.blur(); }
      if (e.target.matches('.addin')) { e.preventDefault(); if (commitStep()) { render(); const n = list.querySelector('.addin'); if (n) n.focus({preventScroll: true}); } }
    });
    list.addEventListener('focusout', e => {
      if (S.rendering) return;
      if (e.target.matches('.ti') && !e.target.value.trim()) { const i = find(S.open); if (i) e.target.value = i.t; }
      // a typed step is kept when you leave the field; rendered on the next change, or now if nothing else is tapped
      if (e.target.matches('.addin') && e.target.value.trim()) setTimeout(() => { if (list.querySelector('.addin') && list.querySelector('.addin').value.trim()) render(); }, 180);
    });

    // C: hold a thing to talk about it. A ring fills around its mark; moving away cancels.
    if (V === 'c') {
      let ht = 0, hel = null, hx = 0, hy = 0;
      const cancel = () => { clearTimeout(ht); ht = 0; if (hel) hel.classList.remove('holding'); hel = null; };
      list.addEventListener('pointerdown', e => {
        S.eat = false;
        if (e.button > 0 || e.target.closest('.mark,.acts,.talk,.x,.hint')) return;
        const w = e.target.closest('[data-hid]'); if (!w) return;
        const i = find(w.dataset.hid); if (!i || !live(i) || (S.talk && S.talk.id === i.id)) return;
        cancel(); hel = w; hx = e.clientX; hy = e.clientY;
        const m = w.querySelector('.mark[data-done]');
        if (m && !m.querySelector('.ring')) m.insertAdjacentHTML('beforeend', RING);
        void w.offsetWidth; w.classList.add('holding');
        ht = setTimeout(() => { ht = 0; hel = null; S.eat = true; setTimeout(() => { S.eat = false; }, 700); talk(i.id); }, 380);
      });
      list.addEventListener('pointermove', e => { if (ht && Math.hypot(e.clientX - hx, e.clientY - hy) > 8) cancel(); });
      ['pointerup', 'pointercancel', 'pointerleave'].forEach(n => list.addEventListener(n, () => { if (ht) cancel(); }));
      root.addEventListener('contextmenu', e => { if (e.target.closest('.it')) e.preventDefault(); });
    }

    bot.el.addEventListener('click', () => {
      if (S.talk) return endTalk(true);
      bot.nod(); bot.say(BOT_LINE[V], {at: 'bottom', ms: 3000});
    });
    let sr = 0;
    sc.addEventListener('scroll', () => {
      if (S.botAt !== 'spot' || !S.talk) return;
      cancelAnimationFrame(sr); sr = requestAnimationFrame(() => { bot.el.style.transition = 'transform .15s linear'; botSpot(); clearTimeout(bot.el._t); bot.el._t = setTimeout(() => { bot.el.style.transition = ''; }, 200); });
    }, {passive: true});
    new ResizeObserver(() => { if (S.botAt === 'spot' && S.talk) botSpot(); else if (S.botAt === 'home') bot.home(anchor); }).observe(root);

    function reset(){
      S.gen++; S.tg++;
      if (S.choose) { const c = S.choose; S.choose = null; c(null); }
      Object.assign(S, {items: things(S.load), open: null, pick: null, log: false, talk: null, talkEl: null, closed: [], first: true, eat: false});
      S.fresh.clear(); S.pend.clear();
      sc.scrollTop = 0; bot.hush(); render(); goHome();
    }
    ctx.onLoad(l => { S.load = l; reset(); });
    reset();
    return {reset};
  }

  OL.proto({
    id: 'touch',
    title: 'Dokunma',
    question: 'Bir işe dokununca ne olur; onu nasıl düzenler, bitirir, bırakır ve geri alırım?',
    note: `<p>Üç varyantta ekran aynı, yalnızca dokunuş değişiyor. Kural üçünde de sabit: <b>dokunmak açar, soldaki işaret bitirir.</b> Biten iş olduğu yerde ince bir satıra dönüyor, vazgeçtiğin iş "bırakıldı" satırına; ikisi de dokununca geri geliyor.</p>
<p>A her şeyi elle yaptırıyor: iş kendi yerinde açılıyor, başlık, gün, teslim ve adımlar orada değişiyor. B açılan işe tek bir "söyle" satırı ekliyor, bot gelip o işin yanında dinliyor. C açmadan konuşturuyor: işi basılı tutunca bot o işe uçuyor.</p>
<p>Denemek için: Dönem projesini aç (B'de "Bunun hakkında söyle"), Burs formunu basılı tut (C), bir işi işaretiyle bitir ve satırına dokunup geri al, en alttaki Geçmiş'i aç. Asıl sorduğum şey: bir işi değiştirmek isteyince elin mi gidiyor, sesin mi.</p>`,
    ask: [
      {id: 'touch-1', q: 'Bir işi değiştirmek isteyince elin mi gidiyor, sesin mi? Hangi varyant doğal geldi?'},
      {id: 'touch-2', q: 'Biten işin yerinde ince bir satıra dönüşmesi doğru mu, yoksa hemen gözden kaybolsun mu?'}
    ],
    css: `
.p-touch .home{position:absolute;inset:0;display:flex;flex-direction:column}
.p-touch .sc{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;scrollbar-width:none;padding-bottom:112px}
.p-touch .sc::-webkit-scrollbar{display:none}
.p-touch .list{display:flex;flex-direction:column;gap:16px}
.p-touch .over{min-height:0;padding-top:48px;padding-bottom:0}
.p-touch .grp{display:flex;flex-direction:column;gap:8px}
.p-touch .gl{gap:8px;padding-top:8px}
.p-touch .empty{color:var(--fg-3);font-size:14px;padding:8px 0}
.p-touch .lab.ll{margin:0 0 0 2px}
.p-touch .pills{grid-template-columns:repeat(2,minmax(0,1fr));grid-auto-flow:row dense}
.p-touch .pills>.open{grid-column:1/-1}
.p-touch .it,.p-touch .done-line{-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}
.p-touch .card.late .m{color:var(--fg)}
.p-touch .row.lt{background:none}
.p-touch .row.lt .t{color:var(--fg-2)}

/* the opened thing grows in place; the mark stays where it was */
.p-touch .open{display:flex;flex-direction:column;background:var(--raise);border:1px solid var(--line-2);border-radius:18px}
.p-touch .oh{display:flex;align-items:flex-start}
.p-touch .oh .mark{height:52px;min-height:52px}
.p-touch .oh .tt,.p-touch .oh .ti{flex:1;min-width:0;min-height:52px;padding:15px 0 13px;font-size:17px;font-weight:700;line-height:1.4;color:var(--fg)}
.p-touch .oh .ti{background:none;border:0;outline:0;font-family:inherit;border-radius:0;box-shadow:inset 0 -1px transparent;transition:box-shadow .2s}
.p-touch .oh .ti:focus{box-shadow:inset 0 -1.5px var(--line-2)}
.p-touch .x{flex:none;width:48px;height:52px;display:grid;place-items:center;border-radius:12px}
.p-touch .x::before{content:"";width:8px;height:8px;border-left:2px solid var(--fg-3);border-top:2px solid var(--fg-3);transform:translateY(2px) rotate(45deg)}
.p-touch .ob{display:flex;flex-direction:column;gap:12px;padding:0 16px 16px 44px}
.p-touch .ob:empty{display:none}
.p-touch .om{color:var(--fg-2);font-size:14px;margin-top:-8px}
.p-touch .om .sep{color:var(--fg-4)}
.p-touch .od{color:var(--fg-2);font-size:14px;line-height:1.45}
.p-touch .pb .plan{margin-top:0}
.p-touch .acts{display:grid;grid-auto-flow:column;grid-auto-columns:1fr;gap:8px;padding:0 12px 12px}
.p-touch .acts button{min-height:44px;border-radius:12px;background:var(--fill);text-align:center;font-size:14px;font-weight:650}
.p-touch .acts button.quiet{color:var(--fg-2);background:var(--fill-2)}
@media (hover:hover){.p-touch .acts button:hover{background:var(--fill-3)}}

/* A: times as chips, label column on the left */
.p-touch .tm{display:grid;grid-template-columns:52px minmax(0,1fr);gap:8px;align-items:start;margin-top:-4px}
.p-touch .fl{font-size:13px;font-weight:600;color:var(--fg-3);line-height:36px}
@container (max-width:375px){.p-touch .tm{grid-template-columns:44px minmax(0,1fr)}.p-touch .tm .chip{padding:0 10px;font-size:13px}}
.p-touch .chips{display:flex;flex-wrap:wrap;gap:6px}
.p-touch .chip{position:relative;min-height:36px;padding:0 12px;border-radius:18px;background:var(--fill);color:var(--fg-2);font-size:14px;font-weight:600;display:inline-flex;align-items:center;transition:background .2s,color .2s}
.p-touch .chip::after{content:"";position:absolute;inset:-4px -2px}
.p-touch .chip.on{background:var(--fg);color:var(--ink)}
.p-touch .chips.pk{padding-bottom:4px;animation:pt-in .25s var(--ease) both}
.p-touch .chips.pk .chip{min-height:32px;padding:0 10px;font-size:13px}
.p-touch .nt{display:block;width:100%;resize:none;overflow:hidden;background:none;border:0;outline:0;padding:0;margin:0;color:var(--fg-2);font:500 14px/1.45 var(--ui);border-radius:0;box-shadow:inset 0 -1px transparent}
.p-touch .nt:focus{box-shadow:inset 0 -1.5px var(--line-2)}
.p-touch input,.p-touch textarea{-webkit-user-select:text;user-select:text}

/* steps: their marks sit in the same left column as the thing's mark */
.p-touch .sts{display:flex;flex-direction:column;margin-left:-44px}
.p-touch .st{display:flex;align-items:center;min-height:40px;font-size:15px;font-weight:550;border-radius:10px;transition:color .25s}
.p-touch .st .mark{width:44px;min-height:40px}
.p-touch .st .sm{width:11px;height:11px;border-radius:50%;box-shadow:inset 0 0 0 1.5px var(--fg-3);transition:background .2s}
.p-touch .st.on{color:var(--fg-3)}
.p-touch .st.on .sm{background:var(--fg-3)}
.p-touch .st.nw{animation:pt-in .35s var(--ease) both}
.p-touch .st.add{cursor:text}
.p-touch .plus{position:relative;width:11px;height:11px}
.p-touch .plus::before,.p-touch .plus::after{content:"";position:absolute;left:5px;top:0;width:1.5px;height:11px;background:var(--fg-3);border-radius:1px}
.p-touch .plus::after{transform:rotate(90deg)}
.p-touch .addin{flex:1;min-width:0;min-height:40px;background:none;border:0;outline:0;padding:0;color:var(--fg);font:550 15px/1.3 var(--ui);border-radius:0}
.p-touch .addin::placeholder{color:var(--fg-3)}

/* B: talk about this thing */
.p-touch .say{display:flex;align-items:center;gap:10px;margin:0 12px 12px;min-height:44px;padding:0 14px;border-radius:12px;border:1px solid var(--line);color:var(--fg-2);font-size:14px;font-weight:600}
.p-touch .say .dot{width:12px;height:12px;border-radius:50%;background:var(--fg);flex:none}
@media (hover:hover){.p-touch .say:hover{background:var(--fill-2)}}
/* C: the hint inside the small detail, and the hold ring */
.p-touch .hint{padding:0 16px 14px;color:var(--fg-3);font-size:13px;text-align:center}
.p-touch .mark{position:relative}
.p-touch .ring{position:absolute;left:50%;top:50%;width:30px;height:30px;margin:-15px 0 0 -15px;pointer-events:none;transform:rotate(-90deg);overflow:visible}
.p-touch .ring circle{fill:none;stroke:var(--fg);stroke-width:2;stroke-linecap:round;stroke-dasharray:88;stroke-dashoffset:88;opacity:0;transition:stroke-dashoffset .2s var(--ease),opacity .2s}
.p-touch .holding .ring circle{stroke-dashoffset:0;opacity:.9;transition:stroke-dashoffset .36s linear,opacity .1s}
.p-touch .it.holding{transform:scale(.985)}

/* the compact transcript, attached to the thing */
.p-touch .talk{margin:0 12px 12px;padding:12px 14px;border-radius:14px;background:var(--fill-2);border:1px solid var(--line);animation:pt-in .3s var(--ease) both}
.p-touch .tw{min-height:46px;padding-right:44px;font-size:17px;line-height:1.3;font-weight:650;color:var(--fg-2);transition:opacity .4s}
.p-touch .tw .ph{color:var(--fg-3);font-weight:550;font-size:15px}
.p-touch .talk.dim .tw{opacity:.4}
.p-touch .tw .w{display:inline-block;margin-right:.26em;animation:ol-word .32s var(--ease) both;transition:color .5s,box-shadow .5s}
.p-touch .tw .w.mk{color:var(--fg);box-shadow:inset 0 -.14em 0 var(--c)}
.p-touch .tr{padding-right:44px;font-size:15px;font-weight:650;color:var(--fg);animation:pt-in .3s var(--ease) both}
.p-touch .tr:empty{display:none}
.p-touch .tr:not(:empty){margin-top:8px}
.p-touch .tq{display:grid;gap:8px}
.p-touch .tq:not(:empty){margin-top:12px}
.p-touch .ch{min-height:52px;padding:0 16px;border-radius:14px;background:var(--fill);font-size:16px;font-weight:700;color:var(--fg);animation:pt-in .3s var(--ease) both}
.p-touch .ch:nth-child(2){animation-delay:.06s}.p-touch .ch:nth-child(3){animation-delay:.12s;color:var(--fg-2)}
@media (hover:hover){.p-touch .ch:hover{background:var(--fill-3)}}
.p-touch .flash{animation:pt-flash 1.1s var(--ease)}

/* dropped: an honest second ending, quieter than done, never red */
.p-touch .done-line.drop .t{color:var(--fg-4)}
.p-touch .done-line.drop .w{margin-left:auto;padding-left:8px;flex:none;color:var(--fg-4);font-size:12px}
.p-touch .dm{display:block;width:10px;height:2px;border-radius:1px;background:var(--fg-4);flex:none}
.p-touch .pills .done-line{min-height:46px}

/* the log peek at the very end */
.p-touch .logl{display:flex;align-items:center;justify-content:center;gap:6px;width:100%;min-height:44px;color:var(--fg-3);font-size:13px;text-align:center;border-radius:12px}
.p-touch .logl b{color:var(--fg-2);font-weight:600}
.p-touch .logl .sep{color:var(--fg-4)}
.p-touch .logl .cv{width:6px;height:6px;border-right:1.5px solid var(--fg-3);border-bottom:1.5px solid var(--fg-3);transform:translateY(-2px) rotate(45deg);transition:transform .3s var(--ease)}
.p-touch .logl.on .cv{transform:translateY(1px) rotate(225deg)}
.p-touch .logp{background:var(--fill-2);border:1px solid var(--line);border-radius:16px;padding:4px 16px 12px}
.p-touch .logp .lab{margin:12px 0 4px}
.p-touch .logp li{display:flex;align-items:center;gap:12px;min-height:32px;font-size:14px;color:var(--fg-2)}
.p-touch .logp li .tag{width:10px;height:10px;opacity:.55}.p-touch .logp li .k-block{width:15px}
.p-touch .logp li .lt{min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-touch .logp li .w{margin-left:auto;flex:none;color:var(--fg-4);font-size:12px}

.p-touch .nav{position:absolute;left:0;right:0;bottom:0;z-index:10;display:flex;justify-content:flex-end;padding-block:12px 16px;background:var(--ink)}
@keyframes pt-in{from{opacity:0;transform:translateY(-4px)}}
@keyframes pt-flash{0%{background:var(--fill-3);box-shadow:0 0 0 4px var(--fill-3)}100%{background:transparent;box-shadow:0 0 0 4px transparent}}
`,
    variants: [
      {
        id: 'a', name: 'Elle',
        bet: 'Değiştirmek istediğin şey neredeyse orada değişmeli. İş kendi yerinde açılıyor ve içindeki her şey parmakla değişiyor; bot hiç devreye girmiyor.',
        plus: [
          'En öngörülebilir olanı: ne gördüysen ona dokunuyorsun, sonuç anında orada.',
          'Gün ve teslim çipleri iki zamanın farklı olduğunu (P2) kendiliğinden öğretiyor.',
          'Sessiz yerde, sınıfta, kütüphanede tam çalışıyor.'
        ],
        minus: [
          'Açılan iş büyük: Dönem projesinde ekranın yarısını kaplıyor, alttaki işler aşağı itiliyor.',
          'Elle düzenlemek "organize etmek" demek; brief bu işi uygulamaya vermek istiyor.',
          'Günü değiştirince iş kapanana kadar yerinde kalıyor; taşınmayı ancak kapatınca görüyorsun.'
        ],
        pins: {
          mark: {t: 'Bitirme yeri', b: 'Her boyutta aynı yerde, en solda. Açık işte de, adımlarda da bu sütun bitirir. Dokunmak hiçbir zaman bitirmiyor (P4).', d: 'Haplarda işaret ile gövde çok yakın. Telefonda ıskalıyor musun?'},
          open: {t: 'Yerinde açılan iş', b: 'Alttan bir yüzey değil: iş kendi yerinden büyüyor, diğerleri yer açıyor. Başlığa dokunup düzeltebiliyorsun. Kapatmak için oka, boş bir yere ya da başka bir işe dokun.', d: 'Büyük işlerde diğerlerini çok mu itiyor? Hap açılınca komşu haplar yer değiştiriyor, bu rahatsız ediyor mu?'},
          chips: {t: 'Zamanlar çip olarak', b: 'Gün (ne zaman dokunacaksın) ve Teslim (ne zamana bitmeli) ayrı satırlar. Yalnızca işin sahip olduğu zaman görünüyor. Gün seç… ve teslim çipi küçük bir gün sırası açıyor.', d: 'Saat çipi yok. Saati olan iş (Coffs) için saat de burada değişmeli mi?'},
          steps: {t: 'Adımlar', b: 'Adımın işareti, işin işaretiyle aynı sütunda. Son adımı işaretleyince iş biter; işi bitirince adımlar da biter. "adım ekle" satırına yazıp Enter\'a bas.', d: 'Not ekleme kapısı koymadım: karar defteri "boş alan yok" diyor. Adım ekle de bir boş alan sayılır mı?'},
          done: {t: 'Biten iş', b: 'Olduğu yerde ince bir satıra iniyor. Dokununca adımlarıyla birlikte eski haline dönüyor. Gün bitince Geçmiş\'e geçer.', d: ''},
          drop: {t: 'Bırakılan iş', b: 'Vazgeç dürüst ikinci son. Bitmişten de sönük, kısa bir çizgi ve "bırakıldı". Kırmızı yok, sitem yok. Dokununca geri gelir.', d: 'Bitti ile Vazgeç yan yana. Aynı ağırlıkta durmaları doğru mu?'},
          later: {t: 'Bugünden sonra', b: 'Bugünden çıkan iş kaybolmuyor, buraya kayıyor ve gününü yazıyor. Görüş alanından çıkarsa altta kısa bir satır nereye gittiğini söylüyor.', d: 'Bu grup ileride Günler ekranına taşınabilir. Gruplama prototipi bunu soruyor.'},
          log: {t: 'Geçmiş', b: 'Ana ekranın en sonunda sessiz bir satır. Açınca gün gün kapanan ve bırakılan işler. Toplam yok, seri yok, övgü yok.', d: '"Bugün üç şey kapandı" bile bir sayı. Bu kadarı sayaç gibi hissettiriyor mu?'},
          bot: {t: 'Bot', b: 'Bu varyantta yalnızca evde duruyor. Dokununca bu denemenin elle olduğunu söylüyor.', d: ''}
        },
        mount: (root, ctx) => mount(root, ctx, 'a')
      },
      {
        id: 'b', name: 'Aç ve söyle',
        bet: 'Açılan iş az şey gösterir, değiştirmeyi sese bırakır. "Bunun hakkında söyle" bot\'u o işin yanına getirir; ne söylersen orada, gözünün önünde olur.',
        plus: [
          'Açılan iş sakin ve kısa: okumak için, düzenlemek için değil.',
          'İki değişikliği tek cümlede yapıyor; elle dört dokunuş olurdu.',
          'Bot değişikliğin olduğu yere gidiyor, neyin değiştiğini kaçırmıyorsun (P7).'
        ],
        minus: [
          'Elle yapılamayan şeyler var (başlığı düzeltmek, günü seçmek): P5\'i tam karşılamıyor.',
          'Konuşmak için önce açmak, sonra satıra dokunmak gerekiyor: iki adım.',
          'Sessiz bir yerdeysen yalnızca dört eylem kalıyor.'
        ],
        pins: {
          mark: {t: 'Bitirme yeri', b: 'Her boyutta aynı yerde, en solda. Dokunmak açıyor, yalnızca işaret bitiriyor.', d: ''},
          open: {t: 'Yerinde açılan iş', b: 'Yalnızca sahip olduğu şeyler, salt okunur: zamanı, açıklaması, adımları. Altında tek sıra eylem. Duş gibi küçük bir şeyde neredeyse yalnızca eylemler var.', d: 'Adımlar burada işaretlenebiliyor (işaret her yerde bitirir). Salt okunur ama tıklanabilir adım kafa karıştırır mı?'},
          say: {t: 'Bunun hakkında söyle', b: 'Bota dokunmak "her şey hakkında" konuşmak. Bu satır "bu iş hakkında". Bot evden kalkıp bu işin yanına geliyor, ne dediğin bu işe uygulanıyor.', d: 'Satır, bot gibi görünmüyor. Küçük beyaz nokta botun izi olarak yeterli mi?'},
          talk: {t: 'İşe bağlı konuşma', b: 'Tam ekran sahne yok. Sözlerin işin içinde küçük bir kutuda akıyor, yakalanan yerlerin altı çiziliyor. Bot düşünüyor, sonra değişikliği tek tek iş üzerinde yapıyor ve tek cümle söylüyor.', d: 'Kutu küçük. Uzun konuşmada sözler sığmazsa ne olacak?'},
          done: {t: 'Biten iş', b: 'Olduğu yerde ince bir satır. Dokununca geri gelir.', d: ''},
          drop: {t: 'Bırakılan iş', b: 'Vazgeç, bitmişten sönük bir satır bırakıyor: "bırakıldı". Dokununca geri gelir.', d: ''},
          later: {t: 'Bugünden sonra', b: 'Yarına alınan iş buraya kayıyor. Açık iş kapanınca taşınıyor; görüş alanından çıkarsa kısa bir satır nereye gittiğini söylüyor.', d: ''},
          log: {t: 'Geçmiş', b: 'Kapanan ve bırakılan işler, gün gün. Sayaç yok, seri yok.', d: ''},
          bot: {t: 'Bot', b: 'Evde bekliyor. Bir işin söyle satırına dokununca o işe uçuyor, bitince eve dönüyor. Konuşurken bota dokunursan dinlemeyi bırakıyor.', d: ''}
        },
        mount: (root, ctx) => mount(root, ctx, 'b')
      },
      {
        id: 'c', name: 'Basılı tut',
        bet: 'Bir işi basılı tutmak "bunun hakkında konuşalım" demek. Açmadan, aramadan: parmağını işin üstünde tut, bot gelsin ve yalnızca onu dinlesin.',
        plus: [
          'En kısa yol: tek hareketle hem işi seçiyor hem konuşmaya başlıyorsun.',
          'Dokunuş grameri (P4) tam: dokun açar, işaret bitirir, basılı tut konuşur.',
          'Geçmiş tarih gibi zor bir anda bot tek soru soruyor, büyük seçenekler veriyor.'
        ],
        minus: [
          'Basılı tutmak görünmez bir hareket. Kimse söylemezse bulunmaz; şimdilik açılan detaydaki bir satır söylüyor.',
          'Kaydırırken yanlışlıkla basılı tutma riski var (8 px oynarsan iptal oluyor).',
          'Detay küçük ve salt okunur: sesin yoksa yalnızca dört eylem kalıyor.'
        ],
        pins: {
          mark: {t: 'Bitirme yeri', b: 'Her boyutta aynı yerde, en solda. Basılı tutunca halka da bu işaretin etrafında doluyor.', d: ''},
          hold: {t: 'Basılı tut', b: 'Bir işin gövdesini yaklaşık üçte bir saniye tut. İşaretin etrafında bir halka doluyor, iş hafifçe içeri basıyor. Parmağını kaydırırsan iptal. Halka dolunca bot o işe uçuyor ve hemen dinliyor. Fareyle de çalışıyor.', d: 'Parmağı kaldırınca dinleme bitmeli mi (bas-konuş), yoksa sen susunca mı? Şimdilik sen susunca bitiyor; fareyle bas-konuş yorucu olurdu.'},
          late: {t: 'Tarihi geçmiş iş', b: '"Pazar geçti" düz bir cümle, kırmızı yok. Basılı tutup "Bunu yetiştiremedim" de: bot tek bir soru soruyor.', d: ''},
          open: {t: 'Küçük detay', b: 'Dokununca iş yerinde açılıyor ama küçük ve salt okunur: zamanı, açıklaması, adımları ve eylemler. Basılı tutma ipucu en altta.', d: 'İpucu her açılışta görünüyor. Bir kez öğrendikten sonra kaybolmalı mı?'},
          talk: {t: 'İşe bağlı konuşma', b: 'Basılı tuttuğun iş açılıyor ve sözlerin onun içinde küçük bir kutuda akıyor. Bitince iş eski boyuna dönüyor; günü değiştiyse yeni yerine kayıyor ve bot oraya kadar eşlik ediyor.', d: ''},
          choice: {t: 'Tek soru', b: 'Yetişmeyen işte bot üç büyük seçenek veriyor: yeni tarih, tarihsiz tut, vazgeç. Sohbet balonu değil, gerçek seçim. Yeni tarihte makul bir günü kendisi seçiyor ve söylüyor (Salı).', d: 'Yeni tarih için ikinci bir soru (hangi gün?) sormadım. Bot gün seçince sana danışmamış gibi mi geliyor?'},
          done: {t: 'Biten iş', b: 'Olduğu yerde ince bir satır. Dokununca geri gelir.', d: ''},
          drop: {t: 'Bırakılan iş', b: '"bırakıldı", bitmişten sönük. Sesle de, elle de aynı satır.', d: ''},
          log: {t: 'Geçmiş', b: 'Kapanan ve bırakılan işler, gün gün. Sayaç yok, seri yok.', d: ''},
          bot: {t: 'Bot', b: 'Evde bekliyor. Bir işi basılı tutunca oraya uçuyor. Bota dokunmak burada yalnızca ipucu veriyor; konuşurken dokunursan dinlemeyi bırakıyor.', d: ''}
        },
        mount: (root, ctx) => mount(root, ctx, 'c')
      }
    ]
  });
})();
