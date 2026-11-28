/* Prototype: share — a piece of work spread over days. How do I see it, and how do I close it?
   A component board: five tiles with the same work (Dönem projesi: 20 h, 6 done, due Friday,
   14 h split Cmt 3 · Paz 4 · Pzt 2 · Sal 2 · Çar 3) and the same five situations.
   A pay: today shows only today's share. B kalıcı kart: one card stays every day.
   C saat: log what you did. D adımlar: steps, not hours. E şerit: a band across days, out of the list. */
(function(){
  const {esc, wait} = OL;
  const EASE = 'cubic-bezier(.3,.7,.2,1)', SPRING = 'cubic-bezier(.3,1.35,.45,1)';
  const NAME = ['Cumartesi', 'Pazar', 'Pazartesi', 'Salı', 'Çarşamba'];
  const DAT = ["Cumartesi'ye", "Pazar'a", "Pazartesi'ye", "Salı'ya", "Çarşamba'ya"];
  const ABL = ["Cumartesi'den", "Pazar'dan", "Pazartesi'den", "Salı'dan", "Çarşamba'dan"];
  const TOTAL = 20;
  const WORK = {id: 'w', t: 'Dönem projesi', k: 'due', c: 'sage'};
  const SCN = [['share', 'Bugünkü pay bitti'], ['one', '1 saat yaptım'], ['skip', 'Bugün değil'], ['all', 'Hepsi bitti'], ['drop', 'Bırak']];

  const fmt = h => { h = Math.round(h * 2) / 2; const n = Math.floor(h), f = h > n; return n ? n + (f ? '½' : '') : (f ? '½' : '0'); };
  const sum = a => a.reduce((x, y) => x + y, 0);
  const clone = o => JSON.parse(JSON.stringify(o));
  // "Pazartesi, Salı ve Çarşamba'ya": the case suffix only on the last day
  const listOf = (ds, last) => { const n = ds.map((d, i) => i === ds.length - 1 ? last[d] : NAME[d]); return n.length < 2 ? n[0] : n.slice(0, -1).join(', ') + ' ve ' + n[n.length - 1]; };
  const fresh = () => ({prior: 6, log: 0, plan: [3, 4, 2, 2, 3], share: 3, today: 'open', status: 'live', full: false, off: false,
    dskip: -1, doneStep: -1,
    steps: [{t: 'Literatür özeti', day: 0, done: false, started: false}, {t: 'Veri temizliği', day: 1, done: false, started: false}, {t: 'Sunum taslağı', day: 3, done: false, started: false}]});
  const doneH = w => w.full ? TOTAL : w.prior + w.log;
  const nextDay = w => { for (let d = 1; d < 5; d++) if (w.plan[d] > 0) return d; return -1; };
  const todayStep = w => w.steps.findIndex(s => s.day === 0 && !s.done);
  const nextStep = w => w.steps.find(s => !s.done && s.day > 0);
  // the bot's rule for moving hours: the lightest later day first, spreading over different days
  function spreadPlan(w, n){
    const add = [0, 0, 0, 0, 0], recv = [0, 0, 0, 0, 0]; let left = n;
    while (left > .01){
      const u = left >= 1 ? 1 : left; let b = -1;
      for (let d = 1; d < 5; d++){
        if (b < 0) { b = d; continue; }
        const ld = w.plan[d] + add[d], lb = w.plan[b] + add[b];
        if (ld < lb - .01 || (Math.abs(ld - lb) < .01 && recv[d] < recv[b])) b = d;
      }
      add[b] += u; recv[b]++; left -= u;
    }
    return add;
  }

  // ---------- shared pieces of markup ----------
  const tagW = extra => OL.tag(WORK, extra);
  function pill(i, m, o = {}){
    const body = `<span class="t">${esc(i.t)}</span>${m ? `<span class="m"${o.mk ? ` data-k="${o.mk}" data-tx` : ''}>${esc(m)}</span>` : ''}`;
    return `<div class="pl${o.cls ? ' ' + o.cls : ''}" data-k="${o.k || i.id}"${o.pin ? ` data-pin="${o.pin}"` : ''}>${OL.mark(i)}${o.pop ? `<button class="bx" data-pop="${o.pop}">${body}</button>` : `<span class="bx">${body}</span>`}</div>`;
  }
  function donePill(i, m, k, cls = 'dn', undo = i.id){
    const mk = cls === 'sk' ? OL.tag(i, 'ho') : OL.tag(i, 'fill');
    return `<button class="pl ${cls}" data-k="${k || i.id}" data-undo="${undo}" aria-label="${esc(i.t)}: geri al"><span class="mk">${mk}</span><span class="bx"><span class="t">${esc(i.t)}</span>${m ? `<span class="m">${esc(m)}</span>` : ''}</span></button>`;
  }
  function entry(w, k, doneText = 'bitti · 20 saat'){
    const dr = w.status === 'dropped';
    return `<button class="we${dr ? ' dr' : ''}" data-k="${k}" data-undo="w" aria-label="Dönem projesi: geri al"><span class="mk">${dr ? '<i class="dm"></i>' : tagW('fill')}</span><span class="t">Dönem projesi</span><span class="m">${dr ? 'bırakıldı' : doneText}</span></button>`;
  }
  function pillsHTML(S, first){
    const items = S.pillItems().map(i => S.pills[i.id] ? donePill(i, '', i.id) : pill(i, ''));
    return `<div class="pls" data-k="pls">${first || ''}${items.join('')}</div>`;
  }
  // the day bar: done hours, today (logged + left), the later days; cells as wide as their hours
  function bar(w, p, o = {}){
    const did = w.full ? TOTAL - w.log : w.prior, t0 = w.log + w.plan[0];
    const pend = w.today !== 'open' && w.plan[0] > 0;
    const g0 = o.stub && w.status === 'live' && !w.full ? Math.max(t0, .7) : t0;
    const lab = s => o.mini ? '' : `<u>${s}</u>`;
    const num = (k, h) => o.nums ? `<em data-k="${p}-n${k}" data-tx>${h ? fmt(h) : ''}</em>` : '';
    const fw = t0 ? Math.round(w.log / t0 * 1000) / 10 : 0;
    const tt = o.tapToday ? 'button' : 'span';
    let h = `<div class="bar${o.cls ? ' ' + o.cls : ''}${w.off ? ' off' : ''}" data-k="${p}-bar"${o.pin ? ` data-pin="${o.pin}"` : ''}>`;
    h += `<span class="c did${did ? '' : ' z'}" data-k="${p}-did" data-g="${did}" style="flex-grow:${did}"><i>${num('did', w.full ? TOTAL : w.prior)}</i>${lab('bitti')}</span>`;
    h += `<${tt} class="c t0${pend ? ' pend' : ''}${t0 ? '' : ' z'}${t0 && t0 < (o.nums ? 2.6 : 1.75) ? ' nl' : ''}${w.today !== 'open' || w.full ? ' cl' : ''}" data-k="${p}-d0" data-day="0" data-g="${g0}" style="flex-grow:${g0}"`
      + `${o.tapToday ? ' data-pop="cell" aria-label="Bugünkü pay"' : ''}${o.todayPin ? ` data-pin="${o.todayPin}"` : ''}>`
      + `<i><b class="f" data-k="${p}-f" data-w="${fw}" style="width:${fw}%"></b>${num(0, t0)}</i>${lab(o.nums ? 'bugün' : OL.SHORT[0])}</${tt}>`;
    for (let d = 1; d < 5; d++) h += `<span class="c${w.plan[d] ? '' : ' z'}${w.plan[d] && w.plan[d] < 1.75 ? ' nl' : ''}" data-k="${p}-d${d}" data-day="${d}" data-g="${w.plan[d]}" style="flex-grow:${w.plan[d]}"><i>${num(d, w.plan[d])}</i>${lab(OL.SHORT[d])}</span>`;
    if (o.end) h += `<span class="c end" data-k="${p}-end"><i></i><u>Cum</u></span>`;
    return h + '</div>';
  }
  const leftLine = w => { const d = nextDay(w); return d > 0 ? `${d === 1 ? 'yarın' : NAME[d]} ${fmt(w.plan[d])} saat` : 'sonrası boş'; };

  // ---------- the five directions ----------
  const V = {};

  // A — Pay: today holds only today's share; the whole work advances in a quiet "Teslimler" row
  V.a = {
    hint: 'Soldaki işaret yalnız bugünkü payı kapatır.',
    view(w, S){
      let first = '';
      if (w.status === 'live' && !w.full && !w.off){
        if (w.today === 'open') first = pill(WORK, `bugün ${fmt(w.plan[0])} saat`, {k: 'a-share', pop: 'share', pin: 'a-share', mk: 'a-sm'});
        else if (w.today === 'skip') first = donePill(WORK, 'bugün değil', 'a-share', 'sk');
        else first = donePill(WORK, w.today === 'met' ? `bugünkü ${fmt(w.log)} saat` : `bugün ${fmt(w.log)} saat`, 'a-share');
      }
      const due = w.status !== 'live' ? entry(w, 'a-due')
        : `<button class="dl" data-k="a-due" data-pop="work" data-pin="a-dues"><span class="r1">${tagW()}<span class="t">Dönem projesi</span><span class="m" data-k="a-sum" data-tx>${fmt(doneH(w))}/20 saat · Cuma</span></span>${bar(w, 'a', {mini: true, cls: 'mini'})}</button>`;
      return pillsHTML(S, first) + `<p class="sl" data-k="a-lab">Teslimler</p>` + due;
    },
    acts(kind, w){
      if (kind === 'share') return {h: `Bugünkü pay · ${fmt(w.plan[0])} saat`, list: [w.plan[0] > 1 && ['one', '1 saat yaptım'], ['skip', 'Bugün değil']]};
      return {h: `Bütün iş · ${fmt(doneH(w))}/20 saat · Cuma`, list: [['all', 'Hepsi bitti'], ['drop', 'Bırak', 1]]};
    },
    mark: () => 'share',
    run: {share: [['tap', '[data-done="w"]', 'share']], one: [['pop', '[data-pop="share"]', 'share', 'one']], skip: [['pop', '[data-pop="share"]', 'share', 'skip']],
      all: [['pop', '[data-pop="work"]', 'work', 'all']], drop: [['pop', '[data-pop="work"]', 'work', 'drop']]}
  };

  // B — Kalıcı kart: one card stays in Today until the work is done; the mark closes only today
  V.b = {
    hint: 'İşaret bugünü kapatır; kart, iş bitene kadar burada.',
    view(w, S){
      if (w.status !== 'live') return entry(w, 'b-card') + pillsHTML(S);
      const quiet = w.today !== 'open' || w.full || w.off;
      const meta = w.full ? '20/20 saat' : w.off ? 'bırakılıyor'
        : w.today === 'open' ? `Cuma teslim · bugün ${fmt(w.plan[0])} saat`
        : w.today === 'met' ? `bugünlük tamam · ${leftLine(w)}`
        : w.today === 'part' ? `bugün ${fmt(w.log)} saat · ${leftLine(w)}`
        : `bugün değil · ${leftLine(w)}`;
      const mark = w.today === 'open'
        ? `<button class="mark" data-done="w" data-pin="b-mark" aria-label="Bugünlük tamam">${tagW('ho')}</button>`
        : `<button class="mark" data-done="w" data-pin="b-mark" aria-label="Bugünü geri aç">${w.today === 'skip' ? '<i class="dm"></i>' : tagW('fill')}</button>`;
      const card = `<div class="cd${quiet ? ' quiet' : ''}" data-k="b-card" data-pin="b-card"><div class="top">${mark}<button class="bx" data-pop="work"><span class="t">Dönem projesi</span><span class="m" data-k="b-m" data-tx>${esc(meta)}</span></button></div>${bar(w, 'b', {pin: 'b-bar'})}</div>`;
      return card + pillsHTML(S);
    },
    acts(kind, w){
      const open = w.today === 'open' && w.plan[0] > 0;
      return {h: open ? `Bugün ${fmt(w.plan[0])} saat · bütün iş ${fmt(doneH(w))}/20` : `Bütün iş · ${fmt(doneH(w))}/20 saat`,
        list: [open && w.plan[0] > 1 && ['one', '1 saat yaptım'], open && ['skip', 'Bugün değil'], open && ['-'], ['all', 'Hepsi bitti'], ['drop', 'Bırak', 1]]};
    },
    mark: w => w.today === 'open' ? 'share' : 'undo',
    run: {share: [['tap', '[data-done="w"]', 'share']], one: [['pop', '[data-pop="work"]', 'work', 'one']], skip: [['pop', '[data-pop="work"]', 'work', 'skip']],
      all: [['pop', '[data-pop="work"]', 'work', 'all']], drop: [['pop', '[data-pop="work"]', 'work', 'drop']]}
  };

  // C — Saat: log what you did; partial is natural; over is accepted and another day shrinks
  V.c = {
    hint: 'Ne kadar yaptıysan onu ekle.',
    view(w, S){
      if (w.status !== 'live') return entry(w, 'c-card') + pillsHTML(S);
      const quiet = w.plan[0] <= 0 || w.full || w.off;
      const fw = w.full ? 100 : Math.min(100, Math.round(w.log / w.share * 1000) / 10);
      const v = w.full ? 'hepsi bitti' : w.today === 'skip' && !w.log ? 'bugün değil' : w.log > w.share ? `${fmt(w.log)} saat · pay ${fmt(w.share)}` : `${fmt(w.log)}/${fmt(w.share)} saat`;
      const st = w.today === 'part' ? 'bugünlük bu kadar · ' : w.today === 'met' ? 'bugünlük tamam · ' : w.today === 'skip' ? 'bugün değil · ' : '';
      const canUndo = S.hist.length && !w.full && !w.off;
      const meter = `<span class="lb">bugün</span><span class="mt" data-k="c-mt"><b data-k="c-mf" data-w="${fw}" style="width:${fw}%"></b></span><span class="v" data-k="c-v" data-tx>${esc(v)}</span>`;
      const amts = w.full || w.off ? '' : `<div class="amts" data-k="c-amts" data-pin="c-amt">${[['0.5', '½ saat'], ['1', '1 saat'], ['2', '2 saat']].map(([x, l]) => `<button data-add="${x}">${l}</button>`).join('')}${w.plan[0] > 0 ? '<button data-add="rest" data-k="c-rest">hepsi</button>' : ''}</div>`;
      const stop = w.today === 'open' && w.log > 0 && w.plan[0] > 0 && !w.full && !w.off ? '<button class="stp" data-stop data-k="c-stp">Bugünlük bu kadar</button>' : '';
      return `<div class="cd cc${quiet ? ' quiet' : ''}" data-k="c-card"><div class="top"><span class="mk">${tagW()}</span><button class="bx" data-pop="work"><span class="t">Dönem projesi</span><span class="m" data-k="c-m" data-tx>${esc(st)}Cuma teslim · ${fmt(doneH(w))}/20</span></button></div>`
        + (canUndo ? `<button class="mtr" data-k="c-mtr" data-undo="w" data-pin="c-meter" aria-label="Son ekleneni geri al">${meter}<span class="un">geri al</span></button>` : `<div class="mtr" data-k="c-mtr" data-pin="c-meter">${meter}</div>`)
        + amts + stop + bar(w, 'c', {pin: 'c-week', cls: 'wk'}) + '</div>' + pillsHTML(S);
    },
    acts(kind, w){
      return {h: `Bütün iş · ${fmt(doneH(w))}/20 saat · Cuma`, list: [w.today === 'open' && !w.log && w.plan[0] > 0 && ['skip', 'Bugün değil'], w.today === 'open' && !w.log && w.plan[0] > 0 && ['-'], ['all', 'Hepsi bitti'], ['drop', 'Bırak', 1]]};
    },
    run: {share: [['tap', '[data-add="rest"]', 'add', 'rest']], one: [['tap', '[data-add="1"]', 'add', '1'], ['wait', 900], ['tap', '[data-stop]', 'stop']],
      skip: [['pop', '[data-pop="work"]', 'work', 'skip']], all: [['pop', '[data-pop="work"]', 'work', 'all']], drop: [['pop', '[data-pop="work"]', 'work', 'drop']]}
  };

  // D — Adımlar: no hours; today holds the next step, carrying the parent's name in small type
  const STEP = t => ({id: 'step', t, k: 'due', c: 'sage'});
  V.d = {
    hint: 'Saat yok. Bugün işin bir adımı var.',
    allMsg: 'Kalan adımları kapattım, iş bitti.',
    dropMsg: 'Bıraktım. Kalan adımlar kalktı.',
    view(w, S){
      let first = '';
      const i = todayStep(w);
      if (w.status === 'live' && !w.off){
        if (w.full) first = donePill(STEP(w.steps[Math.max(0, w.doneStep, i)].t), 'Dönem projesi', 'd-step');
        else if (w.dskip >= 0) first = donePill(STEP(w.steps[w.dskip].t), "Pazar'a kaydı", 'd-step', 'sk');
        else if (i >= 0) first = pill(STEP(w.steps[i].t), w.steps[i].started ? 'Dönem projesi · başladın' : 'Dönem projesi', {k: 'd-step', pop: 'step', pin: 'd-step', mk: 'd-sm', cls: w.steps[i].started ? 'w2' : ''});
        else if (w.doneStep >= 0) first = donePill(STEP(w.steps[w.doneStep].t), 'Dönem projesi', 'd-step', 'dn', 'step');
      }
      if (w.status !== 'live') return pillsHTML(S, first) + entry(w, 'd-par', 'bitti · 3 adım');
      const n = w.steps.filter(s => s.done).length, nx = nextStep(w);
      const next = w.full ? 'adımlar bitti' : nx ? `sırada: ${nx.t} · ${NAME[nx.day]}` : i >= 0 ? 'son adım bugün' : 'adımlar bitti';
      const dots = w.steps.map((s, k) => `<i class="${s.done ? 'on' : s.started ? 'half' : ''}" data-k="d-dot${k}"></i>`).join('');
      return pillsHTML(S, first)
        + `<button class="par" data-k="d-par" data-pop="work" data-pin="d-next"><span class="r1">${tagW()}<span class="t">Dönem projesi</span><span class="m" data-k="d-pm" data-tx>${n}/3 adım · Cuma teslim</span></span><span class="r2"><span class="dots">${dots}</span><span class="nx" data-k="d-nx" data-tx>${esc(next)}</span></span></button>`;
    },
    acts(kind, w){
      const i = todayStep(w);
      if (kind === 'step') return {h: `Adım · ${w.steps[i] ? w.steps[i].t : ''}`, list: [w.steps[i] && !w.steps[i].started && ['start', 'Başladım, yarın sürsün'], ['dskip', 'Bugün değil']]};
      return {h: `Bütün iş · ${w.steps.filter(s => s.done).length}/3 adım · Cuma`, list: [['all', 'İşin hepsi bitti'], ['drop', 'İşi bırak', 1]]};
    },
    mark: () => 'step',
    run: {share: [['tap', '[data-done="step"]', 'step']], one: [['pop', '[data-pop="step"]', 'step', 'start']], skip: [['pop', '[data-pop="step"]', 'step', 'dskip']],
      all: [['pop', '[data-pop="work"]', 'work', 'all']], drop: [['pop', '[data-pop="work"]', 'work', 'drop']]}
  };

  // E — Şerit: the work leaves the list and becomes a band over the days; today's cell is tappable
  V.e = {
    hint: 'İş listede değil, üstteki şeritte. Bugünün hücresine dokun.',
    view(w, S){
      const band = w.status !== 'live' ? entry(w, 'e-band')
        : `<div class="band" data-k="e-band" data-pin="e-band"><button class="bt" data-k="e-bt" data-pop="work">${tagW()}<span class="t">Dönem projesi</span><span class="m" data-k="e-sum" data-tx>${fmt(doneH(w))}/20 saat · Cuma teslim</span></button>`
          + bar(w, 'e', {cls: 'big', nums: true, tapToday: true, stub: true, end: true, todayPin: 'e-cell'}) + '</div>';
      return band + pillsHTML(S);
    },
    acts(kind, w){
      if (kind === 'cell'){
        if (w.today === 'open' && w.plan[0] > 0) return {h: `Bugünkü pay · ${fmt(w.plan[0])} saat`, list: [['share', `Bugünkü ${fmt(w.plan[0])} saat tamam`], w.plan[0] > 1 && ['one', '1 saat yaptım'], ['skip', 'Bugün değil']]};
        const st = w.today === 'met' ? `bugünkü ${fmt(w.log)} saat tamam` : w.today === 'part' ? `bugün ${fmt(w.log)} saat` : 'bugün değil';
        return {h: `Bugün · ${st}`, list: [['undo', 'Geri al']]};
      }
      return {h: `Bütün iş · ${fmt(doneH(w))}/20 saat · Cuma`, list: [['all', 'Hepsi bitti'], ['drop', 'Bırak', 1]]};
    },
    run: {share: [['pop', '[data-pop="cell"]', 'cell', 'share']], one: [['pop', '[data-pop="cell"]', 'cell', 'one']], skip: [['pop', '[data-pop="cell"]', 'cell', 'skip']],
      all: [['pop', '[data-pop="work"]', 'work', 'all']], drop: [['pop', '[data-pop="work"]', 'work', 'drop']]}
  };

  // ---------- one tile ----------
  function mount(root, ctx, vid){
    const D = V[vid];
    root.classList.add('p-share');
    root.innerHTML = `<div class="sh"><div class="scn" role="group" aria-label="Durumlar">${SCN.map(([k, l]) => `<button data-scn="${k}">${l}</button>`).join('')}<button class="rs" data-scn="reset">Baştan</button></div>`
      + '<div class="hd"><p class="dt"><b>Bugün</b><span>Cumartesi, 28 Kasım</span></p><span class="home" aria-hidden="true"></span></div>'
      + '<p class="ln" aria-live="polite"></p><div class="bd"></div></div>';
    const q = s => root.querySelector(s);
    const bd = q('.bd'), ln = q('.ln'), home = q('.home'), scn = q('.scn');
    const bot = OL.bot(root);
    bot.el.style.pointerEvents = 'none'; bot.el.tabIndex = -1; bot.el.setAttribute('aria-hidden', 'true');
    const BASE = OL.data.items('packed');
    const S = {w: fresh(), disp: null, hist: [], pills: {}, load: ctx.load, gen: 0, pop: null, away: false, first: true,
      pillItems: () => ['l1', 'p5'].concat(S.load === 'packed' ? ['p6'] : []).map(id => BASE.find(i => i.id === id)).filter(Boolean)};

    // ----- render with FLIP: every keyed element moves and resizes from where it was (P7) -----
    function ghost(el, r, R){
      const g = el.cloneNode(true);
      g.removeAttribute('data-k'); g.querySelectorAll('[data-k]').forEach(x => x.removeAttribute('data-k'));
      g.removeAttribute('data-pin'); g.querySelectorAll('[data-pin]').forEach(x => x.removeAttribute('data-pin'));
      g.classList.add('ghost'); g.setAttribute('aria-hidden', 'true');
      Object.assign(g.style, {left: (r.left - R.left) + 'px', top: (r.top - R.top) + 'px', width: r.width + 'px', height: r.height + 'px'});
      root.appendChild(g);
      const an = g.animate([{opacity: 1, transform: 'none'}, {opacity: 0, transform: 'scale(.97)'}], {duration: 240, easing: EASE, fill: 'forwards'});
      an.onfinish = () => g.remove(); setTimeout(() => g.remove(), 600);
    }
    // the form of an element: a pill turning into a done line is a new form; a quiet card is not
    const sig = e => e.tagName + '.' + (e.className.split(' ')[0] || '');
    function render(){
      const R = root.getBoundingClientRect(), before = new Map();
      if (!S.first) bd.querySelectorAll('[data-k]').forEach(e => {
        const r = e.getBoundingClientRect(), pr = e.parentElement.getBoundingClientRect();
        before.set(e.dataset.k, {r, el: e, cls: sig(e), tx: e.hasAttribute('data-tx') ? e.textContent : null,
          g: e.dataset.g != null ? parseFloat(getComputedStyle(e).flexGrow) : null, w: e.dataset.w != null && pr.width ? r.width / pr.width * 100 : null});
      });
      bd.innerHTML = D.view(S.disp || S.w, S);
      const first = S.first; S.first = false;
      if (first || OL.reduced) return;
      const after = new Map(); bd.querySelectorAll('[data-k]').forEach(e => after.set(e.dataset.k, e));
      const anc = (e, map) => { const p = e.parentElement && e.parentElement.closest('[data-k]'); return p && map.has(p.dataset.k) ? p.dataset.k : null; };
      for (const [k, b] of before){
        if (after.has(k) && sig(after.get(k)) === b.cls) continue;
        if (b.el.parentElement && b.el.parentElement.closest('[data-k]')) {
          const pk = b.el.parentElement.closest('[data-k]').dataset.k;
          if (!after.has(pk) || sig(after.get(pk)) !== before.get(pk).cls) continue;   // the parent's ghost carries it
        }
        if (after.has(k) && b.g != null) continue;
        ghost(b.el, b.r, R);
      }
      const delta = new Map();
      for (const [k, e] of after){
        const b = before.get(k), a = e.getBoundingClientRect();
        if (!b){
          if (e.dataset.g != null) { e.animate([{flexGrow: 0}, {flexGrow: +e.dataset.g}], {duration: 340, easing: EASE}); delta.set(k, [0, 0]); continue; }
          const pk = anc(e, after); if (pk && !before.has(pk)) { delta.set(k, [0, 0]); continue; }
          e.animate([{opacity: 0, transform: 'scale(.96)'}, {opacity: 1, transform: 'none'}], {duration: 280, delay: 60, easing: EASE, fill: 'backwards'});
          delta.set(k, [0, 0]); continue;
        }
        const dx = b.r.left - a.left, dy = b.r.top - a.top;
        delta.set(k, [dx, dy]);
        if (b.tx != null && b.tx !== e.textContent) e.animate([{opacity: 0}, {opacity: 1}], {duration: 260, easing: EASE});
        if (e.dataset.g != null){ const g = +e.dataset.g; if (Math.abs(b.g - g) > .01) e.animate([{flexGrow: b.g}, {flexGrow: g}], {duration: 340, easing: EASE}); continue; }
        if (e.dataset.w != null){ const w = +e.dataset.w; if (b.w != null && Math.abs(b.w - w) > .2) e.animate([{width: b.w + '%'}, {width: w + '%'}], {duration: 340, easing: EASE}); continue; }
        const pk = anc(e, after), pd = pk ? delta.get(pk) || [0, 0] : [0, 0];
        const rx = dx - pd[0], ry = dy - pd[1];
        const changed = b.cls !== sig(e);
        const sized = Math.abs(b.r.width - a.width) > .5 || Math.abs(b.r.height - a.height) > .5;
        if (Math.abs(rx) < .5 && Math.abs(ry) < .5 && !sized && !changed) continue;
        const k0 = {transform: `translate(${rx}px,${ry}px)`}, k1 = {transform: 'translate(0,0)'};
        if (sized) { Object.assign(k0, {width: b.r.width + 'px', height: b.r.height + 'px'}); Object.assign(k1, {width: a.width + 'px', height: a.height + 'px'}); }
        if (changed) { k0.opacity = 0; k1.opacity = 1; }
        e.style.overflow = sized ? 'hidden' : '';
        const an = e.animate([k0, k1], {duration: 320, easing: EASE});
        an.onfinish = an.oncancel = () => { e.style.overflow = ''; };
      }
    }

    // ----- the line: what changed, in one short sentence -----
    function line(text, byBot){
      if (ln.textContent === text && ln.classList.contains('by') === !!byBot) return;
      ln.textContent = text; ln.classList.toggle('by', !!byBot);
      if (!OL.reduced) ln.animate([{opacity: 0, transform: 'translateY(3px)'}, {opacity: 1, transform: 'none'}], {duration: 260, easing: EASE});
      if (byBot) bot.nod();
    }

    // ----- the bot: the visible cause of every move (P7) -----
    const goHome = () => { S.away = false; return bot.home(home, .5); };
    function botTo(el){
      const r = OL.rel(root, el); S.away = true;
      return bot.to(Math.max(16, Math.min(root.clientWidth - 16, r.x + r.w / 2)), Math.max(16, r.y - 12), .42);
    }
    // steps: [{el: () => element, fn: () => change S.disp}]; S.disp holds the picture before the change
    async function botWork(steps, msg, hold = 0){
      const g = S.gen; render();
      await wait(220); if (g !== S.gen) return;
      for (const st of steps){
        const e = st.el(); if (e) { await botTo(e); if (g !== S.gen) return; }
        st.fn(); render(); bot.nod();
        await wait(380); if (g !== S.gen) return;
      }
      if (hold) { line(msg, true); await wait(hold); if (g !== S.gen) return; S.disp = null; render(); }
      else { S.disp = null; render(); line(msg, true); }
      await wait(420); if (g !== S.gen) return;
      goHome();
    }
    const dayEl = d => bd.querySelector(`[data-day="${d}"]`) || bd.querySelector('[data-k="d-nx"]');
    const centerEl = () => bd.querySelector('[data-day="2"]') || bd.querySelector('[data-k="d-par"]') || bd.firstElementChild;

    function spread(n, msgFn){
      const w = S.w, add = spreadPlan(w, n), days = [1, 2, 3, 4].filter(d => add[d] > 0);
      w.plan[0] = 0; days.forEach(d => w.plan[d] += add[d]);
      if (!days.length) { render(); return; }
      const disp = clone(w); disp.plan[0] = n; days.forEach(d => disp.plan[d] -= add[d]); S.disp = disp;
      return botWork(days.map(d => ({el: () => dayEl(d), fn: () => { disp.plan[d] += add[d]; disp.plan[0] -= add[d]; }})), msgFn(listOf(days, DAT)));
    }
    function shorten(ex){
      const w = S.w, cut = [0, 0, 0, 0, 0]; let left = ex;
      for (let d = 4; d >= 1 && left > .01; d--){ const t = Math.min(w.plan[d], left); cut[d] = t; left -= t; }
      const days = [4, 3, 2, 1].filter(d => cut[d] > 0);
      days.forEach(d => w.plan[d] -= cut[d]);
      const disp = clone(w); days.forEach(d => disp.plan[d] += cut[d]); S.disp = disp;
      return botWork(days.map(d => ({el: () => dayEl(d), fn: () => { disp.plan[d] -= cut[d]; }})), `Fazla ${fmt(ex)} saati ${listOf(days.slice().reverse(), ABL)} düştüm.`);
    }
    function finishAll(msg){
      const w = S.w, pre = clone(w);
      w.status = 'done'; w.plan = [0, 0, 0, 0, 0]; w.steps.forEach(s => s.done = true);
      S.disp = pre;
      return botWork([{el: centerEl, fn: () => { const d = clone(pre); d.full = true; d.plan = [0, 0, 0, 0, 0]; d.steps.forEach(s => s.done = true); S.disp = d; }}], msg || D.allMsg || 'Kalan payları kaldırdım, iş bitti.', 1000);
    }
    function dropAll(){
      const w = S.w, pre = clone(w);
      w.status = 'dropped'; w.plan = [0, 0, 0, 0, 0];
      S.disp = pre;
      return botWork([{el: centerEl, fn: () => { const d = clone(pre); d.off = true; S.disp = d; }}], D.dropMsg || 'Bıraktım. Kalan günler boşaldı.', 1000);
    }

    // ----- what a touch does -----
    function interrupt(user){
      S.gen++;
      if (S.disp) S.disp = null;
      closePop();
      if (S.away) goHome();
      if (user) scn.querySelectorAll('.on').forEach(b => b.classList.remove('on'));
    }
    const push = () => { S.hist.push(clone(S.w)); };
    function act(a, arg, user){
      interrupt(user);
      const w = S.w;
      if (a === 'undo') { if (!S.hist.length) return; S.w = S.hist.pop(); render(); line(D.hint); return; }
      if (w.status !== 'live') return;
      const open = w.today === 'open';
      if (a === 'share') {
        if (!open || w.plan[0] <= 0) return;
        push(); w.log += w.plan[0]; w.plan[0] = 0; w.today = 'met'; render();
        line(`Bugünkü pay tamam. ${OL.cap(leftLine(w))}.`); return;
      }
      if (a === 'one') {
        if (!open || w.plan[0] <= 1) return;
        push(); w.log += 1; w.plan[0] -= 1; w.today = 'part';
        const n = w.plan[0]; return spread(n, l => `Kalan ${fmt(n)} saati ${l} böldüm.`);
      }
      if (a === 'stop') {
        if (!open || w.log <= 0 || w.plan[0] <= 0) return;
        push(); w.today = 'part';
        const n = w.plan[0]; return spread(n, l => `Kalan ${fmt(n)} saati ${l} böldüm.`);
      }
      if (a === 'skip') {
        if (!open || w.plan[0] <= 0 || w.log > 0) return;
        push(); w.today = 'skip';
        const n = w.plan[0]; return spread(n, l => `Bugünkü ${fmt(n)} saati ${l} böldüm.`);
      }
      if (a === 'add') {
        const x = arg === 'rest' ? w.plan[0] : +arg; if (!(x > 0)) return;
        push();
        const take = Math.min(x, w.plan[0]), ex = x - take;
        w.log += x; w.plan[0] -= take;
        if (w.plan[0] <= 0 && open) w.today = 'met';
        if (ex > 0) { if (ex >= sum(w.plan)) return finishAll('Kalan saatler de doldu, iş bitti.'); return shorten(ex); }
        render();
        line(w.plan[0] > 0 ? `Bugün ${fmt(w.log)} saat. ${fmt(w.plan[0])} saat kaldı.` : `Bugünkü pay tamam. ${OL.cap(leftLine(w))}.`);
        return;
      }
      if (a === 'all') { push(); return finishAll(); }
      if (a === 'drop') { push(); return dropAll(); }
      // D: steps
      const i = todayStep(w);
      if (a === 'step') {
        if (i < 0) return;
        push(); w.steps[i].done = true; w.doneStep = i;
        if (w.steps.every(s => s.done)) return finishAll('Son adım da bitti, iş tamam.');
        render(); const nx = nextStep(w); line(nx ? `Sıradaki ${nx.t}, ${NAME[nx.day]}.` : ''); return;
      }
      if (a === 'start' || a === 'dskip') {
        if (i < 0 || (a === 'start' && w.steps[i].started)) return;
        push();
        const pre = clone(w.steps);
        if (a === 'start') { w.steps[i].started = true; pre[i].started = true; }
        else { w.dskip = i; w.steps[i].day = 1; }
        w.steps.forEach((s, k) => { if (k > i && !s.done) s.day = Math.min(4, s.day + 1); });
        const disp = clone(w); disp.steps = pre; if (a === 'dskip') disp.steps[i].day = 0; S.disp = disp;
        const moved = w.steps.find((s, k) => k > i && !s.done);
        const msg = a === 'start' ? `${w.steps[i].t} yarın da sürsün. ${moved ? `${moved.t} ${DAT[moved.day]} kaydı.` : ''}` : `${w.steps[i].t} Pazar'a geçti, gerisi birer gün kaydı.`;
        return botWork([{el: () => bd.querySelector('[data-k="d-nx"]'), fn: () => { disp.steps = clone(w.steps); }}], msg.trim());
      }
    }

    // ----- the pop-up: it grows from the thing, with a light blur behind -----
    function closePop(){
      const p = S.pop; if (!p) return; S.pop = null;
      if (p.anchor) p.anchor.classList.remove('lift');
      p.scrim.classList.remove('on');
      const an = p.box.animate([{opacity: 1, transform: 'none'}, {opacity: 0, transform: 'scale(.9)'}], {duration: 180, easing: EASE, fill: 'forwards'});
      const done = () => { p.box.remove(); p.scrim.remove(); };
      an.onfinish = done; setTimeout(done, 400);
    }
    function openPop(kind, anchor, user){
      if (user) interrupt(true); else closePop();
      const spec = D.acts(kind, S.w); if (!spec) return;
      const list = spec.list.filter(Boolean);
      if (!list.some(x => x[0] !== '-')) return;
      const scrim = document.createElement('div'); scrim.className = 'sp-scrim';
      const box = document.createElement('div'); box.className = 'sp'; box.setAttribute('role', 'dialog');
      box.innerHTML = `<p class="ph">${esc(spec.h)}</p>` + list.map(([a, l, quiet]) => a === '-' ? '<hr>' : `<button data-a="${a}"${quiet ? ' class="q"' : ''}>${esc(l)}</button>`).join('');
      root.append(scrim, box);
      const W = Math.min(264, root.clientWidth - 32); box.style.width = W + 'px';
      anchor = anchor.closest('[data-k]') || anchor;
      const A = OL.rel(root, anchor), H = box.offsetHeight, RH = root.clientHeight;
      const x = Math.max(16, Math.min(root.clientWidth - 16 - W, A.x + A.w / 2 - W / 2));
      let y = A.y + A.h + 8;
      if (y + H > RH - 12) y = A.y - H - 8;
      if (y < 12) y = Math.max(12, RH - H - 12);
      box.style.left = x + 'px'; box.style.top = y + 'px';
      box.style.transformOrigin = `${A.x + A.w / 2 - x}px ${A.y + A.h / 2 - y}px`;
      anchor.classList.add('lift');
      requestAnimationFrame(() => scrim.classList.add('on'));
      box.animate([{opacity: 0, transform: 'scale(.4)'}, {opacity: 1, transform: 'none'}], {duration: 300, easing: SPRING});
      scrim.addEventListener('click', () => closePop());
      box.addEventListener('click', e => { const b = e.target.closest('[data-a]'); if (b) { closePop(); act(b.dataset.a, null, true); } });
      S.pop = {scrim, box, anchor, kind};
    }

    // ----- the scenario chips: a clean start, then the finger (shown) does the situation -----
    function pulse(el){ el.classList.remove('tap'); void el.offsetWidth; el.classList.add('tap'); setTimeout(() => el.classList.remove('tap'), 520); }
    async function scenario(k){
      interrupt(true);
      scn.querySelector(`[data-scn="${k}"]`).classList.add('on');
      const clean = JSON.stringify(S.w) === JSON.stringify(fresh()) && !Object.values(S.pills).some(Boolean);
      S.w = fresh(); S.hist = []; S.pills = {}; render(); line(D.hint);
      let g = S.gen;
      await wait(clean ? 220 : 520); if (g !== S.gen) return;
      for (const [t, sel, x, y] of D.run[k]){
        if (t === 'wait') { await wait(sel); if (g !== S.gen) return; continue; }
        const el = bd.querySelector(sel); if (!el) return;
        pulse(el); await wait(320); if (g !== S.gen) return;
        if (t === 'pop'){
          openPop(x, el, false); await wait(720); if (g !== S.gen || !S.pop) return;
          const b = S.pop.box.querySelector(`[data-a="${y}"]`); if (!b) { closePop(); return; }
          pulse(b); await wait(360); if (g !== S.gen) return;
          closePop();
          const p = act(y, null, false); g = S.gen; await p; if (g !== S.gen) return;
        } else { const p = act(x, y, false); g = S.gen; await p; if (g !== S.gen) return; }
      }
    }
    function reset(){
      interrupt(true);
      S.w = fresh(); S.hist = []; S.pills = {}; render(); line(D.hint); goHome();
    }

    root.addEventListener('click', e => {
      const t = e.target.closest('button'); if (!t || !root.contains(t) || t.closest('.sp')) return;
      if (t.dataset.scn) { if (t.dataset.scn === 'reset') reset(); else scenario(t.dataset.scn); return; }
      if (t.closest('.ghost')) return;
      const isPill = id => S.pillItems().some(i => i.id === id);
      if (t.dataset.done != null) {
        const id = t.dataset.done;
        if (isPill(id)) { interrupt(true); S.pills[id] = true; render(); return; }
        act(D.mark ? D.mark(S.w) : 'share', null, true); return;
      }
      if (t.dataset.undo != null) {
        const id = t.dataset.undo;
        if (isPill(id)) { interrupt(true); S.pills[id] = false; render(); return; }
        act('undo', null, true); return;
      }
      if (t.dataset.pop) { openPop(t.dataset.pop, t.closest('[data-pop]'), true); return; }
      if (t.dataset.add) { act('add', t.dataset.add, true); return; }
      if (t.dataset.stop != null) { act('stop', null, true); return; }
    });

    ctx.onLoad(l => { S.load = l; closePop(); render(); });
    new ResizeObserver(() => { if (!S.away) bot.home(home, .5); }).observe(root);
    render(); line(D.hint);
    requestAnimationFrame(() => bot.home(home, .5));
    return {reset};
  }

  OL.proto({
    id: 'share',
    kind: 'board',
    title: 'Yayılmış iş',
    question: 'Günlere yayılmış kalıcı bir işi nasıl görürüm ve nasıl kapatırım: hep karşımda mı dursun, yoksa her gün kendi payıyla mı gelsin?',
    note: 'Yayılmış bir işte üç şey birbirine karışıyor: bugünkü payı bitirmek, bütün işi bitirmek ve işi bırakmak. Uygulamanın çözmesi gereken asıl karışıklık bu, o yüzden her kartta bu üçünün ayrı göründüğünden emin olmak istedim. Beş kartın hepsi aynı işi kullanıyor (Dönem projesi: 20 saat, 6 saati bitti, Cuma teslim) ve aynı beş durumu oynatıyor; üstteki düğmeler her durumu temiz bir başlangıçtan oynatır, istersen doğrudan bileşene de dokunabilirsin. Her şey dokununca geri alınır. Amaç birini bütün olarak seçmek değil, iyi parçaları birleştirmek.',
    ask: [
      {id: 'share-1', q: 'Yayılmış bir işi her gün karşında görmek seni rahatlatır mı, yoksa yorar mı?'},
      {id: 'share-2', q: "Hangi parçaları birleştirirdin? (örn. A'nın payı + E'nin şeridi)"}
    ],
    css: `
.p-share{position:relative;overflow:hidden;background:var(--ink);color:var(--fg);font:500 15px/1.35 var(--ui);-webkit-tap-highlight-color:transparent}
.p-share *,.p-share *::before,.p-share *::after{box-sizing:border-box}
.p-share button{font:inherit;color:inherit;border:0;background:none;padding:0;margin:0;cursor:pointer;text-align:left}
.p-share button:focus-visible{outline:2px solid var(--sky);outline-offset:2px}
.p-share p{margin:0}
.p-share .sh{display:flex;flex-direction:column;min-height:470px;padding:0 16px 20px}

/* scenario chips: board controls, quieter than the component */
.p-share .scn{display:flex;flex-wrap:wrap;gap:6px;margin:0 -16px;padding:12px 16px;border-bottom:1px solid var(--line)}
.p-share .scn button{min-height:32px;padding:0 10px;border-radius:9px;font-size:12px;font-weight:650;color:var(--fg-2);background:var(--fill-2);border:1px solid var(--line);white-space:nowrap;transition:background .2s,color .2s,border-color .2s}
.p-share .scn button.on{color:var(--fg);background:var(--fill-3);border-color:var(--line-2)}
.p-share .scn button.rs{color:var(--fg-3);background:none;border-color:transparent}
@media (hover:hover){.p-share .scn button:hover{color:var(--fg)}}

.p-share .hd{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:16px;min-height:36px}
.p-share .dt{display:flex;align-items:baseline;gap:8px;min-width:0}
.p-share .dt b{font-size:19px;font-weight:700;letter-spacing:-.01em}
.p-share .dt span{font-size:13px;font-weight:600;color:var(--fg-3);white-space:nowrap}
.p-share .home{width:32px;height:32px;border-radius:50%;flex:none;background:var(--raise-2);border:1px solid var(--line)}
.p-share .ln{min-height:40px;margin:6px 0 10px;font-size:13.5px;line-height:20px;color:var(--fg-3);text-wrap:pretty}
.p-share .ln.by{color:var(--fg-2)}
.p-share .bd{display:flex;flex-direction:column;gap:12px}
.p-share .sl{font-size:12px;font-weight:700;letter-spacing:.04em;color:var(--fg-3);margin:6px 0 -4px}
.p-share .tag.ho{background:none;box-shadow:inset 0 0 0 2px var(--c)}
.p-share i.dm{display:block;width:12px;height:2px;border-radius:1px;background:var(--fg-3)}

/* pills: small things look small */
.p-share .pls{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:8px;align-items:start}
.p-share .pl{display:flex;align-items:center;min-height:48px;min-width:0;width:100%;border-radius:14px;background:var(--fill-2);border:1px solid var(--line);padding-right:10px}
.p-share .pl .mark{width:40px;min-height:46px}
.p-share .pl.w2{grid-column:1/-1}
.p-share{container-type:inline-size}
@container (max-width:372px){.p-share .pl[data-k="a-share"],.p-share .pl[data-k="d-step"]{grid-column:1/-1}}
.p-share .pl .mk{flex:none;width:40px;display:grid;place-items:center;align-self:stretch}
.p-share .pl .bx{flex:1;min-width:0;align-self:stretch;display:flex;flex-direction:column;justify-content:center;gap:1px;padding:6px 0}
.p-share .pl .t,.p-share .pl .m{display:block;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-share .pl .t{font-size:15px;font-weight:600}
.p-share .pl .m{font-size:11.5px;font-weight:500;color:var(--fg-2)}
.p-share .pl.dn,.p-share .pl.sk{background:none;color:var(--fg-3)}
.p-share .pl.dn{border-color:transparent}
.p-share .pl.dn .tag{opacity:.55;width:10px;height:10px}
.p-share .pl.dn .t,.p-share .pl.sk .t{font-size:14px;font-weight:500}
.p-share .pl.dn .m,.p-share .pl.sk .m{color:var(--fg-4)}
.p-share .pl.sk{border-style:dashed;border-color:var(--line-2)}
@media (hover:hover){.p-share .pl.dn:hover,.p-share .pl.sk:hover,.p-share .we:hover{background:var(--fill-2)}}

/* the whole work, closed: one quiet line, done and dropped clearly different */
.p-share .we{display:flex;align-items:center;width:100%;min-height:44px;border-radius:12px;color:var(--fg-3);font-size:14px;padding-right:12px;border:1px solid transparent}
.p-share .we .mk{flex:none;width:44px;display:grid;place-items:center}
.p-share .we .tag{opacity:.55;width:10px;height:10px}
.p-share .we .t{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-share .we .m{flex:none;font-size:12.5px;color:var(--fg-4)}
.p-share .we.dr{border:1px dashed var(--line)}
.p-share .we.dr .m{color:var(--fg-3)}

/* the day bar: cells as wide as their hours */
.p-share .bar{--th:6px;--c:var(--sage);display:flex;position:relative;height:calc(var(--th) + 18px)}
.p-share .bar .c{flex:0 1 0px;min-width:0;position:relative;display:block;height:100%}
.p-share .bar .c > i{position:absolute;left:1.5px;right:1.5px;top:0;height:var(--th);border-radius:3px;background:var(--fill-3);overflow:hidden;display:block;transition:background .3s,box-shadow .3s}
.p-share .bar .c.did > i{background:var(--c)}
.p-share .bar .c.t0 > i{background:var(--fill);box-shadow:inset 0 0 0 1.5px var(--fg-2)}
.p-share .bar .c.t0.cl > i{box-shadow:none;background:var(--fill-3)}
.p-share .bar .c.t0.pend > i{box-shadow:none;background:none;border:1.5px dashed var(--fg-3)}
.p-share .bar .f{position:absolute;left:0;top:0;bottom:0;background:var(--c);display:block}
.p-share .bar .c > u{position:absolute;left:1.5px;right:0;top:calc(var(--th) + 5px);font-size:11px;line-height:13px;font-weight:700;color:var(--fg-3);white-space:nowrap;overflow:hidden;text-decoration:none;transition:opacity .2s}
.p-share .bar .c.t0 > u{color:var(--fg)}
.p-share .bar .c.z > u,.p-share .bar .c.z em,.p-share .bar .c.nl > u{opacity:0}
.p-share .bar.off .c:not(.did) > i{background:none;box-shadow:inset 0 0 0 1px var(--line);border:0}
.p-share .bar.off .c:not(.did) > u{opacity:.4}
.p-share .bar.mini{--th:4px;height:4px;margin-top:10px}
.p-share .bar.wk{margin:12px 0 0 14px}

/* A: the quiet "Teslimler" row */
.p-share .dl{display:flex;flex-direction:column;width:100%;padding:12px 12px 12px 0;border-radius:14px;border:1px solid var(--line);background:none}
.p-share .dl .r1{display:flex;align-items:center;min-width:0}
.p-share .dl .r1 .tag{margin:0 14px 0 16px}
.p-share .dl .t{font-size:14px;font-weight:600;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-share .dl .m{flex:none;font-size:12.5px;color:var(--fg-2);font-variant-numeric:tabular-nums;margin-left:8px}
.p-share .dl .bar{margin-left:14px}

/* B, C: the card */
.p-share .cd{display:flex;flex-direction:column;background:var(--fill);border:1px solid var(--line);border-radius:18px;padding:0 14px 12px 0;transition:background .3s}
.p-share .cd .top{display:flex;align-items:stretch;min-width:0}
.p-share .cd .mark{width:44px;min-height:50px;align-self:flex-start}
.p-share .cd .mk{flex:none;width:44px;height:50px;display:grid;place-items:center}
.p-share .cd .bx{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px;padding:12px 0 2px}
.p-share .cd .t{font-size:17px;font-weight:650;transition:color .3s}
.p-share .cd .m{font-size:13px;color:var(--fg-2);min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-variant-numeric:tabular-nums}
.p-share .cd > .bar{margin:12px 0 0 14px}
.p-share .cd.quiet{background:var(--fill-2)}
.p-share .cd.quiet .t{color:var(--fg-2)}

/* C: meter, amounts, stop */
.p-share .mtr{display:flex;align-items:center;gap:10px;min-height:36px;margin:8px 0 0 14px;width:calc(100% - 14px);border-radius:10px}
.p-share .mtr .lb{font-size:12px;font-weight:650;color:var(--fg-3);flex:none}
.p-share .mtr .mt{flex:1;min-width:0;height:8px;border-radius:4px;background:var(--fill-3);overflow:hidden;position:relative}
.p-share .mtr .mt b{position:absolute;left:0;top:0;bottom:0;background:var(--sage);border-radius:4px}
.p-share .mtr .v{flex:none;font-size:13px;font-weight:650;font-variant-numeric:tabular-nums}
.p-share .mtr .un{flex:none;font-size:11px;color:var(--fg-4)}
.p-share .amts{display:grid;grid-auto-flow:column;grid-auto-columns:1fr;gap:6px;margin:8px 0 0 14px}
.p-share .amts button{min-height:40px;border-radius:11px;background:var(--fill);border:1px solid var(--line);text-align:center;font-size:13px;font-weight:650;white-space:nowrap;transition:background .2s,color .2s}
.p-share .cd.quiet .amts button{background:none;color:var(--fg-2)}
@media (hover:hover){.p-share .amts button:hover{background:var(--fill-3)}}
.p-share .stp{display:block;margin:8px 0 0 14px;min-height:36px;padding:0 12px;border-radius:10px;font-size:13px;font-weight:600;color:var(--fg-2);border:1px dashed var(--line-2)}

/* D: the parent, quiet */
.p-share .par{display:flex;flex-direction:column;gap:8px;width:100%;padding:12px 12px 12px 0;border-radius:14px;border:1px solid var(--line)}
.p-share .par .r1,.p-share .par .r2{display:flex;align-items:center;min-width:0}
.p-share .par .r1 .tag{margin:0 14px 0 16px}
.p-share .par .t{font-size:14px;font-weight:600;flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-share .par .m{flex:none;font-size:12.5px;color:var(--fg-3);margin-left:8px}
.p-share .par .dots{display:flex;gap:4px;flex:none;margin:0 10px 0 14px}
.p-share .par .dots i{width:8px;height:8px;border-radius:50%;background:var(--fill-3);display:block;transition:background .3s,box-shadow .3s}
.p-share .par .dots i.on{background:var(--sage)}
.p-share .par .dots i.half{background:none;box-shadow:inset 0 0 0 1.5px var(--sage)}
.p-share .par .nx{font-size:12.5px;color:var(--fg-2);min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}

/* E: the band */
.p-share .band{display:flex;flex-direction:column;gap:8px;padding:4px 0 6px;border-bottom:1px solid var(--line)}
.p-share .bt{display:flex;align-items:center;min-height:36px;gap:10px;min-width:0;border-radius:10px}
.p-share .bt .tag{margin-left:2px}
.p-share .bt .t{font-size:15px;font-weight:650;flex:none}
.p-share .bt .m{margin-left:auto;font-size:12.5px;color:var(--fg-2);font-variant-numeric:tabular-nums;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.p-share .bar.big{--th:24px;height:48px}
.p-share .bar.big .c > i{border-radius:7px}
.p-share .bar.big em{position:absolute;inset:0;display:grid;place-items:center;font-style:normal;font-size:11.5px;font-weight:700;color:var(--fg-2);z-index:1;transition:opacity .2s}
.p-share .bar.big .did em{color:var(--ink)}
.p-share .bar.big .c.t0{cursor:pointer;border-radius:8px}
.p-share .bar.big .c.t0 > i{box-shadow:inset 0 0 0 2px var(--fg)}
.p-share .bar.big .c.t0.cl > i{box-shadow:none}
.p-share .bar.big .c.t0.cl em{color:var(--ink)}
.p-share .bar.big .c.t0.pend > i{border:2px dashed var(--fg-3)}
.p-share .bar.big .c.t0.pend em{color:var(--fg-2)}
.p-share .bar.big .c.t0.z > i{box-shadow:inset 0 0 0 1.5px var(--line-2);background:none}
@media (hover:hover){.p-share .bar.big .c.t0:hover > i{background:var(--fill-3)}}
.p-share .bar .c.end{flex:none;width:30px}
.p-share .bar .c.end > i{left:auto;right:2px;width:2px;background:var(--fg-3);border-radius:1px}
.p-share .bar .c.end > u{left:auto;right:0;text-align:right;color:var(--fg-2)}

/* the pop-up grows from its thing; light blur behind; the thing stays sharp */
.p-share .sp-scrim{position:absolute;inset:0;z-index:50;background:rgba(10,10,11,.34);-webkit-backdrop-filter:blur(3px);backdrop-filter:blur(3px);opacity:0;transition:opacity .24s var(--ease)}
.p-share .sp-scrim.on{opacity:1}
.p-share .lift{position:relative;z-index:52}
.p-share .sp{position:absolute;z-index:53;display:flex;flex-direction:column;padding:6px;background:var(--raise-2);border:1px solid var(--line-2);border-radius:16px}
.p-share .sp .ph{padding:8px 10px 6px;font-size:12px;font-weight:650;color:var(--fg-3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.p-share .sp button{min-height:44px;padding:0 12px;border-radius:11px;font-size:15px;font-weight:600}
.p-share .sp button.q{color:var(--fg-2)}
@media (hover:hover){.p-share .sp button:hover{background:var(--fill)}}
.p-share .sp hr{border:0;border-top:1px solid var(--line);margin:4px 8px;width:auto}

.p-share .ghost{position:absolute;z-index:5;margin:0;pointer-events:none}
.p-share .tap{animation:shx-tap .5s var(--ease)}
@keyframes shx-tap{0%{box-shadow:0 0 0 0 rgba(241,241,239,.4)}100%{box-shadow:0 0 0 10px rgba(241,241,239,0)}}
@media (prefers-reduced-motion:reduce){.p-share *{animation-duration:.01s!important;transition-duration:.01s!important}}
`,
    variants: [
      {
        id: 'a', name: 'Pay',
        bet: 'Bugün yalnız bugünün payı görünür; bütün iş ayrı bir satırda sessizce ilerler.',
        plus: ['İşaret tek bir şey kapatır: bugünkü payı. Bitti ile bugün karışmaz.', '20 saatlik iş Duş kadar sıradan görünür; bugünkü liste hafif kalır.', 'Teslimler satırı bütün işin ilerlediğini gösterir: 9/20 saat.'],
        minus: ['Aynı isim iki yerde: bugünkü pay ve Teslimler. Hangisine dokunacağını düşünmen gerekebilir.', 'Paylaştırma uzaktaki ince çizgide olur; nereye gittiğini çoğunlukla cümleden okursun.', 'Hepsi bitti ve Bırak bugünkü listede yok, Teslimler satırında.'],
        pins: {
          'a-share': {t: 'Bugünkü pay', b: 'Bugünün listesinde iş değil, yalnız bugünkü 3 saat var. Soldaki işaret onu kapatır, işi değil.'},
          'a-dues': {t: 'Teslimler', b: 'Bütün iş burada: ne kadarı bitti, ne zaman teslim. Hepsi bitti ve Bırak buradan açılır.', d: 'İki yerde aynı isim. Karıştırır mı, yoksa ayrım tam da bu mu?'}
        },
        mount: (root, ctx) => mount(root, ctx, 'a')
      },
      {
        id: 'b', name: 'Kalıcı kart',
        bet: 'İş bitene kadar her gün aynı kart karşında durur; işaret yalnız bugünü kapatır.',
        plus: ['Bütün iş tek yerde: bugün, kalan günler ve teslim bir bakışta.', 'Bugünlük tamam olunca kart kalır ama susar; işin bitmediği açıkça görünür.', 'Paylaştırma kartın çubuğunda olur; günler gözünün önünde büyür, küçülür.'],
        minus: ['Bugünlük bitince de yer kaplar; dolu günlerde ağırlık yapar.', 'Kart bütün işi temsil ediyor ama işareti yalnız bugünü kapatıyor; ilk bakışta "iş bitti" sanılabilir.', 'Her gün aynı kart: bir süre sonra gözden kaybolabilir.'],
        pins: {
          'b-card': {t: 'Kalıcı kart', b: "İş bitene kadar Bugün'ün başında durur. Bugünlük tamam olunca sessizleşir.", d: 'Hep karşında olması rahatlatır mı, yorar mı?'},
          'b-mark': {t: 'Bugünlük işaret', b: 'Bu işaret bütün işi değil, yalnız bugünü kapatır. Tekrar dokunursan geri açılır.', d: 'Başka yerde aynı işaret bütün işi kapatıyor. Bu fark hissedilir mi?'},
          'b-bar': {t: 'Gün çubuğu', b: 'Biten saatler, bugün ve gelecek günler; her parça saati kadar geniş.'}
        },
        mount: (root, ctx) => mount(root, ctx, 'b')
      },
      {
        id: 'c', name: 'Saat',
        bet: 'Bitti diye bir an yok; ne kadar yaptıysan onu eklersin, gerisini bot dengeler.',
        plus: ['Yarım iş doğal: 1 saat yaptıysan 1 saat eklersin, eksik kalmış hissi yok.', 'Fazlası da sayılır; bot başka bir günü görünür şekilde kısaltır.', 'Bugünkü pay dolunca kart kendiliğinden susar.'],
        minus: ['Kapatacak bir işaret yok; "soldaki işaret bitirir" dilinin dışında kalıyor.', 'Yarım bırakınca bir dokunuş daha gerekiyor: "Bugünlük bu kadar".', 'Saat saymak her işe uymaz; okumak, düşünmek saatle ölçülmez.'],
        pins: {
          'c-amt': {t: 'Miktarlar', b: 'Ne kadar yaptıysan ona dokun. "hepsi" bugünün kalanını ekler.', d: 'Dört düğme fazla mı? Belki yalnız 1 saat ve hepsi.'},
          'c-meter': {t: 'Bugünkü sayaç', b: 'Bugünkü payın ne kadarı doldu. Dokunursan son ekleneni geri alır.'},
          'c-week': {t: 'Hafta', b: 'Eksik ya da fazla saat burada başka günlere yayılır.'}
        },
        mount: (root, ctx) => mount(root, ctx, 'c')
      },
      {
        id: 'd', name: 'Adımlar',
        bet: 'Saat yok; bugün işin sıradaki adımı, sıradan küçük bir şey gibi gelir.',
        plus: ['Bugünkü şey somut: "3 saat" değil, "Literatür özeti". Ne yapacağın belli.', 'Bitti her zaman gerçek bir şeyin bitişi; adım bitince iş ilerler.', 'Liste sade kalır; iş, adımın altındaki küçük isimde durur.'],
        minus: ['"1 saat yaptım" anlatılamıyor: adım açık kalır, "başladın" der, sıradakiler bir gün kayar.', 'Önceden yapılan 6 saat görünmüyor; adım bitene kadar ilerleme sıfır gibi.', 'Adımlar günlere eşit oturmaz; büyük bir adım günlerce aynı satır olur.'],
        pins: {
          'd-step': {t: 'Bugünkü adım', b: 'Bütün iş değil, sıradaki adım. Altında küçük harfle hangi işe ait olduğu.'},
          'd-next': {t: 'Sırada', b: 'Bütün iş, kaç adımı bitti ve sıradaki adımın günü. Kayınca burada görürsün.', d: 'Adım erken biterse sıradakini bugüne almak istersin; nereden?'}
        },
        mount: (root, ctx) => mount(root, ctx, 'd')
      },
      {
        id: 'e', name: 'Şerit',
        bet: 'İş listeden çıkar ve günlerin üstünde bir şerit olur; bugünün hücresi bugünkü payı tutar.',
        plus: ['Bütün iş ve günleri tek bir şekil: ne bitti, ne nereye gitti hep görünür.', 'Paylaştırma en açık burada: hücreler büyür, küçülür, sayılar değişir.', 'Liste yalnız sıradan şeylere kalır; büyük iş onların arasında ağırlık yapmaz.'],
        minus: ['Soldaki işaret yok; kapatmak için hücreye dokunup seçmen gerekir.', 'Birkaç yayılmış iş olunca şeritler üst üste biner; yer sorunu.', 'Hücreler küçük: 2 saatlik gün parmağa dar, bugün değilse hücre neredeyse kaybolur.'],
        pins: {
          'e-band': {t: 'Şerit', b: "Bütün iş, Cumartesi'den Cuma'ya. Hücreler saati kadar geniş; dolu olan bitti.", d: 'Aynı anda iki üç yayılmış iş olursa?'},
          'e-cell': {t: 'Bugünün hücresi', b: 'Dokununca küçük bir seçim açılır: tamam, 1 saat yaptım, bugün değil.'}
        },
        mount: (root, ctx) => mount(root, ctx, 'e')
      }
    ]
  });
})();
