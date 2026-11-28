/* Offload İskelet: the shared structure. Data, state, rendering, the touch grammar, stacks, the opened
   thing with the bot and its choice menu, the stage, and the bot placing things. Exposes window.OLI.
   A theme dresses it through OLI.theme(); the contract is THEME_API.md. Code is English, copy is Turkish. */
(function () {
  'use strict';
  const OLI = window.OLI = window.OLI || {};
  if (OLI.mount) return;

  /* =====================================================================
     small helpers
     ===================================================================== */
  const esc = s => String(s == null ? '' : s).replace(/[&<>"]/g, c => ({'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;'}[c]));
  const NUM = ['sıfır', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz'];
  const TENS = ['', 'on', 'yirmi', 'otuz', 'kırk'];
  const num = n => n < 10 ? NUM[n] : n < 50 ? TENS[Math.floor(n / 10)] + (n % 10 ? ' ' + NUM[n % 10] : '') : String(n);
  const cap = s => s ? s[0].toLocaleUpperCase('tr') + s.slice(1) : s;
  const low = s => s.toLocaleLowerCase('tr');
  const ACC = ['hiçbirini', 'birini', 'ikisini', 'üçünü', 'dördünü', 'beşini', 'altısını', 'yedisini', 'sekizini'];
  const DAYS = ['Cumartesi', 'Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma'];
  const SHORT = ['Cmt', 'Paz', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum'];
  const dayName = d => d === 0 ? 'Bugün' : d === 1 ? 'Yarın' : DAYS[((d % 7) + 7) % 7];
  const DAT = {Bugün: 'bugüne', Yarın: 'yarına', Pazar: 'pazara', Pazartesi: 'pazartesiye', Salı: 'salıya', Çarşamba: 'çarşambaya', Perşembe: 'perşembeye', Cuma: 'cumaya', Cumartesi: 'cumartesiye'};
  const toDay = d => DAT[dayName(d)] || low(dayName(d));
  const norm = w => low(w).replace(/[^\p{L}\p{N}]/gu, '');
  const clone = o => JSON.parse(JSON.stringify(o));
  const noop = () => {};
  const toMin = s => { const [h, m] = s.split(':').map(Number); return h * 60 + m; };
  const fromMin = m => String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0');
  const span = m => { const h = Math.floor(m / 60), r = m % 60; return (h ? h + ' saat' : '') + (h && r ? ' ' : '') + (r ? r + ' dakika' : ''); };
  const reducedMQ = matchMedia('(prefers-reduced-motion: reduce)');

  /* =====================================================================
     fake data: a first-year computer engineering student; today is Cumartesi 28 Kasım, 14:20.
     Day offsets: 0 today (Cmt), 1 Pazar, 2 Pazartesi … 6 Cuma. Nothing here is real.
     ===================================================================== */
  const TODAY_LABEL = 'Cumartesi, 28 Kasım';
  const NOW = '14:20';
  const step = (t, done = false) => ({t, done});
  const T = (id, t, o = {}) => Object.assign({id, t, kind: 'small', c: 'sand', group: null, plan: null, due: null, pick: false,
    since: '', steps: [], spread: null, state: 'open', shareDone: false, info: {}, line: ''}, o);

  function things(load) {
    const P = load === 'packed', L = [];
    L.push(T('fizik', 'Fizik lab raporu', {kind: 'work', c: 'sage', plan: 0, due: {d: 0, at: '23:59'},
      steps: [step('Verileri gir', true), step('Grafikleri çiz', true), step('Sonuç bölümünü yaz')],
      info: {what: "Deney 4'ün raporu. Şablon dersin sayfasında.", when: "Bu gece, saat 23:59. 19:00'da Coffs'tasın, orada biter.", why: 'Teslimi bugün.'},
      line: "Sonuç bölümü kaldı. Coffs'ta bir saat yeter gibi."}));
    L.push(T('donem', 'Dönem projesi', {kind: 'spread', c: 'sky', due: {d: 6, at: '17:00'}, pin: true,
      steps: [step('Literatür özeti'), step('Veri temizliği'), step('Sunum taslağı')],
      spread: {total: 20, done: 6, logged: 0, today: 3, plan: {0: 3, 1: 4, 2: 2, 3: 2, 4: 3}},
      info: {what: 'Programlamaya giriş dersinin dönem projesi.',
        why: 'Bugün akşama kadar boşsun.'}}));
    L.push(T('dus', 'Duş', {c: 'sky', group: 'Ev', plan: 0, info: {what: 'Kısa bir duş.', why: 'Dün akşam “yarın duş alayım” dedin.'}}));
    L.push(T('masa', 'Masayı topla', {c: 'sand', group: 'Ev', plan: 0, info: {what: 'Çalışma masası, kâğıtlar ve bardaklar.', why: 'Dün akşam “masayı toplarım” dedin.'}}));
    if (P) L.push(T('camasir', 'Çamaşır', {c: 'sand', group: 'Ev', plan: 0, info: {what: 'Bir makine çamaşır, sonra asmak.', why: 'Sepet doldu, perşembe söylemiştin.'}}));
    L.push(T('sticker', 'Sticker', {c: 'peach', group: 'Alışveriş', plan: P ? 0 : 1, info: {what: 'Laptop için sticker.', why: P ? 'Kırtasiyenin önünden geçeceksin.' : 'Yarın kırtasiyenin önünden geçeceksin.'}}));
    if (P) L.push(T('ekran', 'Ekran koruyucu', {c: 'peach', group: 'Alışveriş', plan: 0, info: {what: 'Telefon için ekran koruyucu.', why: 'Sticker ile aynı yerde satılıyor.'}}));
    L.push(T('burs', 'Burs formu', {c: 'butter', due: {d: -6, at: 'Pazar'},
      info: {what: 'Burs başvurusunun imzalı formu.', when: 'Teslimi geçen pazardı. Geçti.', why: 'Hâlâ gerekiyor mu bilmiyorum, sana sormak istedim.'},
      line: 'Pazar geçti. Hâlâ lazımsa yeni bir tarih koyalım.'}));
    L.push(T('staj', 'Staj maili', {c: 'peach', pick: true, since: "Perşembe'den beri",
      info: {what: 'Yaz stajı için başvuru maili. Taslağı notlarında.', why: 'Perşembeden beri bekliyor. Bugün araya sığar diye öne aldım.'},
      line: 'Kısa bir mail. Bugün olur gibi.'}));
    L.push(T('pasaport', 'Pasaport yenile', {c: 'sand', pick: !P, since: 'iki haftadır', info: {what: 'Randevu almak ve fotoğraf çektirmek.'}}));
    L.push(T('bisiklet', 'Bisiklet tamiri', {c: 'sand', since: 'üç haftadır', info: {what: 'Arka fren ve zincir.'}}));
    L.push(T('dis', 'Diş randevusu al', {c: 'lilac', info: {what: 'Altı aylık kontrol.'}}));
    L.push(T('kira', 'Kira', {c: 'butter', due: {d: 5, at: '23:59'}, info: {what: 'Aralık kirası, ev arkadaşınla yarı yarıya.'}}));
    if (P) L.push(T('calc', 'Calculus ödev seti', {c: 'sage', due: {d: 2, at: '09:00'}, info: {what: 'Haftalık problem seti, on soru.', why: 'Teslimine üç günden az kaldı, sessizce bugünde tutuyorum.'}}));
    if (P) L.push(T('quiz', 'Lineer cebir quiz', {c: 'sage', due: {d: 4, at: '23:59'}, info: {what: 'Dördüncü hafta quizi, online.'}}));
    L.push(T('haftalik', 'Haftalık plan', {c: 'sky', plan: 1, info: {what: 'Haftaya on dakikalık bir bakış.', why: 'Her pazar yapıyorsun.'}}));
    if (P) L.push(T('kitap', 'Kitap iade', {c: 'sand', plan: 1, info: {what: 'Kütüphaneden aldığın iki kitap.', why: 'Pazartesi son gün, yarın uğrarsın.'}}));
    if (P) L.push(T('kulup', 'Kulüp başvurusu', {c: 'lilac', plan: 2, info: {what: 'Robotik kulübü formu.', why: 'Pazartesi dersler arasında boşluk var.'}}));
    if (P) L.push(T('yedek', 'Laptop yedeği', {c: 'sky', plan: 2, info: {what: 'Dosyaları diske almak.', why: 'Projenin veri adımından önce iyi olur.'}}));
    if (P) L.push(T('kayit', 'Ders kaydını kontrol et', {c: 'sage', plan: 3, info: {what: 'Bahar dönemi seçmeli dersleri.', why: 'Kayıt salı açılıyor.'}}));
    return L;
  }

  // shape: fixed-time entries. They are never things; they pass.
  function shapeOf(load) {
    const E = (h, end, t) => ({h, end, t});
    const W = {
      0: [E('17:00', '18:00', 'Grup toplantısı'), E('19:00', '22:00', 'Coffs')],
      2: [E('09:00', '10:50', 'Calculus I'), E('11:00', '12:50', 'Fizik I'), E('14:00', '15:50', 'Programlamaya giriş')],
      3: [E('10:00', '11:50', 'Lineer cebir'), E('13:00', '15:50', 'Fizik lab')],
      4: [E('09:00', '10:50', 'Calculus I'), E('13:00', '14:50', 'Programlama lab')],
      5: [E('10:00', '11:50', 'Fizik I'), E('14:00', '15:50', 'Ayrık matematik')],
      6: [E('09:00', '10:50', 'Lineer cebir'), E('11:00', '12:50', 'Türk dili')]
    };
    if (load === 'packed') W[4] = W[4].concat(E('16:00', '17:00', 'Kulüp tanışması'));
    return W;
  }

  // a short fake past, a week at a time; a third value marks a dropped thing
  const PAST = [
    {title: 'Bu hafta', range: '23–27 Kasım', days: [
      {d: 'Dün', items: [['Kargoyu al', 'sand'], ['Faturayı öde', 'butter'], ['Market', 'peach'], ['Spor salonu kaydı', 'lilac', 1]]},
      {d: 'Perşembe', items: [['Fizik ödevi 3', 'sage'], ['Çamaşır', 'sand'], ['Annemi ara', 'butter']]},
      {d: 'Çarşamba', items: [['Calculus quiz hazırlığı', 'sage'], ['Oda temizliği', 'sand']]},
      {d: 'Salı', items: [['Kütüphane kartı', 'sky'], ['Bisiklet lastiği', 'sand', 1]]},
      {d: 'Pazartesi', items: [['Haftalık plan', 'sky']]}]},
    {title: 'Geçen hafta', range: '16–22 Kasım', days: [
      {d: 'Pazar', items: [['Burs belgelerinin fotokopisi', 'butter'], ['Haftalık plan', 'sky']]},
      {d: 'Cumartesi', items: [['Market', 'peach'], ['Çamaşır', 'sand']]},
      {d: 'Cuma', items: [['Lab föyü', 'sage'], ['Kargo iadesi', 'sand', 1]]},
      {d: 'Çarşamba', items: [['Fizik ödevi 2', 'sage']]},
      {d: 'Pazartesi', items: [['Ders kitabı al', 'peach'], ['Danışman görüşmesi notları', 'sky']]}]}
  ];

  // recent exchanges shown when the stage waits (what you said, what the bot did)
  const EXCHANGES = () => [
    {day: 'Dün', at: '18:05', said: 'Kargoyu aldım, faturayı da ödedim.', line: 'İkisini kapattım.', rows: [['Kargoyu al', 'bitti', 'sand'], ['Faturayı öde', 'bitti', 'butter']]},
    {day: 'Dün', at: '21:40', said: 'Yarın duş alayım, bir de masayı toplarım.', line: 'İkisini bugüne koydum.', rows: [['Duş', 'bugün', 'sky'], ['Masayı topla', 'bugün', 'sand']]},
    {day: 'Bugün', at: '11:10', said: 'Staj maili hâlâ duruyor, bir ara atarım.', line: 'Bugünün akışında tutuyorum.', rows: [['Staj maili', 'bugün', 'peach']]}
  ];

  // scripted speech, one turn after another; the same text typed gives the same result
  const SCRIPTS = {
    dump: ['Ya şimdi, algoritma ödevi perşembeye kadar, unutmayayım.', 'Annemi bugün aramam lazım, akşam olmadan.', 'Ha bir de pil bitmiş, pil alayım.',
      'Çöpü de çıkarmam lazım, kokmaya başladı.', 'Bir de saç kestirmem lazım bir ara.'],
    close: ['Tamam, duşumu aldım, masayı da topladım.'],
    move: ['Bisiklet tamiri pazartesiye kalsın, o gün boşum.'],
    ctx: ['Bunu pazartesiye bırakalım.'],
    answer: ['Acelesi yok.']
  };
  const TURNS = ['dump', 'close', 'move'];

  // meaning blocks: a clause is caught by its first matching word; neighbouring clauses with the same meaning merge
  const RULES = {
    general: [
      {id: 'alg', c: 'sage', keys: ['algoritma']}, {id: 'anne', c: 'butter', keys: ['anne']}, {id: 'pil', c: 'peach', keys: ['pil']},
      {id: 'cop', c: 'sand', keys: ['çöp']}, {id: 'sac', c: 'lilac', keys: ['saç']}, {id: 'close', c: 'sky', keys: ['duş', 'masa']},
      {id: 'bis', c: 'sand', keys: ['bisiklet']}, {id: 'kargo', c: 'sand', keys: ['kargo', 'fatura']}, {id: 'staj', c: 'peach', keys: ['staj']}],
    answer: [{id: 'ans', c: 'lilac', keys: ['acele', 'sonra', 'yarın', 'pazartesi', 'salı', 'çarşamba', 'perşembe', 'cuma', 'pazar']}],
    ctx: [{id: 'ctx', c: 'sky', keys: ['yarın', 'pazartesi', 'salı', 'çarşamba', 'perşembe', 'cuma', 'pazar', 'bitti', 'bitir', 'yaptım', 'tamam', 'bırak', 'vazgeç', 'sonra']}]
  };
  function blocksOf(words, rules) {
    const out = [];
    let a = 0, prev = null, ci = -1;
    words.forEach((w, i) => {
      if (!/[,;.!?…]$/.test(w) && i !== words.length - 1) return;
      ci++;
      let hit = null;
      for (let j = a; j <= i && !hit; j++) for (const r of rules) if (r.keys.some(k => norm(words[j]).startsWith(k))) { hit = {rule: r.id, c: r.c, a: j, b: i, ci}; break; }
      if (hit && prev && prev.rule === hit.rule && prev.ci === ci - 1) { prev.b = i; prev.ci = ci; }
      else if (hit) { out.push(hit); prev = hit; }
      else prev = null;
      a = i + 1;
    });
    return out;
  }
  const dayIn = ws => {
    for (const w of ws.map(norm)) {
      if (w.startsWith('yarın')) return 1; if (w.startsWith('pazartesi')) return 2; if (w.startsWith('salı')) return 3;
      if (w.startsWith('çarşamba')) return 4; if (w.startsWith('perşembe')) return 5; if (w.startsWith('cuma')) return 6; if (w.startsWith('pazar')) return 1;
    }
    return null;
  };

  // the five things the first turn creates
  const NEW = {
    alg: () => T('alg', 'Algoritma ödevi', {c: 'sage', due: {d: 5, at: '23:59'},
      info: {what: 'Algoritmalar dersinin haftalık ödevi.', why: 'Az önce “perşembeye kadar” dedin. Ne kadar süreceğini söylemedin, o yüzden bölmedim.'}}),
    anne: () => T('anne', 'Annemi ara', {c: 'butter', plan: 0, info: {what: 'Kısa bir arama.', why: 'Az önce “akşam olmadan” dedin.'}}),
    pil: () => T('pil', 'Pil al', {c: 'peach', group: 'Alışveriş', plan: 0, info: {what: 'Biten piller için yenisi.', why: 'Az önce “pil bitmiş” dedin.'}}),
    cop: () => T('cop', 'Çöpü çıkar', {c: 'sand', group: 'Ev', plan: 0, info: {what: 'Mutfağın çöpü.', why: 'Az önce “kokmaya başladı” dedin.'}}),
    sac: () => T('sac', 'Saç kestir', {c: 'lilac', info: {what: 'Berbere gitmek.', why: 'Az önce “bir ara” dedin.'}})
  };

  /* =====================================================================
     the model: where every thing lives on the home (pure: a function of the list)
     ===================================================================== */
  const isUndated = t => t.plan == null && !t.due;
  const entryOpen = e => e.t.state === 'open' && !(e.as === 'share' && e.t.shareDone);
  const nextStep = t => (t.steps.find(s => !s.done) || {}).t || '';
  const titleOf = e => e.as === 'share' ? (e.t.shareTitle || nextStep(e.t) || e.t.t) : e.t.t;
  const keyOf = (t, as) => as === 'share' ? 'share:' + t.id : as === 'pin' ? 'pin:' + t.id : t.id;
  const hrsTxt = h => h === .5 ? 'yarım saat' : String(h).replace('.', ',') + ' saat';
  const hrsAcc = h => h === .5 ? 'yarım saati' : (Number.isInteger(h) ? num(h) : String(h).replace('.', ',')) + ' saati';
  const ABL = {Yarın: 'yarından', Pazar: 'pazardan', Pazartesi: 'pazartesiden', Salı: 'salıdan', Çarşamba: 'çarşambadan', Perşembe: 'perşembeden', Cuma: 'cumadan'};
  const andList = xs => xs.length < 2 ? (xs[0] || '') : xs.slice(0, -1).join(', ') + ' ve ' + xs[xs.length - 1];
  // what comes next after today's share closed ("yarın 4 saat"); nothing on the last one
  function nextShareText(t) {
    const sp = t.spread;
    if (!sp) { const n = nextStep(t); return n ? `sırada ${low(n)}` : ''; }
    for (let d = 1; d <= 6; d++) if (sp.plan[d] > 0) return `${low(dayName(d))} ${hrsTxt(sp.plan[d])}`;
    return '';
  }
  // effort that was not done goes to the lightest remaining days first
  function moveEffort(sp, h) {
    const added = {};
    let left = h;
    while (left > 0) {
      const days = [1, 2, 3, 4, 5].filter(d => sp.plan[d] != null);
      if (!days.length) break;
      const d = days.reduce((a, b) => sp.plan[b] < sp.plan[a] ? b : a);
      const s = Math.min(1, left);
      sp.plan[d] += s; added[d] = (added[d] || 0) + s; left -= s;
    }
    return Object.keys(added).map(Number).sort((a, b) => a - b);
  }
  // effort done beyond the plan comes off the farthest days first
  function takeEffort(sp, h) {
    const taken = [];
    let left = h;
    for (let d = 5; d >= 1 && left > 0; d--) {
      if (!(sp.plan[d] > 0)) continue;
      const s = Math.min(sp.plan[d], left);
      sp.plan[d] -= s; left -= s; taken.push(d);
      if (!sp.plan[d]) delete sp.plan[d];
    }
    return taken.sort((a, b) => a - b);
  }

  function model(list, shape) {
    const today = [], coming = [], where = new Map(), byKey = new Map();
    const th = (t, as) => { const e = {type: 'thing', key: keyOf(t, as), t, as}; byKey.set(e.key, e); return e; };
    const stack = (key, kind, name, items, extra = {}) => { const s = Object.assign({type: 'stack', key, kind, name, items}, extra); items.forEach(e => where.set(e.key, key)); byKey.set(key, s); return s; };
    const isToday = t => t.plan === 0 || (t.plan == null && t.due && t.due.d === 0);
    // one pinned card at most: a work planned over three or more days; the nearest deadline wins
    const pinned = list.filter(t => t.spread && t.pin).sort((a, b) => a.due.d - b.due.d)[0] || null;
    if (pinned) {
      const sh = pinned.spread.today > 0 && pinned.state === 'open' ? th(pinned, 'share') : null;
      const p = {type: 'pin', key: keyOf(pinned, 'pin'), t: pinned, as: 'pin', share: sh};
      byKey.set(p.key, p); today.push(p);
    }
    // a work measured in steps shows as today's share, named after its current step
    list.filter(t => t.kind === 'work' && t.steps.length && isToday(t)).forEach(t => today.push(th(t, 'share')));
    list.filter(t => t.spread && t !== pinned && t.spread.today > 0).forEach(t => today.push(th(t, 'share')));
    list.filter(t => !t.spread && t.plan == null && t.due && t.due.d < 0).forEach(t => today.push(th(t, 'passed')));
    const smalls = list.filter(t => !t.spread && !(t.kind === 'work' && t.steps.length) && isToday(t));
    const groups = {};
    smalls.forEach(t => { if (t.group) (groups[t.group] = groups[t.group] || []).push(t); });
    const seen = new Set();
    smalls.forEach(t => {
      if (t.group && groups[t.group].length > 1) {
        if (seen.has(t.group)) return;
        seen.add(t.group);
        today.push(stack('stack:g:' + t.group, 'group', t.group, groups[t.group].map(x => th(x, 'thing'))));
      } else today.push(th(t, 'thing'));
    });
    // a thing with no measure stays quietly in today from three days before its date
    list.filter(t => !t.spread && t.plan == null && t.due && t.due.d > 0 && t.due.d <= 3).forEach(t => today.push(th(t, 'soon')));
    list.filter(t => isUndated(t) && t.pick).forEach(t => today.push(th(t, 'quiet')));
    const waiting = list.filter(t => isUndated(t) && !t.pick);
    if (waiting.length) today.push(stack('stack:wait', 'wait', 'Bekleyenler', waiting.map(t => th(t, 'wait'))));

    const dues = list.filter(t => t !== pinned && t.plan == null && t.due && (t.spread ? t.spread.today === 0 : t.due.d > 3)).sort((a, b) => a.due.d - b.due.d);
    if (dues.length) coming.push(stack('stack:due', 'due', 'Teslimler', dues.map(t => th(t, 'due'))));
    for (let d = 1; d <= 6; d++) {
      const items = list.filter(t => t.plan === d && !t.spread);
      if (items.length) coming.push(stack('stack:day:' + d, 'day', dayName(d), items.map(t => th(t, 'later')), {day: d, shape: (shape && shape[d]) || []}));
    }

    // the overview counts: what is yours today, and what the app holds for you
    let mine = 0;
    const counted = new Set();
    const walk = e => {
      if (e.type === 'stack') return e.items.forEach(walk);
      if (e.type === 'pin') { if (e.share) walk(e.share); counted.add(e.t.id); return; }
      if (e.as === 'quiet' || e.as === 'wait' || e.as === 'soon') return;
      if (entryOpen(e)) mine++;
      counted.add(e.t.id);
    };
    today.forEach(walk);
    const held = list.filter(t => t.state === 'open' && !counted.has(t.id)).length;
    const sentence = mine ? `Bugün ${num(mine)} şey sende.` : 'Bugün için bir şey kalmadı.';
    const sub = held ? `${cap(num(held))} şey daha bende.` : 'Başka bir şey yok.';
    return {today, coming, where, byKey, sentence, sub};
  }

  /* =====================================================================
     theme registry and token contract
     ===================================================================== */
  const REG = OLI._themes = OLI._themes || [];
  const RANGES = {'d-quick': [180, 360], 'd-pop': [260, 420], 'd-stack': [280, 480], 'd-travel': [500, 800], 'd-word': [160, 320], 'd-think': [1300, 1800],
    'gutter': [16, 24], 'u': [4, 5], 'blur': [0, 28], 'bot-size': [44, 64]};
  const BASE_FS = {'fs-micro': 11, 'fs-small': 13, 'fs-body': 15, 'fs-title': 17, 'fs-lead': 20, 'fs-display': 30, 'fs-lyric': 28, 'fs-lyric-old': 20};
  const WORD_KEYS = ['listening', 'typeHint', 'botLabel'];
  const WORDS = {listening: 'dinliyorum', typeHint: 'yaz…', botLabel: 'Asistan'};
  OLI.TOKEN_RANGES = Object.assign({}, RANGES, Object.fromEntries(Object.entries(BASE_FS).map(([k, v]) => [k, [Math.round(v * .85 * 10) / 10, Math.round(v * 1.15 * 10) / 10]])));

  function sanitize(k, v) {
    const r = OLI.TOKEN_RANGES[k];
    if (!r) return String(v);
    const n = parseFloat(v);
    if (!isFinite(n)) return null;
    const c = Math.min(r[1], Math.max(r[0], n));
    if (c !== n) console.warn(`OLI: token ${k}=${v} is outside ${r[0]}–${r[1]}; using ${c}`);
    return c + (k.startsWith('d-') ? 'ms' : 'px');
  }

  // move @keyframes out of a theme's css so the rest can be nested under the theme's scope
  function hoistKeyframes(css) {
    const keep = [], frames = [];
    let i = 0;
    while (i < css.length) {
      const at = css.indexOf('@keyframes', i);
      if (at < 0) { keep.push(css.slice(i)); break; }
      keep.push(css.slice(i, at));
      let j = css.indexOf('{', at), depth = 0;
      if (j < 0) { keep.push(css.slice(at)); break; }
      for (; j < css.length; j++) { if (css[j] === '{') depth++; else if (css[j] === '}' && --depth === 0) break; }
      frames.push(css.slice(at, j + 1));
      i = j + 1;
    }
    return {rest: keep.join(''), frames: frames.join('\n')};
  }

  OLI.theme = def => {
    if (!def || !def.id) throw new Error('OLI.theme: a theme needs an id');
    const i = REG.findIndex(t => t.id === def.id);
    if (i >= 0) REG.splice(i, 1, def); else REG.push(def);
    const old = document.querySelector(`style[data-oli-theme="${def.id}"]`);
    if (old) old.remove();
    if (def.css) {
      const {rest, frames} = hoistKeyframes(def.css);
      const s = document.createElement('style');
      s.dataset.oliTheme = def.id;
      s.textContent = `${frames}\n.oli[data-theme="${def.id}"]{\n${rest}\n}`;
      document.head.appendChild(s);
    }
    window.dispatchEvent(new CustomEvent('oli:themes'));
    return def;
  };
  OLI.themes = () => REG.map(t => ({id: t.id, name: t.name || t.id}));

  /* =====================================================================
     default motion: a theme may replace any of these (see THEME_API.md)
     each is called with `this` = ctx (and ctx as the last argument); each returns a promise
     ===================================================================== */
  const T_OF = (r, el) => `translate(${r.x}px,${r.y}px) scale(${r.w / (el.offsetWidth || 1)},${r.h / (el.offsetHeight || 1)})`;
  const done = a => a && a.finished ? a.finished.catch(noop) : Promise.resolve();
  const cur = el => { const cs = getComputedStyle(el); return {t: cs.transform === 'none' ? 'none' : cs.transform, o: +cs.opacity}; };
  const stop = els => els.forEach(e => e && e.getAnimations().forEach(a => a.cancel()));

  const DEF = {
    // a thing has just become its done (or dropped) form; from = the rect it had as an open thing
    settle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return done(el.animate([{opacity: .3}, {opacity: 1}], {duration: c.dur('quick')}));
      el.style.overflow = 'hidden';
      const a = el.animate([
        {height: (from ? from.h : to.h) + 'px', transform: `translateY(${from ? from.y - to.y : 0}px)`, opacity: .45},
        {height: to.h + 'px', transform: 'none', opacity: 1}], {duration: c.dur('quick') * 1.15, easing: c.ease('move')});
      const dot = el.querySelector('.o-mark-dot');
      if (dot) dot.animate([{transform: 'scale(1.6)', opacity: .4}, {transform: 'scale(1)', opacity: .7}], {duration: c.dur('quick') * 1.4, easing: c.ease('spring')});
      return done(a).then(() => { el.style.overflow = ''; });
    },
    // a done form has just become an open thing again
    unsettle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return done(el.animate([{opacity: .3}, {opacity: 1}], {duration: c.dur('quick')}));
      el.style.overflow = 'hidden';
      return done(el.animate([{height: (from ? from.h : to.h) + 'px', opacity: .5}, {height: to.h + 'px', opacity: 1}],
        {duration: c.dur('quick') * 1.15, easing: c.ease('move')})).then(() => { el.style.overflow = ''; });
    },
    // the opened card grows from the thing's rect (open) or shrinks back into it (close); from may be null
    pop(el, from, open) {
      const c = this, now = cur(el);
      stop([el]);
      const to = c.rel(el);
      const at = from ? T_OF({x: from.x - to.x, y: from.y - to.y, w: from.w, h: from.h}, el) : 'translateY(10px) scale(.96)';
      const d = c.dur('pop');
      if (c.reduced) return done(el.animate([{opacity: open ? 0 : 1}, {opacity: open ? 1 : 0}], {duration: d, fill: 'forwards'}));
      if (open) {
        el.classList.add('is-veiled');
        setTimeout(() => el.classList.remove('is-veiled'), d * .45);
        return done(el.animate([{transform: now.t !== 'none' ? now.t : at, opacity: now.t !== 'none' ? now.o : .4, borderRadius: '16px'},
          {transform: 'none', opacity: 1}], {duration: d, easing: c.ease('move')}));
      }
      el.classList.add('is-veiled');
      return done(el.animate([{transform: now.t, opacity: now.o}, {transform: at, opacity: 1, offset: .7, borderRadius: '16px'}, {transform: at, opacity: 0, borderRadius: '16px'}],
        {duration: d * .95, easing: c.ease('move'), fill: 'forwards'}));
    },
    // a stack opens: its body grows and the things travel out of the title to their places
    spread(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      body.style.height = 'auto';
      const h1 = body.offsetHeight, tr = c.rel(title), d = c.dur('stack');
      if (c.reduced) { kids.forEach(k => k.animate([{opacity: 0}, {opacity: 1}], {duration: d})); return Promise.resolve(); }
      body.style.overflow = 'visible';
      const a = body.animate([{height: h0 + 'px'}, {height: h1 + 'px'}], {duration: d, easing: c.ease('move')});
      kids.forEach((k, i) => {
        const r = c.rel(k), from = now[i].t !== 'none' && now[i].o < .99 ? now[i] : {t: `translate(0px,${tr.y + 6 - r.y}px) scale(.94)`, o: 0};
        k.animate([{transform: from.t, opacity: from.o}, {transform: 'none', opacity: 1}], {duration: d, delay: Math.min(i, 5) * 26, easing: c.ease('move'), fill: 'backwards'});
      });
      return done(a).then(() => { body.style.height = ''; body.style.overflow = ''; });
    },
    // a stack closes: the things travel into the title while the body folds away
    gather(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      const tr = c.rel(title), d = c.dur('stack');
      if (c.reduced) return done(body.animate([{opacity: 1}, {opacity: 0}], {duration: d, fill: 'forwards'}));
      body.style.overflow = 'visible';
      const n = kids.length;
      kids.forEach((k, i) => {
        const r = c.rel(k);
        k.animate([{transform: now[i].t, opacity: now[i].o}, {transform: `translate(0px,${tr.y + 6 - r.y}px) scale(.95)`, opacity: .25, offset: .7}, {transform: `translate(0px,${tr.y + 6 - r.y}px) scale(.92)`, opacity: 0}],
          {duration: d, delay: Math.min(n - 1 - i, 5) * 22, easing: c.ease('move'), fill: 'forwards'});
      });
      return done(body.animate([{height: h0 + 'px'}, {height: '0px'}], {duration: d + Math.min(n - 1, 5) * 22, easing: c.ease('move'), fill: 'forwards'}));
    },
    // a new thing lands in its place, coming from the bot (from = the bot's rect)
    land(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return done(el.animate([{opacity: 0}, {opacity: 1}], {duration: c.dur('quick')}));
      const fx = from ? from.x + from.w / 2 - (to.x + to.w / 2) : 0, fy = from ? from.y + from.h / 2 - (to.y + to.h / 2) : -10;
      return done(el.animate([{transform: `translate(${fx}px,${fy}px) scale(.35)`, opacity: 0}, {transform: 'translate(0,0) scale(1.025)', opacity: 1, offset: .72}, {transform: 'none', opacity: 1}],
        {duration: c.dur('travel') * .8, easing: c.ease('move')}));
    },
    // one word arrives in the lyric
    word(el) {
      const c = this;
      if (c.reduced) return done(el.animate([{opacity: 0}, {opacity: 1}], {duration: c.dur('word')}));
      return done(el.animate([{opacity: 0, transform: 'translateY(.32em)', filter: 'blur(4px)'}, {opacity: 1, transform: 'none', filter: 'blur(0px)'}],
        {duration: c.dur('word'), easing: c.ease('enter')}));
    },
    // a whole block of meaning is caught: one continuous line under it
    highlight(block) {
      block.classList.add('is-caught');
      return new Promise(r => setTimeout(r, this.dur('stack')));
    },
    // the choice menu changed level (dir: 'in' | 'forward' | 'back'); prevH = its height before
    menuStep(menu, dir, prevH) {
      const c = this, h = menu.offsetHeight, d = c.dur('quick');
      if (c.reduced) return done(menu.animate([{opacity: 0}, {opacity: 1}], {duration: d}));
      menu.style.overflow = 'hidden';
      const a = menu.animate([{height: prevH + 'px'}, {height: h + 'px'}], {duration: d * 1.1, easing: c.ease('move')});
      [...menu.children].forEach((p, i) => p.animate([{opacity: 0, transform: `translateY(${dir === 'back' ? -6 : 8}px)`}, {opacity: 1, transform: 'none'}],
        {duration: d, delay: 40 + i * 34, easing: c.ease('enter'), fill: 'backwards'}));
      return done(a).then(() => { menu.style.overflow = ''; });
    },
    // something absolutely placed in the root travels from one rect to another (the bot, or a thing going into a stack)
    travel(el, from, to, o = {}) {
      const c = this, d = o.kind === 'bot' ? c.dur('travel') : c.dur('stack') * 1.3;
      el.style.transform = T_OF(to, el);
      if (c.reduced) return done(el.animate([{opacity: o.fade ? 1 : .2}, {opacity: o.fade ? 0 : 1}], {duration: c.dur('quick'), fill: o.fade ? 'forwards' : 'none'}));
      const lift = Math.min(70, Math.hypot(to.x - from.x, to.y - from.y) * .18);
      const frames = [];
      for (let i = 0; i <= 8; i++) {
        const p = i / 8, q = 1 - p;
        const mx = (from.x + to.x) / 2, my = Math.min(from.y, to.y) - lift;
        frames.push({transform: T_OF({x: q * q * from.x + 2 * q * p * mx + p * p * to.x, y: q * q * from.y + 2 * q * p * my + p * p * to.y,
          w: from.w + (to.w - from.w) * p, h: from.h + (to.h - from.h) * p}, el), opacity: o.fade ? (p < .7 ? 1 : 1 - (p - .7) / .3) : 1});
      }
      return done(el.animate(frames, {duration: d, easing: c.ease('move'), fill: o.fade ? 'forwards' : 'none'}));
    },
    // the scene changes (home | pop ↔ stage); layers = {root, home, pop, scrim, stage}
    sceneChange(from, to, L) {
      const c = this, d = c.dur('pop') * 1.25, e = c.ease('move');
      const under = [L.home].concat(from === 'pop' || to === 'pop' ? [L.pop, L.scrim] : []);
      if (c.reduced) return done(L.stage.animate([{opacity: to === 'stage' ? 0 : 1, visibility: 'visible'}, {opacity: to === 'stage' ? 1 : 0, visibility: 'visible'}], {duration: d}));
      if (to === 'stage') {
        under.forEach(x => x.animate([{opacity: 1, filter: 'blur(0px)', transform: 'none'}, {opacity: 0, filter: 'blur(10px)', transform: 'scale(.985)'}], {duration: d, easing: e}));
        return done(L.stage.animate([{opacity: 0, visibility: 'visible', transform: 'translateY(14px)'}, {opacity: 1, visibility: 'visible', transform: 'none'}], {duration: d, easing: e}));
      }
      under.forEach(x => x.animate([{opacity: 0, filter: 'blur(10px)', transform: 'scale(.985)'}, {opacity: 1, filter: 'blur(0px)', transform: 'none'}], {duration: d, easing: e}));
      return done(L.stage.animate([{opacity: 1, visibility: 'visible'}, {opacity: 0, visibility: 'visible'}], {duration: d * .8, easing: e}));
    }
  };
  OLI.defaults = DEF;

  // the bot core falls back to when a theme draws none
  const DEFAULT_BOT = {create(host) { host.innerHTML = '<span class="o-bot-default"></span>'; return {set: noop, destroy() { host.innerHTML = ''; }}; }};

  /* =====================================================================
     mount: one instance of the app inside a container
     ===================================================================== */
  OLI.mount = (container, opts = {}) => {
    const R = document.createElement('div');
    R.className = 'oli';
    R.tabIndex = -1;
    R.innerHTML = `<div class="o-bg" aria-hidden="true"><canvas class="o-bg-canvas"></canvas><div class="o-bg-dom"></div></div>
<div class="o-home"><div class="o-flow"></div></div>
<div class="o-ghosts" aria-hidden="true"></div>
<div class="o-scrim"></div>
<div class="o-pop" role="dialog" aria-modal="true" hidden></div>
<div class="o-stage" data-phase="off" aria-label="Konuşma">
  <div class="o-stage-past"><div class="o-stage-past-inner"></div></div>
  <div class="o-lyric" aria-live="polite"><div class="o-lyric-flow"></div></div>
  <p class="o-listen-hint"></p>
  <p class="o-say o-stage-say"></p>
  <p class="o-stage-hint"></p>
  <div class="o-stage-ask"><p class="o-say"></p><div class="o-menu" role="menu"></div><button class="o-menu-or" data-act="ask-say">ya da söyle</button></div>
  <div class="o-heard"></div>
  <textarea class="o-type-input" rows="1" aria-label="Yaz" autocomplete="off" autocapitalize="sentences" enterkeyhint="done" spellcheck="false"></textarea>
  <div class="o-stage-controls">
    <button class="o-ctl o-ctl-key" data-act="ctl-key" aria-label="Klavye"><svg viewBox="0 0 24 24"><rect x="3" y="6" width="18" height="12" rx="3"/><path d="M7 10h.01M10.5 10h.01M14 10h.01M17 10h.01M8 14h8"/></svg></button>
    <button class="o-ctl o-ctl-talk" data-act="ctl-talk" aria-label="Konuş"><svg viewBox="0 0 24 24"><rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v2.5"/></svg></button>
  </div>
  <button class="o-proto-aid" data-act="aid"></button>
</div>
<p class="o-say is-float" aria-live="polite"></p>
<button class="o-bot" data-bot><span class="o-bot-body"></span></button>`;
    (container || document.body).appendChild(R);
    const q = s => R.querySelector(s);
    const home = q('.o-home'), flow = q('.o-flow'), ghosts = q('.o-ghosts'), scrim = q('.o-scrim'), pop = q('.o-pop'), stage = q('.o-stage');
    const canvas = q('.o-bg-canvas'), bgDom = q('.o-bg-dom'), botEl = q('.o-bot'), botBody = q('.o-bot-body'), floatSayEl = q('.o-say.is-float');
    const lyric = q('.o-lyric'), lyricFlow = q('.o-lyric-flow'), stageSay = q('.o-stage-say'), stageHint = q('.o-stage-hint'), heardEl = q('.o-heard');
    const pastEl = q('.o-stage-past'), pastInner = q('.o-stage-past-inner'), askEl = q('.o-stage-ask'), typeIn = q('.o-type-input'), aidEl = q('.o-proto-aid');
    const listenHint = q('.o-listen-hint');

    // ---------- instance state ----------
    let S;
    const I = {theme: null, M: DEF, bg: null, bot: null, words: WORDS, botState: 'idle', pointer: {x: 0, y: 0, down: false},
      visible: true, running: false, raf: 0, last: 0, w: 390, h: 780, botTok: null, active: true};
    function fresh(load) {
      return {load, things: things(load), shape: shapeOf(load), exchanges: EXCHANGES(), open: {}, railOpen: false,
        scene: 'home', busy: false, rush: false, gen: 0, turn: 0, first: true, hold: null, popKey: null, popEntry: null, closing: false,
        where: new Map(), byKey: new Map(), pastWeek: 0};
    }

    // ---------- geometry ----------
    const scale = () => (R.getBoundingClientRect().width / (R.offsetWidth || 1)) || 1;
    const relOf = a => { const b = R.getBoundingClientRect(), k = (b.width / (R.offsetWidth || 1)) || 1; return {x: (a.left - b.left) / k, y: (a.top - b.top) / k, w: a.width / k, h: a.height / k}; };
    const rel = el => relOf(el.getBoundingClientRect());
    const tok = name => getComputedStyle(R).getPropertyValue('--o-' + name).trim();
    const pxTok = (name, fb) => parseFloat(tok(name)) || fb;
    const BOT = () => pxTok('bot-size', 56);
    const gutter = () => pxTok('gutter', 20);
    let safeB = 0;
    const $k = key => flow.querySelector(`[data-k="${CSS.escape(key)}"]`);
    const visible = el => !el.closest('.o-stack:not(.is-open) > .o-stack-body');

    // ---------- the context handed to theme hooks ----------
    const ctx = {
      root: R,
      get reduced() { return reducedMQ.matches; },
      dur(name) { const r = RANGES['d-' + name], v = parseFloat(tok('d-' + name)); const ms = isFinite(v) ? v : ({quick: 260, pop: 340, stack: 380, travel: 640, word: 240, think: 1500})[name] || 300; return r ? Math.min(r[1], Math.max(r[0], ms)) : ms; },
      ease(name) { return tok('e-' + name) || 'ease'; },
      rel, scale,
      size: () => ({w: I.w, h: I.h}),
      get scene() { return S.scene; },
      defaults: DEF
    };
    const hook = (name, ...args) => {
      let p;
      try { p = (I.M[name] || DEF[name]).call(ctx, ...args, ctx); }
      catch (e) { console.warn(`OLI theme motion "${name}" failed, using the default`, e); try { p = DEF[name].call(ctx, ...args, ctx); } catch (e2) { p = null; } }
      return Promise.resolve(p).catch(noop);
    };
    const W = ms => new Promise(r => setTimeout(r, S && S.rush ? 0 : ms));

    // ---------- the background ----------
    function frame(now) {
      I.raf = 0;
      if (!I.bg || !I.bg.frame) return;
      const t = now / 1000, dt = I.last ? Math.min(.1, t - I.last) : 0;
      I.last = t;
      try { I.bg.frame(t, dt, I.pointer); } catch (e) { console.warn('OLI theme background failed', e); I.bg = null; return; }
      if (I.running) I.raf = requestAnimationFrame(frame);
    }
    function loop() {
      const run = !!(I.bg && I.bg.frame) && !document.hidden && I.visible && !ctx.reduced;
      if (run && !I.running) { I.running = true; I.last = 0; I.raf = requestAnimationFrame(frame); }
      else if (!run && I.running) { I.running = false; cancelAnimationFrame(I.raf); I.raf = 0; }
      if (!run && I.bg && I.bg.frame && !I.raf) I.raf = requestAnimationFrame(frame); // one still frame
    }
    function emit(type, data = {}) {
      if (I.bg && I.bg.event) { try { I.bg.event(type, data); } catch (e) { console.warn('OLI theme background event failed', e); } }
      if (!I.running && I.bg && I.bg.frame && !I.raf) I.raf = requestAnimationFrame(frame);
    }

    // ---------- the bot: core owns where and when; the theme owns how it looks ----------
    const B = {x: 0, y: 0, s: 1};
    function botSet(state, info) {
      if (state !== 'nod' && state !== 'settle' && state !== 'travel') I.botState = state;
      R.dataset.botState = I.botState;
      try { I.bot && I.bot.set && I.bot.set(state, info || {}); } catch (e) { console.warn('OLI theme bot failed', e); }
    }
    const botRectAt = (x, y, s) => { const z = BOT() * s; return {x: x - z / 2, y: y - z / 2, w: z, h: z}; };
    function botCur() { const m = new DOMMatrixReadOnly(getComputedStyle(botEl).transform); const z = BOT(); return {x: m.e, y: m.f, w: z * m.a, h: z * m.a}; }
    const botPlace = r => { botEl.style.transform = `translate(${r.x}px,${r.y}px) scale(${r.w / BOT()})`; };
    async function botTo(p, o = {}) {
      const to = botRectAt(p.x, p.y, p.s);
      Object.assign(B, p);
      const from = botCur();
      const t = I.botTok = {};
      if (o.instant || Math.hypot(from.x - to.x, from.y - to.y) + Math.abs(from.w - to.w) < 1.5) { stop([botEl]); botPlace(to); return; }
      stop([botEl]);
      botSet('travel', {from, to});
      await hook('travel', botEl, from, to, {kind: 'bot'});
      if (I.botTok !== t) return;
      botPlace(to);
      botSet('settle');
      botSet(I.botState);
    }
    const botHomePt = () => ({x: I.w - gutter() - BOT() / 2, y: I.h - safeB - 24 - BOT() / 2, s: 1});
    const botHome = o => botTo(botHomePt(), o);
    function besidePt(el) { const r = rel(el), s = .62, z = BOT() * s; return {x: Math.min(I.w - z / 2 - 4, r.x + r.w - z * .3), y: r.y + Math.min(r.h / 2, 24), s}; }
    const botBeside = el => el ? botTo(besidePt(el)) : Promise.resolve();
    const stageX = () => gutter() + BOT() * .8 / 2;
    const lineMid = () => pxTok('fs-lyric', 28) * .6;

    // ---------- theme ----------
    let tokenKeys = [];
    function applyTheme(id) {
      const th = REG.find(t => t.id === id) || REG[0] || {id: 'none', name: 'none'};
      if (I.bg && I.bg.destroy) { try { I.bg.destroy(); } catch (e) { console.warn(e); } }
      if (I.bot && I.bot.destroy) { try { I.bot.destroy(); } catch (e) { console.warn(e); } }
      I.bg = null; I.bot = null;
      tokenKeys.forEach(k => R.style.removeProperty(k));
      tokenKeys = [];
      I.theme = th;
      R.dataset.theme = th.id;
      for (const [k, v] of Object.entries(th.tokens || {})) {
        const val = sanitize(k, v);
        if (val == null) continue;
        R.style.setProperty('--o-' + k, val);
        tokenKeys.push('--o-' + k);
      }
      I.M = Object.assign({}, DEF, th.motion || {});
      I.words = Object.assign({}, WORDS, Object.fromEntries(Object.entries(th.words || {}).filter(([k]) => WORD_KEYS.includes(k))));
      botEl.setAttribute('aria-label', I.words.botLabel + ': dokun, konuşalım');
      listenHint.textContent = I.words.listening;
      bgDom.innerHTML = '';
      const c2 = canvas.getContext && canvas.getContext('2d');
      if (c2) c2.clearRect(0, 0, canvas.width, canvas.height);
      try { I.bg = th.background && th.background.create ? th.background.create({canvas, dom: bgDom, root: R}, ctx) : null; }
      catch (e) { console.warn('OLI theme background failed to start', e); I.bg = null; }
      botBody.innerHTML = '';
      try { I.bot = (th.bot && th.bot.create ? th.bot : DEFAULT_BOT).create(botBody, ctx); }
      catch (e) { console.warn('OLI theme bot failed to start', e); I.bot = DEFAULT_BOT.create(botBody, ctx); }
      resize();
      botSet(I.botState);
      loop();
      emit('scene', {from: S.scene, to: S.scene});
    }

    function resize() {
      I.w = R.offsetWidth || 390; I.h = R.offsetHeight || 780;
      R.style.setProperty('--o-h', I.h + 'px');
      R.style.setProperty('--o-w', I.w + 'px');
      R.style.setProperty('--o-lyric-x', Math.round(gutter() + BOT() * .8 + 14) + 'px');
      const probe = document.createElement('div');
      probe.style.cssText = 'position:absolute;visibility:hidden;padding-bottom:env(safe-area-inset-bottom,0px)';
      R.appendChild(probe); safeB = parseFloat(getComputedStyle(probe).paddingBottom) || 0; probe.remove();
      const dpr = Math.min(2, window.devicePixelRatio || 1);
      canvas.width = Math.round(I.w * dpr); canvas.height = Math.round(I.h * dpr);
      if (I.bg && I.bg.resize) { try { I.bg.resize(I.w, I.h, dpr); } catch (e) { console.warn(e); } }
      if (!S) return;
      if (S.scene === 'home' && !S.busy) botHome({instant: true});
      else if (S.scene === 'pop') { const sl = pop.querySelector('.o-pop-botslot'); if (sl) botTo(slotPt(sl), {instant: true}); }
      if (I.bg && !I.running) emit('resize', {w: I.w, h: I.h});
    }

    /* ---------------- rendering the home ---------------- */
    const tagVar = c => `--o-c:var(--o-tag-${c})`;
    function metaOf(e) {
      const t = e.t;
      if (e.as === 'share') {
        if (t.spread) return `${t.t} · bugün ${hrsTxt(t.spread.plan[0] || 0)}`;
        const last = t.steps.filter(s => !s.done).length === 1;
        return `${t.t} · ` + (last ? 'bugün son kısım' : 'bugünkü adım') + (t.due && t.due.d === 0 ? ` · ${t.due.at}` : '');
      }
      if (e.as === 'passed') return `${t.due.at} geçti`;
      if (e.as === 'quiet' || e.as === 'wait') return t.since || '';
      if (e.as === 'due' || e.as === 'soon') return t.due.d === 1 ? 'Pazar · yarın' : `${DAYS[t.due.d]} · ${t.due.d} gün`;
      return '';
    }
    function barCells(t) {
      const sp = t.spread, prior = sp.done - sp.logged, out = [];
      if (prior > 0) out.push({id: 'prior', cls: 'is-done', h: prior, n: prior, f: 0, label: 'bitti'});
      const t0 = sp.logged + (sp.plan[0] || 0);
      if (t0 > 0) out.push({id: 'd0', cls: 'is-today', h: t0, n: t0, f: Math.round(sp.logged / t0 * 100), label: 'bugün'});
      for (let d = 1; d <= 5; d++) if (sp.plan[d]) out.push({id: 'd' + d, cls: 'is-later', h: sp.plan[d], n: sp.plan[d], f: 0, label: SHORT[d]});
      return out;
    }
    function thingHTML(e) {
      const t = e.t, k = esc(e.key), extra = (S.popKey === e.key ? ' is-lifted' : '') + (S.hold === e.key ? ' is-holding' : '');
      if (!entryOpen(e)) return doneHTML(e, extra);
      const label = titleOf(e), meta = metaOf(e);
      let cls = 'o-thing', more = '';
      if (e.as === 'share') cls += ' o-share';
      else cls += ' o-small';
      cls += {quiet: ' is-quiet', wait: ' is-quiet is-waiting', soon: ' is-quiet is-soon', passed: ' is-passed', due: ' is-due', later: ' is-later'}[e.as] || '';
      return `<div class="${cls}${extra}" data-k="${k}" data-form="open" style="${tagVar(t.c)}"><button class="o-mark" data-act="mark" aria-label="${esc(label)}: bitti"><i class="o-mark-dot"></i></button>`
        + `<button class="o-thing-body" data-act="open"><span class="o-thing-main"><span class="o-thing-title">${esc(label)}</span>${meta ? `<span class="o-thing-meta">${esc(meta)}</span>` : ''}</span>${more}</button></div>`;
    }
    function doneHTML(e, extra = '') {
      const t = e.t, dropped = t.state === 'dropped', label = titleOf(e);
      // a closed share says only what comes next; a closed thing says it is closed
      const note = dropped ? 'bıraktın' : (e.as === 'share' && t.state === 'open') ? nextShareText(t) : 'bitti';
      return `<button class="${dropped ? 'o-dropped' : 'o-done'}${e.as === 'share' ? ' is-share' : ''}${extra}" data-k="${esc(e.key)}" data-form="${dropped ? 'dropped' : 'done'}" data-act="open" style="${tagVar(t.c)}" aria-label="${esc(label)}: kapandı, aç">`
        + `<i class="o-mark-dot"></i><span class="o-done-title">${esc(label)}</span>${note ? `<span class="o-done-note">${esc(note)}</span>` : ''}</button>`;
    }
    // the pinned work: title, a thin band of its days, and today's share inside (the mark is on the share)
    function pinHTML(e) {
      const t = e.t, extra = S.popKey === e.key ? ' is-lifted' : '';
      if (t.state !== 'open') return doneHTML(e, extra);
      return `<div class="o-pinned${e.share ? '' : ' is-quiet'}${extra}" data-k="${esc(e.key)}" data-form="open" style="${tagVar(t.c)}">`
        + `<button class="o-pinned-head" data-act="open"><span class="o-pinned-title">${esc(t.t)}</span><span class="o-pinned-meta">${DAYS[t.due.d]} ${t.due.at} teslim</span></button>`
        + bandHTML(t) + (e.share ? thingHTML(e.share) : '') + `</div>`;
    }
    function bandHTML(t) {
      return `<span class="o-band" aria-hidden="true">${barCells(t).map(c => `<i class="o-band-cell ${c.cls}${c.f >= 100 ? ' is-full' : ''}" style="flex-grow:${c.h}">${c.f ? `<b style="width:${c.f}%"></b>` : ''}</i>`).join('')}</span>`;
    }
    function stackHTML(st, kidsHTML = st.items.map(thingHTML).join('')) {
      const open = !!S.open[st.key], live = st.items.filter(e => e.type !== 'thing' || entryOpen(e)), gone = st.items.length - live.length;
      const hint = live.length ? live.map(titleOf).join(', ') + (gone ? ` · ${gone} kapandı` : '') : 'hepsi kapandı';
      const shape = st.shape && st.shape.length ? `<p class="o-stack-shape">${st.shape.map(x => `<span><b>${x.h}</b>${esc(x.t)}</span>`).join('<i>·</i>')}</p>` : '';
      return `<div class="o-stack o-stack-${st.kind}${open ? ' is-open' : ''}" data-k="${esc(st.key)}" data-stack="${esc(st.key)}" data-n="${Math.min(3, live.length)}">`
        + `<button class="o-stack-title" data-title data-act="stack" aria-expanded="${open}"><span class="o-stack-head"><span class="o-stack-name">${esc(st.name)}</span>`
        + `<span class="o-stack-count">${live.length || 'bitti'}</span></span><span class="o-stack-hint">${esc(hint)}</span><i class="o-stack-chev" aria-hidden="true"></i></button>`
        + `<div class="o-stack-body" data-body><div class="o-stack-inner">${shape}${kidsHTML}</div></div></div>`;
    }
    function railRows(E) {
      const out = [`<div class="o-rail-row is-now"><span class="o-rail-time">${NOW}</span><span class="o-rail-text">şimdi</span></div>`];
      let c = toMin(NOW);
      for (const x of E) {
        const a = toMin(x.h), b = toMin(x.end);
        if (b <= c) continue;
        if (a > c) out.push(`<div class="o-rail-row is-free"><span class="o-rail-time">${fromMin(c)}–${x.h}</span><span class="o-rail-text">boş · ${span(a - c)}</span></div>`);
        out.push(`<div class="o-rail-row is-fixed"><span class="o-rail-time">${x.h}–${x.end}</span><span class="o-rail-text">${esc(x.t)}</span></div>`);
        c = Math.max(c, b);
      }
      out.push(`<div class="o-rail-row is-free"><span class="o-rail-time">${fromMin(c)} sonrası</span><span class="o-rail-text">boş</span></div>`);
      return out.join('');
    }
    function shapeHTML() {
      const E = S.shape[0] || [];
      if (!E.length) return '';
      return `<div class="o-shape${S.railOpen ? ' is-open' : ''}" data-k="shape" data-stack="shape"><button class="o-shape-line" data-title data-act="shape" aria-expanded="${S.railOpen}" aria-label="Günün şekli">`
        + E.map(x => `<span class="o-shape-entry"><b class="o-shape-time">${x.h}</b>${esc(x.t)}</span>`).join('<span class="o-shape-sep">·</span>')
        + `<i class="o-shape-chev" aria-hidden="true"></i></button><div class="o-rail" data-body><div class="o-rail-inner">${railRows(E)}</div></div></div>`;
    }
    function pastLine() { const n = PAST[0].days[0].items.length; return `Dün ${num(n)} şey kapandı`; }
    function homeHTML(m) {
      return `<div class="o-top" aria-hidden="true"></div>`
        + `<header class="o-overview" data-k="over"><p class="o-date">${TODAY_LABEL}</p><h1 class="o-sentence">${esc(m.sentence)}</h1><p class="o-sub">${esc(m.sub)}</p></header>`
        + shapeHTML()
        + `<section class="o-section o-today" aria-label="Bugün">${m.today.map(e => e.type === 'stack' ? stackHTML(e) : e.type === 'pin' ? pinHTML(e) : thingHTML(e)).join('')}</section>`
        + (m.coming.length ? `<section class="o-section o-coming" aria-label="Önümüzde"><p class="o-label" data-k="label:coming">Önümüzde</p>${m.coming.map(e => stackHTML(e)).join('')}</section>` : '')
        + `<button class="o-past-line" data-k="past" data-act="past">${pastLine()}</button><div class="o-end" aria-hidden="true"></div>`;
    }

    // render with FLIP: every keyed element travels from where it was to where it is now
    function render(o = {}) {
      const k = scale(), before = new Map();
      if (!S.first) flow.querySelectorAll('[data-k]').forEach(el => before.set(el.dataset.k, {el, r: el.getBoundingClientRect(), vis: visible(el), form: el.dataset.form || ''}));
      const oldText = [q('.o-sentence'), q('.o-sub')].map(e => e && e.textContent);
      if (o.hold !== undefined) S.hold = o.hold;
      const m = model(S.things, S.shape);
      S.where = m.where; S.byKey = m.byKey;
      flow.innerHTML = homeHTML(m);
      if (S.first) { S.first = false; return; }
      const deltas = new Map(), seen = new Set();
      for (const el of flow.querySelectorAll('[data-k]')) {
        const key = el.dataset.k, b = before.get(key), vis = visible(el);
        seen.add(key);
        if (!b) { if (vis && S.hold !== key) appear(el); continue; }
        if (b.vis && !vis) { ghostInto(b, el.closest('.o-stack')); continue; }
        if (!b.vis) { if (vis) appear(el); continue; }
        const a = el.getBoundingClientRect(), dx = (b.r.left - a.left) / k, dy = (b.r.top - a.top) / k;
        deltas.set(el, {dx, dy});
        const par = el.parentElement && el.parentElement.closest('[data-k]'), pd = (par && deltas.get(par)) || {dx: 0, dy: 0};
        const form = el.dataset.form || '';
        if (form !== b.form && (form === 'done' || form === 'dropped')) { hook('settle', el, relOf(b.r)); emitAt('settle', el); continue; }
        if (form !== b.form && form === 'open') { hook('unsettle', el, relOf(b.r)); continue; }
        const rx = dx - pd.dx, ry = dy - pd.dy;
        if (Math.abs(rx) < .5 && Math.abs(ry) < .5) continue;
        if (ctx.reduced) continue;
        el.animate([{transform: `translate(${rx}px,${ry}px)`}, {transform: 'none'}], {duration: ctx.dur('stack'), easing: ctx.ease('move')});
      }
      for (const [key, b] of before) if (!seen.has(key) && b.vis) { const into = o.into && o.into[key]; ghostInto(b, into ? $k(into) : null); }
      [q('.o-sentence'), q('.o-sub')].forEach((e, i) => { if (e && e.textContent !== oldText[i]) e.animate([{opacity: .15}, {opacity: 1}], {duration: ctx.dur('pop')}); });
    }
    const appear = el => ctx.reduced || el.animate([{opacity: 0}, {opacity: 1}], {duration: ctx.dur('quick'), easing: ctx.ease('enter')});
    const center = el => { const r = rel(el); return {x: r.x + r.w / 2, y: r.y + r.h / 2}; };
    const emitAt = (type, el) => emit(type, center(el));
    // an element that left the view travels into a gathered stack's title (or fades where it was)
    function ghostInto(b, stackEl) {
      const g = b.el, from = relOf(b.r);
      g.classList.remove('is-lifted', 'is-holding');
      g.style.width = from.w + 'px';
      ghosts.appendChild(g);
      const title = stackEl && stackEl.querySelector('[data-title]');
      let to;
      if (title && visible(stackEl)) { const tr = rel(title); to = {x: tr.x + 10, y: tr.y + (tr.h - from.h * .55) / 2, w: from.w * .55, h: from.h * .55}; }
      else to = {x: from.x, y: from.y - 8, w: from.w, h: from.h};
      g.style.transform = T_OF(from, g);
      hook('travel', g, from, to, {kind: 'thing', fade: true}).then(() => {
        g.remove();
        const cnt = title && title.querySelector('.o-stack-count');
        if (cnt && !ctx.reduced) cnt.animate([{transform: 'scale(1.35)'}, {transform: 'none'}], {duration: ctx.dur('quick') * 1.2, easing: ctx.ease('spring')});
        if (title) emitAt('settle', title);
      });
    }

    /* ---------------- stacks and the rail ---------------- */
    const kidsOf = el => { const inner = el.querySelector('.o-stack-inner, .o-rail-inner'); return inner ? [...inner.children] : []; };
    function setStack(el, open) {
      if (!el) return Promise.resolve();
      const key = el.dataset.stack;
      if (key === 'shape') S.railOpen = open; else S.open[key] = open;
      const t = el._tok = {};
      const btn = el.querySelector('[data-title]');
      if (btn) btn.setAttribute('aria-expanded', String(open));
      emit(open ? 'spread' : 'gather', center(el));
      if (open) {
        el.classList.add('is-open'); el.classList.remove('is-gathering');
        return hook('spread', el, kidsOf(el)).then(() => { if (el._tok !== t) return; const body = el.querySelector('[data-body]'); body.style.height = ''; body.style.overflow = ''; stop(kidsOf(el)); });
      }
      el.classList.add('is-gathering');
      return hook('gather', el, kidsOf(el)).then(() => {
        if (el._tok !== t) return;
        el.classList.remove('is-open', 'is-gathering');
        const body = el.querySelector('[data-body]');
        stop([body, ...kidsOf(el)]);
        body.style.height = ''; body.style.overflow = '';
      });
    }
    const toggleStack = el => setStack(el, !(el.dataset.stack === 'shape' ? S.railOpen : el.closest('.o-past-card') ? el.classList.contains('is-open') && !el.classList.contains('is-gathering') : S.open[el.dataset.stack]));

    /* ---------------- the touch grammar on the home ---------------- */
    function snap(t) { t._prev = clone(Object.assign({}, t, {_prev: null})); }
    function restore(t) { const p = t._prev; if (!p) return false; Object.keys(t).forEach(k => delete t[k]); Object.assign(t, p); t._prev = null; return true; }
    const find = id => S.things.find(t => t.id === id);
    // the mark closes what the row says: a small thing, or today's share only
    function closeShare(t) {
      if (t.spread) { const sp = t.spread, r = sp.plan[0] || 0; t.shareTitle = nextStep(t) || null; sp.done += r; sp.logged += r; sp.plan[0] = 0; t.shareDone = true; return; }
      const i = t.steps.findIndex(s => !s.done);
      if (i >= 0) { t.shareTitle = t.steps[i].t; t.steps[i].done = true; }
      if (!t.steps.some(s => !s.done)) { t.state = 'done'; t.shareTitle = null; } else t.shareDone = true;
    }
    function markThing(key) {
      const e = S.byKey.get(key);
      if (!e || e.type !== 'thing' || !entryOpen(e)) return;
      snap(e.t);
      if (e.as === 'share') closeShare(e.t); else e.t.state = 'done';
      render();
    }

    /* ---------------- the opened thing: pop, the bot beside it, the choice menu ---------------- */
    const isTodayEntry = e => ['share', 'passed', 'quiet', 'soon', 'pin'].includes(e.as) || e.t.plan === 0;
    const firstFree = () => (S.shape[0] || []).find(x => toMin(x.h) > toMin(NOW));
    function kindLine(e) {
      const t = e.t;
      if (e.as === 'pin') return `${DAYS[t.due.d]} ${t.due.at} teslim · bugün payı yok`;
      if (e.as === 'share') return (t.spread ? 'Bugünkü pay · ' : 'Bugünkü adım · ') + titleOf(e);
      if (e.as === 'passed') return 'Teslim tarihi geçti';
      if (e.as === 'due' || e.as === 'soon') return `Teslim · ${dayName(t.due.d)} ${t.due.at}`;
      if (e.as === 'later') return dayName(t.plan);
      if (e.as === 'quiet' || e.as === 'wait') return 'Tarihsiz';
      return t.group ? `${t.group} · bugün` : 'Bugün';
    }
    function explainRows(e) {
      const t = e.t, i = t.info || {}, rows = [], sp = t.spread;
      rows.push(['Ne', i.what || `${t.t}.`]);
      let when = i.when;
      if (sp) {
        const ff = firstFree(), free = ff ? toMin(ff.h) - toMin(NOW) : 0;
        if (sp.today > 0 && !t.shareDone && t.state === 'open') when = `Bugün ${hrsTxt(sp.plan[0] || 0)}.` + (free ? ` Şimdi ile ${ff.h} arası boş, ${span(free)}.` : '');
        else { const n = nextShareText(t); when = (sp.today > 0 ? 'Bugünkü kısım kapandı.' : 'Bugün payı yok.') + (n ? ` Sırada ${n}.` : '') + ` Teslim ${low(DAYS[t.due.d])} ${t.due.at}.`; }
      } else if (!when) {
        if (t.due && t.due.d < 0) when = 'Teslim tarihi geçti.';
        else if (t.due && t.due.d === 0) when = `Bu gece, saat ${t.due.at}.`;
        else if (t.due && t.due.d > 0 && t.plan == null) when = `${dayName(t.due.d)}, saat ${t.due.at}. ${cap(num(t.due.d))} gün var.`;
        else if (t.plan === 0) when = 'Bugün, ne zaman istersen.';
        else if (t.plan > 0) { const n = (S.shape[t.plan] || []).length; when = `${dayName(t.plan)}.` + (n ? ` O gün ${num(n)} dersin var.` : ''); }
        else when = 'Tarihi yok' + (t.since ? `, ${t.since} bekliyor.` : '.');
      }
      rows.push(['Ne zaman', when]);
      let why = i.why;
      if (!why) why = e.as === 'wait' ? 'Tarihi yok, ben tutuyorum. Hafif bir günde öne alırım.' : e.as === 'due' ? 'Teslim tarihi var, ne kadar süreceği yok. Üç gün kala bugüne sessizce koyarım.'
        : e.as === 'later' ? `${cap(toDay(t.plan))} koyduk.` : e.as === 'quiet' ? 'Bugün hafif, araya sığar diye öne aldım.' : 'Bugüne koymuştuk.';
      rows.push([isTodayEntry(e) ? 'Neden bugün' : 'Neden burada', why]);
      if (sp) {
        const days = Object.values(sp.plan).filter(h => h > 0).length + (sp.logged > 0 && !(sp.plan[0] > 0) ? 1 : 0);
        rows.push(['Ne kadarı bitti', `${sp.total} saatlik iş. ${sp.done} saati bitti.` + (sp.total > sp.done ? ` Kalanı ${num(days)} güne böldüm, ${low(DAYS[t.due.d])} gününe sığıyor.` : '')]);
      } else if (t.steps.length) { const n = t.steps.filter(s => s.done).length, nx = nextStep(t); rows.push(['Ne kadarı bitti', `${cap(num(t.steps.length))} adımın ${num(n)} tanesi bitti.` + (nx ? ` Sırada ${low(nx)} var.` : '')]); }
      return rows;
    }
    function sharebarHTML(t) {
      return `<div class="o-sharebar" aria-label="Bölünmüş iş: günlere dağılım">${barCells(t).map(c => `<span class="o-sharebar-cell ${c.cls}" data-cell="${c.id}" style="flex-grow:${c.h}">`
        + `<i>${c.f ? `<b style="width:${c.f}%"></b>` : ''}<em>${String(c.n).replace('.', ',')} sa</em></i><u>${c.label}</u></span>`).join('')}<span class="o-sharebar-end"><i></i><u>${SHORT[t.due.d]}</u></span></div>`;
    }
    function stepsHTML(t) {
      const n = t.steps.filter(s => s.done).length;
      return `<div class="o-steps"><p class="o-steps-label">Adımlar · <span class="o-steps-count">${n}/${t.steps.length}</span></p>${t.steps.map((s, i) => `<div class="o-step${s.done ? ' is-done' : ''}">`
        + `<button class="o-mark" data-act="step" data-step="${i}" aria-label="${esc(s.t)}: ${s.done ? 'geri al' : 'bitti'}"><i class="o-mark-dot"></i></button><span class="o-step-title">${esc(s.t)}</span></div>`).join('')}</div>`;
    }
    function popHTML(e) {
      const t = e.t, work = !!(t.spread || t.steps.length);
      return `<div class="o-pop-scroll"><article class="o-pop-card" style="${tagVar(t.c)}" aria-label="${esc(t.t)}">`
        + `<button class="o-pop-close" data-act="pop-close" aria-label="Kapat"></button><p class="o-pop-kind">${esc(kindLine(e))}</p><h2 class="o-pop-title">${esc(work ? t.t : titleOf(e))}</h2>`
        + `<dl class="o-explain">${explainRows(e).map(([l, x]) => `<div class="o-explain-row"><dt class="o-explain-label">${l}</dt><dd class="o-explain-text">${esc(x)}</dd></div>`).join('')}</dl>`
        + (t.spread ? sharebarHTML(t) : '') + (t.steps.length ? stepsHTML(t) : '') + `</article>`
        + `<div class="o-pop-talk"><span class="o-pop-botslot" aria-hidden="true"></span><div class="o-pop-talk-body"><p class="o-say" aria-live="polite"></p>`
        + `<div class="o-menu" role="menu"></div><button class="o-menu-or" data-act="say">ya da söyle</button></div></div></div>`;
    }
    const NOT_TODAY = () => [{id: 'plan:1', label: 'Yarına'}, {id: 'pick', label: 'Bir gün seç', next: [2, 3, 4, 5].map(d => ({id: 'plan:' + d, label: DAYS[d]}))}, {id: 'later', label: 'Sonra'}];
    const HOURS = (p, max) => [[.5, '½ saat'], [1, '1 saat'], [2, '2 saat']].filter(([h]) => max == null || h < max).map(([h, l]) => ({id: p + h, label: l}));
    const WHOLE = () => ({id: 'whole', label: 'Bütün iş…', next: [{id: 'done', label: 'Hepsi bitti'}, {id: 'drop', label: 'Bırak'}]});
    function menuFor(e) {
      const t = e.t;
      if (t.state !== 'open') return [{id: 'reopen', label: 'Geri aç'}];
      if (e.as === 'pin') return [{id: 'today-share', label: 'Bugüne pay koy'}, WHOLE()];
      if (e.as === 'share' && t.shareDone) return [{id: 'done', label: 'Hepsi bitti'}, t.spread ? {id: 'more', label: 'Biraz daha yaptım…', next: HOURS('more:')} : null, {id: 'reopen', label: 'Geri aç'}].filter(Boolean);
      if (!entryOpen(e)) return [{id: 'reopen', label: 'Geri aç'}];
      if (e.as === 'share') {
        const less = t.spread ? HOURS('less:', t.spread.plan[0]) : t.steps.map((s, i) => s.done ? null : {id: 'tick:' + i, label: s.t}).filter(Boolean);
        return [{id: 'share-done', label: 'Bitti'}, {id: 'less', label: 'Daha az yaptım…', next: less},
          t.spread ? {id: 'share-not', label: 'Bugün değil'} : {id: 'not', label: 'Bugün değil', next: NOT_TODAY()}, WHOLE()];
      }
      if (e.as === 'passed') return [{id: 'done', label: 'Bitti'}, {id: 'newdate', label: 'Yeni tarih', next: [{id: 'due:1', label: 'Yarın'}, {id: 'due:2', label: 'Pazartesi'}, {id: 'due:6', label: 'Cuma'}]},
        {id: 'undated', label: 'Tarihsiz kalsın'}, {id: 'drop', label: 'Bırak'}];
      if (['due', 'later', 'wait', 'soon'].includes(e.as)) return [{id: 'done', label: 'Bitti'}, {id: 'today', label: 'Bugüne al'}, {id: 'drop', label: 'Bırak'}];
      return [{id: 'done', label: 'Bitti'}, {id: 'not', label: 'Bugün değil', next: NOT_TODAY()}, {id: 'drop', label: 'Bırak'}];
    }
    function botLineFor(e) {
      const t = e.t;
      if (t.state === 'dropped') return 'Bırakmıştın. İstersen geri açarım.';
      if (t.state !== 'open') return 'Kapanmıştı. İstersen geri açarım.';
      if (e.as === 'share' && t.shareDone) return 'Bugünkü kısım kapandı. Hepsi mi bitti?';
      if (!entryOpen(e)) return 'Kapanmıştı. İstersen geri açarım.';
      if (e.as === 'pin') { const n = nextShareText(t); return 'Bugün bunun payı yok.' + (n ? ` Sırada ${n}.` : ''); }
      if (e.as === 'share' && t.spread) { const ff = firstFree(); return `Bugün ${num(t.spread.plan[0] || 0)} saat.` + (ff ? ` ${ff.h} öncesi iyi bir zaman.` : ''); }
      if (t.line) return t.line;
      if (e.as === 'due') return `${cap(num(t.due.d))} gün var. İstersen bugüne alayım.`;
      if (e.as === 'soon') return `Teslime ${num(t.due.d)} gün var. Bugünde sessizce duruyor.`;
      if (e.as === 'later') return `${dayName(t.plan)} için tutuyorum. İstersen bugüne alayım.`;
      if (e.as === 'wait') return t.since ? `${cap(t.since)} bekliyor. Bugün hafif, istersen öne alayım.` : 'Acelesi yok. İstersen bugüne alayım.';
      if (e.as === 'quiet') return 'Bugün araya sığar gibi.';
      return 'Yaptıysan kapatayım.';
    }
    // the bot's line: words arrive one after another
    function say(el, text) {
      el.innerHTML = String(text).split(' ').filter(Boolean).map(w => `<span class="o-word">${esc(w)}</span>`).join(' ');
      const ws = [...el.querySelectorAll('.o-word')];
      ws.forEach(w => { w.style.opacity = '0'; });
      return new Promise(res => {
        ws.forEach((w, i) => setTimeout(() => { w.style.opacity = ''; hook('word', w); if (i === ws.length - 1) setTimeout(res, ctx.dur('word')); }, S.rush ? 0 : i * 42));
        if (!ws.length) res();
      });
    }
    let floatT = 0;
    function floatSay(text) { clearTimeout(floatT); say(floatSayEl, text); floatSayEl.classList.add('is-on'); floatT = setTimeout(() => floatSayEl.classList.remove('is-on'), 2800); }
    const hushFloat = () => { clearTimeout(floatT); floatSayEl.classList.remove('is-on'); };

    let MENU = null;
    function menuShow(el, items, onChoose) { MENU = {el, items, path: [], onChoose, busy: false}; return menuDraw('in'); }
    function menuDraw(dir) {
      const m = MENU, el = m.el, prevH = dir === 'in' ? 0 : el.offsetHeight, lvl = m.path.length ? m.path[m.path.length - 1].next : m.items;
      el.innerHTML = (m.path.length ? `<button class="o-menu-head" data-act="menu-back" aria-label="Geri: ${esc(m.path[m.path.length - 1].label)}"><span>${esc(m.path[m.path.length - 1].label)}</span></button>` : '')
        + lvl.map((it, i) => `<button class="o-menu-part" role="menuitem" data-act="menu" data-i="${i}">${esc(it.label)}</button>`).join('');
      el.dataset.level = String(m.path.length + 1);
      return hook('menuStep', el, dir, prevH);
    }
    function menuChoose(i) {
      const m = MENU;
      if (!m || m.busy) return;
      const lvl = m.path.length ? m.path[m.path.length - 1].next : m.items, it = lvl[i];
      if (!it) return;
      if (it.next) { m.path.push(it); menuDraw('forward'); return; }
      m.busy = true;
      m.el.querySelectorAll('button').forEach((b, j) => { b.disabled = true; if (b.dataset.i === String(i)) b.classList.add('is-chosen'); });
      Promise.resolve(m.onChoose(it.id)).catch(e => console.warn(e)).finally(() => { if (MENU === m) m.busy = false; });
    }
    function menuBack() { if (!MENU || MENU.busy || !MENU.path.length) return; MENU.path.pop(); menuDraw('back'); }

    const slotPt = sl => { const r = rel(sl); return {x: r.x + r.w / 2, y: r.y + r.h / 2, s: .72}; };
    async function openPop(key) {
      if (S.scene !== 'home' || S.busy) return;
      const e0 = S.byKey.get(key), src = $k(key);
      if (!e0 || (e0.type !== 'thing' && e0.type !== 'pin') || !src) return;
      // the pinned card opens the same work; while today has a share, the menu is the share's
      const e = e0.type === 'pin' && e0.share ? e0.share : e0;
      const g = ++S.gen;
      hushFloat();
      S.scene = 'pop'; S.popKey = key; S.popEntry = e;
      R.dataset.pop = 'thing';
      pop.innerHTML = popHTML(e); pop.hidden = false; pop.scrollTop = 0;
      const card = pop.querySelector('.o-pop-card'), from = rel(src);
      src.classList.add('is-lifted');
      emit('pop', {open: true, x: from.x + from.w / 2, y: from.y + from.h / 2});
      S.botInPop = false;
      hook('pop', card, from, true);
      // make room for the bot's line and menu: the opened thing scrolls up a little when it is tall
      const items = menuFor(e).length, talk = pop.querySelector('.o-pop-talk');
      talk.style.minHeight = (64 + items * 50 + 44) + 'px';
      const need = talk.offsetTop + 64 + items * 50 + 44 - pop.clientHeight;
      await W(ctx.dur('pop') * .35);
      if (g !== S.gen) return;
      botSet('speak');
      const sp = slotPt(pop.querySelector('.o-pop-botslot'));
      // the bot goes to where its slot will be once the opened thing has made room
      if (need > 0) { const top = Math.min(need, pop.scrollHeight - pop.clientHeight); pop.scrollTo({top, behavior: ctx.reduced ? 'auto' : 'smooth'}); sp.y -= top; }
      await Promise.all([botTo(sp), need > 0 ? waitScroll(pop) : null]);
      if (g !== S.gen) return;
      botTo(slotPt(pop.querySelector('.o-pop-botslot')), {instant: true});
      S.botInPop = true;
      await say(pop.querySelector('.o-pop-talk .o-say'), botLineFor(e));
      if (g !== S.gen) return;
      botSet('idle');
      await menuShow(pop.querySelector('.o-pop-talk .o-menu'), menuFor(e), perform);
    }
    async function closePop() {
      if ((S.scene !== 'pop' && S.scene !== 'past') || S.closing) return;
      S.closing = true; S.botInPop = false;
      ++S.gen;
      MENU = null;
      const card = pop.querySelector('.o-pop-card'), key = S.popKey, talk = pop.querySelector('.o-pop-talk');
      if (talk) talk.animate([{opacity: 1}, {opacity: 0}], {duration: ctx.dur('quick') * .7, fill: 'forwards'});
      delete R.dataset.pop;
      // a share that left today shrinks back into its pinned card
      const src = key ? ($k(key) || (key.startsWith('share:') && $k('pin:' + key.slice(6)))) : q('.o-past-line');
      const to = src && visible(src) ? rel(src) : null;
      emit('pop', {open: false});
      if (S.scene === 'pop') { botSet('idle'); botHome(); }
      await hook('pop', card, to, false);
      pop.hidden = true; pop.innerHTML = '';
      flow.querySelectorAll('.is-lifted').forEach(x => x.classList.remove('is-lifted'));
      S.popKey = null; S.popEntry = null; S.scene = 'home'; S.closing = false;
    }
    pop.addEventListener('scroll', () => { if (S.scene === 'pop' && !S.closing && S.botInPop) { const sl = pop.querySelector('.o-pop-botslot'); if (sl) botTo(slotPt(sl), {instant: true}); } }, {passive: true});

    // a choice was made in the opened thing
    async function perform(id) {
      const e = S.popEntry;
      if (!e) return;
      const t = e.t, talkSay = pop.querySelector('.o-pop-talk .o-say'), sp = t.spread;
      const after = async (fn, line, o) => { await closePop(); fn(); render(o); if (line) floatSay(line); };
      // a change that stays inside the opened work: the band shows it and the bot says one line
      const inPlace = async (line, items) => {
        updateBar(t); render(); refreshExplain(e); refreshKind(e);
        botSet('nod');
        await say(talkSay, line);
        return menuShow(pop.querySelector('.o-pop-talk .o-menu'), items || menuFor(e), perform);
      };
      if (id.startsWith('less:')) {
        const h = +id.slice(5), r = (sp.plan[0] || 0) - h;
        snap(t);
        t.shareTitle = nextStep(t) || null;
        sp.done += h; sp.logged += h; sp.plan[0] = 0; t.shareDone = true;
        const days = moveEffort(sp, r);
        return inPlace(`Bugünü kapattım. Kalan ${hrsAcc(r)} ${andList(days.map(toDay))} koydum.`);
      }
      if (id.startsWith('more:')) {
        const h = +id.slice(5);
        const days = takeEffort(sp, h);
        sp.done = Math.min(sp.total, sp.done + h); sp.logged += h;
        if (sp.done >= sp.total) return after(() => { t.state = 'done'; }, '');
        return inPlace(`${cap(hrsTxt(h))} daha yazdım. ${cap(andList(days.map(d => ABL[dayName(d)])))} düştü.`);
      }
      if (id === 'share-not') {
        const r = sp.plan[0] || 0;
        snap(t);
        sp.plan[0] = 0; sp.today = 0;
        const days = moveEffort(sp, r);
        return inPlace(`Bugünkü ${hrsAcc(r)} ${andList(days.map(toDay))} koydum.`, [{id: 'reopen', label: 'Geri al'}]);
      }
      if (id.startsWith('tick:')) return after(() => { snap(t); const i = +id.slice(5); t.shareTitle = t.steps[i].t; t.steps[i].done = true; if (t.steps.every(s => s.done)) t.state = 'done'; else t.shareDone = true; }, '');
      if (id === 'share-done') return after(() => { snap(t); closeShare(t); }, '');
      if (id === 'reopen') return after(() => { restore(t); }, '');
      if (id === 'today-share') return after(() => { snap(t); const d = [1, 2, 3, 4, 5].find(x => sp.plan[x] > 0); if (d) { const h = Math.min(2, sp.plan[d]); sp.plan[d] -= h; if (!sp.plan[d]) delete sp.plan[d]; sp.plan[0] = h; sp.today = h; t.shareDone = false; } }, 'Bugüne bir pay koydum.');
      if (id === 'done') return after(() => { snap(t); t.state = 'done'; t.shareDone = false; t.steps.forEach(s => { s.done = true; }); }, '');
      if (id === 'drop') return after(() => { snap(t); t.state = 'dropped'; }, 'Bıraktım. Dokunursan geri açabilirsin.');
      if (id.startsWith('plan:')) { const d = +id.slice(5); return after(() => { t.plan = d; t.pick = false; }, `${cap(toDay(d))} koydum.`); }
      if (id === 'later' || id === 'undated') return after(() => { t.plan = null; t.pick = false; if (t.due && t.due.d < 0) t.due = null; }, 'Tarihsiz tutuyorum, bekleyenlerde.');
      if (id.startsWith('due:')) { const d = +id.slice(4); return after(() => { t.due = {d, at: '23:59'}; t.plan = null; }, `${cap(toDay(d))} koydum, ` + (d <= 3 ? 'bugünde sessizce duruyor.' : 'teslimlerde.')); }
      if (id === 'today') return after(() => { t.plan = 0; t.pick = false; }, 'Bugüne aldım.');
    }
    function refreshKind(e) { const k = pop.querySelector('.o-pop-kind'); if (k) k.textContent = kindLine(e); }
    function updateBar(t) {
      const bar = pop.querySelector('.o-sharebar');
      if (!bar) return;
      const old = new Map([...bar.querySelectorAll('[data-cell]')].map(c => [c.dataset.cell, parseFloat(c.style.flexGrow) || 0]));
      const tmp = document.createElement('div'); tmp.innerHTML = sharebarHTML(t);
      const nb = tmp.firstChild; bar.replaceWith(nb);
      nb.querySelectorAll('[data-cell]').forEach(c => {
        const o = old.get(c.dataset.cell), n = parseFloat(c.style.flexGrow);
        if (ctx.reduced) return;
        if (o == null) c.animate([{flexGrow: 0, opacity: 0}, {flexGrow: n, opacity: 1}], {duration: ctx.dur('stack'), easing: ctx.ease('move')});
        else if (o !== n) { c.animate([{flexGrow: o}, {flexGrow: n}], {duration: ctx.dur('stack'), easing: ctx.ease('move')}); c.querySelector('i').animate([{boxShadow: '0 0 0 2px var(--o-fg-2)'}, {boxShadow: '0 0 0 0 transparent'}], {duration: 900, easing: 'ease-out'}); }
      });
      // cells that went away fold to nothing in their place
      old.forEach((o, id) => { if (!nb.querySelector(`[data-cell="${id}"]`) && !ctx.reduced) { const g = document.createElement('span'); g.className = 'o-sharebar-cell is-gone'; g.style.flexGrow = o; g.innerHTML = '<i></i><u></u>'; nb.prepend(g); g.animate([{flexGrow: o, opacity: 1}, {flexGrow: 0, opacity: 0}], {duration: ctx.dur('stack'), easing: ctx.ease('move'), fill: 'forwards'}).finished.then(() => g.remove(), noop); } });
    }
    function refreshExplain(e) { const dl = pop.querySelector('.o-explain'); if (dl) dl.innerHTML = explainRows(e).map(([l, x]) => `<div class="o-explain-row"><dt class="o-explain-label">${l}</dt><dd class="o-explain-text">${esc(x)}</dd></div>`).join(''); }
    async function tickStep(i) {
      const e = S.popEntry;
      if (!e || !e.t.steps[i] || S.closing || e.t.state !== 'open') return;
      const t = e.t, s = t.steps[i], row = pop.querySelectorAll('.o-step')[i];
      const willClose = !s.done && t.steps.filter(x => !x.done).length === 1;
      if (willClose) snap(t);
      s.done = !s.done;
      if (row) { row.classList.toggle('is-done', s.done); const b = row.querySelector('.o-mark'); if (b) b.setAttribute('aria-label', `${s.t}: ${s.done ? 'geri al' : 'bitti'}`); const dot = row.querySelector('.o-mark-dot'); if (dot && s.done && !ctx.reduced) dot.animate([{transform: 'scale(1.5)'}, {transform: 'none'}], {duration: ctx.dur('quick') * 1.3, easing: ctx.ease('spring')}); }
      const cnt = pop.querySelector('.o-steps .o-steps-count');
      if (cnt) cnt.textContent = `${t.steps.filter(x => x.done).length}/${t.steps.length}`;
      refreshExplain(e);
      if (willClose) {
        if (MENU) MENU.busy = true;
        t.state = 'done';
        await say(pop.querySelector('.o-pop-talk .o-say'), 'Son adım da bitti. Kapatıyorum.');
        await W(450);
        await closePop(); render(); return;
      }
      render(); refreshKind(e);
      if (s.done) { botSet('nod'); const nx = nextStep(t); await say(pop.querySelector('.o-pop-talk .o-say'), nx ? `Tamam. Sırada ${low(nx)} var.` : 'Tamam.'); }
    }

    /* ---------------- the past: a pop with earlier days as stacks, a week at a time ---------------- */
    function pastDaysHTML(w) {
      const today = S.things.filter(t => t.state !== 'open' || t.shareDone);
      const days = (w === 0 && today.length ? [{d: 'Bugün', items: today.map(t => [t.kind === 'spread' && t.state === 'open' ? `${nextStep(t) || t.t} · bugünkü pay` : t.t, t.c, t.state === 'dropped' ? 1 : 0])}] : []).concat(PAST[w].days);
      return days.map((day, n) => {
        const key = `past:${w}:${n}`, open = S.open[key];
        const kids = day.items.map(([t, c, dr]) => `<div class="${dr ? 'o-dropped' : 'o-done'}" style="${tagVar(c)}"><i class="o-mark-dot"></i><span class="o-done-title">${esc(t)}</span><span class="o-done-note">${dr ? 'bıraktın' : 'bitti'}</span></div>`).join('');
        return `<div class="o-stack o-stack-past${open ? ' is-open' : ''}" data-stack="${key}" data-n="${Math.min(3, day.items.length)}"><button class="o-stack-title" data-title data-act="stack" aria-expanded="${!!open}">`
          + `<span class="o-stack-head"><span class="o-stack-name">${day.d}</span><span class="o-stack-count">${day.items.length}</span></span><span class="o-stack-hint">${esc(day.items.map(x => x[0]).join(', '))}</span>`
          + `<i class="o-stack-chev" aria-hidden="true"></i></button><div class="o-stack-body" data-body><div class="o-stack-inner">${kids}</div></div></div>`;
      }).join('');
    }
    function pastHTML() {
      const w = S.pastWeek, P = PAST[w];
      return `<div class="o-pop-scroll"><article class="o-pop-card o-past-card" aria-label="Geçmiş"><button class="o-pop-close" data-act="pop-close" aria-label="Kapat"></button>`
        + `<p class="o-pop-kind">Geçmiş</p><div class="o-past-week"><h2 class="o-pop-title">${P.title}</h2><p class="o-past-range">${P.range}</p></div>`
        + `<div class="o-past-days">${pastDaysHTML(w)}</div><button class="o-past-more" data-act="week">${w === 0 ? 'Geçen hafta' : 'Bu hafta'}</button></article></div>`;
    }
    async function openPast() {
      if (S.scene !== 'home' || S.busy) return;
      ++S.gen; hushFloat();
      S.scene = 'past'; R.dataset.pop = 'past';
      pop.innerHTML = pastHTML(); pop.hidden = false; pop.scrollTop = 0;
      const src = q('.o-past-line'), from = rel(src);
      emit('pop', {open: true, x: from.x + from.w / 2, y: from.y + from.h / 2});
      await hook('pop', pop.querySelector('.o-pop-card'), from, true);
    }
    async function switchWeek() {
      if (S.scene !== 'past' || S.weekBusy) return;
      S.weekBusy = true;
      const card = pop.querySelector('.o-pop-card'), dir = S.pastWeek === 0 ? 1 : -1, parts = () => card.querySelectorAll('.o-past-week, .o-past-days, .o-past-more');
      const h0 = card.offsetHeight;
      await Promise.all([...parts()].map(p => done(p.animate([{opacity: 1, transform: 'none'}, {opacity: 0, transform: `translateX(${-16 * dir}px)`}], {duration: ctx.dur('quick'), easing: ctx.ease('exit'), fill: 'forwards'}))));
      S.pastWeek = dir > 0 ? 1 : 0;
      const tmp = document.createElement('div'); tmp.innerHTML = pastHTML();
      card.innerHTML = tmp.querySelector('.o-pop-card').innerHTML;
      const h1 = card.offsetHeight;
      if (!ctx.reduced) card.animate([{height: h0 + 'px'}, {height: h1 + 'px'}], {duration: ctx.dur('stack'), easing: ctx.ease('move')});
      parts().forEach(p => p.animate([{opacity: 0, transform: `translateX(${16 * dir}px)`}, {opacity: 1, transform: 'none'}], {duration: ctx.dur('quick'), easing: ctx.ease('enter')}));
      S.weekBusy = false;
    }

    /* ---------------- the stage ---------------- */
    const ST = {phase: 'off', ctx: null, timers: [], lines: [], typed: '', under: 'home', rushSpeak: false, res: null, caught: new Set(), typeT: 0, demoT: 0, askResolve: null};
    function stTimer(fn, ms) { ST.timers.push(setTimeout(fn, ms)); }
    function stClear() { ST.timers.forEach(clearTimeout); ST.timers = []; clearTimeout(ST.typeT); clearInterval(ST.demoT); }
    function phase(p) { ST.phase = p; stage.dataset.phase = p; q('.o-ctl-key').classList.toggle('is-on', p === 'type'); }
    const Y = () => ({top: Math.round(I.h * .3), wait: Math.round(I.h * .6)});
    const rulesNow = () => ST.ctx ? RULES.ctx : ST.phase === 'ask' ? RULES.answer : RULES.general;
    function aid(kind) {
      aidEl.dataset.kind = kind || '';
      aidEl.textContent = kind === 'talk' ? 'prova · konuşmuş gibi yap' : kind === 'type' ? 'prova · yazmış gibi yap' : kind === 'answer' ? 'prova · cevabı söyle' : '';
      aidEl.classList.toggle('is-on', !!kind);
    }
    const layers = () => ({root: R, home, pop, scrim, stage});
    function sayAt(el, y, text) { el.style.top = y + 'px'; el.classList.add('is-on'); return say(el, text); }
    function resetStage() {
      stClear(); ST.lines = []; ST.typed = ''; ST.rushSpeak = false; ST.res = null; ST.caught = new Set(); ST.askResolve = null;
      lyricFlow.innerHTML = ''; lyricFlow.style.transform = ''; lyric.className = 'o-lyric';
      stageSay.classList.remove('is-on'); stageSay.innerHTML = ''; stageHint.classList.remove('is-on');
      heardEl.innerHTML = ''; askEl.classList.remove('is-on'); pastEl.classList.remove('is-on'); typeIn.value = '';
    }
    async function stageOpen(ctxEntry) {
      if (S.scene === 'stage' || S.busy || S.closing) return;
      const from = S.scene === 'pop' ? 'pop' : 'home';
      if (S.scene === 'past') return;
      ++S.gen;
      ST.under = from; ST.ctx = ctxEntry || null; S.botInPop = false;
      resetStage(); hushFloat();
      if (from === 'pop' && MENU) MENU.busy = true;
      S.scene = 'stage'; R.dataset.scene = 'stage';
      emit('scene', {from, to: 'stage'}); emit('stage', {open: true});
      const p = hook('sceneChange', from, 'stage', layers());
      listen();
      await p;
    }
    function listen() {
      stClear(); phase('listen');
      pastEl.classList.remove('is-on'); stageSay.classList.remove('is-on'); stageHint.classList.remove('is-on');
      lyric.className = 'o-lyric'; lyricFlow.innerHTML = ''; lyricFlow.style.transform = ''; ST.lines = [];
      listenHint.style.top = Y().top + 'px';
      aid('talk');
      botSet('listen'); emit('listening', {on: true});
      botTo({x: stageX(), y: Y().top + lineMid(), s: .8});
      stTimer(() => { if (ST.phase === 'listen') waiting(); }, 2000);
    }
    // the lyric: newest line large and bright, older lines smaller and fading
    function newLine() {
      const ls = [...lyricFlow.children];
      ls.forEach((l, n) => { l.classList.remove('is-current'); l.style.opacity = String([1, .72, .5, .34][ls.length - n] ?? .24); });
      const l = document.createElement('div'); l.className = 'o-lyric-line is-current'; lyricFlow.appendChild(l);
      return l;
    }
    function buildLine(line, words, blocks) {
      const els = [], ends = new Map();
      let i = 0;
      while (i < words.length) {
        const b = blocks.find(x => x.a === i);
        if (b) {
          const host = document.createElement('span'); host.className = 'o-block'; host.style.setProperty('--o-c', `var(--o-tag-${b.c})`); host.dataset.sig = `${lyricFlow.children.length}:${b.rule}:${b.a}`;
          for (let j = b.a; j <= b.b; j++) { const w = document.createElement('span'); w.className = 'o-word'; w.textContent = words[j]; if (j > b.a) host.append(' '); host.append(w); els.push(w); }
          line.append(host, ' '); ends.set(b.b, host); i = b.b + 1;
        } else { const w = document.createElement('span'); w.className = 'o-word'; w.textContent = words[i]; line.append(w, ' '); els.push(w); i++; }
      }
      return {els, ends};
    }
    function fitLyric() {
      const over = lyricFlow.offsetHeight - lyric.clientHeight;
      ST.shift = over > 0 ? over : 0;
      lyricFlow.style.transform = ST.shift ? `translateY(${-ST.shift}px)` : '';
      lyric.classList.toggle('is-shifted', ST.shift > 0);
    }
    function followLine(line) {
      const y = rel(lyric).y + line.offsetTop - (ST.shift || 0) + lineMid();
      if (Math.abs(y - B.y) > 4) botTo({x: stageX(), y, s: .8});
    }
    async function speakScript(lines) {
      if (!['listen', 'wait', 'speak'].includes(ST.phase)) return;
      stClear(); phase('speak'); aid(null);
      pastEl.classList.remove('is-on'); stageSay.classList.remove('is-on'); stageHint.classList.remove('is-on');
      emit('listening', {on: true}); botSet('listen');
      lyric.className = 'o-lyric';
      const g = S.gen, rules = rulesNow();
      ST.rushSpeak = false;
      for (const text of lines) {
        if (g !== S.gen || ST.phase !== 'speak') return;
        const words = text.split(/\s+/).filter(Boolean), blocks = blocksOf(words, rules);
        const line = newLine(), {els, ends} = buildLine(line, words, blocks);
        els.forEach(w => { w.style.opacity = '0'; });
        fitLyric(); followLine(line);
        for (let i = 0; i < els.length; i++) {
          if (g !== S.gen || ST.phase !== 'speak') return;
          els[i].style.opacity = '';
          if (!ST.rushSpeak) hook('word', els[i]);
          fitLyric();
          const host = ends.get(i);
          if (host) setTimeout(() => { hook('highlight', host); botSet('nod'); }, ST.rushSpeak ? 0 : 260);
          if (!ST.rushSpeak) await W(190 + Math.random() * 120);
        }
        ST.lines.push(text);
        if (!ST.rushSpeak) { await W(380); followLine(line); }
      }
      if (g !== S.gen || ST.phase !== 'speak') return;
      if (ST.rushSpeak) { await W(300); return finish(); }
      stTimer(() => { if (ST.phase === 'speak') finish(); }, 2200); // a long silence ends it
    }
    function waiting() {
      stClear(); phase('wait');
      emit('listening', {on: false}); botSet('idle');
      const y = Y().wait;
      pastInner.innerHTML = exchangesHTML();
      pastEl.style.bottom = (I.h - y + 34) + 'px';
      pastEl.classList.add('is-on');
      pastEl.scrollTop = pastEl.scrollHeight;
      [...pastInner.children].forEach((c, i) => ctx.reduced || c.animate([{opacity: 0, transform: 'translateY(10px)'}, {opacity: 1, transform: 'none'}], {duration: ctx.dur('pop'), delay: i * 50, easing: ctx.ease('enter'), fill: 'backwards'}));
      sayAt(stageSay, y, 'Buradayım. Söyle ya da yaz.');
      stageHint.style.top = (y + pxTok('fs-lead', 20) * 1.3 + 8) + 'px';
      stageHint.textContent = 'Kapatmak için bana dokun.';
      stageHint.classList.add('is-on');
      botTo({x: stageX(), y: y + pxTok('fs-lead', 20) * .65, s: .8});
      aid('talk');
    }
    function exchangesHTML() {
      let day = '';
      return S.exchanges.slice(-4).map(x => {
        const words = x.said.split(/\s+/), blocks = blocksOf(words, RULES.general);
        const tmp = document.createElement('p'); buildLine(tmp, words, blocks);
        tmp.querySelectorAll('.o-block').forEach(b => b.classList.add('is-caught'));
        const head = x.day !== day ? `<p class="o-ex-day">${x.day}</p>` : ''; day = x.day;
        return head + `<div class="o-ex"><p class="o-ex-said">${tmp.innerHTML}</p><p class="o-ex-line"><b>${x.at}</b>${esc(x.line)}</p>`
          + `<div class="o-ex-rows">${x.rows.map(([t, w, c]) => `<div class="o-heard-row" style="${tagVar(c)}"><i class="o-mark-dot"></i><span class="o-heard-title">${esc(t)}</span><span class="o-heard-where">${esc(w)}</span></div>`).join('')}</div></div>`;
      }).join('');
    }
    function typeMode() {
      if (!['wait', 'listen', 'type'].includes(ST.phase)) return;
      stClear(); phase('type');
      emit('listening', {on: false}); botSet('listen');
      pastEl.classList.remove('is-on'); stageSay.classList.remove('is-on'); stageHint.classList.remove('is-on');
      lyric.className = 'o-lyric';
      typeIn.value = ST.typed;
      try { typeIn.focus({preventScroll: true}); } catch (e) { typeIn.focus(); }
      renderTyped(true);
      botTo({x: stageX(), y: Y().top + lineMid(), s: .8});
      aid('type');
    }
    function talkMode() { if (['wait', 'type'].includes(ST.phase)) { typeIn.blur(); listen(); } }
    // typing writes into the lyric area itself; caught blocks are drawn after a short pause
    function renderTyped(mark) {
      const text = ST.typed;
      lyricFlow.innerHTML = '';
      const sentences = text.length ? text.split(/(?<=[.!?…])\s+/) : [''];
      const fresh = [];
      sentences.forEach((s, n) => {
        const words = s.split(/\s+/).filter(Boolean), blocks = blocksOf(words, rulesNow());
        const line = document.createElement('div'); line.className = 'o-lyric-line' + (n === sentences.length - 1 ? ' is-current' : '');
        line.style.opacity = n === sentences.length - 1 ? '' : String([1, .72, .5, .34][sentences.length - 1 - n] ?? .24);
        lyricFlow.appendChild(line);
        buildLine(line, words, blocks);
        line.querySelectorAll('.o-block').forEach(b => { if (ST.caught.has(b.dataset.sig)) b.classList.add('is-caught'); else if (mark) fresh.push(b); });
      });
      const last = lyricFlow.lastChild;
      if (!text.length) last.innerHTML = `<span class="o-type-hint">${esc(I.words.typeHint)}</span>`;
      const caret = document.createElement('span'); caret.className = 'o-caret'; last.appendChild(caret);
      fitLyric();
      fresh.forEach(b => { ST.caught.add(b.dataset.sig); hook('highlight', b); botSet('nod'); });
    }
    typeIn.addEventListener('input', () => {
      if (ST.phase !== 'type') return;
      ST.typed = typeIn.value.replace(/\n/g, ' ');
      renderTyped(false);
      clearTimeout(ST.typeT);
      ST.typeT = setTimeout(() => { if (ST.phase === 'type') renderTyped(true); }, 600);
    });
    typeIn.addEventListener('keydown', ev => { if (ev.key === 'Enter') { ev.preventDefault(); if (ST.typed.trim()) finish(); } });
    function demoType() {
      if (ST.phase !== 'type') return;
      clearInterval(ST.demoT);
      const text = scriptFor().join(' ');
      let n = 0; typeIn.value = ''; ST.typed = ''; ST.caught = new Set();
      ST.demoT = setInterval(() => {
        if (ST.phase !== 'type') return clearInterval(ST.demoT);
        typeIn.value = text.slice(0, ++n);
        typeIn.dispatchEvent(new Event('input'));
        if (n >= text.length) clearInterval(ST.demoT);
      }, S.rush ? 0 : 24);
    }
    const scriptFor = () => ST.ctx ? SCRIPTS.ctx : SCRIPTS[TURNS[Math.min(S.turn, TURNS.length - 1)]];

    // understanding: meaning blocks become changes
    function understand(text) {
      const words = text.split(/\s+/).filter(Boolean);
      if (ST.ctx) {
        const e = ST.ctx, t = e.t, bl = blocksOf(words, RULES.ctx);
        if (!bl.length) return {ops: [], rows: []};
        const ws = words.map(norm), d = dayIn(words), has = (...k) => ws.some(w => k.some(x => w.startsWith(x)));
        let id = null, where = '', line = '';
        if (d != null && t.spread) { id = 'share-not'; where = 'sonraki günler'; line = 'Bugünkü payı sonraki günlere dağıtıyorum.'; }
        else if (d != null) { id = e.as === 'passed' ? 'due:' + d : 'plan:' + d; where = dayName(d); line = `${cap(toDay(d))} koyuyorum.`; }
        else if (has('bırak', 'vazgeç')) { id = 'drop'; where = 'bırakıldı'; line = 'Bırakıyorum.'; }
        else if (has('sonra')) { id = 'later'; where = 'Bekleyenler'; line = 'Tarihsiz tutuyorum.'; }
        else if (has('bitti', 'bitir', 'yaptım', 'tamam')) { id = e.as === 'share' ? 'share-done' : 'done'; where = 'bitti'; line = 'Kapatıyorum.'; }
        if (!id) return {ops: [], rows: []};
        return {ops: [], ctxAction: id, rows: [{t, title: titleOf(e), where}], line};
      }
      const bl = blocksOf(words, RULES.general), ids = [...new Set(bl.map(b => b.rule))];
      const ops = [], rows = [];
      let ask = null;
      for (const id of ids) {
        if (NEW[id] && id !== 'sac') {
          const old = find(id);
          if (old) { rows.push({t: old, title: old.t, where: 'zaten bende'}); continue; }
          const t = NEW[id](); ops.push({type: 'add', t}); rows.push({t, title: t.t, where: null});
        } else if (id === 'sac') {
          if (find('sac')) continue;
          const t = NEW.sac(); ops.push({type: 'add', t}); rows.push({t, title: t.t, where: null});
          ask = {t, q: 'Saç kestirmek için bir gün koyayım mı?', items: [{id: 'plan:1', label: 'Yarına'},
            {id: 'pick', label: 'Bir gün seç', next: [2, 3, 4, 5].map(d => ({id: 'plan:' + d, label: DAYS[d]}))}, {id: 'later', label: 'Acelesi yok'}]};
        } else if (id === 'close') {
          const b = bl.find(x => x.rule === 'close'), ws = words.slice(b.a, b.b + 1).map(norm);
          [['duş', 'dus'], ['masa', 'masa']].forEach(([w, tid]) => {
            const t = find(tid);
            if (!t || !ws.some(x => x.startsWith(w))) return;
            if (t.state !== 'open') { rows.push({t, title: t.t, where: 'zaten kapalı'}); return; }
            ops.push({type: 'close', id: tid}); rows.push({t, title: t.t, where: 'bitti'});
          });
        } else if (id === 'bis') {
          const t = find('bisiklet');
          if (!t || t.state !== 'open') continue;
          if (t.plan === 2) { rows.push({t, title: t.t, where: 'zaten pazartesi'}); continue; }
          ops.push({type: 'move', id: 'bisiklet', plan: 2}); rows.push({t, title: t.t, where: 'Pazartesi'});
        }
      }
      return {ops, rows, ask};
    }
    function summaryOf(ops) {
      const a = ops.filter(o => o.type === 'add').length, c = ops.filter(o => o.type === 'close').length, m = ops.filter(o => o.type === 'move');
      const parts = [];
      if (a) parts.push(`${cap(ACC[a] || num(a))} yerleştiriyorum.`);
      if (c) parts.push(`${cap(ACC[c] || num(c))} kapatıyorum.`);
      m.forEach(o => { const t = find(o.id); if (t) parts.push(`${t.t} ${toDay(o.plan)}.`); });
      return parts.join(' ') || 'Tamam.';
    }
    function whereLabel(op) {
      const sk = whereAfter(op);
      if (!sk) return 'bugün';
      if (sk === 'stack:due') return `Teslimler · ${dayName(op.t.due.d)}`;
      if (sk === 'stack:wait') return 'Bekleyenler';
      if (sk.startsWith('stack:g:')) return sk.slice(8);
      if (sk.startsWith('stack:day:')) return dayName(+sk.slice(10));
      return 'bugün';
    }
    async function finish() {
      if (!['speak', 'type', 'listen'].includes(ST.phase)) return;
      stClear();
      const text = ST.phase === 'type' ? ST.typed : ST.lines.join(' ');
      if (!text.trim()) return stageClose();
      typeIn.blur();
      phase('think'); aid(null);
      emit('listening', {on: false}); emit('thinking', {on: true}); botSet('think');
      lyric.querySelectorAll('.o-caret').forEach(c => c.remove());
      lyric.classList.add('is-dim');
      const g = S.gen;
      await W(ctx.dur('think'));
      if (g !== S.gen) return;
      emit('thinking', {on: false});
      const res = understand(text);
      res.said = text;
      if (!res.ops.length && !res.ctxAction && !res.ask) return notUnderstood();
      if (res.ask) {
        const ans = await ask(res.ask);
        if (g !== S.gen) return;
        const t = res.ask.t;
        if (ans.startsWith('plan:')) t.plan = +ans.slice(5);
      }
      res.rows.forEach(r => { if (r.where == null) r.where = whereLabel(res.ops.find(o => o.t === r.t)); });
      res.line = res.line || summaryOf(res.ops);
      await heard(res);
    }
    async function notUnderstood() {
      phase('heard'); lyric.classList.add('is-gone'); botSet('speak');
      await sayAt(stageSay, Y().top, 'Bunu bir şeye çeviremedim. Bir daha söyler misin?');
      botSet('idle');
      ST.res = null;
      stTimer(() => { if (ST.phase === 'heard') { ST.typed = ''; waiting(); } }, 2200);
    }
    function ask(qn) {
      phase('ask'); aid('answer');
      lyric.classList.add('is-gone');
      const y = Y().top;
      askEl.style.top = (y - pxTok('fs-title', 17) * .66 + lineMid()) + 'px';
      askEl.classList.add('is-on');
      botTo({x: stageX(), y: y + lineMid(), s: .8}); botSet('speak');
      return new Promise(resolve => {
        ST.askResolve = id => { ST.askResolve = null; resolve(id); };
        say(askEl.querySelector('.o-say'), qn.q).then(() => {
          botSet('idle');
          if (ST.phase === 'ask') menuShow(askEl.querySelector('.o-menu'), qn.items, id => { if (ST.askResolve) ST.askResolve(id); });
        });
      });
    }
    // answering the question by voice instead of choosing
    async function answerBySpeech() {
      if (ST.phase !== 'ask' || !ST.askResolve) return;
      if (MENU) MENU.busy = true;
      aid(null);
      const menu = askEl.querySelector('.o-menu');
      [menu, askEl.querySelector('.o-menu-or')].forEach(x => x.animate([{opacity: 1}, {opacity: 0}], {duration: ctx.dur('quick'), fill: 'forwards'}));
      const line = document.createElement('div'); line.className = 'o-lyric-line is-current';
      line.style.marginTop = '8px';
      askEl.insertBefore(line, menu);
      const words = SCRIPTS.answer[0].split(' '), {els, ends} = buildLine(line, words, blocksOf(words, RULES.answer));
      for (let i = 0; i < els.length; i++) { hook('word', els[i]); await W(240); const h = ends.get(i); if (h) { hook('highlight', h); botSet('nod'); } }
      await W(500);
      if (ST.askResolve) ST.askResolve('later');
    }
    async function heard(res) {
      phase('heard'); askEl.classList.remove('is-on'); lyric.classList.add('is-gone'); aid(null);
      ST.res = res;
      const y = Y().top;
      botTo({x: stageX(), y: y + pxTok('fs-lead', 20) * .65, s: .8}); botSet('speak');
      const sp = sayAt(stageSay, y, res.line);
      await W(60);
      heardEl.style.top = (y + stageSay.offsetHeight + 22) + 'px';
      heardEl.innerHTML = '';
      const br = botCur();
      for (const r of res.rows) {
        heardEl.insertAdjacentHTML('beforeend', `<div class="o-heard-row" style="${tagVar(r.t.c)}"><i class="o-mark-dot"></i><span class="o-heard-title">${esc(r.title)}</span><span class="o-heard-where">${esc(r.where)}</span></div>`);
        hook('land', heardEl.lastChild, br);
        await W(130);
      }
      await sp;
      botSet('idle');
      const past = res.line.replace(/yerleştiriyorum/g, 'yerleştirdim').replace(/kapatıyorum/g, 'kapattım').replace(/koyuyorum/g, 'koydum').replace(/dağıtıyorum/g, 'dağıttım').replace(/Bırakıyorum/g, 'Bıraktım').replace(/Kapatıyorum/g, 'Kapattım').replace(/tutuyorum/g, 'tuttum');
      S.exchanges.push({day: 'Bugün', at: NOW, said: res.said, line: past, rows: res.rows.map(r => [r.title, r.where, r.t.c])});
      const g = S.gen;
      stTimer(() => { if (ST.phase === 'heard' && g === S.gen) stageClose(res); }, 1900 + res.rows.length * 120);
    }
    async function stageClose(res) {
      if (S.scene !== 'stage') return;
      stClear(); phase('off'); aid(null); typeIn.blur();
      const g = ++S.gen, to = ST.under;
      emit('stage', {open: false}); emit('listening', {on: false}); emit('scene', {from: 'stage', to});
      S.scene = to; R.dataset.scene = to === 'pop' ? 'pop' : 'home';
      const p = hook('sceneChange', 'stage', to, layers());
      if (to === 'pop') {
        const sl = pop.querySelector('.o-pop-botslot');
        if (sl) botTo(slotPt(sl)).then(() => { if (S.scene === 'pop') S.botInPop = true; });
        await p;
        if (MENU) MENU.busy = false;
        if (res && res.ctxAction) { await W(120); await perform(res.ctxAction); }
        return;
      }
      if (res && res.ops && res.ops.length) {
        S.turn++;
        await p;
        if (g !== S.gen) return;
        await place(res.ops, res.line);
      } else { botSet('idle'); botHome(); await p; }
    }

    /* ---------------- the bot places things on the home ---------------- */
    function applyTo(list, op, real) {
      if (op.type === 'add') { list.push(real ? op.t : clone(op.t)); return; }
      const t = list.find(x => x.id === op.id);
      if (!t) return;
      if (op.type === 'close') { if (real) snap(t); t.state = 'done'; }
      if (op.type === 'move') { t.plan = op.plan; t.pick = false; }
    }
    function whereAfter(op) {
      const list = clone(S.things.map(t => Object.assign({}, t, {_prev: null})));
      applyTo(list, op, false);
      const key = op.type === 'add' ? op.t.id : op.id;
      return model(list, S.shape).where.get(key) || null;
    }
    function waitScroll(el = home) {
      return new Promise(res => {
        let last = -1, still = 0, n = 0;
        const tick = () => { const y = el.scrollTop; still = Math.abs(y - last) < .5 ? still + 1 : 0; last = y; if (still > 2 || ++n > 50 || S.rush) res(); else requestAnimationFrame(tick); };
        requestAnimationFrame(tick);
      });
    }
    async function scrollComfort(el, el2) {
      if (!el) return;
      const H = home.clientHeight, r = rel(el), r2 = el2 ? rel(el2) : r;
      const top = Math.min(r.y, r2.y), bot = Math.max(r.y + r.h, r2.y + r2.h), lo = H * .2, hi = H - 170;
      if (top >= lo && bot <= hi) return;
      const target = Math.max(0, Math.min(home.scrollHeight - H, home.scrollTop + (bot - top > hi - lo ? top - lo : (top + bot) / 2 - (lo + hi) / 2)));
      home.scrollTo({top: target, behavior: ctx.reduced || S.rush ? 'auto' : 'smooth'});
      await waitScroll();
    }
    async function place(ops, line) {
      S.busy = true; S.rush = false;
      const g = S.gen;
      // visit top to bottom, the order you read the home in
      const list = clone(S.things.map(t => Object.assign({}, t, {_prev: null})));
      ops.forEach(o => applyTo(list, o, false));
      const m = model(list, S.shape), order = [];
      const walk = e => { order.push(e.key); if (e.items) e.items.forEach(walk); };
      m.today.forEach(walk); m.coming.forEach(walk);
      const rank = o => { const k = o.type === 'add' ? o.t.id : o.id, i = order.indexOf(k); return i < 0 ? 999 : i; };
      ops.sort((a, b) => rank(a) - rank(b));
      try {
        for (const op of ops) { if (g !== S.gen) break; await placeOne(op); }
      } finally {
        // anything left (after a reset) is applied without the tour
        if (g === S.gen) {
          await W(200);
          home.scrollTo({top: 0, behavior: ctx.reduced || S.rush ? 'auto' : 'smooth'});
          botSet('idle'); botHome();
          await waitScroll();
          S.busy = false; S.rush = false;
          if (line) floatSay(line.replace(/yerleştiriyorum/g, 'yerleştirdim').replace(/kapatıyorum/g, 'kapattım'));
        }
      }
    }
    async function placeOne(op) {
      const key = op.type === 'add' ? op.t.id : op.id;
      if (op.type !== 'add' && !find(key)) return;
      const srcStack = op.type === 'add' ? null : (S.where.get(key) || null);
      const tgtStack = whereAfter(op);
      const opened = [];
      let visit = op.type === 'add' ? (tgtStack ? $k(tgtStack) : null) : (srcStack ? $k(srcStack) : $k(key));
      if (op.type === 'add' && !tgtStack) { applyTo(S.things, op, true); render({hold: key}); visit = $k(key); }
      if (visit) { await scrollComfort(visit); await botBeside(visit.querySelector('[data-title]') || visit); }
      const sk = op.type === 'add' ? tgtStack : srcStack;
      if (sk && !S.open[sk]) { await setStack($k(sk), true); opened.push(sk); await W(140); }
      if (op.type === 'add') {
        if (tgtStack) { applyTo(S.things, op, true); render({hold: key}); await W(ctx.dur('stack')); }
        const el = $k(key);
        if (el) {
          await scrollComfort(el); await botBeside(el);
          el.classList.remove('is-holding'); S.hold = null;
          hook('land', el, botCur()); emitAt('settle', el); botSet('nod');
          await W(ctx.dur('travel') * .85);
        }
      } else if (op.type === 'close') {
        const el = $k(key);
        if (el) { await scrollComfort(el); await botBeside(el); }
        applyTo(S.things, op, true); render(); botSet('nod');
        await W(ctx.dur('quick') + 240);
      } else if (op.type === 'move') {
        const el = $k(key), tEl = tgtStack ? $k(tgtStack) : null;
        if (el) { await scrollComfort(el, tEl); await botBeside(el); }
        applyTo(S.things, op, true); render();
        const t2 = tgtStack ? $k(tgtStack) : null;
        if (t2) botBeside(t2.querySelector('[data-title]'));
        await W(ctx.dur('stack') * 1.3 + 160);
      }
      for (const k of opened) { await W(220); await setStack($k(k), false); }
    }
    const rush = () => { S.rush = true; };

    /* ---------------- input ---------------- */
    function onBot() {
      if (S.busy) return rush();
      if (S.scene === 'home') return stageOpen();
      if (S.scene === 'pop') return S.popEntry && !S.closing ? stageOpen(S.popEntry) : undefined;
      if (S.scene === 'past') return closePop();
      if (S.scene !== 'stage') return;
      switch (ST.phase) {
        case 'listen': return stageClose();
        case 'speak': ST.rushSpeak = true; return;
        case 'type': return ST.typed.trim() ? finish() : stageClose();
        case 'wait': return stageClose();
        case 'ask': return answerBySpeech();
        case 'heard': return stageClose(ST.res);
      }
    }
    function onClick(ev) {
      if (ev.target.closest('[data-bot]')) return onBot();
      if (S.busy) return rush();
      const a = ev.target.closest('[data-act]');
      if (!a) {
        if ((S.scene === 'pop' || S.scene === 'past') && !ev.target.closest('.o-pop-card, .o-pop-talk')) closePop();
        else if (S.scene === 'stage' && ST.phase === 'heard') stageClose(ST.res);
        else if (S.scene === 'stage' && ST.phase === 'type') typeMode();
        return;
      }
      const act = a.dataset.act, key = (a.closest('[data-k]') || {}).dataset ? a.closest('[data-k]') && a.closest('[data-k]').dataset.k : null;
      switch (act) {
        case 'mark': if (S.scene === 'home') markThing(key); break;
        case 'open': openPop(key); break;
        case 'stack': case 'shape': toggleStack(a.closest('[data-stack]')); break;
        case 'past': openPast(); break;
        case 'pop-close': closePop(); break;
        case 'menu': menuChoose(+a.dataset.i); break;
        case 'menu-back': menuBack(); break;
        case 'say': if (S.scene === 'pop' && !S.closing) stageOpen(S.popEntry); break;
        case 'ask-say': answerBySpeech(); break;
        case 'step': tickStep(+a.dataset.step); break;
        case 'week': switchWeek(); break;
        case 'ctl-key': typeMode(); break;
        case 'ctl-talk': talkMode(); break;
        case 'aid': {
          const k = aidEl.dataset.kind;
          if (k === 'talk') speakScript(scriptFor());
          else if (k === 'type') { demoType(); try { typeIn.focus({preventScroll: true}); } catch (e) { /* ignore */ } }
          else if (k === 'answer') answerBySpeech();
          break;
        }
      }
    }
    R.addEventListener('click', onClick);
    R.addEventListener('pointermove', ev => { const b = R.getBoundingClientRect(), k = (b.width / (R.offsetWidth || 1)) || 1; I.pointer = {x: (ev.clientX - b.left) / k, y: (ev.clientY - b.top) / k, down: ev.buttons > 0}; }, {passive: true});
    const onDown = ev => { I.active = R.contains(ev.target); };
    document.addEventListener('pointerdown', onDown, true);
    const onKey = ev => {
      if (!I.active || ev.defaultPrevented) return;
      if (ev.key === 'Escape') { if (S.scene === 'stage') stageClose(ST.phase === 'heard' ? ST.res : null); else if (S.scene === 'pop' || S.scene === 'past') closePop(); return; }
      if (S.scene === 'stage' && ['wait', 'listen'].includes(ST.phase) && ev.key.length === 1 && !ev.metaKey && !ev.ctrlKey && !ev.altKey) typeMode();
    };
    document.addEventListener('keydown', onKey);
    const onVis = () => loop();
    document.addEventListener('visibilitychange', onVis);
    reducedMQ.addEventListener && reducedMQ.addEventListener('change', onVis);
    const ro = new ResizeObserver(() => resize());
    ro.observe(R);
    const io = 'IntersectionObserver' in window ? new IntersectionObserver(es => { I.visible = es.some(e => e.isIntersecting); loop(); }) : null;
    if (io) io.observe(R);

    /* ---------------- lifecycle ---------------- */
    function reset(load) {
      if (S) { S.gen++; stClear(); }
      MENU = null;
      S = fresh(load || (S && S.load) || opts.load || 'light');
      R.dataset.load = S.load;
      R.dataset.scene = 'home'; delete R.dataset.pop;
      pop.hidden = true; pop.innerHTML = ''; ghosts.innerHTML = ''; resetStage(); phase('off'); aid(null); hushFloat();
      [home, pop, scrim, stage].forEach(e => stop([e]));
      home.scrollTop = 0;
      render();
      botSet('idle');
      botHome({instant: true});
    }
    S = fresh(opts.load || 'light');
    applyTheme(opts.theme || (REG[0] && REG[0].id));
    reset(S.load);

    const api = {
      root: R,
      setTheme(id) { applyTheme(id); render(); if (S.scene === 'home' && !S.busy) botHome({instant: true}); return api; },
      setLoad(load) { reset(load === 'packed' ? 'packed' : 'light'); return api; },
      reset() { reset(); return api; },
      destroy() {
        S.gen++; stClear(); ro.disconnect(); if (io) io.disconnect();
        cancelAnimationFrame(I.raf); I.running = false;
        document.removeEventListener('pointerdown', onDown, true); document.removeEventListener('keydown', onKey); document.removeEventListener('visibilitychange', onVis);
        if (I.bg && I.bg.destroy) try { I.bg.destroy(); } catch (e) { /* ignore */ }
        if (I.bot && I.bot.destroy) try { I.bot.destroy(); } catch (e) { /* ignore */ }
        R.remove();
      },
      get theme() { return I.theme && I.theme.id; },
      get load() { return S.load; },
      get state() { return {scene: S.scene, phase: ST.phase, busy: S.busy, turn: S.turn, bot: I.botState}; }
    };
    return api;
  };
})();
