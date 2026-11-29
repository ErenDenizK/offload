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
  // the area of a thing gives its mark's shape and colour, and its name is written in the row's detail
  const AREAS = {okul: {n: 'Okul', c: 'lilac'}, resmi: {n: 'Resmi işler', c: 'butter'}, ev: {n: 'Ev', c: 'rose'}, is: {n: 'İş', c: 'sky'}, kendim: {n: 'Kendim', c: 'sand'}, sosyal: {n: 'Sosyal', c: 'apricot'}};
  OLI.AREAS = AREAS;
  const AREA_OF = {fizik: 'okul', donem: 'okul', calc: 'okul', quiz: 'okul', alg: 'okul', kulup: 'okul', kayit: 'okul', kitap: 'okul', burs: 'resmi', pasaport: 'resmi', kira: 'resmi',
    dus: 'ev', masa: 'ev', camasir: 'ev', cop: 'ev', pil: 'ev', staj: 'is', yedek: 'is', sticker: 'kendim', ekran: 'kendim', sac: 'kendim', bisiklet: 'kendim', dis: 'kendim', haftalik: 'kendim', anne: 'sosyal'};
  const T = (id, t, o = {}) => { const a = AREA_OF[id]; return Object.assign({id, t, kind: 'small', c: 'sand', group: null, plan: null, due: null, pick: false,
    since: '', steps: [], spread: null, state: 'open', shareDone: false, info: {}, line: ''}, o, a ? {area: a, c: AREAS[a].c} : {}); };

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
    {day: 'Dün', at: '22:15', said: 'Pasaport işini bir ara halletmem lazım, acelesi yok.', line: 'Tarihsiz tutuyorum, bekleyenlerde.', rows: [['Pasaport yenile', 'Bekleyenler', 'sand']]},
    {day: 'Bugün', at: '09:30', said: 'Calculus ödevi pazartesi sabah teslim, bir de kitapları iade edeyim.', line: 'Biri teslimlerde, biri yarında.', rows: [['Calculus ödev seti', 'Teslimler · Pazartesi', 'sage'], ['Kitap iade', 'Yarın', 'sand']]},
    {day: 'Bugün', at: '11:10', said: 'Staj maili hâlâ duruyor, bir ara atarım.', line: 'Bugünün akışında tutuyorum.', rows: [['Staj maili', 'bugün', 'peach']]}
  ];

  // scripted speech, one turn after another; the same text typed gives the same result
  const SCRIPTS = {
    dump: ['Ya şimdi, algoritma ödevini bu gece bitirmem lazım, unutmayayım.', 'Annemi bugün aramam lazım, akşam olmadan.', 'Ha bir de kumandanın pili bitmiş, pil alayım.',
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
    alg: () => T('alg', 'Algoritma ödevi', {c: 'sage', due: {d: 0, at: '23:59'},
      info: {what: 'Algoritmalar dersinin haftalık ödevi.', why: 'Az önce “bu gece bitirmem lazım” dedin. Ne kadar süreceğini söylemedin, o yüzden bölmedim.'}}),
    anne: () => T('anne', 'Annemi ara', {c: 'butter', plan: 0, info: {what: 'Kısa bir arama.', why: 'Az önce “akşam olmadan” dedin.'}}),
    pil: () => T('pil', 'Pil al', {c: 'peach', group: 'Ev', plan: 0, info: {what: 'Kumandanın pili.', why: 'Az önce “kumandanın pili bitmiş” dedin.'}}),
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
    // a full day is not made fuller: with more than six things on you today the bot pulls nothing quiet into today
    // (undated picks stay in Bekleyenler, near deadlines stay in Teslimler). Density adapts by stacking.
    const onYou = e => e.type === 'stack' ? e.items.reduce((n, x) => n + onYou(x), 0) : e.type === 'pin' ? (e.share ? 1 : 0) : (entryOpen(e) ? 1 : 0);
    const dense = today.reduce((n, e) => n + onYou(e), 0) > 6;
    // a thing with no measure stays quietly in today from three days before its date
    if (!dense) list.filter(t => !t.spread && t.plan == null && t.due && t.due.d > 0 && t.due.d <= 3).forEach(t => today.push(th(t, 'soon')));
    if (!dense) list.filter(t => isUndated(t) && t.pick).forEach(t => today.push(th(t, 'quiet')));
    const waiting = list.filter(t => isUndated(t) && (dense || !t.pick));
    if (waiting.length) today.push(stack('stack:wait', 'wait', 'Bekleyenler', waiting.map(t => th(t, 'wait'))));

    const dues = list.filter(t => t !== pinned && t.plan == null && t.due && (t.spread ? t.spread.today === 0 : t.due.d > (dense ? 0 : 3))).sort((a, b) => a.due.d - b.due.d);
    // deadlines no longer stack at the bottom (pass 5): they live in the strip near the top
    dues.forEach(t => { if (!byKey.has(t.id)) { const e = th(t, 'due'); where.set(e.key, 'strip'); } });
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
    const dls = list.filter(t => t.due && t.due.d >= 0 && t.state === 'open' && !(t.spread && t.state !== 'open')).sort((a, b) => a.due.d - b.due.d || (a.due.at > b.due.at ? 1 : -1));
    return {today, coming, where, byKey, sentence, sub, dense, dls};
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
  OLI.themes = () => REG.map(t => ({id: t.id, name: t.name || t.id, notes: typeof t.notes === 'string' ? t.notes : ''}));

  /* =====================================================================
     the motion runtime: spring channels (SYSTEMS.md §1)
     Every value that moves in space or size is a channel {x, v, t}: value, velocity, target. A new target
     keeps the value and the velocity, so a reversed motion never stops and restarts. Channels per element:
     x y (px), sx sy (scale), o (opacity), h (height px), clip (visible height px of a card), ps (press scale,
     written to the independent `scale` property), st (scrollTop). Integrated at fixed 1/240 s sub-steps.
     ===================================================================== */
  const SPRINGS = {press: [.18, 0], quick: [.24, 0], settle: [.36, .08], pop: [.38, .06], popClose: [.30, 0], stack: [.42, .04],
    travel: [.62, .12], carry: [.20, 0], land: [.40, .15], menu: [.30, 0], scene: [.48, 0], scroll: [.70, 0]};
  const SPRING_RANGE = {press: [[.14, .24], [0, .1]], quick: [[.18, .36], [0, .15]], settle: [[.26, .48], [0, .2]], pop: [[.26, .48], [0, .15]], popClose: [[.24, .40], [0, .1]],
    stack: [[.28, .52], [0, .12]], travel: [[.50, .80], [0, .3]], carry: [[.14, .28], [0, 0]], land: [[.30, .52], [0, .25]], menu: [[.24, .40], [0, .1]], scene: [[.36, .60], [0, 0]], scroll: [[.55, .85], [0, 0]]};
  // a theme without motion.springs tunes durations through its d-* tokens: each spring scales with the token it belongs to
  const SPRING_TOKEN = {quick: 'quick', settle: 'quick', press: null, pop: 'pop', popClose: 'pop', stack: 'stack', travel: 'travel', carry: null, land: 'pop', menu: 'quick', scene: 'pop', scroll: 'travel'};
  const TOKEN_BASE = {quick: 240, pop: 340, stack: 380, travel: 620};
  OLI.SPRINGS = SPRINGS; OLI.SPRING_RANGE = SPRING_RANGE;
  const springOf = (dur, bounce) => ({k: Math.pow(2 * Math.PI / dur, 2), c: 4 * Math.PI * (1 - bounce) / dur, dur});
  const REST = {rot: .3, w: .5, x: .5, y: .5, h: .5, clip: .5, st: .5, sx: .002, sy: .002, o: .002, ps: .002};
  const FX = {
    els: new Set(), raf: 0, last: 0,
    chans(el) { return el._oc || (el._oc = {}); },
    read(el, p) {
      if (p === 'o') return +getComputedStyle(el).opacity;
      if (p === 'h') return el.getBoundingClientRect().height / ((el.getBoundingClientRect().width / (el.offsetWidth || 1)) || 1);
      if (p === 'clip') return el.offsetHeight;
      if (p === 'w') return el.offsetWidth;
      if (p === 'st') return el.scrollTop;
      if (p === 'sx' || p === 'sy' || p === 'ps') return 1;
      if (p === 'rot') return parseFloat(getComputedStyle(el).rotate) || 0;
      return 0;
    },
    // set values at once (no motion); keeps channels in sync so the next motion starts from here
    set(el, props) {
      const C = FX.chans(el);
      for (const [p, v] of Object.entries(props)) { const ch = C[p] || (C[p] = {x: v, v: 0, t: v, k: 0, c: 0}); ch.x = ch.t = v; ch.v = 0; ch.rest = true; }
      FX.write(el);
    },
    to(el, props, spring, opt = {}) {
      if (el._od) { clearTimeout(el._od); el._od = 0; }
      if (opt.delay > 0) {
        // a staggered start: the start values apply now, the motion starts later
        const prev = el._om; if (prev) { el._om = null; if (prev.resolve) prev.resolve({done: false}); }
        if (opt.from) FX.set(el, opt.from);
        const pd = new Promise(res => {
          const hold = el._om = {pending: true, resolve: res};
          el._od = setTimeout(() => { el._od = 0; if (el._om === hold) el._om = null; FX.to(el, props, spring, Object.assign({}, opt, {delay: 0, from: null})).then(res); }, opt.delay);
        });
        pd.at = () => pd;
        return pd;
      }
      // script animations on the same element would fight the springs; CSS ones (a theme's glow, a blink) stay
      el.getAnimations().forEach(a => { if (!(window.CSSAnimation && a instanceof CSSAnimation) && !(window.CSSTransition && a instanceof CSSTransition)) a.cancel(); });
      const C = FX.chans(el), from = opt.from || {}, vel = opt.vel || {};
      let lead = null, span = 0;
      for (const [p, t] of Object.entries(props)) {
        let ch = C[p];
        if (!ch) ch = C[p] = {x: from[p] != null ? from[p] : FX.read(el, p), v: 0};
        else if (from[p] != null && ch.rest) ch.x = from[p];
        if (vel[p] != null) ch.v = vel[p];
        ch.t = t; ch.k = spring.k; ch.c = spring.c; ch.x0 = ch.x; if (ch.rest) ch.fresh = true; ch.rest = false; ch.crossed = false;
        const d = Math.abs(t - ch.x) / (p === 'o' || p === 'sx' || p === 'sy' || p === 'ps' ? .01 : 1);
        if (d >= span) { span = d; lead = p; }
      }
      const prev = el._om;
      const m = el._om = {lead, cues: [], clear: opt.clear, onContact: opt.contact || null};
      if (prev && prev.resolve) prev.resolve({done: false});
      const pr = new Promise(res => { m.resolve = res; });
      pr.at = q => new Promise(res => { if (el._om !== m) return res(false); m.cues.push({q, res}); });
      FX.els.add(el);
      if (!FX.raf) { FX.last = performance.now(); FX.raf = requestAnimationFrame(FX.tick); }
      FX.write(el);
      return pr;
    },
    tick(now) {
      FX.raf = 0;
      // a dropped frame is not integrated whole: at most two frames per tick, and a motion that starts from
      // rest takes one frame on its first tick, so a busy first frame never makes the bot leap (pass 4)
      let dt = Math.min(.034, Math.max(0, (now - FX.last) / 1000)); FX.last = now;
      const h = 1 / 240;
      for (const el of FX.els) {
        if (!el.isConnected) { FX.els.delete(el); const m = el._om; if (m && m.resolve) { el._om = null; m.resolve({done: false}); } continue; }
        const C = el._oc, m = el._om;
        if (!C) { FX.els.delete(el); if (m && el._om === m && !m.pending) { el._om = null; m.cues.forEach(c => c.res(true)); m.resolve({done: true}); } continue; }
        let moving = false;
        for (const [p, ch] of Object.entries(C)) {
          if (ch.rest) continue;
          const cdt = ch.fresh ? Math.min(dt, 1 / 60) : dt; ch.fresh = false;
          for (let s = cdt; s > 1e-6; s -= h) {
            const st = Math.min(h, s), a = -ch.k * (ch.x - ch.t) - ch.c * ch.v;
            ch.v += a * st; ch.x += ch.v * st;
          }
          if (!ch.crossed && (ch.x0 - ch.t) * (ch.x - ch.t) <= 0) ch.crossed = true;
          if (Math.abs(ch.x - ch.t) < REST[p] && Math.abs(ch.v) < (REST[p] < .1 ? .02 : 2)) { ch.x = ch.t; ch.v = 0; ch.rest = true; }
          else moving = true;
        }
        FX.write(el);
        if (m && m.lead) {
          const ch = C[m.lead] || {x: 0, x0: 0, t: 0, rest: true}, span = Math.abs(ch.x0 - ch.t), prog = span ? Math.min(1, 1 - Math.abs(ch.x - ch.t) / span) : 1;
          m.cues = m.cues.filter(c => { if (prog >= c.q || ch.rest) { c.res(true); return false; } return true; });
          if (m.onContact && (ch.crossed || ch.rest || prog >= .92)) { const f = m.onContact; m.onContact = null; f(); }
        }
        if (!moving) {
          FX.els.delete(el);
          if (m && el._om === m) { el._om = null; if (m.clear) FX.clear(el); m.cues.forEach(c => c.res(true)); if (m.resolve) m.resolve({done: true}); }
        }
      }
      if (FX.els.size) FX.raf = requestAnimationFrame(FX.tick);
    },
    write(el) {
      const C = el._oc;
      if (!C) return;
      const v = p => C[p] ? C[p].x : null;
      if (C.x || C.y || C.sx || C.sy) el.style.transform = `translate(${(v('x') || 0).toFixed(2)}px,${(v('y') || 0).toFixed(2)}px) scale(${(v('sx') ?? 1).toFixed(4)},${(v('sy') ?? v('sx') ?? 1).toFixed(4)})`;
      if (C.o) el.style.opacity = Math.max(0, Math.min(1, C.o.x)).toFixed(3);
      if (C.h) el.style.height = Math.max(0, C.h.x).toFixed(2) + 'px';
      if (C.w) el.style.width = Math.max(0, C.w.x).toFixed(2) + 'px';
      if (C.clip) el.style.clipPath = `inset(0 0 ${Math.max(0, el.offsetHeight - C.clip.x).toFixed(1)}px 0 round var(--o-r-pop))`;
      if (C.ps) el.style.scale = C.ps.x.toFixed(4);
      if (C.rot) el.style.rotate = C.rot.x.toFixed(2) + 'deg';
      if (C.st) el.scrollTop = C.st.x;
    },
    // a motion that ended: drop the channels and the inline styles they wrote
    clear(el, props) {
      const C = el._oc; if (!C) return;
      const ps = props || Object.keys(C);
      ps.forEach(p => delete C[p]);
      if (!C.x && !C.y && !C.sx && !C.sy) el.style.transform = '';
      if (!C.o) el.style.opacity = '';
      if (!C.h) el.style.height = '';
      if (!C.w) el.style.width = '';
      if (!C.clip) el.style.clipPath = '';
      if (!C.ps) el.style.scale = '';
      if (!C.rot) el.style.rotate = '';
      if (!Object.keys(C).length) el._oc = null;
    },
    // move a channel's value by d without touching its velocity (a layout change under a moving element)
    shift(el, d) {
      const C = FX.chans(el);
      for (const [p, v] of Object.entries(d)) { if (!v) continue; const ch = C[p]; if (ch) { ch.x += v; ch.x0 = ch.x; } else C[p] = {x: v, v: 0, t: 0, rest: true, k: 0, c: 0}; }
      FX.write(el);
    },
    moving: el => !!(el && el._oc && Object.values(el._oc).some(c => !c.rest)),
    vel: (el, p) => (el && el._oc && el._oc[p]) ? el._oc[p].v : 0,
    val: (el, p) => (el && el._oc && el._oc[p]) ? el._oc[p].x : null
  };
  OLI.FX = FX;

  // a tiny sequencer: after / cue / stagger (nearest the cause first). Steps scheduled by a seq that was
  // dropped never start, so an interrupted choreography does not keep firing.
  function makeSeq(alive) {
    const q = {
      alive,
      after: (p, fn) => Promise.resolve(p).then(r => alive() ? fn(r) : null),
      cue: (p, at, fn) => (p && p.at ? p.at(at) : Promise.resolve(p)).then(() => alive() ? fn() : null),
      stagger: (items, fn, step = 28, cap = 168) => Promise.all(items.map((it, i) => new Promise(res => setTimeout(() => res(alive() ? fn(it, i) : null), Math.min(cap, i * step)))))
    };
    return q;
  }

  /* =====================================================================
     default motion: a theme may replace any of these (see THEME_API.md)
     each is called with `this` = ctx (and ctx as the last argument); each returns a promise
     ===================================================================== */
  const T_OF = (r, el) => `translate(${r.x}px,${r.y}px) scale(${r.w / (el.offsetWidth || 1)},${r.h / (el.offsetHeight || 1)})`;
  const done = a => a && a.finished ? a.finished.catch(noop) : Promise.resolve();
  const cur = el => { const cs = getComputedStyle(el); return {t: cs.transform === 'none' ? 'none' : cs.transform, o: +cs.opacity}; };
  // cancel script animations only: a theme's CSS animations (a glow, a blink) are not motion state
  const isCSSAnim = a => (window.CSSAnimation && a instanceof CSSAnimation) || (window.CSSTransition && a instanceof CSSTransition);
  const stop = els => els.forEach(e => e && e.getAnimations().forEach(a => { if (!isCSSAnim(a)) a.cancel(); }));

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
      // the home stays where it is; the stage (with its blurring veil) comes forward over it and leaves again
      if (to === 'stage') return done(L.stage.animate([{opacity: 0, visibility: 'visible'}, {opacity: 1, visibility: 'visible'}], {duration: d, easing: e}));
      return done(L.stage.animate([{opacity: 1, visibility: 'visible'}, {opacity: 0, visibility: 'visible'}], {duration: d * .8, easing: e}));
    }
  };
  OLI.legacy = DEF;

  /* the five main motions on the spring runtime (the default for any theme that defines no motion hook).
     Same contract as the legacy hooks above: real elements, root-px rects, a promise that never rejects. */
  const SDEF = Object.assign({}, DEF, {
    // row → done/dropped form: the height travels from the old row's, the dot fills with weight; contact at the fill
    settle(el, from) {
      const c = this, to = c.rel(el), dot = el.querySelector('.o-mark-dot');
      if (c.reduced) { c.contact(el); return c.to(el, {o: 1}, 'quick', {from: {o: .4}, clear: true}); }
      el.style.overflow = 'hidden';
      // the hook ends when both the height and the mark's fill rest, so the contact is never pre-empted
      // contact at the fill's peak weight: half way home (≈ 110 ms), as SYSTEMS §1 names it
      const pd = dot ? c.to(dot, {sx: 1, sy: 1}, 'settle', {from: {sx: 1.7, sy: 1.7}, clear: true}) : (c.contact(el), null);
      if (pd) pd.at(.5).then(() => c.contact(el));
      const ph = c.to(el, {h: to.h, y: 0}, 'settle', {from: {h: from ? from.h : to.h, y: from ? from.y - to.y : 0}, clear: true}).then(r => { el.style.overflow = ''; return r; });
      return Promise.all([ph, pd]).then(r => r[0]);
    },
    unsettle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.to(el, {o: 1}, 'quick', {from: {o: .4}, clear: true});
      el.style.overflow = 'hidden';
      return c.to(el, {h: to.h}, 'settle', {from: {h: from ? from.h : to.h}, clear: true}).then(r => { el.style.overflow = ''; return r; });
    },
    // the card grows out of the row: it starts at the row's place and height (uniform, never squashed) and its
    // clip opens to the full card; closing reverses from wherever it is, with its velocity
    pop(el, from, open) {
      const c = this, to = c.rel(el), live = c.moving(el);
      const at = from ? {x: from.x - to.x, y: from.y - to.y, clip: Math.max(24, from.h)} : {x: 0, y: 12, clip: to.h * .6};
      if (c.reduced) return c.to(el, {o: open ? 1 : 0}, 'quick', {from: live ? null : {o: open ? 0 : 1}});
      if (open) {
        el.classList.add('is-veiled');
        const p = c.to(el, {x: 0, y: 0, clip: to.h, o: 1}, 'pop', {from: live ? null : Object.assign({o: .6}, at), clear: true});
        p.at(.4).then(() => el.classList.remove('is-veiled'));
        return p;
      }
      el.classList.add('is-veiled');
      const p = c.to(el, {x: at.x, y: at.y, clip: at.clip}, 'popClose');
      p.at(.55).then(() => c.to(el, {x: at.x, y: at.y, clip: at.clip, o: 0}, 'popClose'));
      return p.then(() => c.to(el, {o: 0}, 'quick'));
    },
    // a stack opens: the body grows from the height it has now (0, or mid-gather), the things travel out of the
    // title nearest first; a spread called mid-gather just reverses every channel
    spread(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = c.val(body, 'h') != null ? c.val(body, 'h') : (stack._h0 || 0);
      body.style.height = 'auto';
      const h1 = body.scrollHeight, tr = c.rel(title);
      body.style.height = h0 + 'px';
      if (c.reduced) { body.style.height = ''; c.clear(body); kids.forEach(k => c.to(k, {o: 1}, 'quick', {from: {o: 0}, clear: true})); return Promise.resolve({done: true}); }
      body.style.overflow = 'hidden';
      const a = c.to(body, {h: h1}, 'stack', {from: {h: h0}});
      // container, children and chevron on the same spring: one motion, nothing snapping
      const chev = title.querySelector('.o-stack-chev, .o-shape-chev');
      if (chev) c.to(chev, {rot: 180}, 'stack', {from: c.moving(chev) ? null : {rot: c.val(chev, 'rot') != null ? c.val(chev, 'rot') : 0}, clear: true});
      kids.forEach((k, i) => {
        // the rail's rows are lines of one timeline: they unroll a short way instead of leaving the title
        const r = c.rel(k), rail = stack.dataset.stack === 'shape', dy = rail ? -10 : tr.y + 6 - (r.y - (c.val(k, 'y') || 0));
        c.to(k, {y: 0, sx: 1, o: 1}, 'stack', {from: c.moving(k) ? null : {y: dy, sx: rail ? 1 : .94, o: 0}, delay: c.moving(k) ? 0 : c.stagger(i), clear: true});
      });
      return a.then(r => { if (r.done) { c.clear(body); body.style.overflow = ''; } return r; });
    },
    // a stack closes: the things travel into the title farthest first, the body folds to 0; end state held
    gather(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = c.val(body, 'h') != null ? c.val(body, 'h') : body.getBoundingClientRect().height / c.scale(), tr = c.rel(title), n = kids.length;
      if (c.reduced) return c.to(body, {o: 0}, 'quick').then(r => { c.clear(body); return r; });
      body.style.overflow = 'hidden';
      kids.forEach((k, i) => {
        const r = c.rel(k), rail = stack.dataset.stack === 'shape', dy = rail ? -10 : tr.y + 6 - (r.y - (c.val(k, 'y') || 0));
        c.to(k, {y: dy, sx: rail ? 1 : .92, o: 0}, 'stack', {delay: c.stagger(n - 1 - i) * .6});
      });
      const chev = title.querySelector('.o-stack-chev, .o-shape-chev');
      if (chev) c.to(chev, {rot: 0}, 'stack', {from: c.moving(chev) ? null : {rot: 180}});
      return c.to(body, {h: 0}, 'stack', {from: {h: h0}, contact: () => c.contact(stack)});
    },
    // a thing leaves the bot and lands in its slot; contact at the first crossing
    land(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) { c.contact(el); return c.to(el, {o: 1}, 'quick', {from: {o: 0}, clear: true}); }
      const fx = from ? from.x + from.w / 2 - (to.x + to.w / 2) : 0, fy = from ? from.y + from.h / 2 - (to.y + to.h / 2) : -10;
      c.to(el, {o: 1}, 'quick', {from: {o: 0}});
      return c.to(el, {x: 0, y: 0, sx: 1, sy: 1, o: 1}, 'land', {from: {x: fx, y: fy, sx: .35, sy: .35}, clear: true, contact: () => c.contact(el)});
    },
    // the menu's height follows its parts on the menu spring; the parts arrive as a quick fade
    menuStep(menu, dir, prevH) {
      const c = this, was = c.val(menu, 'h');
      menu.style.height = '';
      const h = menu.offsetHeight;
      if (was != null) menu.style.height = was + 'px';
      if (c.reduced) return c.to(menu, {o: 1}, 'quick', {from: {o: 0}, clear: true});
      menu.style.overflow = 'hidden';
      [...menu.children].forEach((p, i) => p.animate([{opacity: 0, transform: `translateY(${dir === 'back' ? -6 : 8}px)`}, {opacity: 1, transform: 'none'}],
        {duration: c.dur('quick'), delay: 20 + i * 26, easing: c.ease('enter'), fill: 'backwards'}));
      return c.to(menu, {h}, 'menu', {from: c.moving(menu) ? null : {h: prevH}, clear: true}).then(r => { menu.style.overflow = ''; return r; });
    },
    // the bot (or a thing going into a gathered stack) travels; the target is the rect, scale = w / own width.
    // A thing shrinks into the stack title instead of fading where it was (SYSTEMS §1, point 5).
    travel(el, from, to, o = {}) {
      const c = this, w = el.offsetWidth || 1;
      const T = r => ({x: r.x, y: r.y, sx: r.w / w, sy: r.h / (el.offsetHeight || 1)});
      if (c.reduced) { c.set(el, T(to)); return Promise.resolve({done: true}); }
      if (!c.moving(el)) c.set(el, T(from));
      if (o.kind === 'thing') {
        const p = c.to(el, T(to), 'stack');
        p.at(.6).then(() => c.to(el, Object.assign(T(to), {o: 0}), 'quick'));
        return p;
      }
      // the path bows a little, perpendicular to the way (character.arc): a second channel on the body
      const body = el.querySelector('.o-bot-body'), d = Math.hypot(to.x - from.x, to.y - from.y), A = Math.min(40, d * .08) * ((c.character && c.character.arc != null) ? c.character.arc : .5);
      const p = c.to(el, T(to), 'travel', {contact: () => c.contact(el)});
      if (body && A > 2) {
        const nx = -(to.y - from.y) / d, ny = (to.x - from.x) / d, side = ny > 0 ? -1 : 1;
        c.to(body, {x: nx * A * side, y: ny * A * side}, 'land');
        p.at(.4).then(() => c.to(body, {x: 0, y: 0}, 'travel', {clear: true}));
      }
      return p;
    }
  });
  OLI.defaults = DEF;

  /* =====================================================================
     the bot rig (SYSTEMS.md §3): one creature, many coats. Core computes expression channels every frame
     from three layers (mood · locomotion · gesture); a skin only draws them. Eyes are fixed: two short
     rounded strokes, nothing else on the face. The owner may choose form and colour; the rest stays.
     ===================================================================== */
  const BOT_DESIGNS = {
    cakil: {name: 'Çakıl', form: 'pebble', aspect: 1.14, round: 2.6, material: 'matte', light: 'top', glow: .2, eyes: {spacing: .34, height: .52, slant: 4, length: .13}, color: 'sand', size: 56, weight: 1.25},
    damla: {name: 'Damla', form: 'drop', aspect: .9, round: 2, material: 'soft', light: 'rim', glow: .3, eyes: {spacing: .26, height: .56, slant: 2, length: .13}, color: 'sky', size: 52, weight: .8},
    fener: {name: 'Fener', form: 'lantern', aspect: 1, round: 3.4, material: 'glow', light: 'inner', glow: .6, eyes: {spacing: .24, height: .42, slant: 0, length: .14}, color: 'butter', size: 54, weight: 1},
    bulut: {name: 'Bulut', form: 'puff', aspect: 1.2, round: 2, material: 'soft', light: 'top', glow: .25, eyes: {spacing: .36, height: .5, slant: 8, length: .12}, color: 'lilac', size: 58, weight: .9},
    // pass 5: the Kil skin's bot, from the material study: soft apricot clay, bead eyes with a catchlight, blush
    kil: {name: 'Kil', form: 'clay', aspect: 1.1, round: 2.3, material: 'clay', light: 'top', glow: .18, eyes: {spacing: .31, height: .47, slant: 0, length: .2, style: 'bead'}, color: 'apricot', size: 56, weight: 1.1},
    kor: {name: 'Kor', form: 'ember', aspect: 1, round: 2, material: 'glow', light: 'inner', glow: .8, eyes: {spacing: .28, height: .5, slant: 3, length: .1, open: .8}, color: 'peach', size: 46, weight: .85}
  };
  OLI.BOT_DESIGNS = BOT_DESIGNS;
  // mood → channel targets (open, glow, breath period s, gaze, tilt, lean offset)
  // posture carries the mood at real size (lead's review): grow (scale), leanTo (deg toward the speaker),
  // turn (a slow inner turn), sink (px), bobK (how much it breathes). Resting is still.
  const MOODS = {
    idle: {open: 1, glow: .35, breath: 5.5, drift: 1, grow: 1, bobK: .45},
    attend: {open: 1.05, glow: .45, breath: 4.5, gx: -.55, gy: .1, drift: .3, grow: 1.02, leanTo: -3, bobK: .5},
    listen: {open: 1.18, glow: .5, breath: 2.4, gx: .6, gy: -.05, leanTo: 9, drift: 0, voice: 1, grow: 1.1, bobK: .7},
    wait: {open: .95, glow: .3, breath: 5, gx: .2, gy: -.7, drift: .4, grow: .97, sink: 2, leanTo: -2, bobK: .4},
    think: {open: .6, glow: .4, breath: 1.6, gx: -.75, gy: -.9, tilt: -6, turn: 7, pulse: 1, drift: 0, grow: .93, bobK: .6},
    speak: {open: 1, glow: .45, breath: 3.2, gx: .6, gy: .15, drift: 0, voice: .8, talk: 1, grow: 1.02, pump: .09, bobK: .5},
    sleep: {open: .5, glow: .2, breath: 8, drift: .2},
    offline: {open: .4, glow: .15, breath: 6, tilt: 0, drop: 4, drift: 0}
  };
  // a colour as rgb, from a token value (hex or any CSS colour)
  const rgbOf = (() => { let cv; return c => {
    c = (c || '').trim(); const m = /^#?([0-9a-f]{6})$/i.exec(c);
    if (m) { const n = parseInt(m[1], 16); return [n >> 16, (n >> 8) & 255, n & 255]; }
    cv = cv || document.createElement('canvas').getContext('2d'); cv.fillStyle = '#000'; cv.fillStyle = c || '#ccc'; const h = cv.fillStyle;
    return /^#/.test(h) ? rgbOf(h) : (h.match(/\d+/g) || [200, 200, 200]).slice(0, 3).map(Number);
  }; })();
  const mixRGB = (a, b, q) => a.map((v, i) => Math.round(v + (b[i] - v) * q));
  const css = c => `rgb(${c.join(',')})`;
  // two-octave value noise for breath and drift: it never ticks like a metronome
  const vnoise = (() => { const r = Array.from({length: 64}, () => Math.random()); const n = x => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return r[i & 63] * (1 - u) + r[(i + 1) & 63] * u; }; return x => (n(x) * .67 + n(x * 2.1 + 17) * .33) * 2 - 1; })();
  let rigN = 0;
  // superellipse outline, as an SVG path in a 100×100 box
  function superPath(aspect, round, k = 1) {
    const a = 40 * Math.min(1, aspect) * k, b = 40 / Math.max(1, aspect) * k, pts = [];
    for (let i = 0; i < 64; i++) { const t = i / 64 * Math.PI * 2, c = Math.cos(t), s = Math.sin(t);
      pts.push([50 + a * Math.sign(c) * Math.pow(Math.abs(c), 2 / round), 52 + b * Math.sign(s) * Math.pow(Math.abs(s), 2 / round)]); }
    return 'M' + pts.map(p => p[0].toFixed(2) + ' ' + p[1].toFixed(2)).join('L') + 'Z';
  }
  // the clay body: rounder above, fuller below (the study's 50/50/46/46 · 58/58/42/42 radii)
  function clayPath() {
    const x0 = 6, x1 = 94, y0 = 14, y1 = 96, w = x1 - x0, h = y1 - y0, ty = h * .58, by = h * .42, k = .5523;
    const mx = (x0 + x1) / 2, my = y0 + ty;
    return `M${x0} ${my}C${x0} ${my - ty * k} ${mx - w / 2 * k} ${y0} ${mx} ${y0}C${mx + w / 2 * k} ${y0} ${x1} ${my - ty * k} ${x1} ${my}`
      + `C${x1} ${my + by * k} ${mx + w * .46 * k} ${y1} ${mx} ${y1}C${mx - w * .46 * k} ${y1} ${x0} ${my + by * k} ${x0} ${my}Z`;
  }
  function dropPath(aspect, tip) {
    // a round body with a soft tip upward; tip = horizontal offset of the tip (secondary motion)
    const w = 38 * aspect, cy = 58, r = w;
    return `M${50 - r} ${cy}C${50 - r} ${cy + r * .78} ${50 - r * .55} ${cy + r} 50 ${cy + r}C${50 + r * .55} ${cy + r} ${50 + r} ${cy + r * .78} ${50 + r} ${cy}`
      + `C${50 + r} ${cy - r * .62} ${54 + tip} ${cy - r * 1.05} ${50 + tip} ${cy - r * 1.32}C${46 + tip} ${cy - r * 1.05} ${50 - r} ${cy - r * .62} ${50 - r} ${cy}Z`;
  }
  // a rig draws into a host box; opts = {design, color (rgb), skin?, reduced()}
  function makeRig(host, opts) {
    if (opts.design === 'kil' && !opts.skin) return CLAY.make(host, opts);
    const id = 'oli-rig-' + (++rigN), R0 = {};
    let D = BOT_DESIGNS[opts.design] || BOT_DESIGNS.cakil, col = opts.color || [205, 190, 155];
    let mood = 'idle', gest = null, loc = {vx: 0, vy: 0, travel: null}, level = 0, levelT = 0;
    const ch = {open: 1, gazeX: 0, gazeY: 0, tilt: 0, lean: 0, sx: 1, sy: 1, bob: 0, glow: .35, level: 0, scale: 1, blink: 1, tip: 0, after: 0, gy: 0, stretch: 0, dir: 0};
    let nextBlink = 2 + Math.random() * 3, blinkT = -1, dbl = false, driftT = 0, drift = {x: 0, y: 0}, last = 0, raf = 0, running = false, gazeLead = null;
    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    svg.setAttribute('viewBox', '0 0 100 100'); svg.setAttribute('aria-hidden', 'true'); svg.setAttribute('class', 'o-rig');
    host.appendChild(svg);
    let parts = {};
    function build() {
      const e = D.eyes, body = col, deep = mixRGB(body, [17, 18, 19], .78), hi = mixRGB(body, [255, 255, 255], .45), lo = mixRGB(body, [10, 10, 12], .22);
      const grad = D.material === 'matte' ? `<linearGradient id="${id}-f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${css(mixRGB(body, [255, 255, 255], D.light === 'top' ? .16 : .06))}"/><stop offset="1" stop-color="${css(lo)}"/></linearGradient>`
        : D.material === 'soft' ? `<radialGradient id="${id}-f" cx="38%" cy="30%" r="78%"><stop offset="0" stop-color="${css(hi)}"/><stop offset=".55" stop-color="${css(body)}"/><stop offset="1" stop-color="${css(lo)}"/></radialGradient>`
        : `<radialGradient id="${id}-f" cx="50%" cy="48%" r="60%"><stop offset="0" stop-color="${css(mixRGB(body, [255, 255, 255], .55))}"/><stop offset=".6" stop-color="${css(body)}"/><stop offset="1" stop-color="${css(body)}" stop-opacity="${D.form === 'ember' ? 0 : 1}"/></radialGradient>`;
      const clayDefs = D.material === 'clay' ? `<radialGradient id="${id}-c" cx="46%" cy="40%" r="62%"><stop offset="0" stop-color="${css(mixRGB(body, [255, 255, 255], .28))}"/><stop offset=".52" stop-color="${css(body)}"/><stop offset="1" stop-color="${css(mixRGB(body, [120, 50, 40], .28))}"/></radialGradient>`
        + `<radialGradient id="${id}-h" cx="32%" cy="22%" r="48%"><stop offset="0" stop-color="#fffaf2" stop-opacity=".46"/><stop offset="1" stop-color="#fffaf2" stop-opacity="0"/></radialGradient>`
        + `<radialGradient id="${id}-s" cx="70%" cy="78%" r="60%"><stop offset="0" stop-color="#8c422c" stop-opacity=".4"/><stop offset="1" stop-color="#8c422c" stop-opacity="0"/></radialGradient>` : '';
      const bodyEl = D.form === 'clay'
        ? `<g class="o-rig-clay"><path class="o-rig-shape" fill="url(#${id}-c)" d=""/><path class="o-rig-shape2" fill="url(#${id}-s)" d=""/><path class="o-rig-shape3" fill="url(#${id}-h)" d=""/>`
          + `<ellipse cx="22" cy="66" rx="7" ry="3.6" fill="rgba(236,140,138,.24)" filter="url(#${id}-fz)"/><ellipse cx="78" cy="66" rx="7" ry="3.6" fill="rgba(236,140,138,.24)" filter="url(#${id}-fz)"/></g>`
        : D.form === 'puff'
        ? `<g class="o-rig-puff" fill="url(#${id}-f)" ${D.material === 'soft' ? `filter="url(#${id}-fz)"` : ''}><circle class="l0" cx="32" cy="58" r="24"/><circle class="l1" cx="54" cy="44" r="27"/><circle class="l2" cx="70" cy="60" r="21"/><rect x="22" y="56" width="56" height="26" rx="13"/></g>`
        : D.form === 'ember' ? `<circle class="o-rig-shape" cx="50" cy="52" r="42" fill="url(#${id}-f)"/>`
        : `<path class="o-rig-shape" fill="url(#${id}-f)" d=""/>`;
      svg.innerHTML = `<defs>${grad}${clayDefs}<radialGradient id="${id}-g"><stop offset="0" stop-color="${css(mixRGB(body, [255, 255, 255], .3))}" stop-opacity=".7"/><stop offset="1" stop-color="${css(body)}" stop-opacity="0"/></radialGradient>`
        + `<filter id="${id}-fz" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="1.1"/></filter></defs>`
        + `<ellipse class="o-rig-shadow" cx="50" cy="96" rx="26" ry="3.2" fill="rgba(0,0,0,.35)"/>`
        + `<circle class="o-rig-glow" cx="50" cy="52" r="50" fill="url(#${id}-g)"/>`
        + (D.form === 'ember' ? `<circle class="o-rig-after" cx="50" cy="52" r="30" fill="url(#${id}-f)" opacity="0"/>` : '')
        + `<g class="o-rig-body">${bodyEl}`
        + (D.light === 'rim' ? `<path class="o-rig-rim" d="" fill="none" stroke="${css(hi)}" stroke-width="1.4" opacity=".55"/>` : '')
        + (D.material !== 'glow' && D.material !== 'clay' ? `<ellipse class="o-rig-hi" cx="38" cy="${D.form === 'drop' ? 44 : 30}" rx="10" ry="4.5" fill="#fff" opacity="${D.material === 'matte' ? .1 : .32}"/>` : '')
        + (e.style === 'bead'
          ? `<g class="o-rig-eyes"><ellipse class="el" fill="#3b2431"/><ellipse class="er" fill="#3b2431"/><circle class="cl" r="1.7" fill="rgba(255,246,236,.9)"/><circle class="cr" r="1.7" fill="rgba(255,246,236,.9)"/></g></g>`
          : `<g class="o-rig-eyes" stroke="${css(deep)}" stroke-linecap="round" fill="none"><line class="el"/><line class="er"/></g></g>`);
      parts = {body: svg.querySelector('.o-rig-body'), shape: svg.querySelector('.o-rig-shape'), rim: svg.querySelector('.o-rig-rim'), glow: svg.querySelector('.o-rig-glow'),
        el: svg.querySelector('.el'), er: svg.querySelector('.er'), cl: svg.querySelector('.cl'), cr: svg.querySelector('.cr'), shape2: svg.querySelector('.o-rig-shape2'), shape3: svg.querySelector('.o-rig-shape3'), eyes: svg.querySelector('.o-rig-eyes'), lobes: [...svg.querySelectorAll('.o-rig-puff circle')], after: svg.querySelector('.o-rig-after'), shadow: svg.querySelector('.o-rig-shadow')};
      if (e.style !== 'bead') parts.eyes.setAttribute('stroke-width', (D.form === 'ember' ? 5.2 : 6.4).toFixed(1));
      host.dataset.botForm = D.form; host.dataset.botDesign = Object.keys(BOT_DESIGNS).find(k => BOT_DESIGNS[k] === D) || '';
    }
    build();
    function setMood(m) { if (MOODS[m]) mood = m; if (!running) run(want); }
    // one-shots blended over the mood: nod (a vertical squash), settle (arrival), wake, notice
    function gesture(name, info) {
      if (name === 'travel') { loc.travel = performance.now(); if (info && info.from && info.to) gazeLead = {x: Math.sign(info.to.x - info.from.x), y: Math.sign(info.to.y - info.from.y) * .6, until: performance.now() + 500}; return; }
      gest = {name, t0: performance.now(), dur: name === 'nod' ? 340 : name === 'settle' ? 420 : 380};
      if (!running) draw(0);
    }
    function velocity(vx, vy) { loc.vx = vx; loc.vy = vy; }
    // the voice: a level envelope, attack 40 ms, release 220 ms (the sketch synthesises it per word)
    function voice(v) { levelT = Math.max(levelT, v); }
    const ease = (c, t, k) => c + (t - c) * k;
    function step(t, dt) {
      const M = MOODS[mood], k = Math.min(1, dt * 7), now = performance.now(), wt = D.weight || 1;
      // voice envelope
      level += (levelT - level) * Math.min(1, dt / (levelT > level ? .04 : .22)); levelT = Math.max(0, levelT - dt * 2.2);
      ch.level = M.voice ? level * M.voice : ease(ch.level, 0, k);
      // gaze: mood target, slow drift at rest, leading toward a destination before travel
      driftT -= dt; if (driftT <= 0) { driftT = 2 + Math.random() * 4; drift = {x: (Math.random() * 2 - 1) * .6, y: (Math.random() * 2 - 1) * .35}; }
      let gx = (M.gx || 0) + drift.x * (M.drift || 0), gy = (M.gy || 0) + drift.y * (M.drift || 0);
      if (gazeLead && now < gazeLead.until) { gx = gazeLead.x; gy = gazeLead.y; } else gazeLead = null;
      ch.gazeX = ease(ch.gazeX, gx, Math.min(1, dt * 5)); ch.gazeY = ease(ch.gazeY, gy, Math.min(1, dt * 5));
      // blink every 3–7 s, a double blink one time in seven
      if (blinkT < 0 && (nextBlink -= dt) <= 0) { blinkT = 0; }
      if (blinkT >= 0) { blinkT += dt; const q = blinkT / .16; ch.blink = q < .5 ? 1 - q * 2 * .92 : .08 + (q - .5) * 2 * .92; if (q >= 1) { ch.blink = 1; blinkT = -1; nextBlink = dbl ? 3 + Math.random() * 4 : (dbl = Math.random() < .15) ? .12 : 3 + Math.random() * 4; if (nextBlink > .2) dbl = false; } }
      // breath: noise-driven, never a sine
      const br = vnoise(t / M.breath * 1.6);
      ch.bob = br * 1.4 * (M.bobK != null ? M.bobK : 1) + (M.drop || 0) + (M.sink || 0);
      // posture: grows toward a speaker, shrinks inward to think, pulses with its own words
      ch.grow = ease(ch.grow || 1, (M.grow || 1) + (M.pump || 0) * ch.level, Math.min(1, dt * (M.pump ? 16 : 4)));
      ch.turn = ease(ch.turn || 0, M.turn ? Math.sin(t * Math.PI * 2 / 2.8) * M.turn : 0, Math.min(1, dt * 3));
      const pulse = M.pulse ? (Math.sin(t * Math.PI * 2 / 1.6) * .1) : 0;
      ch.glow = ease(ch.glow, M.glow + .45 * ch.level + pulse + (D.glow - .35) * .5, k);
      // listening opens the eyes with the voice; speaking narrows them a little on each of its own words
      ch.open = ease(ch.open, M.open * (D.eyes.open || 1) + (M.talk ? -.22 : .25) * ch.level, Math.min(1, dt * (M.talk ? 14 : 7)));
      ch.tilt = ease(ch.tilt, (M.tilt || 0) + (M.sway ? vnoise(t * .7 + 40) * 3 : 0), k);
      // locomotion: lean into the velocity, stretch along the speed (heavier designs lean slower)
      const cha = opts.character(), vx = loc.vx, vy = loc.vy, sp = Math.hypot(vx, vy);
      const leanT = (cha.lean != null ? cha.lean : .5) * 2 * Math.max(-1, Math.min(1, vx / 900)) * 10 + (M.leanTo || 0);
      ch.lean = ease(ch.lean, leanT, Math.min(1, dt * 9 / wt));
      const st = .08 * (cha.squash != null ? cha.squash : .5) * 2 * Math.min(1, sp / 1300);
      ch.stretch = ease(ch.stretch || 0, st, Math.min(1, dt * 10)); ch.dir = sp > 30 ? Math.atan2(vy, vx) : (ch.dir || 0);
      ch.tip = ease(ch.tip, -Math.max(-1, Math.min(1, vx / 700)) * 8, Math.min(1, dt * 6)); // the drop's tip trails
      ch.after = ease(ch.after, D.form === 'ember' ? Math.min(1, sp / 900) : 0, Math.min(1, dt * 8));
      // gesture on top
      let gsx = 1, gsy = 1, gyo = 0;
      if (gest) { const q = (now - gest.t0) / gest.dur; if (q >= 1) gest = null; else { const w = Math.sin(q * Math.PI);
        if (gest.name === 'nod') { gsy = 1 - .07 * w; gsx = 1 + .04 * w; gyo = 2.4 * w; }
        else if (gest.name === 'settle') { const d = Math.sin(q * Math.PI * 2) * (1 - q); gsx = 1 + .06 * d; gsy = 1 - .06 * d; }
        else if (gest.name === 'wake' || gest.name === 'notice') { ch.open = Math.max(ch.open, 1.1); gyo = -2 * w; } } }
      ch.sx = gsx; ch.sy = gsy; ch.gy = gyo;
    }
    function draw(t) {
      const e = D.eyes, o = Math.max(.05, ch.open * ch.blink);
      const shape = parts.shape;
      if (shape && D.form === 'pebble') shape.setAttribute('d', R0.p || (R0.p = superPath(D.aspect, D.round)));
      if (shape && D.form === 'lantern') shape.setAttribute('d', R0.l || (R0.l = superPath(D.aspect, D.round, .98)));
      if (shape && D.form === 'clay') { const d = R0.c || (R0.c = clayPath()); shape.setAttribute('d', d); parts.shape2.setAttribute('d', d); parts.shape3.setAttribute('d', d); }
      if (shape && D.form === 'drop') shape.setAttribute('d', dropPath(D.aspect, ch.tip));
      if (parts.rim) parts.rim.setAttribute('d', D.form === 'drop' ? dropPath(D.aspect * .97, ch.tip) : (R0.p || superPath(D.aspect, D.round)));
      if (parts.lobes.length) parts.lobes.forEach((c, i) => c.setAttribute('r', ([24, 27, 21][i] * (1 + .035 * vnoise(t * 1.1 + i * 2.5))).toFixed(2)));
      const a = ch.dir * 180 / Math.PI, s = ch.stretch || 0;
      const gw = ch.grow || 1;
      parts.body.setAttribute('transform', `translate(0 ${(ch.bob + ch.gy).toFixed(2)}) rotate(${(ch.lean + (ch.turn || 0)).toFixed(2)} 50 60) translate(50 92) scale(${gw.toFixed(3)}) translate(-50 -92) translate(50 60) rotate(${a.toFixed(1)}) scale(${(1 + s).toFixed(3)} ${(1 - s * .7).toFixed(3)}) rotate(${(-a).toFixed(1)}) scale(${ch.sx.toFixed(3)} ${ch.sy.toFixed(3)}) translate(-50 -60)`);
      parts.glow.setAttribute('opacity', Math.max(0, Math.min(1, ch.glow * (D.material === 'glow' ? 1.25 : .7))).toFixed(3));
      parts.glow.setAttribute('r', (44 + 14 * ch.glow + 8 * ch.level).toFixed(1));
      if (parts.shadow) parts.shadow.setAttribute('opacity', (.9 - ch.bob * .06).toFixed(2));
      if (parts.after) { parts.after.setAttribute('opacity', (ch.after * .45).toFixed(2)); parts.after.setAttribute('cx', (50 - Math.cos(ch.dir) * 14 * ch.after).toFixed(1)); parts.after.setAttribute('cy', (52 - Math.sin(ch.dir) * 14 * ch.after).toFixed(1)); }
      // the eyes: two short strokes; open stretches them, gaze moves them, slant and tilt lean them inward
      const ey = (D.form === 'drop' ? 58 : 52) - 40 + e.height * 80 + ch.gazeY * 6, len = e.length * 100 * o, sl = (e.slant + ch.tilt) * Math.PI / 180;
      if (e.style === 'bead') {
        // bead eyes: dark ovals with a catchlight; openness is their height, gaze moves them
        [[parts.el, parts.cl, -1], [parts.er, parts.cr, 1]].forEach(([el, cl, side]) => {
          const cx = 50 + side * e.spacing * 50 + ch.gazeX * 5, cy = e.height * 100 + ch.gazeY * 4.5, ry = 9.6 * o, rx = 5.6;
          el.setAttribute('cx', cx.toFixed(2)); el.setAttribute('cy', cy.toFixed(2)); el.setAttribute('rx', rx); el.setAttribute('ry', Math.max(.6, ry).toFixed(2));
          el.setAttribute('transform', `rotate(${(ch.tilt * -side * .5).toFixed(1)} ${cx.toFixed(1)} ${cy.toFixed(1)})`);
          cl.setAttribute('cx', (cx + 1.4).toFixed(2)); cl.setAttribute('cy', (cy - ry * .45).toFixed(2)); cl.setAttribute('opacity', o > .35 ? 1 : 0);
        });
      } else
      [[parts.el, -1], [parts.er, 1]].forEach(([ln, side]) => {
        const cx = 50 + side * e.spacing * 50 + ch.gazeX * 6.5, dx = Math.sin(sl) * len / 2 * -side, dy = Math.cos(sl) * len / 2;
        ln.setAttribute('x1', (cx - dx).toFixed(2)); ln.setAttribute('y1', (ey - dy).toFixed(2)); ln.setAttribute('x2', (cx + dx).toFixed(2)); ln.setAttribute('y2', (ey + dy).toFixed(2));
      });
      // channels for a CSS skin
      const hs = host.style;
      hs.setProperty('--b-open', o.toFixed(3)); hs.setProperty('--b-gaze-x', ch.gazeX.toFixed(3)); hs.setProperty('--b-gaze-y', ch.gazeY.toFixed(3));
      hs.setProperty('--b-tilt', ch.tilt.toFixed(2) + 'deg'); hs.setProperty('--b-lean', ch.lean.toFixed(2) + 'deg'); hs.setProperty('--b-sx', ch.sx.toFixed(3)); hs.setProperty('--b-sy', ch.sy.toFixed(3));
      hs.setProperty('--b-bob', ch.bob.toFixed(2) + 'px'); hs.setProperty('--b-glow', ch.glow.toFixed(3)); hs.setProperty('--b-level', ch.level.toFixed(3));
      if (opts.skin && opts.skin.draw) { try { opts.skin.draw(Object.assign({}, ch, {open: o, mood}), t); } catch (er) { console.warn('OLI bot skin failed', er); opts.skin = null; } }
    }
    // the rig joins the quality ladder: Q1 breathes at 30 fps, Q0 holds a still pose
    let qual = 3, want = false, lastDraw = 0;
    function frame(now) {
      raf = 0;
      const t = now / 1000, dt = last ? Math.min(.05, t - last) : 0;
      if (qual === 1 && t - lastDraw < 1 / 30 - .004) { if (running) raf = requestAnimationFrame(frame); return; }
      last = t; lastDraw = t;
      step(t, dt); draw(t);
      if (running) raf = requestAnimationFrame(frame);
    }
    function quality(q) { qual = q; run(want); }
    function run(on) {
      want = on;
      on = on && !opts.reduced() && qual > 0;
      if (on && !running) { running = true; last = 0; raf = requestAnimationFrame(frame); }
      else if (!on && running) { running = false; cancelAnimationFrame(raf); raf = 0; }
      if (!on) { const M = MOODS[mood]; ch.open = M.open * (D.eyes.open || 1); ch.glow = M.glow; ch.gazeX = M.gx || 0; ch.gazeY = M.gy || 0; ch.tilt = M.tilt || 0; ch.lean = M.leanTo || 0; ch.bob = M.sink || 0; ch.grow = M.grow || 1; ch.turn = M.turn ? M.turn * .6 : 0; ch.blink = 1; ch.sx = ch.sy = 1; ch.stretch = 0; ch.gy = 0; draw(0); }
    }
    function setDesign(d, c) { D = BOT_DESIGNS[d] || D; if (c) col = c; for (const k in R0) delete R0[k]; build(); draw(last || 0); }
    draw(0);
    return {setMood, gesture, velocity, voice, run, quality, setDesign, get mood() { return mood; }, get design() { return D; }, get channels() { return ch; },
      destroy() { run(false); svg.remove(); }};
  }
  OLI.makeRig = makeRig;

  /* =====================================================================
     the clay rig (pass 6b, from sketches/bot): the Kil design's body with five layers. 1 life (breath,
     blink, drift, gaze) · 2 mood by posture · 3 one-shot reactions · 4 activities with at most one prop
     that comes out of the clay · 5 travel (core moves the element; the rig leans, squashes, lands).
     Every channel is a spring; a target that changes mid-way keeps its velocity. Rules: a small reaction
     keeps the prop and pauses the activity; a big one returns the prop to the clay and the activity starts
     over; a touch always wins (core stops activities); nothing jumps; no cheering, no praise.
     Look: form, colour, eyes, size and three wardrobe slots (head, face, body), all in one object.
     ===================================================================== */
  const CLAY = (() => {
    const clamp = (v, a, b) => v < a ? a : v > b ? b : v, lerp = (a, b, q) => a + (b - a) * q;
    const sm = x => { x = clamp(x, 0, 1); return x * x * (3 - 2 * x); };
    const hump = (t, a, b) => t <= a || t >= b ? 0 : .5 - .5 * Math.cos(2 * Math.PI * (t - a) / (b - a));
    const plat = (t, a, b, r = .25, f = .35) => t <= a || t >= b ? 0 : Math.min(sm((t - a) / r), sm((b - t) / f));
    const l2 = (a, b, q) => [lerp(a[0], b[0], q), lerp(a[1], b[1], q)];
    const hx = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
    const mix = (a, b, q) => { const A = hx(a), B = hx(b); return '#' + A.map((v, i) => Math.round(v + (B[i] - v) * clamp(q, 0, 1)).toString(16).padStart(2, '0')).join(''); };
    const f2 = v => (Math.round(v * 100) / 100).toString();
    const COLORS = {apricot: '#f4b08e', lilac: '#c8acef', butter: '#efd28d', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3', cream: '#efe4d5', ash: '#b9adb8'};
    const EYE_INK = '#3b2431';
    const FORMS = {
      bun: {n: 'Topuz', hw: 46, ht: 47, hb: 35, e: 2, eb: 2.5},
      drop: {n: 'Damla', hw: 42, ht: 53, hb: 33, e: 2, eb: 2.4, tip: 1},
      pebble: {n: 'Çakıl', hw: 53, ht: 35, hb: 29, e: 2.6, eb: 2.9},
      bean: {n: 'Fasulye', hw: 47, ht: 45, hb: 34, e: 2.1, eb: 2.4, dent: 1},
      cloud: {n: 'Bulut', hw: 50, ht: 44, hb: 31, e: 2.3, eb: 3, lobes: 1}
    };
    const EYES = {kil: {n: 'Kil', rx: 4.6, ry: 8.6, shine: 1, spK: 1}, dot: {n: 'Nokta', rx: 4.2, ry: 4.6, shine: 1, spK: .95}, line: {n: 'Çizgi', rx: 1.4, ry: 7, shine: 0, spK: 1.12}};
    const SIZES = {s: {n: 'Küçük', px: 46}, m: {n: 'Orta', px: 56}, l: {n: 'Büyük', px: 66}};
    const WARD = {
      head: {n: 'Baş', items: {none: 'Yok', beanie: 'Bere', cap: 'Kasket', leaf: 'Yaprak', bow: 'Fiyonk'}},
      face: {n: 'Yüz', items: {none: 'Yok', round: 'Yuvarlak gözlük', reading: 'Okuma gözlüğü', mask: 'Uyku maskesi', shades: 'Güneş gözlüğü'}},
      body: {n: 'Gövde', items: {none: 'Yok', scarf: 'Atkı', bag: 'Çanta', collar: 'Yaka', apron: 'Önlük'}}
    };
    // reachable, never offered by "karıştır": hides the eyes, so the mood does not read
    const WEAR_HIDDEN = {shades: 'Gözleri kapatır; ruh hali okunmaz.'};
    const LOOK0 = {form: 'bun', color: 'apricot', eyes: 'kil', size: 'm', head: 'none', face: 'none', body: 'none', cheeks: true, pers: .45};

    const NP = 48;
    function formPoints(f, time, tipX) {
      const pts = new Float32Array(NP * 2), cy = -f.hb;
      for (let i = 0; i < NP; i++) {
        const t = i / NP * 2 * Math.PI - Math.PI / 2, c = Math.cos(t), s = Math.sin(t), up = s < 0;
        const ex = up ? f.e : f.eb, ry = up ? f.ht : f.hb;
        let x = f.hw * Math.sign(c) * Math.pow(Math.abs(c), 2 / ex), y = ry * Math.sign(s) * Math.pow(Math.abs(s), 2 / ex);
        if (f.tip && up) { const k = Math.pow(-s, 3); x *= 1 - .5 * k; y -= 9 * k * k; x += (tipX || 0) * k * k; }
        if (f.dent && up) { y += 6.5 * Math.exp(-Math.pow((x / f.hw - .12) / .3, 2)) * s * s; x += 3 * (y / f.ht); }
        if (f.lobes && up) { const r = 1 + .065 * Math.cos(6 * t + Math.PI) * Math.sqrt(-s) + .014 * Math.sin(time * 1.4 + i * .65) * (-s); x *= r; y *= r; }
        pts[i * 2] = x; pts[i * 2 + 1] = cy + y;
      }
      return pts;
    }
    function pathOf(P) {
      const n = P.length / 2; let d = '';
      for (let i = 0; i < n; i++) {
        const i0 = (i - 1 + n) % n, i2 = (i + 1) % n, i3 = (i + 2) % n, x1 = P[i * 2], y1 = P[i * 2 + 1], x2 = P[i2 * 2], y2 = P[i2 * 2 + 1];
        if (!i) d = 'M' + f2(x1) + ' ' + f2(y1);
        d += 'C' + f2(x1 + (x2 - P[i0 * 2]) / 6) + ' ' + f2(y1 + (y2 - P[i0 * 2 + 1]) / 6) + ' ' + f2(x2 - (P[i3 * 2] - x1) / 6) + ' ' + f2(y2 - (P[i3 * 2 + 1] - y1) / 6) + ' ' + f2(x2) + ' ' + f2(y2);
      }
      return d + 'Z';
    }
    function eyePath(x, y, rx, ryT, ryB, bend) {
      const k = .552;
      return `M${f2(x - rx)} ${f2(y)}C${f2(x - rx)} ${f2(y - k * ryT + bend)} ${f2(x - k * rx)} ${f2(y - ryT + bend)} ${f2(x)} ${f2(y - ryT + bend)}C${f2(x + k * rx)} ${f2(y - ryT + bend)} ${f2(x + rx)} ${f2(y - k * ryT + bend)} ${f2(x + rx)} ${f2(y)}C${f2(x + rx)} ${f2(y + k * ryB + bend)} ${f2(x + k * rx)} ${f2(y + ryB + bend)} ${f2(x)} ${f2(y + ryB + bend)}C${f2(x - k * rx)} ${f2(y + ryB + bend)} ${f2(x - rx)} ${f2(y + k * ryB + bend)} ${f2(x - rx)} ${f2(y)}Z`;
    }

    // layer 2: moods, posture first, eyes second. speak raises one hand a little and turns up toward
    // the words, so it does not read as rest in a still (the study's weak point).
    const MOODS = {
      rest: {bT: 5.2, bA: .018, look: 1, drift: 1, ch: {gy: .1}},
      attend: {bT: 4.2, bA: .02, look: .5, drift: .4, ch: {grow: 1.02, lift: 7, open: 1.06}, dir: {lean: 4, gx: .55}},
      listen: {bT: 2.6, bA: .024, look: .25, drift: 0, ch: {grow: 1.05, squash: -.09, lift: 9, open: 1.16, gy: -.12, glow: .3}, dir: {lean: 9, gx: .6}},
      think: {bT: 2.2, bA: .015, look: 0, drift: 0, ch: {grow: .94, squash: .04, tilt: -5, open: .72, gx: -.65, gy: -.9}, hands: {R: [.98, .44, .85]}, sway: .3},
      speak: {bT: 3.2, bA: .02, look: .3, drift: .2, ch: {squash: -.05, open: 1, lift: 8, tilt: -3, gy: -.25, glow: .15}, dir: {gx: .35, lean: 3}, hands: {L: [-1.04, .5, .8]}, talk: 1},
      wait: {bT: 5, bA: .02, look: .6, drift: .4, ch: {grow: .97, squash: .07, lean: -2, lift: 3, open: .95, gx: .15, gy: -.3}},
      sleep: {bT: 7.5, bA: .035, look: 0, drift: 0, ch: {squash: .2, grow: 1.03, lift: 0, open: 0, tilt: 3, blush: .2, gy: .4}, noBlink: 1},
      sleepy: {bT: 6.5, bA: .026, look: .3, drift: .3, ch: {squash: .07, open: .58, lift: 2, gy: .35, blush: .25}}
    };
    // the app's mood names → the clay's
    const MOOD_OF = {idle: 'rest', rest: 'rest', attend: 'attend', listen: 'listen', think: 'think', speak: 'speak', wait: 'wait', sleep: 'sleep', sleepy: 'sleepy', offline: 'sleepy'};

    // layer 3: reactions, one-shot offsets authored to return to zero (tier 1 and 2 only: no jump)
    const REACT = {
      nod: {dur: .8, key: .2, pose: (t, g, d) => ({gy: .9 * hump(t, 0, .4) + .6 * hump(t, .38, .78), squash: .06 * hump(t, 0, .4) + .04 * hump(t, .38, .78), lift: -3 * hump(t, 0, .4) - 2 * hump(t, .38, .78), tilt: 2 * d * hump(t, 0, .78)})},
      caught: {dur: .75, key: .24, pose: (t, g, d) => ({lift: 8 * hump(t, 0, .6), open: .4 * hump(t, 0, .55), squash: -.07 * hump(t, 0, .3) + .05 * hump(t, .3, .65), lean: 5 * d * hump(t, 0, .6), gx: .5 * d * plat(t, 0, .7, .1, .3),
        hands: {[d > 0 ? 'R' : 'L']: [d * 1.12, .62, .85]}, hw: plat(t, .03, .64, .1, .25)})},
      settled: {dur: 1.9, key: 1.0, pose: t => ({lift: 4 * hump(t, 0, .6) - 3 * plat(t, .5, 1.9, .3, .5), squash: -.05 * hump(t, 0, .6) + .11 * plat(t, .45, 1.9, .35, .6), open: -.78 * plat(t, .5, 1.75, .3, .45), blush: .35 * plat(t, .4, 1.9, .4, .6), gy: .3 * plat(t, .5, 1.8), grow: .02 * plat(t, .5, 1.8)})},
      confused: {dur: 1.7, key: .85, big: 1, pose: (t, g, d) => { const p = plat(t, .05, 1.6, .3, .4), s = hump(t, .45, .95); return {tilt: 13 * d * p, eyeL: .2 * p, eyeR: -.35 * p, gx: -.25 * p, gy: -.45 * p, squash: .03 * p, lift: 3 * s,
        hands: {L: [-1.08, .42 + .08 * s, .85], R: [1.08, .42 + .08 * s, .85]}, hw: plat(t, .3, 1.4, .25, .3)}; }},
      surprised: {dur: 1.0, key: .18, big: 1, pose: (t, g, d) => ({squash: -.17 * hump(t, 0, .4) + .06 * hump(t, .38, .75), lift: 11 * hump(t, 0, .55), open: .65 * plat(t, 0, .9, .06, .4), tilt: -4 * d * hump(t, 0, .6),
        hands: {L: [-1.02, .78, .7], R: [1.02, .78, .7]}, hw: hump(t, 0, .6)})},
      shy: {dur: 1.8, key: .7, pose: (t, g, d) => { const p = plat(t, .1, 1.6, .3, .45); return {turn: -.85 * d * plat(t, .05, 1.6, .3, .45), squint: .7 * p, blush: .75 * plat(t, .1, 1.7), tilt: 7 * Math.sin(t * 2 * Math.PI * 1.1) * plat(t, .1, 1.5), squash: .04 * p, gy: .35 * p, lift: -2 * p}; }},
      yawn: {dur: 2.2, key: .75, big: 1, pose: (t, g, d) => { const p = plat(t, .25, 1.35, .2, .2); return {squash: -.14 * plat(t, 0, 1.3, .6, .35) + .07 * hump(t, 1.25, 2.1), lift: 4 * plat(t, 0, 1.3), tilt: -5 * d * plat(t, .1, 1.4), open: -.9 * p, squint: .9 * p,
        hands: {L: [-.98, .82, .6], R: [.98, .82, .6]}, hw: plat(t, .2, 1.4)}; }},
      wake: {dur: 1.5, key: .3, big: 1, blinks: [.55, .85], pose: t => ({squash: -.12 * hump(t, 0, .5), lift: 6 * hump(t, 0, .7), tilt: 4 * Math.sin(t * 2 * Math.PI * 3) * hump(t, .7, 1.3), open: .25 * hump(t, .1, .6)})}
    };

    // layer 4: activities. Props are simplified for 56 px (the study's weak point): fewer, thicker parts,
    // drawn 1.3× around their anchor, no hairlines.
    function sortState(t, g) {
      t %= 4.4; const hw = g.hw;
      const pile = k => [hw * .98 + (k === 1 ? 6 : 0) - (k === 2 ? 2 : 0), k === 2 ? -9 : -4], slot = k => [-hw * .42 + k * hw * .3, -3.5], rest = [hw * .7, -g.H * .3];
      let hand = rest.slice(), beads = [0, 1, 2].map(pile), carry = -1;
      if (t < 3.6) {
        const k = Math.floor(t / 1.2), u = (t - k * 1.2) / 1.2;
        for (let i = 0; i < k; i++) beads[i] = slot(i);
        const from = k === 0 ? rest : [slot(k - 1)[0], slot(k - 1)[1] - 11], Pa = [pile(k)[0], pile(k)[1] - 8], Sa = [slot(k)[0], slot(k)[1] - 8];
        if (u < .3) hand = l2(from, Pa, sm(u / .3));
        else if (u < .75) { const v = sm((u - .3) / .45); hand = l2(Pa, Sa, v); hand[1] -= 10 * Math.sin(Math.PI * v); carry = k; }
        else { hand = [Sa[0], Sa[1] - 3 * sm((u - .75) / .25)]; beads[k] = slot(k); }
      } else { const v = sm((t - 3.6) / .6); beads = [0, 1, 2].map(i => l2(slot(i), pile(i), v)); hand = l2([slot(2)[0], slot(2)[1] - 11], rest, sm((t - 3.6) / .4)); }
      return {hand, beads, carry};
    }
    const SH = '#1a0f18';
    const ACT = {
      sort: {loop: 4.4, key: 1.9, prop: 1, anchor: 'c', play: 1,
        pose(t, g) { const s = sortState(t, g); return {lean: 2.5, squash: .03, gx: clamp(s.hand[0] / g.hw * .8, -1, 1), gy: .8, hands: {R: [s.hand[0], s.hand[1], .85]}}; },
        draw(P) { const s = sortState(P.t, P.g), cs = ['lilac', 'butter', 'sky']; return s.beads.map((b, i) => { const p = i === s.carry ? [P.hand[1][0], P.hand[1][1] + 5] : b, c = P.own(COLORS[cs[i]]);
          return `<circle cx="${f2(p[0])}" cy="${f2(p[1] + 1)}" r="5.4" fill="${SH}" opacity=".35"/><circle cx="${f2(p[0])}" cy="${f2(p[1])}" r="5.4" fill="${c}"/>`; }).join(''); }},
      read: {loop: 5.6, key: 1.2, prop: 1, anchor: 'c',
        pose(t, g) { const u = t % 1.4 / 1.4; return {lean: 1.5, tilt: -2, squash: .02, gy: .7, gx: -.35 + .7 * sm(u * 1.15), open: -.06, hands: {L: [-.34 * g.hw, -.2 * g.H, .8], R: [.34 * g.hw, -.2 * g.H, .8]}}; },
        draw(P) { const x = (P.hand[0][0] + P.hand[1][0]) / 2, y = (P.hand[0][1] + P.hand[1][1]) / 2 - 1, cov = P.own(COLORS.sky), pg = P.own('#f5ece0');
          return `<path d="M${f2(x)} ${f2(y + 9)}L${f2(x - 15)} ${f2(y + 7)}L${f2(x - 15)} ${f2(y - 10)}L${f2(x)} ${f2(y - 7.5)}L${f2(x + 15)} ${f2(y - 10)}L${f2(x + 15)} ${f2(y + 7)}Z" fill="${cov}"/>`
            + `<path d="M${f2(x)} ${f2(y - 6.5)}L${f2(x - 12.5)} ${f2(y - 8.4)}L${f2(x - 12.5)} ${f2(y + 5)}L${f2(x)} ${f2(y + 7)}ZM${f2(x)} ${f2(y - 6.5)}L${f2(x + 12.5)} ${f2(y - 8.4)}L${f2(x + 12.5)} ${f2(y + 5)}L${f2(x)} ${f2(y + 7)}Z" fill="${pg}"/>`; }},
      write: {loop: 4.2, key: 1.7, prop: 1, anchor: 'c',
        note: g => [.44 * g.hw, -10],
        pt(t, g) { const N = this.note(g), u = t % 4.2; if (u < 3.15) { const i = Math.floor(u / 1.05), q = (u - i * 1.05) / 1.05; return {w: [N[0] - 7 + 13 * q, N[1] - 4 + i * 4], i, q}; } return {w: [N[0] + 5, N[1] + 4], i: 3, q: 1}; },
        pose(t, g) { const p = this.pt(t, g), u = t % 4.2, tap = u > 3.15 && u < 3.7 ? 4 * (hump(u, 3.15, 3.42) + hump(u, 3.42, 3.7)) : 0;
          return {lean: 3.5, squash: .035, tilt: 2, gx: .55, gy: .85, hands: {R: [p.w[0] + 3 + 1.3 * Math.sin(t * 38), p.w[1] - 3 - tap + .8 * Math.sin(t * 53), .72]}}; },
        draw(P) { const N = this.note(P.g), u = P.t % 4.2, p = this.pt(P.t, P.g), fade = u > 3.7 ? 1 - sm((u - 3.7) / .45) : 1, c = P.own('#f5ece0'), ink = '#7d6a86';
          let ls = ''; for (let i = 0; i < 3; i++) { const len = i < p.i ? 13 : i === p.i ? 13 * p.q : 0; if (len > .2) ls += `M${f2(N[0] - 7)} ${f2(N[1] - 4 + i * 4)}h${f2(len)}`; }
          return `<g transform="rotate(-9 ${f2(N[0])} ${f2(N[1])})"><rect x="${f2(N[0] - 11)}" y="${f2(N[1] - 8 + 1.4)}" width="22" height="17" rx="3" fill="${SH}" opacity=".3"/><rect x="${f2(N[0] - 11)}" y="${f2(N[1] - 8)}" width="22" height="17" rx="3" fill="${c}"/>`
            + `<path d="${ls}" stroke="${ink}" stroke-width="1.8" stroke-linecap="round" opacity="${f2(fade * P.e)}"/></g>`; }},
      sip: {loop: 5.4, key: 2.7, prop: 1, anchor: 'L',
        a: t => { t %= 5.4; return t < 1.4 ? 0 : t < 2.1 ? sm((t - 1.4) / .7) : t < 3.4 ? 1 : t < 4.1 ? 1 - sm((t - 3.4) / .7) : 0; },
        pose(t, g) { const u = t % 5.4, a = this.a(t), s = plat(u, 2.0, 3.5, .25, .3), h = l2([-.92 * g.hw, -.26 * g.H], [-.44 * g.hw, -.5 * g.H], a);
          return {gx: -.45 * (1 - s), gy: .45 * (1 - a) - .1 * s, open: -.9 * s, tilt: 3 * s - 1, squash: -.025 * s + .035 * plat(u, 4.0, 5.3, .4, .5), blush: .25 * plat(u, 3.6, 5.4), lean: -1.5 * s, hands: {L: [h[0], h[1], .8]}}; },
        draw(P) { const h = P.hand[0], x = h[0] + 1, y = h[1] - 3, u = P.t % 5.4, s = plat(u, 2.0, 3.5, .25, .3), a = this.a(P.t), c = P.own('#f1e6d6'), st = P.own(COLORS.rose);
          const steam = (1 - a) * P.e; let sw = '';
          if (steam > .05) { const ph = (P.t * .7) % 1; sw = `<path d="M${f2(x)} ${f2(y - 8 - ph * 6)}c-2 -2.4 2 -3.4 0 -6" stroke="#f7eee4" stroke-width="1.8" fill="none" stroke-linecap="round" opacity="${f2(steam * .5 * Math.sin(Math.PI * ph))}"/>`; }
          return `<g transform="rotate(${f2(30 * s)} ${f2(x)} ${f2(y)})"><path d="M${f2(x - 6)} ${f2(y - 2)}c-5 0 -5 6.6 -.4 6.2" stroke="${c}" stroke-width="2.4" fill="none"/>`
            + `<path d="M${f2(x - 6)} ${f2(y - 6)}h12l-1.2 10.4q0 1.8 -1.8 1.8h-6q-1.8 0 -1.8 -1.8z" fill="${c}"/><rect x="${f2(x - 5.5)}" y="${f2(y - 1)}" width="11" height="3" fill="${st}"/></g>${sw}`; }},
      tidy: {loop: 4.2, key: 1.9, prop: 1, anchor: 'c',
        al: t => { t %= 4.2; return t < .6 ? 0 : t < 1.6 ? sm((t - .6)) : t < 3.4 ? 1 : 1 - sm((t - 3.4) / .8); },
        pose(t, g) { const u = t % 4.2, a = this.al(t), pats = hump(u, 1.7, 2.1) + hump(u, 2.15, 2.55), onTop = plat(u, 1.6, 2.7, .12, .15);
          const L = [-15 + 3 * a, -9], Rs = [18 - 3 * a, -9], Rt = [2, -20 + 5 * pats];
          return {lean: 1, squash: .03, gx: .05, gy: .85, hands: {L: [L[0], L[1], .8], R: [lerp(Rs[0], Rt[0], onTop), lerp(Rs[1], Rt[1], onTop), .8]}}; },
        draw(P) { const a = this.al(P.t), b = P.own(COLORS.rose), tp = P.own(COLORS.sky);
          const slab = (x, y, r, c) => `<g transform="rotate(${f2(r)} ${f2(x)} ${f2(y)})"><rect x="${f2(x - 10)}" y="${f2(y - 3.2 + 1.2)}" width="20" height="6.6" rx="3" fill="${SH}" opacity=".3"/><rect x="${f2(x - 10)}" y="${f2(y - 3.2)}" width="20" height="6.6" rx="3" fill="${c}"/></g>`;
          return slab(2 - 3 * (1 - a), -3.5, -9 * (1 - a), b) + slab(2 + 5 * (1 - a), -10, 13 * (1 - a), tp); }},
      lookup: {loop: 3.6, key: .9, prop: 1, anchor: 'R', play: 1,
        lens(t, g) { const u = t % 3.6, w = [6 * Math.sin(2 * Math.PI * u / 3.6), 3.5 * Math.sin(4 * Math.PI * u / 3.6)], away = plat(u, 1.6, 2.8); return [g.sp + 2 + w[0] + 10 * away, g.faceY + 1 + w[1] - 4 * away]; },
        pose(t, g) { const L = this.lens(t, g), near = clamp(1 - Math.hypot(L[0] - g.sp, L[1] - g.faceY) / 11, 0, 1);
          return {lean: 3, lift: 2, gx: clamp((L[0] - g.sp) / 8 + .2, -1, 1), gy: clamp((L[1] - g.faceY) / 6, -1, 1), eyeR: .5 * near, hands: {R: [L[0] + 8, L[1] + 11, .8]}}; },
        draw(P) { const h = P.hand[1], x = h[0] - 8, y = h[1] - 11, c = P.own('#d9bf98');
          return `<path d="M${f2(x + 5.6)} ${f2(y + 5.6)}L${f2(h[0] - 1)} ${f2(h[1] - 1)}" stroke="${c}" stroke-width="3.4" stroke-linecap="round"/><circle cx="${f2(x)}" cy="${f2(y)}" r="8.4" fill="#fffaf2" fill-opacity=".16" stroke="${c}" stroke-width="3"/>`; }},
      laptop: {loop: 6, key: 1.4, prop: 1, anchor: 'c', play: 1,
        pose(t, g) { const u = t % 6, typing = !(u > 3 && u < 3.7), tL = typing ? 2.2 * Math.max(0, Math.sin(u * 15)) : 0, tR = typing ? 2.2 * Math.max(0, Math.sin(u * 15 + Math.PI)) : 0, pause = plat(u, 3, 3.8, .15, .25);
          return {gy: .6 - .4 * pause + .4 * hump(u, 4.9, 5.4), gx: .1 * Math.sin(u * 1.3), squint: .25 * (1 - pause), lean: 1.5 - 3.5 * pause, glow: .2, open: -.05, hands: {L: [-21, -7 - tL, .7], R: [21, -7 - tR, .7]}}; },
        draw(P) { const o = sm(P.e * 1.3 - .2), lh = 26 * o, b = P.own('#d9ccb9'), lid = P.own('#cbbca7');
          return `<ellipse cx="0" cy="${f2(P.faceY + 6)}" rx="26" ry="19" fill="url(#${P.id}l)" opacity="${f2(o)}"/>`
            + `<rect x="-22" y="-3" width="44" height="6" rx="2.4" fill="${SH}" opacity=".3"/><rect x="-22" y="-5" width="44" height="5.4" rx="2.2" fill="${b}"/>`
            + `<rect x="-20" y="${f2(-5 - lh)}" width="40" height="${f2(lh + .5)}" rx="3" fill="${lid}"/><circle cx="0" cy="${f2(-5 - lh / 2)}" r="${f2(2.6 * o)}" fill="${mix(lid, '#fffaf2', .4)}"/>`; }},
      stretch: {loop: 3.4, key: 1.0, once: 1,
        pose(t, g) { const up = plat(t, 0, 2.0, .9, .6), rel = hump(t, 1.8, 3.3);
          return {squash: -.15 * up + .09 * rel, lift: 4 * up, open: -.85 * up, squint: .7 * up, tilt: 3 * Math.sin(t * 2.2) * up, blush: .2 * rel, gy: -.3 * up + .3 * rel,
            hands: {L: [-.76 * g.hw, -1.08 * g.H, .85 * up], R: [.76 * g.hw, -1.08 * g.H, .85 * up]}}; }}
    };
    const QUIET = ['read', 'sip', 'write', 'tidy'], PLAY = ['sort', 'laptop', 'lookup'];

    // spring channels: [rest value, stiffness, damping ratio]
    const CH = {
      lean: [0, 180, .7], squash: [0, 220, .58], grow: [1, 160, .8], tilt: [0, 140, .75], lift: [5, 160, .7],
      open: [1, 300, .9], gx: [0, 200, .85], gy: [0, 200, .85], squint: [0, 220, .9], turn: [0, 140, .85],
      eyeL: [1, 200, .8], eyeR: [1, 200, .8], blush: [.35, 120, 1], glow: [0, 90, 1],
      hLx: [-28, 170, .75], hLy: [-25, 170, .75], hRx: [28, 170, .75], hRy: [-25, 170, .75], hLo: [0, 200, .8], hRo: [0, 200, .8],
      prop: [0, 120, .9], wA: [0, 140, 1], lag: [0, 70, .35], slide: [0, 110, .45], tipX: [0, 70, .4],
      size: [56 / 66, 120, .85], cheek: [1, 120, 1], colQ: [1, 90, 1], morph: [1, 90, 1],
      wHead: [0, 150, .6], wFace: [0, 150, .6], wBody: [0, 150, .6]
    };
    function Spring(v, k, z) { this.v = v; this.t = v; this.vel = 0; this.k = k; this.c = 2 * z * Math.sqrt(k); }
    Spring.prototype.step = function (dt) { const a = this.k * (this.t - this.v) - this.c * this.vel; this.vel += a * dt; this.v += this.vel * dt; };
    Spring.prototype.snap = function () { this.v = this.t; this.vel = 0; };
    const vnoise = (() => { const r = Array.from({length: 64}, () => Math.random()); const n = x => { const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f); return r[i & 63] * (1 - u) + r[(i + 1) & 63] * u; }; return x => (n(x) * .67 + n(x * 2.1 + 17) * .33) * 2 - 1; })();

    let N = 0;
    function make(host, opts) {
      const id = 'oli-clay-' + (++N), RM = () => !!opts.reduced();
      const p = Object.assign({}, LOOK0, opts.look ? opts.look() : {});
      const ch = {}; for (const k in CH) ch[k] = new Spring(CH[k][0], CH[k][1], CH[k][2]);
      ch.size.v = ch.size.t = SIZES[p.size].px / 66; ch.cheek.v = ch.cheek.t = p.cheeks ? 1 : 0;
      let mood = 'rest', appMood = 'idle', reaction = null, activity = null, nextAct = null, dir = -1, look = 0;
      let time = Math.random() * 10, breathPh = Math.random(), blink = 0, blinkT = -1, nextBlink = 1 + Math.random() * 3, dbl = false;
      const sacc = {x: 0, y: 0, next: 1}, drift = {x: 0, y: 0}, wear = {head: p.head, face: p.face, body: p.body};
      for (const s of ['head', 'face', 'body']) { const c = ch['w' + s[0].toUpperCase() + s.slice(1)]; c.v = c.t = wear[s] === 'none' ? 0 : 1; }
      let from = formPoints(FORMS[p.form], 0, 0), fromG = geomOf(p.form), colFrom = COLORS[p.color];
      const loc = {vx: 0, vy: 0, moving: false, landT: null, antic: null}, level = {v: 0, t: 0};
      function geomOf(form) { const f = FORMS[form]; return {hw: f.hw, ht: f.ht, hb: f.hb}; }
      function geom() {
        const B = geomOf(p.form), q = sm(ch.morph.v), A = fromG;
        const hw = lerp(A.hw, B.hw, q), ht = lerp(A.ht, B.ht, q), hb = lerp(A.hb, B.hb, q), H = ht + hb, top = -H;
        return {hw, ht, hb, H, top, cy: -hb, faceY: top + .4 * H, sp: .34 * hw};
      }
      const base = () => mix(colFrom, COLORS[p.color] || COLORS.apricot, sm(ch.colQ.v));
      function points() { const q = sm(ch.morph.v), B = formPoints(FORMS[p.form], time, ch.tipX.v); if (q >= 1) return B; const P = new Float32Array(B.length); for (let i = 0; i < B.length; i++) P[i] = lerp(from[i], B[i], q); return P; }

      // the svg: the body's ground point sits at the box's bottom (96 %), 78 of 88.6 units wide at "orta"
      const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
      svg.setAttribute('viewBox', '-44.3 -85 88.6 88.6'); svg.setAttribute('aria-hidden', 'true'); svg.setAttribute('class', 'o-rig o-clay');
      svg.innerHTML = `<defs>
        <radialGradient id="${id}m" gradientUnits="userSpaceOnUse"><stop offset="0"/><stop offset=".52"/><stop offset="1"/></radialGradient>
        <radialGradient id="${id}s" gradientUnits="userSpaceOnUse"><stop offset="0" stop-opacity=".5"/><stop offset="1" stop-opacity="0"/></radialGradient>
        <radialGradient id="${id}h" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fffaf2" stop-opacity=".5"/><stop offset="1" stop-color="#fffaf2" stop-opacity="0"/></radialGradient>
        <radialGradient id="${id}g"><stop offset="0" stop-opacity=".55"/><stop offset="1" stop-opacity="0"/></radialGradient>
        <radialGradient id="${id}l"><stop offset="0" stop-color="#cfe0f6" stop-opacity=".28"/><stop offset="1" stop-color="#cfe0f6" stop-opacity="0"/></radialGradient>
        <radialGradient id="${id}c"><stop offset="0" stop-color="#ec8c8a" stop-opacity=".9"/><stop offset="1" stop-color="#ec8c8a" stop-opacity="0"/></radialGradient>
        <radialGradient id="${id}sh"><stop offset="0" stop-color="#08040e" stop-opacity=".75"/><stop offset="1" stop-color="#08040e" stop-opacity="0"/></radialGradient>
        <clipPath id="${id}k"><path class="kp"/></clipPath></defs>
        <g class="sz"><ellipse class="shd" cx="0" cy="2" fill="url(#${id}sh)"/><g class="rot">
          <ellipse class="glw" fill="url(#${id}g)"/>
          <path class="arm" fill="none" stroke="url(#${id}m)" stroke-linecap="round"/><path class="arm" fill="none" stroke="url(#${id}m)" stroke-linecap="round"/>
          <path class="body" fill="url(#${id}m)"/><path class="bs" fill="url(#${id}s)"/><path class="bh" fill="url(#${id}h)"/>
          <g class="wclip" clip-path="url(#${id}k)"></g>
          <ellipse class="ck" fill="url(#${id}c)"/><ellipse class="ck" fill="url(#${id}c)"/>
          <path class="eye" fill="${EYE_INK}" stroke="${EYE_INK}" stroke-width="2.2" stroke-linejoin="round"/><path class="eye" fill="${EYE_INK}" stroke="${EYE_INK}" stroke-width="2.2" stroke-linejoin="round"/>
          <circle class="shn" fill="#fff6ec"/><circle class="shn" fill="#fff6ec"/>
          <g class="wface"></g>
          <circle class="hand" fill="url(#${id}m)"/><circle class="hand" fill="url(#${id}m)"/>
          <g class="wfront"></g><g class="prop"></g>
        </g></g>`;
      host.appendChild(svg);
      const q = s => svg.querySelector(s), qa = s => [...svg.querySelectorAll(s)];
      const E = {sz: q('.sz'), rot: q('.rot'), shd: q('.shd'), glw: q('.glw'), body: q('.body'), bs: q('.bs'), bh: q('.bh'), kp: q('.kp'), wclip: q('.wclip'), wface: q('.wface'), wfront: q('.wfront'), prop: q('.prop'),
        ck: qa('.ck'), eye: qa('.eye'), shn: qa('.shn'), hand: qa('.hand'), arm: qa('.arm'), gm: qa(`#${id}m stop`), gs: q(`#${id}s`), gmE: q(`#${id}m`), ghE: q(`#${id}h`), gg: qa(`#${id}g stop`)};
      const cache = {};
      host.dataset.botForm = 'clay'; host.dataset.botDesign = 'kil';

      function update(dt, still) {
        time += dt;
        const g = geom(), M = MOODS[mood] || MOODS.rest, amp = .75 + .4 * p.pers, c = ch, d = dir;
        const T = {}; for (const k in CH) T[k] = CH[k][0];
        T.size = c.size.t; T.cheek = c.cheek.t; T.colQ = 1; T.morph = 1;
        Object.assign(T, M.ch); if (M.dir) for (const k in M.dir) T[k] += M.dir[k] * d;
        let H = {L: [-.62 * g.hw, -.3 * g.H, 0], R: [.62 * g.hw, -.3 * g.H, 0]};
        // speak's raised hand is on the side it faces
        if (M.hands) for (const s in M.hands) { const h = M.hands[s]; H[s] = [h[0] * g.hw * (M.talk ? -d : 1), -h[1] * g.H, h[2]]; }
        // layer 1: life
        level.v += (level.t - level.v) * Math.min(1, dt / (level.t > level.v ? .04 : .22)); level.t = Math.max(0, level.t - dt * 2.2);
        if (!still) {
          breathPh += dt / M.bT;
          const b = Math.sin(breathPh * 2 * Math.PI);
          T.squash += -M.bA * b;
          if (T.lift > 0) T.lift += 1.8 * Math.sin(breathPh * 2 * Math.PI - .9);
          drift.x = 2.4 * M.drift * vnoise(time * .17); drift.y = 1.8 * M.drift * vnoise(time * .13 + 7);
          if ((sacc.next -= dt) < 0) { sacc.x = (Math.random() - .5) * .5 * M.look; sacc.y = (Math.random() - .5) * .3 * M.look; sacc.next = 1.2 + Math.random() * 2.6; }
          T.gx += sacc.x; T.gy += sacc.y;
          if (M.sway) T.turn += M.sway * Math.sin(time * 2 * Math.PI / 3.2);
          if (M.talk) { T.squash -= .05 * Math.max(0, vnoise(time * 7)) + .06 * level.v; T.lift += 2 * level.v; H.L[1] -= 2.4 * Math.sin(time * 4.2) * (.4 + level.v); }
          if (!M.noBlink && (nextBlink -= dt) < 0) { blinkT = 0; nextBlink = 3 + Math.random() * 4; dbl = Math.random() < 1 / 7; }
        } else { drift.x = drift.y = 0; }
        if (blinkT >= 0) { blinkT += dt; const t = blinkT; blink = t < .06 ? t / .06 : t < .15 ? 1 - (t - .06) / .09 : 0; if (t >= .15) { if (dbl) { dbl = false; blinkT = -.08; } else blinkT = -1; } }
        else if (blinkT < -.5) blink = 0; else if (blinkT < 0) { blinkT += dt; blink = 0; if (blinkT >= 0) blinkT = 0; }
        if (still) blink = 0;
        // layer 4: activity
        const R = reaction, A = activity;
        if (A) {
          const big = R && R.def.big;
          T.wA = A.stopping || big ? 0 : R ? .15 : 1;
          T.prop = A.def.prop && !(A.stopping || big) ? 1 : 0;
          if (!R && !A.stopping && (!A.def.prop || c.prop.v > .7 || still)) A.t += dt;
          if (A.t > A.maxT || (A.def.once && A.t > A.def.loop)) A.stopping = true;
          const at = still ? A.def.key : A.t, o = A.def.pose(at, g), w = (still ? (T.wA) : c.wA.v) * amp, wq = clamp(still ? T.wA : c.wA.v, 0, 1);
          for (const k in o) if (k !== 'hands') T[k] += o[k] * w;
          if (o.hands) for (const s in o.hands) H[s] = [lerp(H[s][0], o.hands[s][0], wq), lerp(H[s][1], o.hands[s][1], wq), lerp(H[s][2], o.hands[s][2], wq)];
          A.drawT = at;
          if (A.stopping && (still || (c.prop.v < .03 && c.wA.v < .05))) { activity = null; if (nextAct) { const n = nextAct; nextAct = null; act(n.id, n.o); } }
        }
        // layer 3: reaction
        if (R) {
          R.t += dt;
          while (R.blinks.length && R.t >= R.blinks[0]) { R.blinks.shift(); blinkT = 0; }
          const rt = still ? R.def.key : R.t, o = R.def.pose(rt, g, d);
          for (const k in o) if (k !== 'hands' && k !== 'hw') T[k] += o[k] * amp;
          if (o.hands) for (const s in o.hands) { const h = o.hands[s], w = o.hw; H[s] = [lerp(H[s][0], h[0] * g.hw, w), lerp(H[s][1], -h[1] * g.H, w), lerp(H[s][2], h[2], w)]; }
          if (R.t > R.def.dur) { reaction = null; if (A && A.restart) { A.t = 0; A.restart = false; } }
        }
        T.gx += look;
        // layer 5: travel (core moves the element): a short crouch before, lean into the speed, sit on arrival
        if (loc.antic) { loc.antic.t += dt; const qa = sm(loc.antic.t / .17) * (1 - sm((loc.antic.t - .17) / .2)); T.squash += .09 * qa; T.lean += -4 * loc.antic.dir * qa; if (loc.antic.t > .4) loc.antic = null; }
        const sp = Math.hypot(loc.vx, loc.vy);
        T.lean += clamp(loc.vx * .022 * .5, -10, 10);
        T.squash -= clamp(sp * .00022 * .6, 0, .09);
        if (sp > 40) { T.gx += clamp(loc.vx / 250, -.7, .7); T.gy += clamp(loc.vy / 300, -.5, .5); }
        if (sp > 60) loc.moving = true; else if (loc.moving && sp < 12) { loc.moving = false; loc.landT = 0; }
        if (loc.landT != null) { loc.landT += dt; T.squash += .07 * hump(loc.landT, 0, .42); T.lift -= 2 * hump(loc.landT, 0, .42); if (loc.landT > .45) loc.landT = null; }
        // secondary motion: the wardrobe and the drop's tip lag behind
        T.lag = -c.lean.v * .5 - clamp(c.lift.vel * .05, -6, 6) - clamp(loc.vx * .01, -4, 4);
        T.slide = clamp(c.gy.v, -1, 1) * .5 + clamp(c.lift.vel * .02, -1.5, 1.5) + clamp(c.squash.v * 6, -1, 1.5);
        T.tipX = -c.lean.v * .6 - clamp(loc.vx * .02, -6, 6);
        // the wardrobe swaps through zero, so an item never pops
        for (const s of ['head', 'face', 'body']) { const k = 'w' + s[0].toUpperCase() + s.slice(1), want = p[s];
          if (wear[s] !== want) { T[k] = 0; if (c[k].v < .04 || still) wear[s] = want; } else T[k] = want === 'none' ? 0 : 1; }
        T.hLx = H.L[0]; T.hLy = H.L[1]; T.hLo = H.L[2]; T.hRx = H.R[0]; T.hRy = H.R[1]; T.hRo = H.R[2];
        for (const k in CH) c[k].t = T[k];
        if (still) { for (const k in CH) c[k].snap(); for (const s of ['head', 'face', 'body']) { wear[s] = p[s]; const k = 'w' + s[0].toUpperCase() + s.slice(1); c[k].v = c[k].t = p[s] === 'none' ? 0 : 1; } }
        else { const n = Math.max(1, Math.ceil(dt / (1 / 120))), h = dt / n; for (const k in CH) for (let i = 0; i < n; i++) c[k].step(h); }
      }

      function wardrobe(g, Tp, sx, sy, gr, eyeC, o) {
        const c = ch, lag = c.lag.v, slide = c.slide.v, out = {clip: '', front: '', face: ''};
        const ang = Math.atan2(c.lean.v, 80) * 180 / Math.PI;
        const sh = (inner, dy = 1.6) => `<g transform="translate(0 ${dy})" opacity=".32" fill="${SH}" stroke="none">${inner.replace(/fill="[^"]*"/g, `fill="${SH}"`).replace(/stroke="[^"]*"/g, `stroke="${SH}"`)}</g>${inner}`;
        const pop = (k, ax, ay, s) => { const v = clamp(c[k].v, 0, 1.3), qq = .55 + .45 * v; return v < .01 ? '' : `<g opacity="${f2(clamp(v * 1.6, 0, 1))}" transform="translate(${f2(ax)} ${f2(ay - 6 * (1 - Math.min(1, v)))}) scale(${f2(qq)}) translate(${f2(-ax)} ${f2(-ay)})">${s}</g>`; };
        const warm = ['rose', 'apricot', 'sand', 'butter'].includes(p.color);
        const hd = wear.head;
        if (hd !== 'none') {
          const tx = FORMS[p.form].tip ? c.tipX.v : 0, [X, Y] = Tp(tx * .7, g.top + 2), r = ang + lag * 2.2, k = gr;
          let s = '';
          if (hd === 'beanie') { const cb = warm ? '#9a78b4' : '#e2a08b', band = mix(cb, '#2b1a2a', .18);
            s = sh(`<path d="M-17 1C-17 -16 17 -16 17 1Z" fill="${cb}"/>`) + `<path d="M-18 -1h36v6q0 2 -2 2h-32q-2 0 -2 -2z" fill="${band}"/><circle cx="0" cy="-15" r="4.6" fill="#f3e9dc"/>`;
            s = `<g transform="translate(${f2(X)} ${f2(Y + 5)}) rotate(${f2(r)}) scale(${f2(k * sx / gr)} ${f2(k * sy / gr)})">${s}</g>`; }
          else if (hd === 'cap') { const cc = warm ? '#7e9bc6' : '#e3b48a';
            s = sh(`<path d="M-13 0C-13 -13 13 -13 13 0Z" fill="${cc}"/><path d="M8 -1q12 -1 15 3q-6 2 -15 1z" fill="${mix(cc, '#2b1a2a', .2)}"/>`) + `<circle cx="0" cy="-10.5" r="1.8" fill="${mix(cc, '#2b1a2a', .25)}"/>`;
            s = `<g transform="translate(${f2(X)} ${f2(Y + 3)}) rotate(${f2(r)}) scale(${f2(k * sx / gr)} ${f2(k * sy / gr)})">${s}</g>`; }
          else if (hd === 'leaf') {
            s = sh(`<path d="M0 1C0 -3 1 -6 3 -8" stroke="#8fae7d" stroke-width="2.2" fill="none" stroke-linecap="round"/><path d="M3 -8C4 -16 13 -19 19 -18C18 -11 11 -6 3 -8Z" fill="#b5d19c"/>`, 1.2);
            s = `<g transform="translate(${f2(X)} ${f2(Y + 1)}) rotate(${f2(r * 1.6)}) scale(${f2(k)})">${s}</g>`; }
          else if (hd === 'bow') { const bc = warm ? '#c8acef' : '#eba2ad', dk = mix(bc, '#2b1a2a', .22);
            s = sh(`<path d="M0 -3C-6 -10 -14 -8 -13 -2C-12 4 -5 3 0 -3Z" fill="${bc}"/><path d="M0 -3C6 -10 14 -8 13 -2C12 4 5 3 0 -3Z" fill="${bc}"/>`) + `<circle cx="0" cy="-3" r="3.4" fill="${dk}"/>`;
            const [BX, BY] = Tp(g.hw * .42, g.top + g.H * .1); s = `<g transform="translate(${f2(BX)} ${f2(BY)}) rotate(${f2(r + 18)}) scale(${f2(k * .85)})">${s}</g>`; }
          out.front += pop('wHead', X, Y, s);
        }
        const fc = wear.face;
        if (fc !== 'none') {
          const [L, R] = eyeC, mx = (L[0] + R[0]) / 2, my = (L[1] + R[1]) / 2, half = (R[0] - L[0]) / 2, k = gr, rim = '#5a3a4f'; let s = '';
          if (fc === 'round') { const y = my + slide * 2.2, rr = 8.5 * k;
            s = sh(`<circle cx="${f2(mx - half)}" cy="${f2(y)}" r="${f2(rr)}" fill="none" stroke="${rim}" stroke-width="2.2"/><circle cx="${f2(mx + half)}" cy="${f2(y)}" r="${f2(rr)}" fill="none" stroke="${rim}" stroke-width="2.2"/><path d="M${f2(mx - half + rr)} ${f2(y - 1)}q${f2(half - rr)} -3 ${f2(2 * (half - rr))} 0" fill="none" stroke="${rim}" stroke-width="2"/>`, 1.3); }
          else if (fc === 'reading') { const y = my + 2.5 * k + slide * 3.2, w = 8 * k;
            s = sh(`<path d="M${f2(mx - half - w)} ${f2(y - 2)}h${f2(2 * w)}q0 6 -${f2(w)} 6t-${f2(w)} -6z" fill="#fffaf2" fill-opacity=".1" stroke="${rim}" stroke-width="2"/><path d="M${f2(mx + half - w)} ${f2(y - 2)}h${f2(2 * w)}q0 6 -${f2(w)} 6t-${f2(w)} -6z" fill="#fffaf2" fill-opacity=".1" stroke="${rim}" stroke-width="2"/><path d="M${f2(mx - half + w)} ${f2(y - 2)}h${f2(2 * (half - w))}" stroke="${rim}" stroke-width="1.8"/>`, 1.2); }
          else if (fc === 'shades') { const y = my + slide * 2.2, w = 8.5 * k;
            s = sh(`<rect x="${f2(mx - half - w)}" y="${f2(y - 6)}" width="${f2(2 * w)}" height="11" rx="5" fill="#2a1a28"/><rect x="${f2(mx + half - w)}" y="${f2(y - 6)}" width="${f2(2 * w)}" height="11" rx="5" fill="#2a1a28"/><path d="M${f2(mx - half + w)} ${f2(y - 3)}h${f2(2 * (half - w))}" stroke="#2a1a28" stroke-width="1.8"/>`, 1.3); }
          else if (fc === 'mask') { const down = clamp(1 - o * 1.6, 0, 1), y = lerp(my - 15 * k, my, sm(down)) + slide, mc = warm ? '#a4b8dc' : '#e7b7a6';
            s = sh(`<path d="M${f2(mx - half - 12 * k)} ${f2(y)}C${f2(mx - half - 12 * k)} ${f2(y - 8)} ${f2(mx + half + 12 * k)} ${f2(y - 8)} ${f2(mx + half + 12 * k)} ${f2(y)}C${f2(mx + half + 12 * k)} ${f2(y + 7)} ${f2(mx - half - 12 * k)} ${f2(y + 7)} ${f2(mx - half - 12 * k)} ${f2(y)}Z" fill="${mc}"/>`); }
          out.face += pop('wFace', mx, my, s);
        }
        const bd = wear.body;
        if (bd !== 'none') {
          const bc = warm ? '#b79ad6' : '#e6a3ae', dk = mix(bc, '#2b1a2a', .22), k = gr;
          if (bd === 'scarf') { const [, y] = Tp(0, -g.hb * .52), [TX, TY] = Tp(g.hw * .38, -g.hb * .5);
            out.clip += pop('wBody', 0, y, `<rect x="-90" y="${f2(y - 5 * k + 1.6)}" width="180" height="${f2(10 * k)}" fill="${SH}" opacity=".3"/><rect x="-90" y="${f2(y - 5 * k)}" width="180" height="${f2(10 * k)}" fill="${bc}"/>`);
            out.front += pop('wBody', TX, TY, `<g transform="translate(${f2(TX)} ${f2(TY)}) rotate(${f2(8 + lag * 4)})">${sh(`<rect x="-4" y="-1" width="8" height="${f2(16 * k)}" rx="3.2" fill="${bc}"/>`, 1)}</g>`); }
          else if (bd === 'bag') { const [AX, AY] = Tp(-g.hw * .78, -g.hb * .95), [BX, BY] = Tp(g.hw * .7, -g.hb * .35);
            out.clip += pop('wBody', 0, AY, `<path d="M${f2(AX)} ${f2(AY + 1.6)}L${f2(BX)} ${f2(BY + 1.6)}" stroke="${SH}" stroke-width="3.6" opacity=".3"/><path d="M${f2(AX)} ${f2(AY)}L${f2(BX)} ${f2(BY)}" stroke="${dk}" stroke-width="3" stroke-linecap="round"/>`);
            out.front += pop('wBody', BX, BY, `<g transform="translate(${f2(BX + 2)} ${f2(BY)}) rotate(${f2(lag * 5)})">${sh(`<path d="M-8 0h16v9q0 3 -3 3h-10q-3 0 -3 -3z" fill="${bc}"/>`)}<path d="M-8 0h16v4q-8 3 -16 0z" fill="${dk}"/></g>`); }
          else if (bd === 'collar') { const [, y] = Tp(0, -g.hb * .62), [CX] = Tp(0, -g.hb * .5), w = g.sp * .9;
            out.clip += pop('wBody', 0, y, `<rect x="-90" y="${f2(y - 2 + 1.4)}" width="180" height="4.4" fill="${SH}" opacity=".3"/><rect x="-90" y="${f2(y - 2)}" width="180" height="4.4" fill="${bc}"/>`);
            out.front += pop('wBody', CX, y, sh(`<path d="M${f2(CX - 1)} ${f2(y)}Q${f2(CX - w)} ${f2(y - 1)} ${f2(CX - w - 1)} ${f2(y + 2)}Q${f2(CX - w * .5)} ${f2(y + 9)} ${f2(CX - 1)} ${f2(y + 2)}Z" fill="${bc}"/><path d="M${f2(CX + 1)} ${f2(y)}Q${f2(CX + w)} ${f2(y - 1)} ${f2(CX + w + 1)} ${f2(y + 2)}Q${f2(CX + w * .5)} ${f2(y + 9)} ${f2(CX + 1)} ${f2(y + 2)}Z" fill="${bc}"/>`, 1.2)); }
          else if (bd === 'apron') {
            // redrawn (the study's band read as a mouth on cream): a bib low on the belly with two straps up to
            // the sides; no straight edge under the eyes
            const [, y0] = Tp(0, -g.hb * .5), [, y1] = Tp(0, 0), [SLx, SLy] = Tp(-g.hw * .62, -g.hb * 1.15), [SRx, SRy] = Tp(g.hw * .62, -g.hb * 1.15), w = g.hw * .36;
            const bib = `<path d="M${f2(-w)} ${f2(y0 + 4)}Q${f2(-w)} ${f2(y0)} ${f2(-w + 4)} ${f2(y0)}H${f2(w - 4)}Q${f2(w)} ${f2(y0)} ${f2(w)} ${f2(y0 + 4)}V${f2(y1 + 2)}H${f2(-w)}Z" fill="${bc}"/>`;
            out.clip += pop('wBody', 0, y0, `<path d="M${f2(-w + 2)} ${f2(y0 + 1)}L${f2(SLx)} ${f2(SLy)}M${f2(w - 2)} ${f2(y0 + 1)}L${f2(SRx)} ${f2(SRy)}" stroke="${dk}" stroke-width="2.4" stroke-linecap="round"/>` + sh(bib, 1.4)
              + `<rect x="${f2(-w * .42)}" y="${f2(y0 + 6)}" width="${f2(w * .84)}" height="${f2(Math.max(3, (y1 - y0) * .32))}" rx="2" fill="${dk}" opacity=".45"/>`); }
        }
        return out;
      }

      function draw() {
        const c = ch, g = geom(), b0 = base();
        const hi = mix(b0, '#fff4e8', .35), lo = mix(b0, '#7a3e38', .32), deep = mix(b0, '#3b1f2a', .5);
        const sq = c.squash.v, gr = c.grow.v, sx = (1 + sq * .7) * gr, sy = (1 - sq) * gr, Ln = c.lean.v, lift = c.lift.v;
        const Tp = (x, y) => [x * sx + Ln * (-y * sy) / 80, y * sy - lift];
        const P = points(), Q = new Float32Array(P.length);
        for (let i = 0; i < P.length; i += 2) { const t = Tp(P[i], P[i + 1]); Q[i] = t[0]; Q[i + 1] = t[1]; }
        const d = pathOf(Q), cxB = Tp(0, g.cy)[0], cyB = g.cy * sy - lift;
        const EY = EYES[p.eyes] || EYES.kil, turn = c.turn.v, sp = g.sp * EY.spK * (1 - .22 * Math.abs(turn));
        const o = Math.max(0, c.open.v * (1 - blink)), eyeC = [];
        const at = (el, a) => { for (const k in a) el.setAttribute(k, a[k]); };
        for (let i = 0; i < 2; i++) {
          const side = i ? 1 : -1, [X, Y] = Tp(side * sp + turn * 11 + c.gx.v * 5, g.faceY + c.gy.v * 4);
          const m = Math.max(.3, side < 0 ? c.eyeL.v : c.eyeR.v), ry = EY.ry * m * gr * Math.sqrt(sy), rx = EY.rx * m * gr * (1 + Math.max(0, o - 1) * .3);
          const ryT = ry * Math.min(o, 1.7), ryB = ryT * (1 - .85 * clamp(c.squint.v, 0, 1)), closed = clamp(1 - o * 3.2, 0, 1);
          E.eye[i].setAttribute('d', eyePath(X, Y, rx, ryT, ryB, closed * 2.6 * gr)); eyeC.push([X, Y, rx, ryT]);
          at(E.shn[i], EY.shine ? {cx: f2(X + rx * .3), cy: f2(Y - ryT * .42), r: f2(1.5 * gr), opacity: f2(clamp((o - .45) * 3, 0, 1))} : {r: 0, opacity: 0});
          const [CX, CY] = Tp(side * (sp + 13) + turn * 9, g.faceY + 16);
          at(E.ck[i], {cx: f2(CX), cy: f2(CY), rx: f2(7.5 * gr), ry: f2(3.8 * gr), opacity: f2(clamp(c.blush.v, 0, 1.2) * .95 * clamp(c.cheek.v, 0, 1))});
        }
        // hands are clay: an arm of the same gradient joins each one to the body (behind it), so they no longer
        // read as loose balls; the outline that separated them is gone
        const hands = [];
        [['hLx', 'hLy', 'hLo', -1], ['hRx', 'hRy', 'hRo', 1]].forEach(([a, b, k, side], i) => {
          const [X, Y] = Tp(c[a].v, c[b].v), oo = clamp(c[k].v, 0, 1.2), r = 9 * gr * Math.sqrt(oo);
          hands.push([X, Y]);
          at(E.hand[i], {cx: f2(X), cy: f2(Y), r: f2(r)});
          const [SX, SY] = Tp(side * g.hw * .55, -g.H * .34), mx = (SX + X) / 2, my = (SY + Y) / 2 + 2;
          E.arm[i].setAttribute('d', r > .6 ? `M${f2(SX)} ${f2(SY)}Q${f2(mx)} ${f2(my)} ${f2(X)} ${f2(Y)}` : '');
          E.arm[i].setAttribute('stroke-width', f2(r * 1.25));
        });
        const liftK = clamp(lift, 0, 60);
        at(E.sz, {transform: `scale(${f2(c.size.v / (56 / 66))})`});
        at(E.rot, {transform: `rotate(${f2(c.tilt.v)} 0 ${f2(-lift)})`});
        at(E.shd, {rx: f2(g.hw * .66 * sx * (1 - liftK / 110)), ry: f2(5.5 * (1 - liftK / 130)), opacity: f2(.8 * (1 - liftK / 90))});
        at(E.glw, {cx: f2(cxB), cy: f2(cyB), rx: f2(g.hw * 1.6), ry: f2(g.hw * 1.44), opacity: f2(clamp(c.glow.v, 0, 1) * .55)});
        if (cache.col !== b0) { cache.col = b0; E.gm[0].setAttribute('stop-color', hi); E.gm[1].setAttribute('stop-color', b0); E.gm[2].setAttribute('stop-color', lo);
          E.gs.querySelectorAll('stop').forEach(s => s.setAttribute('stop-color', lo)); E.gg[0].setAttribute('stop-color', b0); E.gg[1].setAttribute('stop-color', b0); }
        at(E.gmE, {cx: f2(cxB - .2 * g.hw * sx), cy: f2(cyB - .3 * g.ht * sy), r: f2(1.25 * g.hw * gr)});
        at(E.gs, {cx: f2(cxB + .3 * g.hw * sx), cy: f2(cyB + .45 * g.hb * sy), r: f2(.95 * g.hw * gr)});
        at(E.ghE, {cx: f2(cxB - .28 * g.hw * sx), cy: f2(cyB - .55 * g.ht * sy), r: f2(.55 * g.hw * gr)});
        E.body.setAttribute('d', d); E.bs.setAttribute('d', d); E.bh.setAttribute('d', d); E.kp.setAttribute('d', d);
        const W = wardrobe(g, Tp, sx, sy, gr, eyeC, o);
        const html = (el, key, s) => { if (cache[key] !== s) { cache[key] = s; el.innerHTML = s; } };
        html(E.wclip, 'wc', W.clip); html(E.wface, 'wf', W.face); html(E.wfront, 'wF', W.front);
        const A = activity;
        let pr = '';
        if (A && A.def.draw && c.prop.v > .01) {
          const e = clamp(c.prop.v, 0, 1), own = col => mix(b0, col, sm(e * 1.6 - .35));
          const s = A.def.draw({g, e, t: A.drawT || A.t, hand: hands, own, faceY: Tp(0, g.faceY)[1], id});
          const an = A.def.anchor === 'L' ? hands[0] : A.def.anchor === 'R' ? hands[1] : [0, -6], k = (.35 + .65 * sm(e)) * 1.3;
          pr = `<g transform="translate(${f2(an[0])} ${f2(an[1])}) scale(${f2(k)}) translate(${f2(-an[0])} ${f2(-an[1])})">${s}</g>`;
        }
        html(E.prop, 'p', pr);
        // channels for a CSS skin, as before
        const hs = host.style; hs.setProperty('--b-open', o.toFixed(3)); hs.setProperty('--b-glow', c.glow.v.toFixed(3)); hs.setProperty('--b-level', level.v.toFixed(3));
      }

      // the loop: 60 fps; Q1 30 fps; Q0 and reduced motion hold clear still postures (redrawn on change)
      let raf = 0, last = 0, running = false, want = false, qual = 3, lastDraw = 0;
      function frame(now) {
        raf = 0; const t = now / 1000, dt = last ? Math.min(.05, t - last) : 1 / 60;
        if (qual === 1 && t - lastDraw < 1 / 30 - .004) { if (running) raf = requestAnimationFrame(frame); return; }
        last = t; lastDraw = t; update(dt, false); draw();
        if (running) raf = requestAnimationFrame(frame);
      }
      const still = () => { update(0, true); draw(); };
      // reduced motion: a reaction holds its key pose for its length, then the mood's pose returns
      let rmT = 0;
      function poke() { if (running) return; still(); clearTimeout(rmT); if (reaction || activity) rmT = setTimeout(() => { if (reaction) reaction = null; if (activity && (activity.stopping || activity.def.once)) activity = null; poke(); }, 1000 * Math.min(2.2, reaction ? reaction.def.dur : 3)); }
      function run(on) {
        want = on; on = on && !RM() && qual > 0;
        if (on && !running) { running = true; last = 0; raf = requestAnimationFrame(frame); }
        else if (!on && running) { running = false; cancelAnimationFrame(raf); raf = 0; }
        if (!running) poke();
      }
      function setMood(m) { appMood = m; mood = MOOD_OF[m] || 'rest'; if (mood === 'sleep' || mood === 'listen' || mood === 'speak') stopAct(); poke(); }
      function react(rid) {
        const def = REACT[rid]; if (!def) return;
        if (reaction && reaction.id === rid && reaction.t < def.dur * .5) return; // never the same thing twice on top of itself
        reaction = {id: rid, def, t: 0, blinks: (def.blinks || []).slice()};
        if (activity && def.big) activity.restart = true;
        poke();
      }
      function act(aid, o = {}) {
        const def = ACT[aid]; if (!def) return;
        if (activity && activity.id === aid && !activity.stopping) return;
        if (activity) { activity.stopping = true; nextAct = {id: aid, o}; return; }
        activity = {id: aid, def, t: 0, stopping: false, maxT: o.maxT || 1e9}; poke();
      }
      function stopAct() { if (activity) activity.stopping = true; nextAct = null; if (!running) poke(); }
      function gesture(name, info) {
        if (name === 'travel') { const dx = info && info.from && info.to ? info.to.x - info.from.x : 0; if (Math.abs(dx) > 20) dir = Math.sign(dx); if (!running) return; loc.antic = {t: 0, dir: Math.sign(dx) || dir}; return; }
        if (name === 'settle') { loc.landT = 0; return; }
        if (name === 'nod') return react('nod');
        if (name === 'caught' || name === 'notice') return react('caught');
        if (name === 'wake') return react('wake');
        if (REACT[name]) react(name);
      }
      function velocity(vx, vy) { loc.vx = vx || 0; loc.vy = vy || 0; }
      function voice(v) { level.t = Math.max(level.t, v); }
      function setLook(o) {
        if (!o) return;
        for (const k of Object.keys(LOOK0)) if (k in o && o[k] !== p[k]) {
          const v = o[k];
          if (k === 'form' && FORMS[v]) { from = points(); fromG = geom(); p.form = v; ch.morph.v = 0; ch.morph.vel = 0; ch.morph.t = 1; }
          else if (k === 'color' && COLORS[v]) { colFrom = base(); p.color = v; ch.colQ.v = 0; ch.colQ.vel = 0; }
          else if (k === 'size' && SIZES[v]) { p.size = v; ch.size.t = SIZES[v].px / 66; }
          else if (k === 'cheeks') { p.cheeks = !!v; ch.cheek.t = v ? 1 : 0; }
          else if (k === 'eyes' && EYES[v]) p.eyes = v;
          else if (WARD[k] && WARD[k].items[v]) p[k] = v;
          else if (k === 'pers') p.pers = clamp(+v || 0, 0, 1);
        }
        if (RM() || !running) { for (const c of Object.values(ch)) c.snap(); }
        poke();
      }
      poke();
      return {setMood, gesture, velocity, voice, run, quality(qv) { qual = qv; run(want); }, setDesign() {}, react, act, stopAct, setLook,
        setDir(v) { dir = v < 0 ? -1 : 1; }, setLookAt(v) { look = clamp(v || 0, -1, 1); poke(); },
        get mood() { return appMood; }, get design() { return BOT_DESIGNS.kil; }, get channels() { const c = {}; for (const k in ch) c[k] = ch[k].v; c.level = level.v; c.glow = ch.glow.v; c.open = ch.open.v; return c; },
        get state() { return {mood, reaction: reaction ? reaction.id : null, activity: activity ? activity.id : null, stopping: !!(activity && activity.stopping), look: Object.assign({}, p), dir, running}; },
        get look() { return Object.assign({}, p); }, clay: true,
        destroy() { run(false); clearTimeout(rmT); svg.remove(); }};
    }
    return {make, COLORS, FORMS, EYES, SIZES, WARD, WEAR_HIDDEN, LOOK0, QUIET, PLAY, ACT, REACT};
  })();
  OLI.CLAY = CLAY;

  /* =====================================================================
     sound (SYSTEMS.md §2): material contact sounds synthesised with WebAudio, no files. Five moments only;
     everything else is silent. Fired at contact moments, never with speech, one at a time, quiet.
     Haptics: the same moments as data; navigator.vibrate where it exists (iOS mapping in THEME_API §9).
     ===================================================================== */
  const dB = x => Math.pow(10, x / 20);
  const MASTER = .7;
  // peak level per sound (dBFS, after the master gain), as specified
  const PEAK = {tick: -32, whole: -34, drop: -36, listen: -36, held: -32};
  const HAPTICS = {
    tick: [{i: .55, s: .25}], whole: [{i: .55, s: .25}, {i: .3, s: .25, at: 90}], drop: [{i: .3, s: .1}],
    listen: [{i: .45, s: .4}], held: [{i: .6, s: .3}], land: [{i: .25, s: .3}], selection: [{sel: true}]
  };
  OLI.HAPTICS = HAPTICS;
  const TIMBRE = {body: [.7, 1.3], bright: [.7, 1.4], air: [.5, 1.5], decay: [.8, 1.4]};
  function noiseBuf(ac, sec, pink) {
    const n = Math.ceil(ac.sampleRate * sec), b = ac.createBuffer(1, n, ac.sampleRate), d = b.getChannelData(0);
    let b0 = 0, b1 = 0, b2 = 0;
    for (let i = 0; i < n; i++) { const w = Math.random() * 2 - 1;
      if (pink) { b0 = .99765 * b0 + w * .099046; b1 = .963 * b1 + w * .2965164; b2 = .57 * b2 + w * 1.0526913; d[i] = (b0 + b1 + b2 + w * .1848) * .18; } else d[i] = w; }
    return b;
  }
  function env(g, t0, peak, att, dec, kind = 'exp') {
    g.gain.setValueAtTime(0.0001, t0); g.gain.linearRampToValueAtTime(peak, t0 + att);
    if (kind === 'exp') g.gain.exponentialRampToValueAtTime(0.0001, t0 + att + dec); else g.gain.linearRampToValueAtTime(0.0001, t0 + att + dec);
  }
  // each recipe writes into `out` from t0; p = {pitch, tb: timbre}; levels are normalised by NORM below
  const RECIPES = {
    tick(ac, out, t0, p) {
      const tb = p.tb, n = ac.createBufferSource(); n.buffer = noiseBuf(ac, .05);
      const bp = ac.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 1900 * tb.bright * p.pitch; bp.Q.value = 1.1;
      const g = ac.createGain(); env(g, t0, 1 * tb.air, .001, .035 * tb.decay);
      n.connect(bp).connect(g).connect(out); n.start(t0); n.stop(t0 + .06 * tb.decay);
      const o = ac.createOscillator(); o.frequency.value = 170 * p.pitch;
      const g2 = ac.createGain(); env(g2, t0, dB(-8) * .55 * tb.body, .002, .06 * tb.decay);
      o.connect(g2).connect(out); o.start(t0); o.stop(t0 + .09 * tb.decay);
      return .1 * tb.decay;
    },
    whole(ac, out, t0, p) {
      RECIPES.tick(ac, out, t0, p);
      const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 1400 * p.tb.bright; lp.connect(out);
      [220, 330].forEach(f => { const o = ac.createOscillator(); o.frequency.value = f * p.pitch; const g = ac.createGain();
        env(g, t0 + .09, .32, .03, .65 * p.tb.decay); o.connect(g).connect(lp); o.start(t0 + .09); o.stop(t0 + .09 + .75 * p.tb.decay); });
      return .09 + .7 * p.tb.decay;
    },
    drop(ac, out, t0, p) {
      const n = ac.createBufferSource(); n.buffer = noiseBuf(ac, .2, true);
      const bp = ac.createBiquadFilter(); bp.type = 'bandpass'; bp.Q.value = .9;
      bp.frequency.setValueAtTime(900 * p.tb.bright * p.pitch, t0); bp.frequency.exponentialRampToValueAtTime(320 * p.tb.bright * p.pitch, t0 + .14);
      const g = ac.createGain(); env(g, t0, 1 * p.tb.air, .02, .11 * p.tb.decay, 'lin');
      n.connect(bp).connect(g).connect(out); n.start(t0); n.stop(t0 + .16 * p.tb.decay);
      return .15 * p.tb.decay;
    },
    listen(ac, out, t0, p) {
      const o = ac.createOscillator(); o.frequency.setValueAtTime(520 * p.pitch, t0); o.frequency.exponentialRampToValueAtTime(660 * p.pitch, t0 + .14);
      const g = ac.createGain(); g.gain.setValueAtTime(.0001, t0); g.gain.linearRampToValueAtTime(.5, t0 + .02); g.gain.setValueAtTime(.5, t0 + .14); g.gain.exponentialRampToValueAtTime(.0001, t0 + .14 + .12 * p.tb.decay);
      o.connect(g).connect(out); o.start(t0); o.stop(t0 + .3 * p.tb.decay);
      const n = ac.createBufferSource(); n.buffer = noiseBuf(ac, .3); const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 900 * p.tb.bright;
      const g2 = ac.createGain(); env(g2, t0, dB(-12) * .5 * p.tb.air, .02, .24 * p.tb.decay);
      n.connect(lp).connect(g2).connect(out); n.start(t0); n.stop(t0 + .28 * p.tb.decay);
      return .26 * p.tb.decay;
    },
    held(ac, out, t0, p) {
      const lp = ac.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 1200 * p.tb.bright; lp.connect(out);
      const notes = [392 * p.held[0], 392 * p.held[1]];   // a falling fourth: relief goes down
      notes.forEach((f, i) => { const at = t0 + i * .2;
        [['sine', 1], ['triangle', dB(-18)]].forEach(([type, k]) => { const o = ac.createOscillator(); o.type = type; o.frequency.value = f * p.pitch;
          const g = ac.createGain(); env(g, at, .5 * k, .04, .9 * p.tb.decay); o.connect(g).connect(lp); o.start(at); o.stop(at + 1 * p.tb.decay); }); });
      return .2 + .95 * p.tb.decay;
    }
  };
  // NORM brings each recipe's raw peak to its PEAK level (measured once with sound-probe, see report)
  const NORM = {tick: 2.11, whole: 1.70, drop: 2.63, listen: 1.91, held: 1.58};
  OLI.SOUND_NORM = NORM;
  const SOUND = OLI.sound = {
    on: true, haptics: true, ac: null, master: null, unlocked: false, log: [], last: {}, inflight: null,
    unlock() {
      if (SOUND.ac) { if (SOUND.ac.state === 'suspended') SOUND.ac.resume().catch(noop); return; }
      const AC = window.AudioContext || window.webkitAudioContext; if (!AC) return;
      try { SOUND.ac = new AC(); SOUND.master = SOUND.ac.createGain(); SOUND.master.gain.value = MASTER; SOUND.master.connect(SOUND.ac.destination); SOUND.unlocked = true; }
      catch (e) { SOUND.ac = null; }
    },
    setOn(v) { SOUND.on = !!v; }, setHaptics(v) { SOUND.haptics = !!v; },
    // build a sound graph into any context (live or offline); returns its length in seconds
    build(ac, dest, name, t0, o = {}) {
      const tb = Object.assign({body: 1, bright: 1, air: 1, decay: 1}, o.timbre || {});
      for (const k in TIMBRE) tb[k] = Math.min(TIMBRE[k][1], Math.max(TIMBRE[k][0], +tb[k] || 1));
      const held = (o.timbre && o.timbre.held) || [1, .75];
      const g = ac.createGain(); g.gain.value = dB(PEAK[name]) / MASTER * NORM[name] * (o.gain || 1); g.connect(dest);
      const len = RECIPES[name](ac, g, t0, {pitch: o.pitch || 1, tb, held: held.map(x => Math.min(1, Math.max(.6, x)))});
      return {g, len};
    },
    // render one sound offline (for the probe and the waveform frames)
    render(name, o = {}) {
      const OAC = window.OfflineAudioContext || window.webkitOfflineAudioContext, sr = 44100;
      const ac = new OAC(1, sr * 1.6, sr), m = ac.createGain(); m.gain.value = MASTER; m.connect(ac.destination);
      SOUND.build(ac, m, name, 0, o);
      return ac.startRendering();
    },
    // the haptic for a moment: data always logged; vibrate where the browser has it
    feel(name) {
      const h = HAPTICS[name]; if (!h || !SOUND.haptics) return;
      SOUND.log.push({kind: 'haptic', name, t: performance.now()});
      if (navigator.vibrate) { try { const pat = []; let tt = 0; h.forEach(x => { const at = x.at || 0; if (at > tt) pat.push(0, at - tt); const d = x.sel ? 6 : Math.round(8 + x.i * 14); pat.push(d); tt = at + d; }); navigator.vibrate(pat.length === 1 ? pat[0] : pat); } catch (e) { /* ignore */ } }
    },
    // play with the rules: unlocked by a gesture, never with speech, one at a time, same sound ≤ 1 per 250 ms
    play(name, o = {}) {
      const now = performance.now(), entry = {kind: 'sound', name, t: now, played: false, reason: ''};
      SOUND.log.push(entry); if (SOUND.log.length > 400) SOUND.log.splice(0, 100);
      if (!SOUND.on) { entry.reason = 'muted'; return entry; }
      if (o.speech) { entry.reason = 'speech'; return entry; }
      if (!SOUND.ac || SOUND.ac.state !== 'running') { entry.reason = 'locked'; return entry; }
      if (now - (SOUND.last[name] || -1e9) < 250) { entry.reason = 'repeat'; return entry; }
      SOUND.last[name] = now;
      const ac = SOUND.ac, t0 = ac.currentTime + .005;
      // a new sound ducks the one still sounding by 9 dB over 30 ms
      if (SOUND.inflight && SOUND.inflight.end > t0) { const g = SOUND.inflight.g.gain; g.cancelScheduledValues(t0); g.setValueAtTime(g.value, t0); g.linearRampToValueAtTime(g.value * dB(-9), t0 + .03); }
      const v = {pitch: 1 + (Math.random() * 2 - 1) * .03, gain: dB((Math.random() * 2 - 1) * 1.5 + (o.night ? -6 : 0)), timbre: o.timbre};
      const {g, len} = SOUND.build(ac, SOUND.master, name, t0, v);
      SOUND.inflight = {g, end: t0 + len};
      entry.played = true;
      return entry;
    }
  };
  // the first gesture anywhere on the page unlocks audio (browsers require it)
  ['pointerdown', 'keydown'].forEach(t => document.addEventListener(t, () => SOUND.unlock(), {capture: true, passive: true}));

  /* =====================================================================
     the background engine (SYSTEMS.md §4): one WebGL canvas per instance, a theme fragment shader on a
     shared prelude and uniforms, a 2D fallback, an 8-slot impulse ring, static device-pixel grain, and a
     quality ladder. A theme that still brings create(layer, ctx) keeps its own canvas (legacy path).
     ===================================================================== */
  const GL_PRELUDE = `precision mediump float;
uniform vec2 u_res; uniform vec2 u_css; uniform float u_dpr; uniform float u_time; uniform vec3 u_scene;
uniform float u_listen; uniform float u_level; uniform float u_think; uniform float u_scroll; uniform float u_scrollV;
uniform vec2 u_bot; uniform vec2 u_botV; uniform float u_botGlow; uniform vec3 u_pointer; uniform float u_day; uniform float u_night;
uniform vec3 u_ink; uniform vec3 u_palette[6]; uniform vec4 u_imp[8]; uniform vec3 u_impColor[8]; uniform float u_quality; uniform float u_seed; uniform float u_calm;
vec2 uv() { vec2 p = gl_FragCoord.xy / u_res; return vec2(p.x, 1.0 - p.y); }   // 0..1, top-left origin
vec2 pos() { return uv() * u_css; }                                              // css px, top-left origin
vec2 px() { return vec2(gl_FragCoord.x, u_res.y - gl_FragCoord.y); }             // light-pass px, top-left
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; } return s; }
`;
  // impulse kinds as the shader sees them (u_imp[i].w)
  const IMP_KIND = {done: 1, share: 1, dropped: 2, work: 3, land: 4, spread: 5, gather: 6, pop: 7, highlight: 8, held: 9};
  OLI.IMP_KIND = IMP_KIND;
  const QUALITY = [{scale: 0, fps: 0, imp: 0}, {scale: .5, fps: 30, imp: 4}, {scale: .5, fps: 60, imp: 8}, {scale: .75, fps: 60, imp: 8}];
  /* two-pass form (pass 5): background = {passes: {light, composite, tile: {data, n}, lightRes, fps, uniforms(st, u)}}.
     Pass 1 (the light) renders at lightRes css scale into a texture; pass 2 composites at device pixels with a
     static material tile (so a texture can show only where the light falls). The theme writes both shaders in
     full (with main); core binds uL (pass 1 output) and uTile, sets uRes/uOrig/uSpan, and the rest comes from
     uniforms(st, u) → {name: number | [..]} per pass ({light: {...}, composite: {...}}). */
  function makeTwoPass(cv, def, opts) {
    const P = def.passes, gl = cv.getContext('webgl', {alpha: false, antialias: false, premultipliedAlpha: false, preserveDrawingBuffer: false, powerPreference: 'low-power'});
    if (!gl) return null;
    const VS = 'attribute vec2 a;void main(){gl_Position=vec4(a,0.0,1.0);}';
    const sh = (type, src) => { const x = gl.createShader(type); gl.shaderSource(x, src); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
    const prog = fs => { const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, fs)); gl.bindAttribLocation(p, 0, 'a'); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(p)); return {p, U: {}}; };
    const PL = prog(P.light), PC = prog(P.composite);
    const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    const tex = (w, h, data, filt, wrap) => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, data);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filt); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filt); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, wrap); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, wrap); return t; };
    const tileTex = P.tile ? tex(P.tile.n, P.tile.n, P.tile.data, gl.NEAREST, gl.REPEAT) : null;
    let lt = null, fb = null, lw = 0, lh = 0;
    const ensure = (w, h) => { if (w === lw && h === lh) return; if (lt) gl.deleteTexture(lt); if (fb) gl.deleteFramebuffer(fb);
      lt = tex(w, h, null, gl.LINEAR, gl.CLAMP_TO_EDGE); fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, lt, 0); gl.bindFramebuffer(gl.FRAMEBUFFER, null); lw = w; lh = h; };
    const set = (pr, vals) => { for (const [n, v] of Object.entries(vals)) { if (!(n in pr.U)) pr.U[n] = gl.getUniformLocation(pr.p, n); const l = pr.U[n]; if (!l) continue;
      if (typeof v === 'number') gl.uniform1f(l, v); else if (v.length === 2) gl.uniform2fv(l, v); else if (v.length === 3) gl.uniform3fv(l, v); else gl.uniform4fv(l, v); } };
    cv.addEventListener('webglcontextlost', e => { e.preventDefault(); if (opts.lost) opts.lost(); });
    return {
      draw(st, u, W, H, span) {
        const lr = Math.min(P.lightRes || .5, opts.scale()), w = Math.max(2, Math.round(W * lr)), h = Math.max(2, Math.round(H * lr));
        ensure(w, h);
        const vals = P.uniforms(st, u) || {};
        gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.viewport(0, 0, w, h); gl.useProgram(PL.p);
        set(PL, Object.assign({uRes: [w, h], uOrig: [0, 0], uSpan: span}, vals.light || {}));
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, cv.width, cv.height); gl.useProgram(PC.p);
        gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, lt);
        if (tileTex) { gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tileTex); }
        if (!PC.U.uL) { PC.U.uL = gl.getUniformLocation(PC.p, 'uL'); PC.U.uTile = gl.getUniformLocation(PC.p, 'uTile'); }
        gl.uniform1i(PC.U.uL, 0); if (PC.U.uTile) gl.uniform1i(PC.U.uTile, 1);
        set(PC, Object.assign({uRes: [cv.width, cv.height], uOrig: [0, 0], uSpan: span}, vals.composite || {}));
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      },
      finish() { gl.finish(); },
      destroy() { const x = gl.getExtension('WEBGL_lose_context'); if (x) x.loseContext(); }
    };
  }
  function makeEngine(layer, def, opts) {
    const glCv = document.createElement('canvas'); glCv.className = 'o-bg-gl';
    layer.root.querySelector('.o-bg').insertBefore(glCv, layer.dom);
    let gl = null, prog = null, loc = {}, W = 390, H = 780, D = 1, fallback = !(def.fragment || def.passes) || opts.force2d, g2 = null, two = null;
    const imps = []; // {x, y, age, kind, color:[r,g,b]}
    const st = {listen: 0, listenT: 0, think: 0, thinkT: 0, scene: [1, 0, 0], sceneT: [1, 0, 0], pop: 0, time: 0, timeK: 1, seed: Math.random() * 100};
    function compile() {
      try {
        gl = glCv.getContext('webgl', {alpha: false, antialias: false, premultipliedAlpha: false, preserveDrawingBuffer: false, powerPreference: 'low-power'}) || glCv.getContext('experimental-webgl');
        if (!gl) return false;
        const sh = (type, src) => { const x = gl.createShader(type); gl.shaderSource(x, src); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(x)); return x; };
        prog = gl.createProgram();
        gl.attachShader(prog, sh(gl.VERTEX_SHADER, 'attribute vec2 a;void main(){gl_Position=vec4(a,0.0,1.0);}'));
        gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, GL_PRELUDE + def.fragment + '\nvoid main(){ gl_FragColor = vec4(clamp(shade(), 0.0, 1.0), 1.0); }'));
        gl.linkProgram(prog); if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(prog));
        gl.useProgram(prog);
        const b = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
        const a = gl.getAttribLocation(prog, 'a'); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
        ['u_res', 'u_css', 'u_dpr', 'u_time', 'u_scene', 'u_listen', 'u_level', 'u_think', 'u_scroll', 'u_scrollV', 'u_bot', 'u_botV', 'u_botGlow', 'u_pointer', 'u_day', 'u_night', 'u_ink',
          'u_palette', 'u_imp', 'u_impColor', 'u_quality', 'u_seed', 'u_calm'].forEach(n => { loc[n] = gl.getUniformLocation(prog, n) || gl.getUniformLocation(prog, n + '[0]'); });
        glCv.addEventListener('webglcontextlost', e => { e.preventDefault(); toFallback(); });
        return true;
      } catch (e) { console.info('OLI background: WebGL unavailable, using the 2D fallback (' + String(e.message || e).split('\n')[0] + ')'); gl = null; return false; }
    }
    function toFallback() { fallback = true; gl = null; glCv.width = glCv.height = 1; size(); }
    if (!fallback && def.passes) {
      try { two = makeTwoPass(glCv, def, {scale: () => (QUALITY[opts.quality()] || QUALITY[3]).scale || .5, lost: () => toFallback()}); }
      catch (e) { console.info('OLI background: WebGL two-pass unavailable, using the 2D fallback (' + String(e.message || e).split('\n')[0] + ')'); two = null; }
      if (!two) fallback = true;
    } else if (!fallback && !compile()) fallback = true;
    function size() {
      const q = QUALITY[opts.quality()] || QUALITY[3], k = (q.scale || .5) * Math.min(2, D);
      if (fallback) { const k2 = .5 * Math.min(2, D); layer.canvas.width = Math.max(1, Math.round(W * k2)); layer.canvas.height = Math.max(1, Math.round(H * k2)); g2 = layer.canvas.getContext('2d'); layer.canvas.style.display = ''; glCv.style.display = 'none'; return; }
      // two-pass: the composite runs at device pixels (cap 2), the light pass at its own resolution
      const kk = two ? Math.min(2, D) * (opts.quality() >= 3 ? 1 : .75) : k;
      glCv.width = Math.max(1, Math.round(W * kk)); glCv.height = Math.max(1, Math.round(H * kk)); layer.canvas.style.display = 'none'; glCv.style.display = '';
      if (gl) gl.viewport(0, 0, glCv.width, glCv.height);
    }
    const pal = () => ['sand', 'peach', 'sage', 'butter', 'sky', 'lilac'].map(t => rgbOf(opts.tok('tag-' + t)).map(v => v / 255));
    let palette = null, ink = null;
    function draw(u) {
      if (fallback) {
        if (!g2) size();
        const k = layer.canvas.width / W;
        g2.setTransform(k, 0, 0, k, 0, 0);
        const uu = Object.assign({}, u, {imps, time: st.time, listen: st.listen, think: st.think, scene: st.scene, pop: st.pop, w: W, h: H});
        if (def.paint2d) { try { def.paint2d(g2, uu); } catch (e) { console.warn('OLI paint2d failed', e); def.paint2d = null; } }
        else { g2.fillStyle = opts.tok('ink') || '#111'; g2.fillRect(0, 0, W, H); const rg = g2.createRadialGradient(W * .6, H * .12, 0, W * .6, H * .12, H * .6); rg.addColorStop(0, 'rgba(240,232,220,.1)'); rg.addColorStop(1, 'rgba(240,232,220,0)'); g2.fillStyle = rg; g2.fillRect(0, 0, W, H); }
        return;
      }
      if (two) {
        const set = imps.filter(m => m.kind >= 1 && m.kind <= 4).pop();
        two.draw({time: st.time, listen: st.listen, think: st.think, scene: st.scene, settle: set ? [set.x * 390 / W, set.y * 390 / W, set.age] : [0, 0, -1], w: W, h: H}, u, W, H, [390, 390 * H / W]);
        return;
      }
      if (!gl) return;
      palette = palette || pal(); ink = ink || rgbOf(opts.tok('ink') || '#111213').map(v => v / 255);
      const f = (n, ...v) => loc[n] && gl['uniform' + v.length + 'f'](loc[n], ...v);
      f('u_res', glCv.width, glCv.height); f('u_css', W, H); f('u_dpr', D); f('u_time', st.time);
      f('u_scene', ...st.scene); f('u_listen', st.listen); f('u_level', u.level || 0); f('u_think', st.think);
      f('u_scroll', u.scroll || 0); f('u_scrollV', u.scrollV || 0);
      const b = u.bot || {x: W - 40, y: H - 50, vx: 0, vy: 0};
      f('u_bot', b.x / W, b.y / H); f('u_botV', (b.vx || 0) / W, (b.vy || 0) / H); f('u_botGlow', u.botGlow || .35);
      f('u_pointer', (u.pointer ? u.pointer.x : 0) / W, (u.pointer ? u.pointer.y : 0) / H, u.pointer && u.pointer.down ? 1 : 0);
      f('u_day', u.day || 0); f('u_night', u.night || 0); f('u_ink', ...ink); f('u_quality', opts.quality() / 3); f('u_seed', st.seed); f('u_calm', u.calm || 0);
      if (loc.u_palette) gl.uniform3fv(loc.u_palette, new Float32Array([].concat(...palette)));
      const q = QUALITY[opts.quality()] || QUALITY[3], n = Math.min(8, q.imp || 8), iv = new Float32Array(32), ic = new Float32Array(24);
      for (let i = 0; i < 8; i++) { const m = i < n ? imps[i] : null; if (m) { iv.set([m.x, m.y, m.age, m.kind], i * 4); ic.set(m.color, i * 3); } else iv.set([0, 0, 99, 0], i * 4); }
      if (loc.u_imp) gl.uniform4fv(loc.u_imp, iv); if (loc.u_impColor) gl.uniform3fv(loc.u_impColor, ic);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }
    let acc = 0;
    return {
      get fallback() { return fallback; },
      resize(w, h, dpr) { W = w; H = h; D = dpr; size(); },
      requality() { size(); },
      // events become state and impulses (8-slot ring, oldest replaced, 4 s life)
      event(type, d) {
        if (type === 'listening') st.listenT = d.on ? 1 : 0;
        if (type === 'thinking') st.thinkT = d.on ? 1 : 0;
        if (type === 'scene') st.sceneT = [d.to === 'home' ? 1 : 0, d.to === 'pop' ? 1 : 0, d.to === 'stage' ? 1 : 0];
        if (type === 'pop') { st.sceneT = d.open ? [0, 1, 0] : (st.sceneT[2] ? st.sceneT : [1, 0, 0]); }
        let kind = null;
        if (type === 'settle' && d.x != null) kind = d.kind || 'done';
        else if (['land', 'spread', 'gather', 'highlight'].includes(type) && d.x != null) kind = type;
        else if (type === 'pop' && d.open && d.x != null) kind = 'pop';
        if (kind && IMP_KIND[kind]) {
          if (imps.length >= 8) imps.shift();
          const c = d.color ? rgbOf(d.color) : (d.colors && d.colors[0] ? rgbOf(d.colors[0]) : [240, 232, 220]);
          imps.push({x: d.x, y: d.y, age: 0, kind: IMP_KIND[kind], color: c.map(v => v / 255)});
        }
      },
      frame(t, dt, pointer, u) {
        // smoothed state: scene weights 400 ms; thinking eases time to ×0.08 over 600 ms; calm ×0.6; night ×0.8
        // a still frame (Q0, reduced motion) shows the state as it is now: no easing to wait for
        const still = u.force && !dt, k4 = still ? 1 : Math.min(1, dt / .4);
        if (still) { st.listen = st.listenT; st.think = st.thinkT; }
        st.scene = st.scene.map((v, i) => v + (st.sceneT[i] - v) * k4);
        st.listen += (st.listenT - st.listen) * Math.min(1, dt / .35); st.think += (st.thinkT - st.think) * Math.min(1, dt / .6);
        const tk = (1 - .92 * st.think) * (u.night ? .8 : 1) * (u.calm ? .6 : 1);
        st.timeK += (tk - st.timeK) * Math.min(1, dt / .6); st.time += dt * st.timeK;
        for (let i = imps.length - 1; i >= 0; i--) { imps[i].age += dt; if (imps[i].age > 4) imps.splice(i, 1); }
        // Q1 and calm: 30 fps for the background; the UI keeps 60
        const q = QUALITY[opts.quality()] || QUALITY[3], cap = (def.passes && def.passes.fps) || def.fps || 60, fps = Math.min(cap, u.calm ? Math.min(30, q.fps || 30) : q.fps);
        acc += dt; if (fps && fps < 60 && acc < 1 / fps - .004 && !u.force) return; acc = 0;
        // probes may set OLI.perf = [] to time each draw, GPU included (gl.finish)
        if (OLI.perf) { const t0 = performance.now(); draw(Object.assign({pointer}, u)); if (gl) gl.finish(); if (two) two.finish(); OLI.perf.push(performance.now() - t0); }
        else draw(Object.assign({pointer}, u));
      },
      destroy() { if (gl && gl.getExtension('WEBGL_lose_context')) gl.getExtension('WEBGL_lose_context').loseContext(); if (two) two.destroy(); glCv.remove(); layer.canvas.style.display = ''; }
    };
  }

  // the bot core falls back to when a theme draws none
  const DEFAULT_BOT = {create(host) { host.innerHTML = '<span class="o-bot-default"></span>'; return {set: noop, destroy() { host.innerHTML = ''; }}; }};

  /* =====================================================================
     mount: one instance of the app inside a container
     ===================================================================== */
  OLI.mount = (container, opts = {}) => {
    const R = document.createElement('div');
    R.className = 'oli';
    R.tabIndex = -1;
    R.innerHTML = `<div class="o-bg" aria-hidden="true"><canvas class="o-bg-canvas"></canvas><div class="o-bg-dom"></div><div class="o-bg-grain"></div></div>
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
    <button class="o-ctl o-ctl-talk" data-act="ctl-talk" aria-label="Konuş"><svg viewBox="0 0 24 24"><rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v2.5"/><path class="o-ctl-off" d="M4.5 4.5l15 15"/></svg></button>
  </div>
</div>
<p class="o-say is-float" aria-live="polite"></p>
<button class="o-bot" data-bot><span class="o-bot-body"></span></button>`;
    (container || document.body).appendChild(R);
    const q = s => R.querySelector(s);
    const home = q('.o-home'), flow = q('.o-flow'), ghosts = q('.o-ghosts'), scrim = q('.o-scrim'), pop = q('.o-pop'), stage = q('.o-stage');
    let canvas = q('.o-bg-canvas');
    const grainEl = q('.o-bg-grain');
    const bgDom = q('.o-bg-dom'), botEl = q('.o-bot'), botBody = q('.o-bot-body'), floatSayEl = q('.o-say.is-float');
    const lyric = q('.o-lyric'), lyricFlow = q('.o-lyric-flow'), stageSay = q('.o-stage-say'), stageHint = q('.o-stage-hint'), heardEl = q('.o-heard');
    const pastEl = q('.o-stage-past'), pastInner = q('.o-stage-past-inner'), askEl = q('.o-stage-ask'), typeIn = q('.o-type-input');
    const listenHint = q('.o-listen-hint');

    // ---------- instance state ----------
    let S;
    const I = {bus: {}, q: {level: 2, forced: null, iv: [], lastStep: 0, goodSince: 0, twoD: false}, eng: null, u: {scroll: 0, scrollMax: 0, bot: null, level: 0, listen: 0, think: 0}, botRaf: 0, botMood: 'idle', theme: null, M: SDEF, base: SDEF, springs: null, character: {stagger: .5}, abort: null, aid: null, bg: null, bot: null, words: WORDS, botState: 'idle', botLook: Object.assign({}, CLAY.LOOK0), skinOpt: {zemin: 'kil', warm: 0}, pointer: {x: 0, y: 0, down: false},
      visible: true, running: false, raf: 0, last: 0, w: 390, h: 780, botTok: null, active: true};
    function fresh(load) {
      const o = {load, things: things(load), shape: shapeOf(load), exchanges: EXCHANGES(), open: {}, railOpen: false,
        scene: 'home', busy: false, rush: false, gen: S ? S.gen + 1 : 0, turn: 0, first: true, hold: null, popKey: null, popEntry: null, closing: false,
        where: new Map(), byKey: new Map(), pastWeek: 0, tour: null, glow: new Map(), workOpen: {}, dlPos: 0};
      // every new intent bumps gen; ctx.signal is aborted at that moment
      let gen = o.gen; delete o.gen;
      Object.defineProperty(o, 'gen', {get: () => gen, set: v => { gen = v; if (I.abort) I.abort.abort(); I.abort = null; }, enumerable: true});
      return o;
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
      defaults: SDEF,
      // the motion runtime (THEME_API §6): name = a spring from SPRINGS, tuned by the theme
      spring(name) { return springFor(name); },
      to(el, props, name = 'quick', o = {}) {
        if (!el) return Promise.resolve({done: true});
        if (ctx.reduced) {
          // reduced motion: positions jump, opacity cross-fades; same order, same contact moments
          const pos = {}, op = {};
          for (const [k, v] of Object.entries(props)) (k === 'o' ? op : pos)[k] = v;
          FX.set(el, pos);
          if (o.contact) o.contact();
          if (!('o' in op)) { if (o.clear) FX.clear(el); return Promise.resolve({done: true}); }
          return FX.to(el, op, springOf(.2, 0), {from: o.from && o.from.o != null ? {o: o.from.o} : null, clear: o.clear});
        }
        return FX.to(el, props, springFor(name), o);
      },
      set: (el, props) => FX.set(el, props),
      clear: (el, props) => FX.clear(el, props),
      moving: el => FX.moving(el),
      val: (el, p) => FX.val(el, p),
      seq: () => { const g = S.gen; return makeSeq(() => S.gen === g); },
      stagger: i => Math.min(168, i * 28 * (I.character.stagger * 2 || 1)),
      // a hook announces the moment its weight touches; background impulses (and later sound) fire then
      contact(el) { const d = el && el._contact; if (!d) return; el._contact = null; emit(d.type, d.data); },
      get signal() { if (!I.abort) I.abort = new AbortController(); return I.abort.signal; },
      get time() { return timeNow(); },
      get quality() { return qNow(); },
      // the event bus: any code (a theme's hooks, a skin) can listen to what the background hears
      on(type, fn) { (I.bus[type] = I.bus[type] || []).push(fn); return () => { I.bus[type] = (I.bus[type] || []).filter(f => f !== fn); }; },
      get character() { return I.character; }
    };
    function springFor(name) {
      const base = SPRINGS[name] || SPRINGS.quick, rg = SPRING_RANGE[name] || SPRING_RANGE.quick, th = (I.springs || {})[name];
      let dur = base[0], bounce = base[1];
      if (th) { if (th.duration != null) dur = th.duration; if (th.bounce != null) bounce = th.bounce; }
      else if (SPRING_TOKEN[name]) { const t = parseFloat(tok('d-' + SPRING_TOKEN[name])); if (isFinite(t)) dur = base[0] * t / TOKEN_BASE[SPRING_TOKEN[name]]; }
      dur = Math.min(rg[0][1], Math.max(rg[0][0], dur)); bounce = Math.min(rg[1][1], Math.max(rg[1][0], bounce));
      return springOf(dur, bounce);
    }
    // the prototype's clock: fixed at the fake "now" of the data
    function timeNow() { const m = toMin(NOW), hour = m / 60; return {hour, part: hour < 6 ? 'gece' : hour < 11 ? 'sabah' : hour < 18 ? 'gün' : hour < 23 ? 'akşam' : 'gece', night: hour >= 23 || hour < 5}; }
    // an element that will announce a contact: core emits it when the hook says so, or when the hook ends
    function withContact(el, type, data, p) {
      el._contact = {type, data};
      return Promise.resolve(p).then(r => { ctx.contact(el); return r; });
    }
    const hook = (name, ...args) => {
      let p;
      try { p = (I.M[name] || SDEF[name]).call(ctx, ...args, ctx); }
      catch (e) { console.warn(`OLI theme motion "${name}" failed, using the default`, e); try { p = I.base[name].call(ctx, ...args, ctx); } catch (e2) { p = null; } }
      return Promise.resolve(p).catch(noop);
    };
    const W = ms => new Promise(r => setTimeout(r, S && S.rush ? 0 : ms));

    // ---------- the background ----------
    // the quality ladder: start at Q2 (a weak device never sees a janky first second), median rAF interval
    // over 2 s; down above 18 ms, up after 10 s under 12 ms,
    // at most one step per 3 s. While a pop, stack or travel spring runs, the background drops one level.
    function qNow() {
      const Q = I.q;
      if (ctx.reduced) return 0;
      const base = Q.forced != null ? Q.forced : Q.level;
      return Q.forced == null && base > 1 && FX.els.size ? base - 1 : base;
    }
    function ladder(now, dt) {
      const Q = I.q;
      if (dt > 0 && dt < .25) { Q.iv.push(dt * 1000); if (Q.iv.length > 120) Q.iv.shift(); }
      if (Q.forced != null || Q.iv.length < 60 || now - Q.lastStep < 3000) return;
      const m = Q.iv.slice().sort((a, b) => a - b)[Q.iv.length >> 1];
      if (m > 18 && Q.level > 1) { Q.level--; Q.lastStep = now; Q.iv = []; Q.goodSince = 0; requality(); }
      else if (m < 12 && Q.level < 3) { if (!Q.goodSince) Q.goodSince = now; else if (now - Q.goodSince > 10000) { Q.level++; Q.lastStep = now; Q.goodSince = 0; requality(); } }
      else Q.goodSince = 0;
    }
    let qShown = -1;
    function requality() {
      const q = qNow();
      if (q === qShown) return;
      qShown = q; R.dataset.quality = I.q.twoD ? '2d' : 'q' + q;
      if (I.eng) I.eng.requality();
      if (I.rig) I.rig.quality(q);
      emit('quality', {level: q});
    }
    function frame(now) {
      I.raf = 0;
      if (!I.bg || !I.bg.frame) return;
      const t = now / 1000, dt = I.last ? Math.min(.1, t - I.last) : 0;
      I.last = t;
      ladder(now, dt); requality();
      try { I.bg.frame(t, dt, I.pointer, uniforms()); } catch (e) { console.warn('OLI theme background failed', e); I.bg = null; return; }
      if (I.running) I.raf = requestAnimationFrame(frame);
    }
    function loop() {
      if (I.rig) I.rig.run(!document.hidden && I.visible);
      const run = !!(I.bg && I.bg.frame) && !document.hidden && I.visible && !ctx.reduced && qNow() > 0;
      if (run && !I.running) { I.running = true; I.last = 0; I.raf = requestAnimationFrame(frame); }
      else if (!run && I.running) { I.running = false; cancelAnimationFrame(I.raf); I.raf = 0; }
      if (!run && I.bg && I.bg.frame && !I.raf) I.raf = requestAnimationFrame(frame); // one still frame
    }
    // a snapshot for frame(t, dt, pointer, u): scroll, bot, voice level (0 until the rig), day, stage state
    function uniforms() {
      const tm = timeNow(), u = I.u;
      u.scroll = home.scrollTop / (home.clientHeight || 1); u.scrollMax = (home.scrollHeight - home.clientHeight) / (home.clientHeight || 1);
      u.day = tm.hour / 24; u.night = tm.night ? 1 : 0; u.scene = S.scene; u.phase = ST.phase; u.w = I.w; u.h = I.h;
      const sy = home.scrollTop; u.scrollV = (sy - (I.lastSY || sy)) / (home.clientHeight || 1); I.lastSY = sy;
      u.botGlow = I.rig ? I.rig.channels.glow : .35;
      u.skin = I.skinOpt;
      // calm deepening: 20 s without a touch or an event, the background slows to 30 fps and its time ×0.6
      u.calm = performance.now() - Math.max(I.lastTouch || 0, I.lastEvent || 0) > 20000 ? 1 : 0;
      u.force = !I.running;
      u.quality = qNow();
      return u;
    }
    // sound and haptics hang on the same contact events the background gets (SYSTEMS §2)
    const speaking = () => R.dataset.mic === 'on';
    function feel(type, d) {
      const night = timeNow().night, tb = I.theme && I.theme.sound;
      const play = n => SOUND.play(n, {speech: speaking(), night, timbre: tb});
      if (type === 'settle') {
        if (d.kind === 'held') { play(night ? 'tick' : 'held'); SOUND.feel('held'); }
        else if (d.kind === 'dropped') { play('drop'); SOUND.feel('drop'); }
        else if (d.kind === 'work') { play('whole'); SOUND.feel('whole'); }
        else if (d.kind === 'done' || d.kind === 'share') { play('tick'); SOUND.feel('tick'); }
      } else if (type === 'land') SOUND.feel('land');
      else if (type === 'spread' || type === 'gather') SOUND.feel('selection');
    }
    const emitHighlight = el => { const r = rel(el); emit('highlight', {x: r.x + r.w / 2, y: r.y + r.h, rect: r, color: tagColor((el.style.getPropertyValue('--o-c').match(/tag-(\w+)/) || [])[1] || 'sand')}); };
    function emit(type, data = {}) {
      feel(type, data);
      if (type !== 'bot' && type !== 'level' && type !== 'scroll') I.lastEvent = performance.now();
      if (type === 'settle') lifeEvent(type, data);
      (I.bus[type] || []).forEach(fn => { try { fn(data); } catch (e) { console.warn('OLI bus listener failed', e); } });
      if (type === 'listening') I.u.listen = data.on ? 1 : 0;
      if (type === 'thinking') I.u.think = data.on ? 1 : 0;
      if (I.bg && I.bg.event) { try { I.bg.event(type, data); } catch (e) { console.warn('OLI theme background event failed', e); } }
      if (!I.running && I.bg && I.bg.frame && !I.raf) I.raf = requestAnimationFrame(frame);
    }

    // ---------- the bot: core owns where and when; the theme owns how it looks ----------
    const B = {x: 0, y: 0, s: 1};
    // moods (SYSTEMS §3) include attend and wait; a skin written for the old contract gets only the old names
    const LEGACY_STATE = {attend: 'idle', wait: 'idle'};
    function botSet(state, info) {
      const once = state === 'nod' || state === 'settle' || state === 'travel' || state === 'caught' || state === 'wake';
      if (!once) { I.botMood = state; I.botState = LEGACY_STATE[state] || state; }
      R.dataset.botState = I.botState; R.dataset.botMood = I.botMood || I.botState;
      if (I.rig) { if (once) I.rig.gesture(state, info); else I.rig.setMood(I.botMood); }
      else try { I.bot && I.bot.set && I.bot.set(once ? state : (state === 'caught' ? 'nod' : I.botState), info || {}); } catch (e) { console.warn('OLI theme bot failed', e); }
      if (!once) lifeMood(state);
      emitBot();
    }

    // ---------- the clay bot's situations and its own life (pass 6b, sketches/bot) ----------
    // A situation is a mood, at most one reaction and maybe an activity. Its own life: one quiet activity
    // every ~12–40 s (character), half as often and only the quiet ones on a full day, never at night, never
    // while you touch, speak or have something open; a touch always wins.
    const BL = {on: true, next: 0, last: '', night: false, away: false, tm: [], emptyFor: -1, mood: ''};
    const clay = () => (I.rig && I.rig.clay ? I.rig : null);
    const blLater = (ms, fn) => { const t = setTimeout(() => { BL.tm = BL.tm.filter(x => x !== t); fn(); }, ms); BL.tm.push(t); };
    const blClear = () => { BL.tm.forEach(clearTimeout); BL.tm = []; };
    const lifeGap = () => { const r = clay(), pers = r ? r.look.pers : .45; return (40 - 28 * pers) * 1000 / (S.load === 'packed' ? .5 : 1) + 6000; };
    function lifeMood(state) {
      const r = clay(); if (!r) return;
      // only a change of mood ends what the last one scheduled (arriving home re-sends "idle")
      if (state === BL.mood) return; BL.mood = state;
      blClear();
      if (state !== 'idle') r.stopAct();
      if (state === 'think') blLater(1400, () => { if (I.botMood === 'think') r.act(r.look.pers > .55 ? 'laptop' : 'lookup', {maxT: 4.5}); });
      if (state === 'idle') {
        if (BL.night) { r.setMood('sleepy'); }
        BL.next = Math.max(BL.next, performance.now() + (S.load === 'packed' ? 6000 : 5000));
        // an empty day: once it is settled at home, a coffee (a pause, not a lack)
        if (S.dayEmpty && !BL.night && BL.emptyFor !== S.gen) blLater(900, () => { if (lifeFree() && S.dayEmpty) { BL.emptyFor = S.gen; r.act('sip', {maxT: 11}); BL.next = performance.now() + 14000; } });
      }
    }
    const lifeFree = () => S.scene === 'home' && !S.tour && !S.busy && I.botMood === 'idle' && R.dataset.mic !== 'on' && !FX.moving(botEl) && performance.now() - I.lastTouch > 3000;
    function lifeTick() {
      const r = clay(); if (!r) return;
      const now = performance.now(), st = r.state;
      if (!BL.on || ctx.reduced || BL.night || !lifeFree() || st.reaction || st.activity || now < BL.next) return;
      const pers = r.look.pers, quiet = S.load === 'packed';
      let pool = quiet ? ['read', 'tidy'] : (Math.random() < .3 + .55 * pers ? CLAY.QUIET.concat(CLAY.PLAY) : CLAY.QUIET);
      pool = pool.filter(x => x !== BL.last);
      const id = pool[Math.floor(Math.random() * pool.length)]; BL.last = id;
      r.act(id, {maxT: (5 + 4 * Math.random()) * (.8 + .4 * pers)});
      BL.next = now + lifeGap();
    }
    // the app's events → reactions (tier 1 and 2 only)
    function lifeEvent(type, d) {
      const r = clay(); if (!r || type !== 'settle' || !d) return;
      if (d.kind === 'done' || d.kind === 'share' || d.kind === 'held') r.react('settled');
      else if (d.kind === 'work') { r.react('settled'); blLater(1900, () => { if (lifeFree() || S.scene === 'home') r.act('stretch'); }); }
      else if (d.kind === 'dropped') {
        // it sees the thing off with its eyes, then a small nod: no sigh, no sadness
        const b = botCur(), dx = (d.x || 0) - (b.x + b.w / 2);
        r.setLookAt(Math.sign(dx || -1) * .9); blLater(700, () => { r.setLookAt(0); r.react('nod'); });
      }
    }
    function botWake() {
      const r = clay();
      botSet('wake'); botSet('idle');
      if (r) blLater(1500, () => r.react('shy'));
      if (BL.away) { BL.away = false; blLater(2700, () => { if (S.scene === 'home') floatSay('Hepsi yerinde.'); }); }
    }
    // the bot's place and velocity for the background: every frame while it moves, else on change
    function emitBot() {
      const r = botCur(), z = BOT();
      I.u.bot = {x: r.x + r.w / 2, y: r.y + r.h / 2, vx: FX.vel(botEl, 'x'), vy: FX.vel(botEl, 'y'), mood: I.botMood || I.botState};
      if (I.rig) I.rig.velocity(I.u.bot.vx, I.u.bot.vy);
      emit('bot', I.u.bot);
      if (FX.moving(botEl) && !I.botRaf) I.botRaf = requestAnimationFrame(() => { I.botRaf = 0; emitBot(); });
    }
    const botRectAt = (x, y, s) => { const z = BOT() * s; return {x: x - z / 2, y: y - z / 2, w: z, h: z}; };
    function botCur() { const m = new DOMMatrixReadOnly(getComputedStyle(botEl).transform); const z = BOT(); return {x: m.e, y: m.f, w: z * m.a, h: z * m.a}; }
    const botPlace = r => { const k = r.w / BOT(); FX.set(botEl, {x: r.x, y: r.y, sx: k, sy: k}); };
    async function botTo(p, o = {}) {
      const to = botRectAt(p.x, p.y, p.s);
      Object.assign(B, p);
      const from = botCur();
      const t = I.botTok = {};
      if (o.instant || Math.hypot(from.x - to.x, from.y - to.y) + Math.abs(from.w - to.w) < 1.5) { stop([botEl]); botPlace(to); return; }
      stop([botEl]);
      // a new destination mid-flight keeps the bot's velocity: no "travel" restart for the skin either
      if (!FX.moving(botEl)) botSet('travel', {from, to});
      const tp = hook('travel', botEl, from, to, {kind: 'bot'});
      emitBot();
      await tp;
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
      // a theme that defines its own motion hooks (the four frozen themes) stays on the legacy path: its other
      // hooks and ctx.defaults are the legacy WAAPI ones. A theme without hooks runs on the spring runtime and
      // tunes it with motion.springs and motion.character.
      const mo = th.motion || {}, legacy = Object.keys(mo).some(k => typeof mo[k] === 'function');
      I.base = legacy ? DEF : SDEF;
      I.M = Object.assign({}, I.base, mo);
      ctx.defaults = I.base;
      I.springs = legacy ? null : (mo.springs || null);
      I.character = Object.assign({lean: .5, squash: .5, arc: .5, wordBlur: 1, stagger: .5}, mo.character || {});
      R.dataset.motion = legacy ? 'legacy' : 'springs';
      R.dataset.daypart = timeNow().part;
      I.words = Object.assign({}, WORDS, Object.fromEntries(Object.entries(th.words || {}).filter(([k]) => WORD_KEYS.includes(k))));
      botEl.setAttribute('aria-label', I.words.botLabel + ': dokun, konuşalım');
      listenHint.textContent = I.words.listening;
      bgDom.innerHTML = ''; bgDom.style.cssText = '';
      if (I.eng) { try { I.eng.destroy(); } catch (e) { /* ignore */ } I.eng = null; }
      // a fresh canvas each switch: core never takes a context on it, so a legacy theme may use 2D or WebGL (gap 8)
      const fresh = document.createElement('canvas'); fresh.className = 'o-bg-canvas'; canvas.replaceWith(fresh); canvas = fresh;
      const bgDef = th.background || {};
      const engine = !!(bgDef.fragment || bgDef.paint2d || bgDef.passes) && typeof bgDef.create !== 'function';
      R.dataset.bg = engine ? 'engine' : bgDef.create ? 'legacy' : 'none';
      grainEl.style.cssText = ''; I.grainDpr = 0;
      try {
        if (engine) I.bg = I.eng = makeEngine({canvas, dom: bgDom, root: R}, bgDef, {quality: qNow, tok, force2d: I.q.twoD});
        else I.bg = bgDef.create ? bgDef.create({canvas, dom: bgDom, root: R}, ctx) : null;
      } catch (e) { console.warn('OLI theme background failed to start', e); I.bg = null; I.eng = null; }
      botBody.innerHTML = ''; I.rig = null;
      botBody.style.cssText = '';
      // a theme's own create(host) wins (the four round-2 themes); otherwise core's rig draws the bot
      if (th.bot && typeof th.bot.create === 'function') {
        try { I.bot = th.bot.create(botBody, ctx); }
        catch (e) { console.warn('OLI theme bot failed to start', e); I.bot = DEFAULT_BOT.create(botBody, ctx); }
        R.style.removeProperty('--o-bot-rig');
      } else startRig(th);
      resize();
      botSet(I.botState);
      loop();
      emit('scene', {from: S.scene, to: S.scene});
    }

    // the rig: the theme picks a default design (bot.params), the owner's choice of form and colour wins
    function startRig(th) {
      const pr = (th.bot && th.bot.params) || {}, choice = I.botChoice || {};
      const key = choice.design || pr.design || 'fener', D = BOT_DESIGNS[key] || BOT_DESIGNS.fener;
      const tag = choice.color || pr.color || D.color;
      let skin = null;
      if (th.bot && th.bot.skin && typeof th.bot.skin.create === 'function') { try { skin = th.bot.skin.create(botBody, ctx); } catch (e) { console.warn('OLI bot skin failed', e); } }
      const size = Math.min(64, Math.max(44, pr.size || D.size));
      R.style.setProperty('--o-bot-size', size + 'px'); tokenKeys.push('--o-bot-size');
      I.rig = makeRig(botBody, {design: key, color: rgbOf(tok('tag-' + tag) || tag), skin, reduced: () => ctx.reduced, character: () => I.character, look: () => I.botLook});
      I.rigInfo = {design: key, color: tag};
      R.dataset.botDesign = key;
      I.bot = {set() {}, destroy() { if (I.rig) I.rig.destroy(); if (skin && skin.destroy) skin.destroy(); I.rig = null; }};
      I.rig.setMood(I.botMood || 'idle');
    }
    // static grain at 1 device px (SYSTEMS §4: grain at css px turns into blocks on a 3× screen)
    function paintGrain(dpr) {
      if (I.grainDpr === dpr) return; I.grainDpr = dpr;
      const gv = parseFloat(tok('grain')), amt = Math.min(.06, Math.max(0, isFinite(gv) ? gv : .025)), tint = rgbOf(tok('grain-tint') || '#fff');
      if (!amt) { grainEl.style.cssText = ''; return; }
      const z = 64, n = document.createElement('canvas'); n.width = n.height = z;
      const c = n.getContext('2d'), img = c.createImageData(z, z);
      // blue-ish noise: white noise minus its local mean, so the grain has no clumps
      const w = new Float32Array(z * z).map(() => Math.random());
      for (let y = 0; y < z; y++) for (let x = 0; x < z; x++) { const i = y * z + x; let m = 0; for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) m += w[((y + dy + z) % z) * z + (x + dx + z) % z]; const v = Math.max(0, Math.min(1, .5 + (w[i] - m / 9) * 1.6));
        img.data.set([tint[0], tint[1], tint[2], Math.round(v * amt * 2 * 255)], i * 4); }
      c.putImageData(img, 0, 0);
      grainEl.style.cssText = `background-image:url(${n.toDataURL()});background-size:${z / dpr}px ${z / dpr}px;image-rendering:pixelated`;
    }
    function resize() {
      const w0 = I.w, h0 = I.h;
      I.w = R.offsetWidth || 390; I.h = R.offsetHeight || 780;
      const changed = !I.sized || w0 !== I.w || h0 !== I.h, first = !I.sized; I.sized = true;
      R.style.setProperty('--o-h', I.h + 'px');
      R.style.setProperty('--o-w', I.w + 'px');
      R.style.setProperty('--o-lyric-x', Math.round(gutter() + BOT() * .8 + 14) + 'px');
      const probe = document.createElement('div');
      probe.style.cssText = 'position:absolute;visibility:hidden;padding-bottom:env(safe-area-inset-bottom,0px)';
      R.appendChild(probe); safeB = parseFloat(getComputedStyle(probe).paddingBottom) || 0; probe.remove();
      const dpr = Math.min(2, window.devicePixelRatio || 1);
      if (!I.eng) { canvas.width = Math.round(I.w * dpr); canvas.height = Math.round(I.h * dpr); }
      else paintGrain(window.devicePixelRatio || 1);
      if (I.bg && I.bg.resize) { try { I.bg.resize(I.w, I.h, dpr); } catch (e) { console.warn(e); } }
      if (!S) return;
      // a no-op resize (an observer firing without a size change) never moves the bot; a real one (rotation,
      // the keyboard) lets it glide to its new place instead of jumping (pass 4, bot travel probe)
      if (changed && S.scene === 'home' && !S.busy) botHome({instant: first});
      else if (changed && S.scene === 'pop') { const sl = pop.querySelector('.o-pop-botslot'); if (sl) botTo(slotPt(sl)); }
      if (I.bg && !I.running) emit('resize', {w: I.w, h: I.h});
      if (changed && !first) attachDay();
    }

    /* ---------------- rendering the home ---------------- */
    const tagVar = c => `--o-c:var(--o-tag-${c})`;
    const tagColor = c => tok('tag-' + c) || '';
    // a deadline's date: day offset → weekday and day of month (fake calendar: today is Cumartesi 28 Kasım)
    const DAY3 = ['CMT', 'PAZ', 'PZT', 'SAL', 'ÇAR', 'PER', 'CUM'];
    const dateOf = d => { const n = 28 + d; return n > 30 ? n - 30 : n < 1 ? n + 31 : n; };
    const wday = d => ((d % 7) + 7) % 7;
    // the calendar leaf: only where a thing has a deadline (pass 5). Beside it, the time (or "geçti").
    function leafHTML(t, small, under) {
      if (!t.due) return '';
      const passed = t.due.d < 0, d = t.due.d;
      const hr = passed ? 'geçti' : d === 0 ? t.due.at : d === 1 ? 'yarın' : `${d} gün`;
      return `<span class="o-due${small ? ' is-small' : ''}"><span class="o-due-hr">${esc(hr)}${under ? under : ''}</span><span class="o-leaf" style="${tagVar(t.c)}"><b>${DAY3[wday(d)]}</b><span>${dateOf(d)}</span></span></span>`;
    }
    // the area's name, in the area's colour, opens the row's detail line
    const areaHTML = t => t.area ? `<span class="o-area">${esc(AREAS[t.area].n)}</span>` : '';
    function metaOf(e) {
      const t = e.t;
      if (e.as === 'share') {
        if (t.spread) return `${t.t} · bugün ${hrsTxt(t.spread.plan[0] || 0)}`;
        const last = t.steps.filter(s => !s.done).length === 1;
        return `${t.t} · ` + (last ? 'bugün son kısım' : 'bugünkü adım');
      }
      if (e.as === 'passed') return '';
      if (e.as === 'quiet' || e.as === 'wait') return t.since || '';
      return '';
    }
    // inside a group whose things all share one area, the area is not repeated on every piece (EYE: no badge on every thing)
    const metaHTML = (e, noArea) => { const a = noArea ? '' : areaHTML(e.t), m = metaOf(e); return a + (a && m ? ' · ' : '') + esc(m); };
    // marks: a theme may draw them (marks.render(slot, state) → markup); core's default is the ring
    const MARK_STATES = ['open', 'done', 'undated', 'dropped', 'share'];
    function markInner(t, state) {
      const r = I.theme && I.theme.marks && I.theme.marks.render;
      if (r) { try { return `<i class="o-mark-dot is-drawn" data-state="${state}">${r(t.c, state, {area: t.area})}</i>`; } catch (e) { console.warn('OLI theme marks failed', e); } }
      return '<i class="o-mark-dot"></i>';
    }
    function barCells(t) {
      const sp = t.spread, prior = sp.done - sp.logged, out = [];
      if (prior > 0) out.push({id: 'prior', cls: 'is-done', h: prior, n: prior, f: 0, label: 'önce'});
      const t0 = sp.logged + (sp.plan[0] || 0);
      if (t0 > 0) out.push({id: 'd0', cls: t.shareDone ? 'is-done' : 'is-today', h: t0, n: t0, f: Math.round(sp.logged / t0 * 100), label: 'bugün'});
      for (let d = 1; d <= 5; d++) if (sp.plan[d]) out.push({id: 'd' + d, cls: 'is-later', h: sp.plan[d], n: sp.plan[d], f: 0, label: SHORT[d]});
      return out;
    }
    // a piece of a group (pass 5): sq = a square (mark above, title on a fixed bottom line), half / full = a row
    const pcAttr = pc => pc ? {cls: ` o-pc is-${pc.k}`, style: `;order:${pc.o}`} : {cls: '', style: ''};
    function thingHTML(e, pc) {
      const t = e.t, k = esc(e.key), extra = (S.popKey === e.key ? ' is-lifted' : '') + (S.hold === e.key ? ' is-holding' : '');
      if (!entryOpen(e)) return doneHTML(e, extra, pc);
      const label = titleOf(e), meta = metaHTML(e, pc && pc.noArea), P = pcAttr(pc);
      let cls = 'o-thing';
      if (e.as === 'share') cls += ' o-share';
      else cls += ' o-small';
      cls += {quiet: ' is-quiet', wait: ' is-quiet is-waiting', soon: ' is-quiet is-soon', passed: ' is-passed', due: ' is-due', later: ' is-later'}[e.as] || '';
      const st = e.as === 'quiet' || e.as === 'wait' ? 'undated' : 'open';
      // the leaf of a work with a backing sits on the backing, not again on its share
      const due = (pc && pc.k === 'sq') || (e.as === 'share' && t.pin) ? '' : leafHTML(t);
      return `<div class="${cls}${P.cls}${extra}" data-k="${k}" data-form="open" style="${tagVar(t.c)}${P.style}"><button class="o-mark" data-k="${k}#m" data-act="mark" aria-label="${esc(label)}: bitti">${markInner(t, st)}</button>`
        + `<button class="o-thing-body" data-act="open"><span class="o-thing-main"><span class="o-thing-title" data-k="${k}#t">${esc(label)}</span>${meta ? `<span class="o-thing-meta">${meta}</span>` : ''}</span>${due}</button></div>`;
    }
    function doneHTML(e, extra = '', pc) {
      const t = e.t, dropped = t.state === 'dropped', label = titleOf(e), P = pcAttr(pc), k = esc(e.key);
      const share = e.as === 'share' && t.state === 'open';
      // a closed share says only what comes next; a closed thing says it is closed
      const note = dropped ? 'bıraktın' : share ? nextShareText(t) : 'bitti';
      return `<button class="${dropped ? 'o-dropped' : 'o-done'}${e.as === 'share' ? ' is-share' : ''}${P.cls}${extra}" data-k="${k}" data-form="${dropped ? 'dropped' : 'done'}" data-act="open" style="${tagVar(t.c)}${P.style}" aria-label="${esc(label)}: kapandı, aç">`
        + `<span class="o-mark" data-k="${k}#m">${markInner(t, dropped ? 'dropped' : share ? 'share' : 'done')}</span><span class="o-done-title" data-k="${k}#t">${esc(label)}</span>${note && !(pc && pc.k === 'sq') ? `<span class="o-done-note">${esc(note)}</span>` : ''}</button>`;
    }
    // the work with today's share (pass 5): the share is the object in front; the whole work is a narrower,
    // darker backing above it with a thin segmented line and the leaf. A tap on the backing grows it into the
    // week graph: the same pieces of the line become the columns (one element each, morphing).
    function pinHTML(e) {
      const t = e.t, k = esc(e.key), extra = S.popKey === e.key ? ' is-lifted' : '', open = !!S.workOpen[e.key];
      if (t.state !== 'open') return doneHTML(e, extra);
      const cells = barCells(t), mx = Math.max(...cells.map(c => c.h), 1);
      return `<div class="o-pinned o-work${open ? ' is-open' : ''}${e.share ? '' : ' is-quiet'}${extra}" data-k="${k}" data-form="open" style="${tagVar(t.c)}">`
        + `<div class="o-work-back" data-k="${k}#b" data-act="work" role="button" tabindex="0" aria-expanded="${open}" aria-label="${esc(t.t)}: hafta">`
        + `<span class="o-work-head"><span class="o-work-title" data-k="${k}#ti"${open ? ' data-act="open"' : ''}>${esc(t.t)}</span>${leafHTML(t, true)}</span>`
        + `<span class="o-work-days" data-k="${k}#days">${cells.map(c => `<i class="o-wd ${c.cls}" data-k="${k}#${c.id}" style="--h:${c.h};--hh:${(c.h / mx).toFixed(3)}"></i>`).join('')}</span>`
        + `<span class="o-work-labels" data-k="${k}#lb">${cells.map(c => `<u class="${c.cls}" style="--h:${c.h}">${esc(c.label)} <b>${String(c.n).replace('.', ',')}</b></u>`).join('')}</span>`
        + `</div>` + (e.share ? thingHTML(e.share) : '') + `</div>`;
    }
    // a stack carries the colours of what is inside: data-colors, --o-c0…--o-c3, --o-c (the first) and --o-cs (a gradient top to bottom)
    function stackColors(cs) {
      const u = cs.slice(0, 4), v = u.map(c => `var(--o-tag-${c})`);
      const grad = v.length > 1 ? `linear-gradient(180deg,${v.join(',')})` : (v[0] || 'var(--o-line-2)');
      return `data-colors="${esc(cs.join(' '))}" style="--o-c:${v[0] || 'var(--o-fg-3)'};${v.map((x, i) => `--o-c${i}:${x};`).join('')}--o-cs:${grad}"`;
    }
    // the measured rule (pass 5, work_group2): a name that fits one line in a square is a square; one that
    // fits half a row is a half row; else a full row. Density: ≤3 things full rows; 4–8 half rows where they
    // fit; 9+ squares where they fit. Fitting pieces come first (CSS order, so the DOM order never changes).
    let measureCv = null;
    function textW(s) {
      measureCv = measureCv || document.createElement('canvas').getContext('2d');
      const f = `${tok('fw-strong') || 600} ${tok('fs-body') || '15px'} ${tok('font-ui') || 'system-ui'}`;
      if (measureCv.font !== f) measureCv.font = f;
      return measureCv.measureText(s).width + 2;
    }
    function piecesOf(items) {
      const n = items.length, inner = I.w - gutter() * 2 - 16, gap = 6;
      const sqW = (inner - gap * 3) / 4 - 18, halfW = (inner - gap) / 2 - 44 - 12;
      return items.map((e, i) => {
        const w = textW(titleOf(e)), sub = entryOpen(e) && !!metaOf(e);
        let k = 'full';
        if (n >= 9) k = w <= sqW ? 'sq' : 'full';            // b1: squares, then full rows
        else if (n >= 4 && !sub && w <= halfW) k = 'half';     // b2: half rows, then full rows
        return {k, o: (k === 'full' ? 100 : 0) + i};
      });
    }
    // a group, closed: one header row (a pile of marks, the name, the count). No chevron, no preview.
    function pileHTML(st) {
      const cs = [...new Set(st.items.map(e => e.t.c))].slice(0, 3);
      while (cs.length < Math.min(3, st.items.length)) cs.push(cs[0]);
      return `<span class="o-stack-sign" data-n="${cs.length}">${cs.map((c, i) => `<i class="o-pile-${i}" style="${tagVar(c)}">${markInner({c}, 'open').replace('o-mark-dot', 'o-pile-mark')}</i>`).join('')}</span>`;
    }
    function stackHTML(st) {
      const open = !!S.open[st.key], live = st.items.filter(e => e.type !== 'thing' || entryOpen(e));
      const pcs = piecesOf(st.items), one = new Set(st.items.map(e => e.t.area)).size === 1;
      pcs.forEach(x => { x.noArea = one; });
      const shape = st.shape && st.shape.length ? `<p class="o-stack-shape">${st.shape.map(x => `<span><b>${x.h}</b>${esc(x.t)}</span>`).join('<i>·</i>')}</p>` : '';
      return `<div class="o-stack o-stack-${st.kind}${open ? ' is-open' : ''}" data-k="${esc(st.key)}" data-stack="${esc(st.key)}" data-n="${Math.min(3, live.length)}" data-count="${st.items.length}" ${stackColors(st.items.map(e => e.t.c))}>`
        + `<button class="o-stack-title" data-title data-act="stack" aria-expanded="${open}">${pileHTML(st)}<span class="o-stack-head"><span class="o-stack-name">${esc(st.name)}</span></span>`
        + `<span class="o-stack-count">${live.length || st.items.length}</span></button>`
        + `<div class="o-stack-body" data-body><div class="o-stack-inner">${shape}${st.items.map((e, i) => thingHTML(e, pcs[i])).join('')}</div></div></div>`;
    }
    // the day line (pass 6, material3 design A "Boncuktan sarkma"): one set of elements, two forms. Collapsed,
    // the sentence on a line (now-bead, segments, times, names; a full day folds its last things into "+k",
    // never dots); open, the same elements hang down from the now-bead into the day's schedule (times, names,
    // durations, free stretches said plainly). A tap toggles; the form follows one spring-driven t, so a tap
    // mid-motion reverses from wherever it is. No chevron.
    function shapeHTML() {
      const E = S.shape[0] || [];
      if (!E.length) return '';
      return `<div class="o-shape o-day${S.railOpen ? ' is-open' : ''}" data-k="shape" data-own="1" data-act="day" role="button" tabindex="0" aria-expanded="${S.railOpen}" aria-label="Günün çizgisi: ${esc(E.map(x => x.h + ' ' + x.t).join(', '))}"></div>`;
    }
    const DSEG = ['apricot', 'sand', 'rose', 'lilac'];
    const dEase = x => x < .5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
    const dClamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
    const dLerp = (a, b, t) => a + (b - a) * t;
    function mountDay(host) {
      const E = S.shape[0] || [], nowH = toMin(NOW) / 60;
      const items = E.filter(x => toMin(x.end) > toMin(NOW)).map((x, i) => ({h: toMin(x.h) / 60, dur: (toMin(x.end) - toMin(x.h)) / 60, time: x.h, name: x.t, det: span(toMin(x.end) - toMin(x.h)), slot: DSEG[(i + 1) % DSEG.length]}));
      const endH = items.length ? items[items.length - 1].h + items[items.length - 1].dur : nowH + 1, endT = fromMin(Math.round(endH * 60));
      host.innerHTML = '';
      const els = [];
      const add = (cls, html, style) => { const e = document.createElement('div'); e.className = cls; if (html != null) e.innerHTML = html; if (style) e.setAttribute('style', style); host.append(e); els.push(e); return e; };
      const W = host.clientWidth || 350, Y = 22, ROW = 38, NX = 72;
      const nowB = add('o-day-now'), nowL = add('o-day-tx', `<em>${NOW}</em>`), nowN = add('o-day-tx o-day-nm', 'Şimdi');
      const its = items.map(it => ({it, dot: add('o-day-dot', null, `--o-c:var(--o-tag-${it.slot})`), time: add('o-day-tx', `<em>${it.time}</em>`), name: add('o-day-tx o-day-nm', esc(it.name)), det: add('o-day-tx o-day-dt', esc(it.det))}));
      const endM = add('o-day-moon'), endTt = add('o-day-tx', `<em class="is-end">${endT}</em>`), endN = add('o-day-tx o-day-dt', 'sonrası boş');
      const segs = [];
      for (let i = 0; i <= its.length; i++) {
        const a = i === 0 ? nowH : items[i - 1].h + items[i - 1].dur, b = i < items.length ? items[i].h : endH;
        const c1 = DSEG[Math.min(3, Math.floor(i * 4 / (its.length + 1)))], c2 = DSEG[Math.min(3, Math.floor((i + 1) * 4 / (its.length + 1)))];
        const seg = add('o-day-seg', null, `background:linear-gradient(90deg,color-mix(in oklab,var(--o-tag-${c1}) 72%,var(--o-surface)),color-mix(in oklab,var(--o-tag-${c2}) 55%,var(--o-surface)))`);
        const gap = b - a, lab = gap >= 1 ? add('o-day-tx o-day-fr', `${Math.floor(gap + 1e-6)} sa boş`) : null;
        segs.push({seg, lab, gap});
      }
      const w = e => e.offsetWidth;
      const tokE = add('o-day-tx', '');
      // horizontal: as much of the sentence as fits; the rest folds into "+k" (never dots)
      const H = new Map(), SEGMIN = 16;
      const tryLayout = (vis, shown, fl) => {
        let fixed = 11 + 10 + 8;
        its.slice(0, vis).forEach((o, i) => { fixed += 5 + 4 + w(o.time) + (i < shown ? 4 + w(o.name) : 0) + 8; });
        if (vis < its.length) { tokE.innerHTML = `<em class="is-end">+${its.length - vis}</em>`; fixed += w(tokE) + 8; }
        if (fl && segs[0].lab) fixed += w(segs[0].lab) + 8;
        const n = vis + 1, avail = W - fixed;
        return {ok: avail >= n * SEGMIN, avail, n};
      };
      let best = null;
      for (const fl of (segs[0].gap >= 1.5 ? [true, false] : [false]))
        for (let vis = its.length; vis >= 1; vis--) for (let sh = vis; sh >= 0; sh--) { if (!tryLayout(vis, sh, fl).ok) continue; const sc = sh * 2 + vis + (fl ? 1 : 0); if (!best || sc > best.sc) best = {vis, sh, fl, sc}; }
      if (!best) best = {vis: Math.min(1, its.length), sh: 0, fl: false};
      const {vis, sh: shown, fl: firstLabel} = best, Lt = tryLayout(vis, shown, firstLabel);
      if (vis === its.length) tokE.innerHTML = '<em class="is-end">+0</em>';
      const gaps = segs.slice(0, vis + 1).map(q => q.gap), tg = gaps.reduce((a, b) => a + b, 0) || 1;
      const lens = gaps.map(g => Math.max(SEGMIN, Lt.avail * g / tg)), scl = Math.min(1, Lt.avail / lens.reduce((a, b) => a + b, 0));
      let x = 0, foldX = 0;
      H.set(nowB, {x: 5.5, y: Y, s: 1}); x = 11;
      if (firstLabel && segs[0].lab) { H.set(segs[0].lab, {x: x + 5, y: Y - 9, clip: 0}); x += w(segs[0].lab) + 8; }
      segs.forEach((q, i) => {
        if (i > vis) { H.set(q.seg, {x: foldX, y: Y, len: 0, a: 0}); if (q.lab) H.set(q.lab, {x: foldX, y: Y - 9, clip: 1}); return; }
        if (q.lab && !(i === 0 && firstLabel)) H.set(q.lab, {x: x + 4, y: Y - 9, clip: 1});
        const len = lens[i] * scl;
        H.set(q.seg, {x: x + 4, y: Y, len: Math.max(6, len - 8), a: 0}); x += len;
        if (i < vis) {
          const o = its[i];
          H.set(o.dot, {x: x + 2.5, y: Y, s: 5}); x += 9;
          H.set(o.time, {x, y: Y - 9}); x += w(o.time);
          if (i < shown) { H.set(o.name, {x: x + 4, y: Y - 9, clip: 0}); x += 4 + w(o.name); } else H.set(o.name, {x, y: Y - 9, clip: 1});
          H.set(o.det, {x, y: Y - 9, clip: 1}); x += 4;
        } else if (vis < its.length) {
          H.set(tokE, {x: x + 4, y: Y - 9, clip: 0}); foldX = x + 4; x += w(tokE) + 8;
          for (let k = vis; k < its.length; k++) { const o = its[k]; H.set(o.dot, {x: foldX + 4, y: Y, s: 0}); [o.time, o.name, o.det].forEach(e => H.set(e, {x: foldX, y: Y - 9, clip: 1})); }
        }
      });
      if (vis === its.length) H.set(tokE, {x, y: Y - 9, clip: 1});
      [endM, endTt, endN].forEach((e, i) => H.set(e, i ? {x: Math.min(W - 5, x + 9), y: Y - 9, clip: 1} : {x: Math.min(W - 5, x + 9), y: Y, s: 1}));
      H.set(nowL, {x: 5.5, y: Y - 9, clip: 1}); H.set(nowN, {x: 5.5, y: Y - 9, clip: 1});
      // vertical: the rail at 5.5, times at 24, names at 72
      const V = new Map(); let y = Y;
      V.set(nowB, {x: 5.5, y, s: 1}); V.set(nowL, {x: 24, y: y - 9, clip: 0}); V.set(nowN, {x: NX, y: y - 9, clip: 0});
      segs.forEach((q, i) => {
        const y0 = y; let next = y + ROW;
        if (q.lab) { V.set(q.lab, {x: NX, y: y + ROW / 2 + 1, clip: 0}); next += 20; }
        V.set(q.seg, {x: 5.5, y: y0 + 9, len: next - y0 - 18, a: 90}); y = next;
        if (i < its.length) { const o = its[i]; V.set(o.dot, {x: 5.5, y, s: 11}); V.set(o.time, {x: 24, y: y - 9}); V.set(o.name, {x: NX, y: y - 9, clip: 0}); V.set(o.det, {x: NX + w(o.name) + 8, y: y - 9, clip: 0}); }
      });
      if (its.length) { const tv = V.get(its[Math.min(vis, its.length - 1)].time); V.set(tokE, {x: tv.x, y: tv.y, clip: 1}); } else V.set(tokE, {x: 24, y: Y - 9, clip: 1});
      V.set(endM, {x: 5.5, y, s: 1}); V.set(endTt, {x: 24, y: y - 9, clip: 0}); V.set(endN, {x: NX, y: y - 9, clip: 0});
      const HV = y + 20, rank = new Map(), parent = new Map(), segEnds = new Map(), anchor = new Map(), bead = {x: 5.5, y: Y};
      [nowB, nowL, nowN].forEach(e => rank.set(e, 0));
      segs.forEach((q, i) => { rank.set(q.seg, i + .5); if (q.lab) rank.set(q.lab, i + .5); });
      its.forEach((o, i) => [o.dot, o.time, o.name, o.det].forEach(e => rank.set(e, i + 1)));
      [endM, endTt, endN].forEach(e => rank.set(e, its.length + 1)); rank.set(tokE, vis + 1);
      [nowL, nowN].forEach(e => parent.set(e, nowB)); its.forEach(o => [o.time, o.name, o.det].forEach(e => parent.set(e, o.dot))); [endTt, endN].forEach(e => parent.set(e, endM));
      segs.forEach((q, i) => { const an = i === 0 ? nowB : its[i - 1].dot; if (q.lab) parent.set(q.lab, an); segEnds.set(q.seg, [an, i < its.length ? its[i].dot : endM]); });
      const Rk = its.length + 1;
      const ordered = els.filter(e => !parent.has(e) && !segEnds.has(e)).concat(els.filter(e => parent.has(e)), els.filter(e => segEnds.has(e)));
      function place(t) {
        t = dClamp(t); let maxY = 22;
        for (const e of ordered) {
          const a = H.get(e), b = V.get(e); if (!a || !b) continue;
          const r = rank.get(e) || 0, st = .09, te = dClamp((t - r / Rk * st * Rk * .5) / (1 - st * Rk * .5)), k = dEase(te);
          const ends = segEnds.get(e), par = parent.get(e);
          if (ends) {
            const [s0, s1] = ends, A0 = anchor.get(s0), A1 = anchor.get(s1), h0 = H.get(s0), v0 = V.get(s0), h1 = H.get(s1), v1 = V.get(s1);
            const sx = A0[0] + dLerp(a.x - h0.x, b.x - v0.x, k), sy = A0[1] + dLerp(a.y - h0.y, b.y - v0.y, k);
            const ex = A1[0] + dLerp(a.x + a.len - h1.x, b.x - v1.x, k), ey = A1[1] + dLerp(a.y - h1.y, b.y + b.len - v1.y, k);
            e.style.width = Math.max(0, Math.hypot(ex - sx, ey - sy)).toFixed(2) + 'px';
            e.style.transform = `translate(${sx.toFixed(2)}px,${sy.toFixed(2)}px) rotate(${(Math.atan2(ey - sy, ex - sx) * 180 / Math.PI).toFixed(2)}deg)`;
            maxY = Math.max(maxY, sy + 6, ey + 6); continue;
          }
          let px, py;
          if (!par) { // design A: the bead stays; everything swings around it, from the line down into the day
            const pa = [a.x - bead.x, a.y - bead.y], pb = [b.x - bead.x, b.y - bead.y], ra = Math.hypot(pa[0], pa[1]), rb = Math.hypot(pb[0], pb[1]);
            // still a swing on a circle around the bead, but the depth grows evenly with k and the angle follows
            // from it (a plain angle lerp reaches its depth in the first third and pushes what sits below too fast)
            const rr = dLerp(ra, rb, k), dy = dLerp(pa[1], pb[1], k), s1 = rr > 1e-3 ? Math.max(-1, Math.min(1, dy / rr)) : 0;
            const sx = Math.sign(dLerp(pa[0], pb[0], k) || 1);
            px = bead.x + sx * rr * Math.sqrt(1 - s1 * s1); py = bead.y + dy; anchor.set(e, [px, py]);
          } else { const pa = H.get(par), pb = V.get(par), ap = anchor.get(par); px = ap[0] + dLerp(a.x - pa.x, b.x - pb.x, k); py = ap[1] + dLerp(a.y - pa.y, b.y - pb.y, k); }
          let tr = `translate(${px.toFixed(2)}px,${py.toFixed(2)}px)`;
          if (a.s != null) { const sc = dLerp(a.s, b.s, k); if (e.classList.contains('o-day-dot')) { e.style.width = e.style.height = sc + 'px'; e.style.margin = (-sc / 2) + 'px 0 0 ' + (-sc / 2) + 'px'; } }
          if (a.clip != null || b.clip != null) { const ac = a.clip != null ? a.clip : 0, bc = b.clip != null ? b.clip : 0, c = dLerp(ac, bc, dEase(dClamp((te - (ac > bc ? .25 : 0)) / .75))); e.style.clipPath = `inset(0 ${(c * 100).toFixed(1)}% 0 0)`; }
          e.style.transform = tr;
          maxY = Math.max(maxY, py + (e.classList.contains('o-day-tx') ? 18 : 6));
        }
        // the room the day takes is the room its elements take, so nothing overlaps what sits below
        host.style.height = Math.max(44, Math.min(HV, maxY + 10)) + 'px';
      }
      return {place, sig: W + '|' + S.load};
    }
    // the day line's t runs on a spring (the travel spring: the longest form change), so a second tap reverses it
    function attachDay() {
      const host = flow.querySelector('.o-day'); if (!host) return;
      const sig = (host.clientWidth || 350) + '|' + S.load;
      if (!host._day || host._day.sig !== sig) { host._day = mountDay(host); host._dt = host._dt || {t: S.railOpen ? 1 : 0, v: 0}; }
      host._day.place(host._dt.t);
    }
    function toggleDay() {
      const host = flow.querySelector('.o-day'); if (!host) return;
      S.railOpen = !S.railOpen; host.classList.toggle('is-open', S.railOpen); host.setAttribute('aria-expanded', String(S.railOpen));
      const d = host._dt = host._dt || {t: 0, v: 0}, target = S.railOpen ? 1 : 0, sp = springFor('travel');
      emit(S.railOpen ? 'spread' : 'gather', Object.assign(center(host), {el: host, colors: []}));
      if (ctx.reduced) { d.t = target; d.v = 0; host._day.place(target); return; }
      d.target = target;
      if (d.raf) return;
      let last = 0;
      const tick = now => {
        const dt = Math.min(.034, last ? (now - last) / 1000 : 1 / 60); last = now;
        for (let s2 = dt; s2 > 1e-6; s2 -= 1 / 240) { const h = Math.min(1 / 240, s2), acc = -sp.k * (d.t - d.target) - sp.c * d.v; d.v += acc * h; d.t += d.v * h; }
        const done = Math.abs(d.t - d.target) < .001 && Math.abs(d.v) < .01;
        if (done) { d.t = d.target; d.v = 0; }
        if (host.isConnected && host._day) host._day.place(d.t);
        d.raf = done || !host.isConnected ? 0 : requestAnimationFrame(tick);
      };
      d.raf = requestAnimationFrame(tick);
    }
    // deadlines (pass 5, Sıra): equal cards in one strip near the top, the next one peeking; the label and
    // the strip's end open the overview. No deadlines: one quiet line.
    function deadlines(list) {
      return list.filter(t => t.due && t.due.d >= 0 && t.state === 'open').sort((a, b) => a.due.d - b.due.d || toMin(a.due.at.includes(':') ? a.due.at : '23:59') - toMin(b.due.at.includes(':') ? b.due.at : '23:59'));
    }
    function stripHTML(m) {
      const xs = m.dls;
      if (!xs.length) return `<section class="o-dl is-empty" data-k="dl" aria-label="Teslimler"><p class="o-dl-none">Bu hafta teslim yok.</p></section>`;
      return `<section class="o-dl" data-k="dl" aria-label="Teslimler"><button class="o-label o-dl-label" data-k="dl:label" data-act="dl-all">Teslimler <span>${xs.length}</span></button>`
        + `<div class="o-dl-view" data-k="dl:view"><div class="o-dl-track" data-k="dl:track">`
        + xs.map(t => `<button class="o-dl-card${S.popKey === 'dl:' + t.id ? ' is-lifted' : ''}" data-k="dl:${esc(t.id)}" data-act="dl-open" style="${tagVar(t.c)}"><span class="o-dl-top">${leafHTML(t, true, areaHTML(t))}</span><span class="o-dl-name">${esc(t.t)}</span><span class="o-dl-area">${areaHTML(t)}</span></button>`).join('')
        + `<button class="o-dl-card o-dl-more" data-k="dl:more" data-act="dl-all"><span class="o-dl-name">Hepsi</span><span class="o-dl-area">${num(xs.length)} teslim</span></button>`
        + `</div></div></section>`;
    }
    function pastLine() { const n = PAST[0].days[0].items.length; return `Dün ${num(n)} şey kapandı`; }
    function homeHTML(m) {
      return `<div class="o-top" aria-hidden="true"></div>`
        + `<header class="o-overview" data-k="over"><p class="o-date">${TODAY_LABEL}</p><h1 class="o-sentence">${esc(m.sentence)}</h1><p class="o-sub">${esc(m.sub)}</p></header>`
        + shapeHTML() + stripHTML(m)
        + `<section class="o-section o-today" data-k="today" aria-label="Bugün"><p class="o-label" data-k="label:today">Bugün</p>${m.today.map(e => e.type === 'stack' ? stackHTML(e) : e.type === 'pin' ? pinHTML(e) : thingHTML(e)).join('')}</section>`
        + (m.coming.length ? `<section class="o-section o-coming" data-k="coming" aria-label="Önümüzde"><p class="o-label" data-k="label:coming">Önümüzde</p>${m.coming.map(e => stackHTML(e)).join('')}</section>` : '')
        + `<button class="o-past-line" data-k="past" data-act="past">${pastLine()}</button><div class="o-end" aria-hidden="true"></div>`;
    }

    /* keyed patching (pass 5): the flow is never rebuilt. New markup is matched to the elements already there by
       data-k (anywhere in the flow, so a thing can change parent and stay the same element); unkeyed nodes by
       position. Attributes and markup styles are updated, script-owned inline styles (springs, heights) kept,
       runtime classes kept. So every change of form is a morph of the same element. */
    const RUNTIME_CLS = ['is-gathering', 'is-placed'];
    function patchFlow(root, html) {
      const tpl = document.createElement('template'); tpl.innerHTML = html;
      const pool = new Map();
      root.querySelectorAll('[data-k]').forEach(el => pool.set(el.dataset.k, el));
      const used = new Set();
      patchKids(root, tpl.content, pool, used);
    }
    function styleProps(cssText) { const d = document.createElement('i').style; d.cssText = cssText || ''; const o = {}; for (let i = 0; i < d.length; i++) o[d[i]] = d.getPropertyValue(d[i]); return o; }
    function patchAttrs(o, n) {
      for (const a of [...o.attributes]) if (a.name !== 'style' && a.name !== 'class' && !n.hasAttribute(a.name)) o.removeAttribute(a.name);
      for (const a of [...n.attributes]) {
        if (a.name === 'style' || a.name === 'class') continue;
        if (o.getAttribute(a.name) !== a.value) o.setAttribute(a.name, a.value);
      }
      // classes: the markup's, plus the runtime ones the element carries (a gather in flight keeps is-open)
      const keep = RUNTIME_CLS.filter(c => o.classList.contains(c));
      if (o.classList.contains('is-gathering')) keep.push('is-open');
      const want = (n.getAttribute('class') || '').split(/\s+/).filter(Boolean).concat(keep);
      const cur = (o.getAttribute('class') || '').split(/\s+/).filter(Boolean);
      if (want.join(' ') !== cur.join(' ')) o.setAttribute('class', [...new Set(want)].join(' '));
      // styles: only the properties the markup owns change; inline ones written by code stay
      const was = o._ms || {}, now = styleProps(n.getAttribute('style'));
      for (const k in was) if (!(k in now)) o.style.removeProperty(k);
      for (const k in now) if (o.style.getPropertyValue(k) !== now[k]) o.style.setProperty(k, now[k]);
      o._ms = now;
    }
    function patchKids(o, n, pool, used) {
      const oldKids = [...o.childNodes], out = [];
      let i = 0;
      for (const nn of [...n.childNodes]) {
        let m = null;
        if (nn.nodeType === 1 && nn.dataset.k) {
          const c = pool.get(nn.dataset.k);
          if (c && !used.has(c) && c.tagName === nn.tagName && !c.contains(o)) m = c;
        } else {
          while (i < oldKids.length && (used.has(oldKids[i]) || (oldKids[i].nodeType === 1 && oldKids[i].dataset.k))) i++;
          const c = oldKids[i];
          if (c && c.nodeType === nn.nodeType && (c.nodeType !== 1 || c.tagName === nn.tagName)) { m = c; i++; }
        }
        if (m) {
          used.add(m);
          if (m.nodeType === 1) { patchAttrs(m, nn); if (!m.dataset.own) patchKids(m, nn, pool, used); }
          else if (m.nodeValue !== nn.nodeValue) m.nodeValue = nn.nodeValue;
          out.push(m);
        } else { out.push(nn); if (nn.nodeType === 1) { nn._ms = styleProps(nn.getAttribute('style')); nn.querySelectorAll('[style]').forEach(x => { x._ms = styleProps(x.getAttribute('style')); }); } }
      }
      oldKids.forEach(c => { if (!used.has(c) && c.parentNode === o && !out.includes(c)) c.remove(); });
      out.forEach((c, j) => { if (o.childNodes[j] !== c) o.insertBefore(c, o.childNodes[j] || null); });
      while (o.childNodes.length > out.length) o.lastChild.remove();
    }

    // render: patch the flow, then FLIP every keyed element from where it was drawn to where it is now. The
    // element is the same one, so its springs keep their value and velocity; a piece that changes form also
    // morphs its size (w, h). Things that change parent are the same element too.
    function render(o = {}) {
      const k = scale(), before = new Map();
      if (!S.first) flow.querySelectorAll('[data-k]').forEach(el => before.set(el.dataset.k, {el, r: el.getBoundingClientRect(), vis: visible(el), form: el.dataset.form || '', tag: el.tagName, cls: el.className}));
      const oldText = [q('.o-sentence'), q('.o-sub')].map(e => e && e.textContent);
      if (o.hold !== undefined) S.hold = o.hold;
      const m = model(S.things, S.shape);
      S.dayEmpty = m.sentence.startsWith('Bugün için');
      S.where = m.where; S.byKey = m.byKey;
      if (m.dense) R.dataset.dense = ''; else delete R.dataset.dense;
      const gone = [];
      // elements that will vanish are captured before the patch removes them (for the ghost into a stack)
      if (S.first) flow.innerHTML = homeHTML(m); else { patchFlow(flow, homeHTML(m)); }
      S.glow.forEach((t0, key) => { const el = $k(key); if (el) applyGlow(el, key); });
      attachStrip(); attachDay();
      if (S.first) { S.first = false; return; }
      const deltas = new Map(), seen = new Set();
      for (const el of flow.querySelectorAll('[data-k]')) {
        const key = el.dataset.k, b = before.get(key), vis = visible(el);
        seen.add(key);
        const part = key.includes('#');
        if (!b) { if (vis && S.hold !== key && !part) appear(el); continue; }
        if (b.vis && !vis) { if (!part) ghostInto(b, el.closest('.o-stack')); continue; }
        if (!b.vis) { if (vis && !part) appear(el); continue; }
        // a piece or a work column that changes form also morphs its size: measure its natural new size
        // morph candidates are measured at their natural size (an inline size from a running morph is cleared)
        const morph = !ctx.reduced && b.el === el && (el.classList.contains('o-pc') || el.classList.contains('o-wd') || el.classList.contains('o-work-back'));
        const morphing = morph;
        if (morph) { el.style.width = ''; el.style.height = ''; }
        const a = el.getBoundingClientRect(), dx = (b.r.left - a.left) / k, dy = (b.r.top - a.top) / k;
        if (morph || morphing) FX.write(el);
        deltas.set(el, {dx, dy});
        const par = el.parentElement && el.parentElement.closest('[data-k]'), pd = (par && deltas.get(par)) || {dx: 0, dy: 0};
        const form = el.dataset.form || '';
        if (form !== b.form && (form === 'done' || form === 'dropped')) {
          // a whole work ending is its own moment (the "tık" and a soft fifth); today's share is a plain "tık"
          const e = S.byKey.get(key), kind = form === 'dropped' ? 'dropped' : e && e.t.state === 'done' && (e.t.spread || e.t.steps.length) ? 'work' : e && e.as === 'share' ? 'share' : 'done';
          withContact(el, 'settle', Object.assign(center(el), {el, color: e ? tagColor(e.t.c) : '', kind}), hook('settle', el, relOf(b.r)));
          continue;
        }
        if (form !== b.form && form === 'open' && b.el !== el) { hook('unsettle', el, relOf(b.r)); continue; }
        if (ctx.reduced) continue;
        const rx = dx - pd.dx, ry = dy - pd.dy;
        const nw = a.width / k, nh = a.height / k, ow = FX.val(el, 'w') != null ? FX.val(el, 'w') : b.r.width / k, oh = FX.val(el, 'h') != null ? FX.val(el, 'h') : b.r.height / k;
        const sized = (morph || morphing) && (Math.abs(ow - nw) >= .5 || Math.abs(oh - nh) >= .5);
        if (Math.abs(rx) < .5 && Math.abs(ry) < .5 && !sized) continue;
        // the same element: shift its springs by the layout change (velocity kept), then home to zero
        // (a size morph moves from its box's centre change; the translation covers the corner)
        FX.shift(el, {x: rx, y: ry});
        const props = {x: 0, y: 0}, from = {};
        if (sized) { props.w = nw; props.h = nh; if (FX.val(el, 'w') == null) { from.w = ow; from.h = oh; } }
        FX.to(el, props, springFor('stack'), {clear: true, from});
      }
      for (const [key, b] of before) if (!seen.has(key) && b.vis && !key.includes('#')) { const into = o.into && o.into[key]; ghostInto(b, into ? $k(into) : null); }
      [q('.o-sentence'), q('.o-sub')].forEach((e, i) => { if (e && oldText[i] && e.textContent !== oldText[i] && !ctx.reduced) e.animate([{opacity: .35, transform: 'translateY(.18em)', filter: 'blur(2px)'}, {opacity: 1, transform: 'none', filter: 'blur(0)'}], {duration: ctx.dur('quick') * 1.4, easing: ctx.ease('enter')}); });
    }
    /* the deadline strip's slide (pass 5, from deadlines2 "Sıra"): drag with momentum, snap card by card on a
       spring (velocity kept), wheel and arrow keys; the card that peeks at the right edge sits a little back
       (scale, brightness). A tap opens that thing's pop; a drag never does. */
    const CARD = 162;
    function attachStrip() {
      const view = flow.querySelector('.o-dl-view'); if (!view) return;
      const track = view.querySelector('.o-dl-track'), n = () => track.children.length;
      if (view._sc) { view._sc.n = n; view._sc.draw(); return; }
      const sp = springFor('stack');
      const sc = view._sc = {pos: S.dlPos || 0, v: 0, target: S.dlPos || 0, raf: 0, last: 0, n, dragged: false};
      const max = () => Math.max(0, n() - 2);
      const draw = () => {
        track.style.transform = `translateX(${(-sc.pos * CARD).toFixed(2)}px)`;
        const vw = view.clientWidth;
        [...track.children].forEach((c, i) => {
          const x = i * CARD - sc.pos * CARD, right = x + CARD - 10, over = Math.max(0, Math.min(1, (right - vw) / (CARD * .6)));
          c.style.scale = (1 - .035 * over).toFixed(4); c.style.filter = over > .01 ? `brightness(${(1 - .16 * over).toFixed(3)})` : '';
        });
        S.dlPos = sc.pos;
      };
      sc.draw = draw;
      const tick = now => {
        sc.raf = 0;
        const dt = Math.min(.034, sc.last ? (now - sc.last) / 1000 : 1 / 60); sc.last = now;
        for (let s2 = dt; s2 > 1e-6; s2 -= 1 / 240) { const h = Math.min(1 / 240, s2), a = -sp.k * (sc.pos - sc.target) - sp.c * sc.v; sc.v += a * h; sc.pos += sc.v * h; }
        if (Math.abs(sc.pos - sc.target) < .002 && Math.abs(sc.v) < .01) { sc.pos = sc.target; sc.v = 0; draw(); sc.last = 0; return; }
        draw(); sc.raf = requestAnimationFrame(tick);
      };
      const go = (i, v) => {
        sc.target = Math.max(0, Math.min(max(), Math.round(i)));
        if (v != null) sc.v = v;
        if (ctx.reduced) { sc.pos = sc.target; sc.v = 0; draw(); return; }
        if (!sc.raf) { sc.last = 0; sc.raf = requestAnimationFrame(tick); }
      };
      sc.go = go;
      let drag = null;
      view.addEventListener('pointerdown', e => { if (e.button > 0) return; cancelAnimationFrame(sc.raf); sc.raf = 0; drag = {x: e.clientX, y: e.clientY, p0: sc.pos, moved: false, id: e.pointerId, h: [[e.timeStamp, sc.pos]]}; sc.dragged = false; });
      view.addEventListener('pointermove', e => {
        if (!drag) return;
        const dx = e.clientX - drag.x;
        if (!drag.moved) { if (Math.abs(dx) < 6 || Math.abs(e.clientY - drag.y) > Math.abs(dx)) return; drag.moved = true; sc.dragged = true; try { view.setPointerCapture(drag.id); } catch (_) { /* ignore */ } }
        const m = max(), p = drag.p0 - dx / CARD / scale();
        sc.pos = sc.target = p < 0 ? p * .3 : p > m ? m + (p - m) * .3 : p;
        drag.h.push([e.timeStamp, sc.pos]); while (drag.h.length > 2 && e.timeStamp - drag.h[0][0] > 90) drag.h.shift();
        draw();
      });
      const end = () => {
        if (!drag) return;
        const d = drag; drag = null;
        if (!d.moved) { go(sc.pos); return; }
        const a = d.h[0], b = d.h[d.h.length - 1], v = b[0] > a[0] ? (b[1] - a[1]) / (b[0] - a[0]) * 1000 : 0;
        go(sc.pos + v * .18, v);
      };
      // a drag swallows the click that follows it, and only that one
      view.addEventListener('pointerup', e => { end(e); if (sc.dragged) setTimeout(() => { sc.dragged = false; }, 0); }); view.addEventListener('pointercancel', end);
      view.addEventListener('wheel', e => { if (Math.abs(e.deltaX) <= Math.abs(e.deltaY)) return; e.preventDefault(); sc.wheel = (sc.wheel || 0) + e.deltaX; if (Math.abs(sc.wheel) > 40 && e.timeStamp - (sc.wt || 0) > 160) { go(sc.target + Math.sign(sc.wheel)); sc.wheel = 0; sc.wt = e.timeStamp; } }, {passive: false});
      view.addEventListener('keydown', e => { if (e.key === 'ArrowRight') { go(sc.target + 1); e.preventDefault(); } if (e.key === 'ArrowLeft') { go(sc.target - 1); e.preventDefault(); } });
      draw();
    }
    // the overview of all deadlines: the home blurs, the deadlines come forward as a calendar list by day
    function dueHTML() {
      const xs = model(S.things, S.shape).dls, days = [];
      xs.forEach(t => { let d = days.find(x => x.d === t.due.d); if (!d) days.push(d = {d: t.due.d, items: []}); d.items.push(t); });
      return `<div class="o-pop-scroll"><article class="o-pop-card o-due-card" aria-label="Teslimler"><button class="o-pop-close" data-act="pop-close" aria-label="Kapat"></button>`
        + `<p class="o-pop-kind">Teslimler</p><h2 class="o-pop-title">${xs.length ? cap(num(xs.length)) + ' teslim' : 'Teslim yok'}</h2>`
        + `<div class="o-due-days">${days.map(day => `<div class="o-due-day"><div class="o-due-dayhead"><span class="o-leaf" style="${tagVar(day.items[0].c)}"><b>${DAY3[wday(day.d)]}</b><span>${dateOf(day.d)}</span></span><span class="o-due-dayname">${esc(dayName(day.d))}</span><span class="o-due-left">${day.d === 0 ? 'bugün' : day.d === 1 ? 'yarın' : day.d + ' gün'}</span></div>`
          + day.items.map(t => `<button class="o-due-row" data-act="dl-open" data-id="${esc(t.id)}" style="${tagVar(t.c)}"><span class="o-mark">${markInner(t, 'open')}</span><span class="o-due-rowt">${esc(t.t)}</span><span class="o-due-rowh">${esc(t.due.at)}</span></button>`).join('') + `</div>`).join('')}</div></article></div>`;
    }
    async function openDue() {
      if (S.tour) finishTour();
      if (S.closing) detachClosing();
      if (S.scene !== 'home') return;
      ++S.gen; hushFloat();
      S.scene = 'past'; R.dataset.pop = 'due';
      pop.innerHTML = dueHTML(); pop.hidden = false; pop.scrollTop = 0;
      const src = $k('dl:view') || $k('dl'), from = src ? rel(src) : null;
      emit('pop', {open: true, x: from ? from.x + from.w / 2 : I.w / 2, y: from ? from.y + from.h / 2 : I.h / 3});
      await hook('pop', pop.querySelector('.o-pop-card'), from, true);
    }
    // the work's backing: tap grows it into the week graph, tap again folds it back (from wherever it is)
    function toggleWork(key) {
      S.workOpen[key] = !S.workOpen[key]; render();
      if (S.workOpen[key]) requestAnimationFrame(() => bringIntoView(flow.querySelector(`[data-k="${key}"]`)));
    }
    // an opened piece whose bottom would sit in the home's lower fade is carried up by the spring;
    // a finger or a wheel on the home takes the scroll back at once
    const FADE = 168;
    function bringIntoView(el) {
      if (!el || S.scene !== 'home') return;
      const back = el.querySelector('.o-work-back'), grow = back && back._oc && back._oc.h ? back._oc.h.t - back._oc.h.x : 0;
      const k = scale(), hb = home.getBoundingClientRect(), eb = el.getBoundingClientRect();
      const bottom = (eb.bottom - hb.top) / k + grow, over = bottom - (home.clientHeight - FADE);
      if (over <= 0) return;
      const top = (eb.top - hb.top) / k, to = Math.min(home.scrollTop + over, home.scrollTop + Math.max(0, top - 24), home.scrollHeight - home.clientHeight + grow);
      if (ctx.reduced) { home.scrollTop = to; return; }
      FX.to(home, {st: to}, springFor('travel'), {from: {st: home.scrollTop}, clear: true});
    }
    ['wheel', 'touchstart', 'pointerdown'].forEach(ev => home.addEventListener(ev, () => { if (home._oc && home._oc.st) FX.clear(home, ['st']); }, {passive: true}));
    const appear = el => ctx.to(el, {o: 1}, 'quick', {from: {o: 0}, clear: true});
    const center = el => { const r = rel(el); return {x: r.x + r.w / 2, y: r.y + r.h / 2}; };
    const emitAt = (type, el) => emit(type, center(el));
    // an element that left the view travels into a gathered stack's title (or fades where it was)
    function ghostInto(b, stackEl) {
      // the element may still be in the flow (patched, now hidden in a gathered stack): the ghost is a copy
      const g = b.el.isConnected ? b.el.cloneNode(true) : b.el, from = relOf(b.r);
      g.removeAttribute('data-k'); g.querySelectorAll('[data-k]').forEach(x => x.removeAttribute('data-k'));
      g.classList.remove('is-lifted', 'is-holding');
      g.style.width = from.w + 'px';
      ghosts.appendChild(g);
      const title = stackEl && stackEl.querySelector('[data-title]');
      let to;
      if (title && visible(stackEl)) { const tr = rel(title); to = {x: tr.x + 16, y: tr.y + (tr.h - from.h * .4) / 2, w: from.w * .4, h: from.h * .4}; }
      else to = {x: from.x, y: from.y - 8, w: from.w, h: from.h};
      g.style.transform = T_OF(from, g);
      FX.clear(g); g._oc = null;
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
      const btn = el.querySelector('[data-title]'), body = el.querySelector('[data-body]');
      if (btn) btn.setAttribute('aria-expanded', String(open));
      const colors = (el.dataset.colors || '').split(' ').filter(Boolean).map(tagColor);
      // the height the body has right now, before the class changes it (QA-02)
      el._h0 = FX.val(body, 'h') != null ? FX.val(body, 'h') : body.getBoundingClientRect().height / scale();
      if (open) {
        emit('spread', Object.assign(center(el), {el, colors}));
        el.classList.add('is-open'); el.classList.remove('is-gathering');
        return hook('spread', el, kidsOf(el)).then(() => { if (el._tok !== t) return; body.style.height = ''; body.style.overflow = ''; FX.clear(body); stop(kidsOf(el)); });
      }
      el.classList.add('is-gathering');
      return withContact(el, 'gather', Object.assign(center(el), {el, colors}), hook('gather', el, kidsOf(el))).then(() => {
        if (el._tok !== t) return;
        el.classList.remove('is-open', 'is-gathering');
        stop([body, ...kidsOf(el)]);
        [body, ...kidsOf(el), el.querySelector('.o-stack-chev, .o-shape-chev')].forEach(x => x && FX.clear(x));
        body.style.height = ''; body.style.overflow = '';
      });
    }
    const toggleStack = el => setStack(el, !(el.dataset.stack === 'shape' ? S.railOpen : el.closest('.o-past-card') ? el.classList.contains('is-open') && !el.classList.contains('is-gathering') : S.open[el.dataset.stack]));

    /* ---------------- the touch grammar on the home ---------------- */
    // one-shot snapshot, used only by "Bugün değil → Geri aç" on a spread share (its menu has nothing else)
    function snap(t) { t._prev = clone(Object.assign({}, t, {_prev: null})); }
    function restore(t) { const p = t._prev; if (!p) return false; Object.keys(t).forEach(k => delete t[k]); Object.assign(t, p); t._prev = null; return true; }
    // "Geri aç" is semantic, not an undo stack: it reopens what the row says is closed, every time.
    // Hours you said you did beyond today's share stay logged (QA-01, QA-05).
    function reopen(t) {
      if (t._prev && t._prevKind === 'not') { restore(t); return; }
      const sp = t.spread;
      if (t.state !== 'open') {
        t.state = 'open';
        if (!sp && t.steps.length && t.steps.every(s => s.done)) { const i = t.lastTick != null ? t.lastTick : t.steps.length - 1; t.steps[i].done = false; t.shareTitle = null; }
        if (!t.shareDone) return;
      }
      if (sp && t.shareDone) {
        const h = sp.closedH || 0;
        sp.done = Math.max(0, sp.done - h); sp.logged = Math.max(0, sp.logged - h); sp.plan[0] = (sp.plan[0] || 0) + h; sp.today = Math.max(sp.today, sp.plan[0]);
        sp.closedH = 0;
      } else if (t.shareDone && t.lastTick != null) t.steps[t.lastTick].done = false;
      t.shareDone = false; t.shareTitle = null; t.lastTick = null;
    }
    const find = id => S.things.find(t => t.id === id);
    // the mark closes what the row says: a small thing, or today's share only
    function closeShare(t) {
      if (t.spread) { const sp = t.spread, r = sp.plan[0] || 0; t.shareTitle = nextStep(t) || null; sp.done += r; sp.logged += r; sp.closedH = r; sp.plan[0] = 0; t.shareDone = true; return; }
      const i = t.steps.findIndex(s => !s.done);
      if (i >= 0) { t.shareTitle = t.steps[i].t; t.steps[i].done = true; t.lastTick = i; }
      if (!t.steps.some(s => !s.done)) { t.state = 'done'; t.shareTitle = null; } else t.shareDone = true;
    }
    function markThing(key) {
      const e = S.byKey.get(key);
      if (!e || e.type !== 'thing' || !entryOpen(e)) return;
      if (e.as === 'share') closeShare(e.t); else e.t.state = 'done';
      render();
    }

    /* ---------------- the opened thing: pop, the bot beside it, the choice menu ---------------- */
    const isTodayEntry = e => ['share', 'passed', 'quiet', 'soon', 'pin'].includes(e.as) || e.t.plan === 0;
    const firstFree = () => (S.shape[0] || []).find(x => toMin(x.h) > toMin(NOW));
    function kindLine(e) {
      const t = e.t;
      if (t.state === 'done') return t.spread || t.steps.length ? 'Bitti · bütün iş' : 'Bitti';
      if (t.state === 'dropped') return 'Bıraktın';
      if (e.as === 'pin') return `${DAYS[t.due.d]} ${t.due.at} teslim · bugün payı yok`;
      if (e.as === 'share' && t.shareDone) return (t.spread ? 'Bugünkü pay kapandı · ' : 'Bugünkü adım kapandı · ') + titleOf(e);
      if (e.as === 'share' && t.spread && !(t.spread.plan[0] > 0)) return 'Bugün payı yok · ' + t.t;
      if (e.as === 'share') return (t.spread ? 'Bugünkü pay · ' : 'Bugünkü adım · ') + titleOf(e);
      if (e.as === 'passed') return 'Teslim tarihi geçti';
      if (e.as === 'due' || e.as === 'soon') return `Teslim · ${dayName(t.due.d)} ${t.due.at}`;
      if (e.as === 'later') return dayName(t.plan);
      if (e.as === 'quiet' || e.as === 'wait') return 'Tarihsiz';
      return t.group ? `${t.group} · bugün` : 'Bugün';
    }
    const dec = n => String(n).replace('.', ',');
    function explainRows(e) {
      const t = e.t, i = t.info || {}, rows = [], sp = t.spread;
      rows.push(['Ne', i.what || `${t.t}.`]);
      // a closed or dropped thing explains itself as closed: no plan for days that no longer exist (QA-08)
      if (t.state !== 'open') {
        const dropped = t.state === 'dropped';
        rows.push(['Durum', dropped ? 'Bıraktın. Ben tutmayı bıraktım; istersen geri açarım.' : 'Bitti. Kapattım.']);
        if (sp) rows.push(['Ne kadarı', `${sp.total} saatlik işti. ${dec(sp.done)} saati yapıldı.`]);
        else if (t.steps.length) { const n = t.steps.filter(x => x.done).length; rows.push(['Ne kadarı', `${cap(num(t.steps.length))} adımın ${num(n)} tanesi yapıldı.`]); }
        return rows;
      }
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
        const days = Object.values(sp.plan).filter(h => h > 0).length;
        rows.push(['Ne kadarı bitti', `${sp.total} saatlik iş. ${dec(sp.done)} saati bitti.` + (sp.total > sp.done ? ` Kalanı ${num(days)} güne böldüm, ${low(DAYS[t.due.d])} gününe sığıyor.` : '')]);
      } else if (t.steps.length) { const n = t.steps.filter(s => s.done).length, nx = nextStep(t); rows.push(['Ne kadarı bitti', `${cap(num(t.steps.length))} adımın ${num(n)} tanesi bitti.` + (nx ? ` Sırada ${low(nx)} var.` : '')]); }
      return rows;
    }
    function sharebarHTML(t) {
      return `<div class="o-sharebar" aria-label="Bölünmüş iş: günlere dağılım">${barCells(t).map(c => `<span class="o-sharebar-cell ${c.cls}" data-cell="${c.id}" style="flex-grow:${c.h}">`
        + `<i>${c.f ? `<b style="width:${c.f}%"></b>` : ''}<em>${String(c.n).replace('.', ',')} sa</em></i><u>${c.label}</u></span>`).join('')}<span class="o-sharebar-end"><i></i><u>${SHORT[t.due.d]}</u></span></div>`;
    }
    function stepsHTML(t) {
      const n = t.steps.filter(s => s.done).length;
      // the steps of a closed work are a record: no marks that look tappable and do nothing (QA-21)
      if (t.state !== 'open') return `<div class="o-steps is-closed"><p class="o-steps-label">Adımlar · <span class="o-steps-count">${n}/${t.steps.length}</span></p>${t.steps.map(s => `<div class="o-step${s.done ? ' is-done' : ''}"><span class="o-mark" aria-hidden="true"><i class="o-mark-dot"></i></span><span class="o-step-title">${esc(s.t)}</span></div>`).join('')}</div>`;
      return `<div class="o-steps"><p class="o-steps-label">Adımlar · <span class="o-steps-count">${n}/${t.steps.length}</span></p>${t.steps.map((s, i) => `<div class="o-step${s.done ? ' is-done' : ''}">`
        + `<button class="o-mark" data-act="step" data-step="${i}" aria-label="${esc(s.t)}: ${s.done ? 'geri al' : 'bitti'}"><i class="o-mark-dot"></i></button><span class="o-step-title">${esc(s.t)}</span></div>`).join('')}</div>`;
    }
    function popHTML(e) {
      const t = e.t, work = !!(t.spread || t.steps.length);
      return `<div class="o-pop-scroll"><article class="o-pop-card" style="${tagVar(t.c)}" aria-label="${esc(t.t)}">`
        + `<button class="o-pop-close" data-act="pop-close" aria-label="Kapat"></button><p class="o-pop-kind">${esc(kindLine(e))}</p><h2 class="o-pop-title">${esc(work ? t.t : titleOf(e))}</h2>`
        + `<dl class="o-explain">${explainRows(e).map(([l, x]) => `<div class="o-explain-row"><dt class="o-explain-label">${l}</dt><dd class="o-explain-text">${esc(x)}</dd></div>`).join('')}</dl>`
        + (t.spread && t.state === 'open' ? sharebarHTML(t) : '') + (t.steps.length ? stepsHTML(t) : '') + `</article>`
        + `<div class="o-pop-talk"><span class="o-pop-botslot" aria-hidden="true"></span><div class="o-pop-talk-body"><p class="o-say" aria-live="polite"></p>`
        + `<div class="o-menu" role="menu"></div><button class="o-menu-or" data-act="say">ya da söyle</button></div></div></div>`;
    }
    const NOT_TODAY = t => [{id: 'plan:1', label: 'Yarına'}, {id: 'pick', label: 'Bir gün seç', next: [2, 3, 4, 5].map(d => ({id: 'plan:' + d, label: DAYS[d]}))}, t && t.due ? null : {id: 'later', label: 'Sonra'}].filter(Boolean);
    const HOURS = (p, max) => [[.5, 'Yarım saat'], [1, '1 saat'], [2, '2 saat']].filter(([h]) => max == null || h < max).map(([h, l]) => ({id: p + h, label: l}));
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
          t.spread ? {id: 'share-not', label: 'Bugün değil'} : {id: 'not', label: 'Bugün değil', next: NOT_TODAY(t)}, WHOLE()];
      }
      if (e.as === 'passed') return [{id: 'done', label: 'Bitti'}, {id: 'newdate', label: 'Yeni tarih', next: [{id: 'due:1', label: 'Yarın'}, {id: 'due:2', label: 'Pazartesi'}, {id: 'due:6', label: 'Cuma'}]},
        {id: 'undated', label: 'Tarihsiz kalsın'}, {id: 'drop', label: 'Bırak'}];
      if (['due', 'later', 'wait'].includes(e.as)) return [{id: 'done', label: 'Bitti'}, {id: 'today', label: 'Bugüne al'}, {id: 'drop', label: 'Bırak'}];
      return [{id: 'done', label: 'Bitti'}, {id: 'not', label: 'Bugün değil', next: NOT_TODAY(t)}, {id: 'drop', label: 'Bırak'}];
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
        ws.forEach((w, i) => setTimeout(() => { w.style.opacity = ''; hook('word', w); if (I.rig && I.botMood === 'speak') I.rig.voice(.45 + Math.random() * .3); if (i === ws.length - 1) setTimeout(res, ctx.dur('word')); }, S.rush ? 0 : i * 30));
        if (!ws.length) res();
      });
    }
    let floatT = 0;
    // the bot's line on the home sits on a small backing above the bot; it leaves on your next touch, not on a timer
    function floatSay(text) { floatT = performance.now(); say(floatSayEl, text); floatSayEl.classList.add('is-on'); }
    const hushFloat = () => { floatSayEl.classList.remove('is-on'); };

    let MENU = null;
    function menuShow(el, items, onChoose) { MENU = {el, items, path: [], onChoose, busy: false}; return menuDraw('in'); }
    function menuDraw(dir, ph) {
      const m = MENU, el = m.el, prevH = ph != null ? ph : dir === 'in' ? 0 : el.offsetHeight, lvl = m.path.length ? m.path[m.path.length - 1].next : m.items;
      el.innerHTML = (m.path.length ? `<button class="o-menu-head" data-act="menu-back" aria-label="Geri: ${esc(m.path[m.path.length - 1].label)}"><span>${esc(m.path[m.path.length - 1].label)}</span></button>` : '')
        + lvl.map((it, i) => `<button class="o-menu-part" role="menuitem" data-act="menu" data-i="${i}">${esc(it.label)}</button>`).join('');
      el.dataset.level = String(m.path.length + 1);
      return hook('menuStep', el, dir, prevH);
    }
    function menuChoose(i) {
      const m = MENU;
      if (!m) return;
      const lvl = m.path.length ? m.path[m.path.length - 1].next : m.items, it = lvl[i];
      if (!it) return;
      if (it.next) { m.path.push(it); menuDraw('forward'); return; }
      // the choice is committed at once; the chosen part shows it while the result plays (no busy flag:
      // a menu that leaves takes no taps because its layer has stopped taking pointer events)
      m.el.querySelectorAll('button').forEach(b => b.classList.toggle('is-chosen', b.dataset.i === String(i)));
      Promise.resolve(m.onChoose(it.id)).catch(e => console.warn(e));
    }
    function menuBack() { if (!MENU || !MENU.path.length) return; MENU.path.pop(); menuDraw('back'); }

    const slotPt = sl => { const r = rel(sl); return {x: r.x + r.w / 2, y: r.y + r.h / 2, s: .72}; };
    // tap → the card grows from its row; the menu comes with the card (at ~45% of the pop), the bot's line
    // and the bot's travel run beside it, nothing waits for words (critique item 2). The pop never scrolls on
    // its own: if card and menu would not fit, the card is laid out short and opens fully on "Ayrıntılar".
    async function openPop(key) {
      if (S.tour) finishTour();
      if (S.scene === 'pop' || S.scene === 'past') { if (!S.closing) return; detachClosing(); }
      if (S.scene !== 'home') return;
      let e0 = S.byKey.get(key);
      const src = $k(key);
      // a strip card opens its thing: the same entry the home has for it (its menu), grown from the card
      if (key.startsWith('dl:')) { const id = key.slice(3), t = find(id); const home = [...S.byKey.values()].find(x => x.t && x.t.id === id && x.type === 'thing' && x.as !== 'due'); if (t) e0 = home ? Object.assign({}, home, {key}) : {type: 'thing', key, t, as: 'due'}; }
      if (!e0 || (e0.type !== 'thing' && e0.type !== 'pin') || !src) return;
      // the pinned card opens the same work; while today has a share, the menu is the share's
      const e = e0.type === 'pin' && e0.share ? e0.share : e0;
      const g = ++S.gen;
      hushFloat();
      S.scene = 'pop'; S.popKey = key; S.popEntry = e;
      R.dataset.pop = 'thing';
      pop.innerHTML = popHTML(e); pop.hidden = false; pop.scrollTop = 0;
      const card = pop.querySelector('.o-pop-card'), from = rel(src);
      fitPop(card, menuFor(e).length);
      src.classList.add('is-lifted');
      emit('pop', {open: true, x: from.x + from.w / 2, y: from.y + from.h / 2, rect: from, color: tagColor(e.t.c)});
      S.botInPop = false;
      const dPop = ctx.dur('pop');
      hook('pop', card, from, true);
      const menuEl = pop.querySelector('.o-pop-talk .o-menu'), or = pop.querySelector('.o-pop-talk .o-menu-or');
      or.style.visibility = 'hidden';
      setTimeout(() => {
        if (g !== S.gen) return;
        menuShow(menuEl, menuFor(e), perform);
        or.style.visibility = '';
        if (!ctx.reduced) or.animate([{opacity: 0}, {opacity: 1}], {duration: ctx.dur('quick'), delay: 120, fill: 'backwards'});
      }, ctx.reduced ? 0 : dPop * .45);
      await W(dPop * .3);
      if (g !== S.gen) return;
      botSet('speak');
      say(pop.querySelector('.o-pop-talk .o-say'), botLineFor(e)).then(() => { if (g === S.gen && S.scene === 'pop') botSet('attend'); });
      await botTo(slotPt(pop.querySelector('.o-pop-botslot')));
      if (g !== S.gen) return;
      S.botInPop = true;
      followSlot(); // the pop may have scrolled while the bot was on its way
    }
    // lay the card out short when card + bot + menu would not fit on the screen
    function fitPop(card, items) {
      const talk = pop.querySelector('.o-pop-talk'), avail = pop.clientHeight;
      // the bot's line takes two lines on a narrow screen; every menu part must sit above the fold
      const sayH = pop.clientWidth < 380 ? 72 : 64, need = () => talk.offsetTop + sayH + items * 50 + 56;
      if (need() <= avail) return;
      card.classList.add('is-short');
      const more = document.createElement('button');
      more.className = 'o-pop-more'; more.dataset.act = 'pop-more'; more.textContent = 'Ayrıntılar';
      card.appendChild(more);
      // still too tall (360 px): one explain row only (lead's decision)
      if (need() > avail) card.classList.add('is-shorter');
    }
    function popMore() {
      const card = pop.querySelector('.o-pop-card.is-short');
      if (!card) return;
      const h0 = card.offsetHeight;
      card.classList.remove('is-short', 'is-shorter');
      const m = card.querySelector('.o-pop-more'); if (m) m.remove();
      const h1 = card.offsetHeight;
      if (!ctx.reduced) card.animate([{height: h0 + 'px', overflow: 'hidden'}, {height: h1 + 'px', overflow: 'hidden'}], {duration: ctx.dur('stack'), easing: ctx.ease('move')});
    }
    // a pop that is still closing when a new one opens leaves with its own motion, in the ghost layer
    function detachClosing() {
      const sc = pop.querySelector('.o-pop-scroll');
      if (sc) { const r = rel(pop); sc.style.cssText += `;position:absolute;left:${r.x}px;top:${r.y}px;width:${r.w}px;height:${r.h}px;overflow:hidden;pointer-events:none`; sc.scrollTop = pop.scrollTop; ghosts.appendChild(sc); }
      pop.innerHTML = ''; pop.hidden = true;
      flow.querySelectorAll('.is-lifted').forEach(x => x.classList.remove('is-lifted'));
      S.popKey = null; S.popEntry = null; S.scene = 'home'; S.closing = false; MENU = null;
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
      const src = key ? ($k(key) || (key.startsWith('share:') && $k('pin:' + key.slice(6)))) : R.dataset.pop === 'due' ? ($k('dl:view') || $k('dl')) : q('.o-past-line');
      const to = src && visible(src) ? rel(src) : null;
      emit('pop', {open: false});
      if (S.scene === 'pop') { botSet('idle'); botHome(); }
      const scroller = pop.querySelector('.o-pop-scroll');
      await hook('pop', card, to, false);
      // detached by a new tap while it closed: the new intent already owns the state
      if (scroller && scroller.parentNode === ghosts) { scroller.remove(); return; }
      if (!S.closing) return;
      pop.hidden = true; pop.innerHTML = '';
      flow.querySelectorAll('.is-lifted').forEach(x => x.classList.remove('is-lifted'));
      S.popKey = null; S.popEntry = null; S.scene = 'home'; S.closing = false;
    }
    function followSlot() { if (S.scene === 'pop' && !S.closing && S.botInPop) { const sl = pop.querySelector('.o-pop-botslot'); if (sl) botTo(slotPt(sl)); } }
    pop.addEventListener('scroll', () => { if (S.scene === 'pop' && !S.closing && S.botInPop) { const sl = pop.querySelector('.o-pop-botslot'); if (sl) botTo(slotPt(sl), {instant: true}); } }, {passive: true});

    // a choice was made in the opened thing
    async function perform(id) {
      const e = S.popEntry;
      if (!e) return;
      if (/^(plan:|later|share-not|due:|undated)/.test(id)) SOUND.feel('selection');
      const t = e.t, talkSay = pop.querySelector('.o-pop-talk .o-say'), sp = t.spread;
      const after = async (fn, line, o) => { await closePop(); fn(); render(o); const l = typeof line === 'function' ? line() : line; if (l) floatSay(l); };
      // a change that stays inside the opened work: the band shows it and the bot says one line
      const inPlace = async (line, items) => {
        updateBar(t); render(); refreshExplain(e); refreshKind(e);
        botSet('nod');
        // the next menu is there at once; the bot's line arrives beside it
        const prevH = pop.querySelector('.o-pop-talk .o-menu').offsetHeight;
        MENU = {el: pop.querySelector('.o-pop-talk .o-menu'), items: items || menuFor(e), path: [], onChoose: perform};
        menuDraw('back', prevH);
        followSlot();
        return say(talkSay, line).then(followSlot);
      };
      if (id.startsWith('less:')) {
        const h = +id.slice(5), r = (sp.plan[0] || 0) - h;
        t.shareTitle = nextStep(t) || null;
        sp.done += h; sp.logged += h; sp.closedH = h; sp.plan[0] = 0; t.shareDone = true;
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
        if (!r) return inPlace('Bugün bunun payı yok, dokunmadım.');
        snap(t); t._prevKind = 'not';
        sp.plan[0] = 0; sp.today = 0;
        const days = moveEffort(sp, r);
        return inPlace(`Bugünkü ${hrsAcc(r)} ${andList(days.map(toDay))} koydum.`, [{id: 'reopen', label: 'Geri aç'}]);
      }
      if (id.startsWith('tick:')) return after(() => { const i = +id.slice(5); t.shareTitle = t.steps[i].t; t.steps[i].done = true; t.lastTick = i; if (t.steps.every(s => s.done)) t.state = 'done'; else t.shareDone = true; }, '');
      if (id === 'share-done') return after(() => { closeShare(t); }, '');
      if (id === 'reopen') return after(() => { reopen(t); }, '');
      if (id === 'today-share') return after(() => { const d = [1, 2, 3, 4, 5].find(x => sp.plan[x] > 0); if (d) { const h = Math.min(2, sp.plan[d]); sp.plan[d] -= h; if (!sp.plan[d]) delete sp.plan[d]; sp.plan[0] = h; sp.today = h; t.shareDone = false; } }, 'Bugüne bir pay koydum.');
      if (id === 'done') return after(() => { t.state = 'done'; t.steps.forEach(s => { s.done = true; }); }, '');
      if (id === 'drop') return after(() => { t.state = 'dropped'; }, 'Bıraktım. Dokunursan geri açabilirsin.');
      if (id.startsWith('plan:')) { const d = +id.slice(5); return after(() => { t.plan = d; t.pick = false; }, `${cap(toDay(d))} koydum.`); }
      if (id === 'later' || id === 'undated') return after(() => { t.plan = null; t.pick = false; if (t.due && t.due.d < 0) t.due = null; }, 'Tarihsiz tutuyorum, bekleyenlerde.');
      if (id.startsWith('due:')) { const d = +id.slice(4); return after(() => { t.due = {d, at: '23:59'}; t.plan = null; },
        // say only what the home now shows: in today quietly, or in Teslimler (critique item 6)
        () => `Teslim ${low(dayName(d))}. ` + (S.byKey.get(t.id) && S.byKey.get(t.id).as === 'soon' ? 'Yaklaştığı için bugünde sessizce tutuyorum.' : 'Teslimlerde tutuyorum.')); }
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
      s.done = !s.done;
      if (s.done) t.lastTick = i;
      if (row) { row.classList.toggle('is-done', s.done); const b = row.querySelector('.o-mark'); if (b) b.setAttribute('aria-label', `${s.t}: ${s.done ? 'geri al' : 'bitti'}`); const dot = row.querySelector('.o-mark-dot'); if (dot && s.done && !ctx.reduced) dot.animate([{transform: 'scale(1.5)'}, {transform: 'none'}], {duration: ctx.dur('quick') * 1.3, easing: ctx.ease('spring')}); }
      const cnt = pop.querySelector('.o-steps .o-steps-count');
      if (cnt) cnt.textContent = `${t.steps.filter(x => x.done).length}/${t.steps.length}`;
      refreshExplain(e);
      if (willClose) {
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
        const key = `past:${w}:${day.d}`, open = S.open[key];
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
      if (S.tour) finishTour();
      if (S.closing) detachClosing();
      if (S.scene !== 'home') return;
      ++S.gen; hushFloat();
      S.scene = 'past'; R.dataset.pop = 'past';
      pop.innerHTML = pastHTML(); pop.hidden = false; pop.scrollTop = 0;
      const src = q('.o-past-line'), from = rel(src);
      emit('pop', {open: true, x: from.x + from.w / 2, y: from.y + from.h / 2});
      await hook('pop', pop.querySelector('.o-pop-card'), from, true);
    }
    // another week: the content changes at once and arrives from the side it comes from; the card's height
    // follows on a spring, so a second tap mid-motion simply retargets it (no busy flag)
    function switchWeek() {
      if (S.scene !== 'past') return;
      const card = pop.querySelector('.o-pop-card'), dir = S.pastWeek === 0 ? 1 : -1;
      const h0 = FX.val(card, 'h') != null ? FX.val(card, 'h') : card.offsetHeight;
      S.pastWeek = dir > 0 ? 1 : 0;
      const tmp = document.createElement('div'); tmp.innerHTML = pastHTML();
      card.innerHTML = tmp.querySelector('.o-pop-card').innerHTML;
      card.style.height = 'auto'; const h1 = card.scrollHeight;
      if (ctx.reduced) { card.style.height = ''; return; }
      card.style.overflow = 'hidden';
      FX.to(card, {h: h1}, springFor('stack'), {from: {h: h0}, clear: true}).then(r => { if (r.done) card.style.overflow = ''; });
      card.querySelectorAll('.o-past-week, .o-past-days, .o-past-more').forEach((p, i) => ctx.to(p, {x: 0, o: 1}, 'stack', {from: {x: 18 * dir, o: 0}, delay: i * 30, clear: true}));
    }

    /* ---------------- the stage ---------------- */
    const ST = {phase: 'off', ctx: null, timers: [], lines: [], typed: '', under: 'home', rushSpeak: false, res: null, caught: new Set(), typeT: 0, demoT: 0, askResolve: null};
    function stTimer(fn, ms) { ST.timers.push(setTimeout(fn, ms)); }
    function stClear() { ST.timers.forEach(clearTimeout); ST.timers = []; clearTimeout(ST.typeT); clearInterval(ST.demoT); }
    // the microphone control tells the truth: lit only while it really listens
    function phase(p) {
      ST.phase = p; stage.dataset.phase = p;
      const mic = p === 'listen' || p === 'speak', talk = q('.o-ctl-talk');
      q('.o-ctl-key').classList.toggle('is-on', p === 'type');
      talk.classList.toggle('is-on', mic);
      talk.setAttribute('aria-label', mic ? 'Mikrofon açık: dinlemeyi durdur' : 'Mikrofon kapalı: konuş');
      talk.setAttribute('aria-pressed', String(mic));
      R.dataset.mic = mic ? 'on' : 'off';
      clearInterval(I.levelI); I.levelI = 0;
      if (mic) I.levelI = setInterval(() => {
        const ch = I.rig ? I.rig.channels.level : (I.levelT = Math.max(0, (I.levelT || 0) - .07));
        I.u.level = ch; emit('level', {v: ch});
      }, 33);
      else if (I.u.level) { I.u.level = 0; emit('level', {v: 0}); }
    }
    const Y = () => ({top: Math.round(I.h * .3), wait: Math.round(I.h * .6)});
    const rulesNow = () => ST.ctx ? RULES.ctx : ST.phase === 'ask' ? RULES.answer : RULES.general;
    // the prototype aid stands in for your voice. It is not part of the app, so core draws nothing for it:
    // it announces {kind, label} with an "oli:aid" event (bubbling from the root) and api.aid() runs it.
    // The shell shows it as a test control outside the phone (critique item 7).
    const AID_LABEL = {talk: 'prova · konuşmuş gibi yap', type: 'prova · yazmış gibi yap', answer: 'prova · cevabı söyle'};
    function aid(kind) {
      I.aid = kind || null;
      R.dispatchEvent(new CustomEvent('oli:aid', {bubbles: true, detail: {kind: I.aid, label: AID_LABEL[kind] || ''}}));
    }
    function runAid() {
      const k = I.aid;
      if (k === 'talk') speakScript(scriptFor());
      else if (k === 'type') { demoType(); try { typeIn.focus({preventScroll: true}); } catch (e) { /* ignore */ } }
      else if (k === 'answer') answerBySpeech();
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
      if (S.tour) finishTour();
      if (S.closing) detachClosing();
      if (S.scene === 'stage') return;
      const from = S.scene === 'pop' ? 'pop' : 'home';
      if (S.scene === 'past') return;
      ++S.gen;
      ST.under = from; ST.ctx = ctxEntry || null; S.botInPop = false;
      resetStage(); hushFloat();
      S.scene = 'stage'; R.dataset.scene = 'stage';
      emit('scene', {from, to: 'stage'}); emit('stage', {open: true});
      const p = hook('sceneChange', from, 'stage', layers());
      listen();
      await p;
    }
    function listen() {
      // "kulak": the sound of listening opening, played before the microphone opens (never into it)
      if (ST.phase !== 'listen') { SOUND.play('listen', {night: timeNow().night, timbre: I.theme && I.theme.sound}); SOUND.feel('listen'); }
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
    // the sketch has no microphone: a voice level is synthesised from the words (rise per word, fall in gaps)
    function voiceLevel(v) { if (I.rig) I.rig.voice(v); I.levelT = Math.max(I.levelT || 0, v); }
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
          voiceLevel(.5 + Math.min(.45, els[i].textContent.length / 18) + Math.random() * .1);
          if (!ST.rushSpeak) hook('word', els[i]);
          fitLyric();
          const host = ends.get(i);
          if (host) setTimeout(() => { hook('highlight', host); emitHighlight(host); botSet('caught'); }, ST.rushSpeak ? 0 : 260);
          emit('word', Object.assign(center(els[i]), {i, block: !!els[i].closest('.o-block')}));
          if (!ST.rushSpeak) await W(190 + Math.random() * 120);
        }
        ST.lines.push(text);
        if (ST.lines.length > 1) botSet('nod');
        if (!ST.rushSpeak) { await W(380); if (g !== S.gen || ST.phase !== 'speak') return; followLine(line); }
      }
      if (g !== S.gen || ST.phase !== 'speak') return;
      if (ST.rushSpeak) { await W(300); return finish(); }
      stTimer(() => { if (ST.phase === 'speak') finish(); }, 2200); // a long silence ends it
    }
    // waiting: the microphone is off and the screen says so. The earlier exchanges fill the stage and scroll
    // over their whole area; the bot and its line are the last item of that flow, so scrolling up pushes the
    // bot down (dictation 10). The bot rests in the bottom strip, beside the controls, never over the text.
    function waiting() {
      stClear(); phase('wait');
      emit('listening', {on: false}); botSet('wait');
      pastInner.innerHTML = exchangesHTML()
        + `<div class="o-wait-tail"><span class="o-wait-botslot" aria-hidden="true"></span><div class="o-wait-text"><p class="o-say o-wait-say"></p><p class="o-wait-hint">Kapatmak için bana dokun.</p></div></div>`;
      pastEl.classList.add('is-on');
      pastEl.scrollTop = pastEl.scrollHeight;
      [...pastInner.children].forEach((c, i, all) => ctx.reduced || c.animate([{opacity: 0, transform: 'translateY(10px)'}, {opacity: 1, transform: 'none'}], {duration: ctx.dur('pop'), delay: (all.length - 1 - i) * 40, easing: ctx.ease('enter'), fill: 'backwards'}));
      say(pastInner.querySelector('.o-wait-say'), 'Dinlemeyi durdurdum. Mikrofona dokun ya da yaz.');
      ST.waitFollow = false;
      botTo(waitBotPt()).then(() => { if (ST.phase === 'wait') ST.waitFollow = true; });
      aid('talk');
    }
    function waitBotPt() {
      const sl = pastInner.querySelector('.o-wait-botslot');
      if (!sl) return {x: stageX(), y: I.h * .6, s: .8};
      const r = rel(sl), maxY = I.h - safeB - 48;
      return {x: r.x + r.w / 2, y: Math.min(maxY, Math.max(rel(pastEl).y + r.h / 2, r.y + r.h / 2)), s: .8};
    }
    pastEl.addEventListener('scroll', () => { if (ST.phase === 'wait' && ST.waitFollow) botTo(waitBotPt(), {instant: true}); emit('scroll', {target: 'stage', y: pastEl.scrollTop, max: pastEl.scrollHeight - pastEl.clientHeight}); }, {passive: true});
    function exchangesHTML() {
      let day = '';
      return S.exchanges.slice(-6).map(x => {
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
    function talkMode() {
      if (['wait', 'type'].includes(ST.phase)) { typeIn.blur(); listen(); }
      else if (ST.phase === 'listen') waiting();
      else if (ST.phase === 'speak') finish();
    }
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
      fresh.forEach(b => { ST.caught.add(b.dataset.sig); hook('highlight', b); emitHighlight(b); botSet('caught'); });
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
        // nothing moves a closed thing by voice: the menu path offers only "Geri aç" too (QA-07)
        if (!entryOpen(e) || t.state !== 'open') return {ops: [], rows: [{t, title: titleOf(e), where: 'kapalı'}], line: 'Bu kapanmıştı, dokunmadım. İstersen geri açarım.', noop: true};
        if (d != null && t.spread && !(t.spread.plan[0] > 0)) return {ops: [], rows: [{t, title: titleOf(e), where: 'değişmedi'}], line: 'Bugün bunun payı yok, dokunmadım.', noop: true};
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
      if (sk === 'stack:due' || sk === 'strip') return `Teslimler · ${dayName(op.t.due.d)}`;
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
      if (!res.ops.length && !res.ctxAction && !res.ask && !(res.rows && res.rows.length)) return notUnderstood();
      if (!res.ops.length && !res.ctxAction && !res.ask && !res.line) res.line = 'Bunlar zaten öyleydi, dokunmadım.';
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
      phase('heard'); lyric.classList.add('is-gone'); botSet('wait');
      if (clay()) clay().react('confused');
      await W(ctx.reduced ? 0 : 700);
      botSet('speak');
      await sayAt(stageSay, Y().top, 'Bunu bir şeye çeviremedim. Bir daha söyler misin?');
      botSet('wait');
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
        // the choices come with the question, as in the opened thing; the words arrive beside them
        menuShow(askEl.querySelector('.o-menu'), qn.items, id => { if (ST.askResolve) ST.askResolve(id); });
        say(askEl.querySelector('.o-say'), qn.q).then(() => { if (ST.phase === 'ask') botSet('idle'); });
      });
    }
    // answering the question by voice instead of choosing
    async function answerBySpeech() {
      if (ST.phase !== 'ask' || !ST.askResolve) return;
      aid(null);
      const menu = askEl.querySelector('.o-menu');
      [menu, askEl.querySelector('.o-menu-or')].forEach(x => x.animate([{opacity: 1}, {opacity: 0}], {duration: ctx.dur('quick'), fill: 'forwards'}));
      const line = document.createElement('div'); line.className = 'o-lyric-line is-current';
      line.style.marginTop = '8px';
      askEl.insertBefore(line, menu);
      const words = SCRIPTS.answer[0].split(' '), {els, ends} = buildLine(line, words, blocksOf(words, RULES.answer));
      for (let i = 0; i < els.length; i++) { hook('word', els[i]); await W(240); const h = ends.get(i); if (h) { hook('highlight', h); emitHighlight(h); botSet('nod'); } }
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
        await W(90);
      }
      await sp;
      botSet('idle');
      const past = pastTense(res.line);
      S.exchanges.push({day: 'Bugün', at: NOW, said: res.said, line: past, rows: res.rows.map(r => [r.title, r.where, r.t.c])});
      const g = S.gen;
      stTimer(() => { if (ST.phase === 'heard' && g === S.gen) stageClose(res); }, 1300 + res.rows.length * 90);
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
      if (op.type === 'close') t.state = 'done';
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
        const tick = () => { const y = el.scrollTop; still = Math.abs(y - last) < .5 ? still + 1 : 0; last = y; if (still > 2 || ++n > 50) res(); else requestAnimationFrame(tick); };
        requestAnimationFrame(tick);
      });
    }
    // where the home should scroll so a rect (root px) sits in the comfortable band; returns the delta
    function comfortDelta(r, r2 = r) {
      const H = home.clientHeight, top = Math.min(r.y, r2.y), bot = Math.max(r.y + r.h, r2.y + r2.h), lo = H * .2, hi = H - 170;
      if (top >= lo && bot <= hi) return 0;
      const want = bot - top > hi - lo ? top - lo : (top + bot) / 2 - (lo + hi) / 2;
      const target = Math.max(0, Math.min(home.scrollHeight - H, home.scrollTop + want));
      return target - home.scrollTop;
    }
    function scrollBy(dy) { if (Math.abs(dy) < 1) return; home.scrollTo({top: home.scrollTop + dy, behavior: ctx.reduced ? 'auto' : 'smooth'}); }
    const shifted = (r, dy) => ({x: r.x, y: r.y - dy, w: r.w, h: r.h});
    const besideRect = (r, s = .62) => { const z = BOT() * s; return {x: Math.min(I.w - z / 2 - 4, r.x + r.w - z * .3), y: r.y + Math.min(r.h / 2, 24), s}; };
    const opKey = op => op.type === 'add' ? op.t.id : op.id;

    // The bot places what it understood: it visits each thing for about 0.8 s, top to bottom, opens the stack
    // a thing goes into and leaves it open, and the home ends where the placed things are, each glowing in its
    // colour for a few seconds (critique item 3). Up to five things are visited; the rest arrive in one sweep.
    // Any tap or scroll finishes the tour at once and then does what it was meant to do (QA-12).
    async function place(ops, line) {
      const g = S.gen;
      const list = clone(S.things.map(t => Object.assign({}, t, {_prev: null})));
      ops.forEach(o => applyTo(list, o, false));
      const m = model(list, S.shape), order = [];
      const walk = e => { order.push(e.key); if (e.items) e.items.forEach(walk); if (e.share) walk(e.share); };
      m.today.forEach(walk); m.coming.forEach(walk);
      const rank = o => { const i = order.indexOf(opKey(o)); return i < 0 ? 999 : i; };
      ops = ops.slice().sort((a, b) => rank(a) - rank(b));
      const tour = S.tour = {g, ops, done: new Set(), keys: ops.map(opKey), line, t0: performance.now()};
      S.busy = true;
      const visitN = 5;
      for (let i = 0; i < ops.length && S.tour === tour; i++) {
        if (i === visitN) { await sweep(tour, ops.slice(i)); break; }
        await visit(tour, ops[i], i === ops.length - 1);
      }
      if (S.tour === tour) endTour(tour, true);
    }
    async function visit(tour, op, last) {
      const key = opKey(op), alive = () => S.tour === tour;
      if (op.type !== 'add' && !find(key)) { tour.done.add(op); return; }
      const travel = ctx.dur('travel');
      if (op.type === 'add') {
        applyTo(S.things, op, true); tour.done.add(op); render({hold: key});
        const el = $k(key); if (!el) return;
        const sk = S.where.get(key), stEl = sk ? $k(sk) : null, closed = stEl && !S.open[sk];
        const r = rel(el), dy = comfortDelta(r);
        scrollBy(dy);
        const go = botTo(besideRect(shifted(r, dy)));
        // the bot opens the stack itself, on its way there: the cause leads
        if (closed) setTimeout(() => { if (alive()) setStack($k(sk), true); }, travel * .45);
        await go;
        if (!alive()) return;
        const el2 = $k(key);
        if (!el2) return;
        el2.classList.remove('is-holding'); S.hold = null;
        glow(key);
        withContact(el2, 'land', Object.assign(center(el2), {el: el2, color: tagColor(find(key) ? find(key).c : 'sand'), last}), hook('land', el2, botCur())); botSet('nod');
        await W(last ? 240 : 170);
        return;
      }
      // close and move: the bot goes to the thing first, then the change happens under it
      const sk = S.where.get(key), stEl = sk ? $k(sk) : null;
      if (stEl && !S.open[sk]) setStack(stEl, true);
      const el = $k(key);
      if (el) { const r = rel(el), dy = comfortDelta(r); scrollBy(dy); await botTo(besideRect(shifted(r, dy))); }
      if (!alive()) return;
      applyTo(S.things, op, true); tour.done.add(op); render(); botSet('nod'); glow(key);
      if (op.type === 'move') { const tk = S.where.get(key), t2 = tk ? $k(tk) : $k(key); if (t2) botBeside(t2.querySelector('[data-title]') || t2); }
      await W(op.type === 'move' ? 320 : 200);
    }
    // more than five things: the rest leave the bot together
    async function sweep(tour, rest) {
      rest.forEach(op => { if (op.type === 'add' || find(opKey(op))) applyTo(S.things, op, true); tour.done.add(op); });
      rest.forEach(op => { const sk = S.where.get(opKey(op)); if (sk) S.open[sk] = true; });
      const br = botCur();
      render();
      rest.forEach((op, i) => { const el = $k(opKey(op)); if (el) { glow(opKey(op)); setTimeout(() => hook('land', el, br), i * 40); } });
      botSet('nod');
      await W(400);
    }
    // the placed things keep a soft glow in their colour for a while; the class survives re-renders
    function glow(key) { S.glow.set(key, performance.now()); const el = $k(key); if (el) applyGlow(el, key); }
    function applyGlow(el, key) {
      const t0 = S.glow.get(key), age = performance.now() - t0;
      if (age > GLOW_MS) { S.glow.delete(key); return; }
      el.classList.add('is-placed'); el.style.setProperty('--o-glow-age', `-${Math.round(age)}ms`);
    }
    const GLOW_MS = 4200;
    function endTour(tour, natural) {
      if (S.tour !== tour) return;
      S.tour = null; S.busy = false; S.hold = null;
      const shown = tour.keys.map(k => $k(k)).filter(el => el && visible(el));
      if (natural && shown.length) {
        // end where the placed things are: all of them if they fit, else the last one
        const rs = shown.map(rel), top = Math.min(...rs.map(r => r.y)), bot = Math.max(...rs.map(r => r.y + r.h));
        const H = home.clientHeight;
        const span = {x: 0, y: top, w: 1, h: bot - top};
        const dy = bot - top <= H - 170 - H * .2 ? comfortDelta(span) : comfortDelta(rs[rs.length - 1]);
        scrollBy(dy);
      }
      botSet('idle'); botHome();
      const named = placesLine(tour);
      if (named || tour.line) floatSay(named || pastTense(tour.line));
      emit('settle', {x: I.w / 2, y: I.h / 2, kind: 'held'});
    }
    // a tap, scroll or the bot during the tour: everything left lands at once, nothing is lost
    function finishTour() {
      const tour = S.tour;
      if (!tour) return;
      ++S.gen;
      tour.ops.forEach(op => { if (!tour.done.has(op)) { if (op.type === 'add' || find(opKey(op))) applyTo(S.things, op, true); tour.done.add(op); } });
      tour.keys.forEach(k => { const sk = S.where.get(k) || whereOfKey(k); if (sk) S.open[sk] = true; });
      S.hold = null;
      render();
      tour.keys.forEach(k => { if (!S.glow.has(k)) glow(k); });
      endTour(tour, false);
    }
    // the tour's last line names where things went, from what really happened (lead's decision, provisional
    // copy for Eren): "İkisi bugünde, biri Ev'de, ikisi Teslimlerde." More than three places: the count.
    const NOM3 = ['', 'biri', 'ikisi', 'üçü', 'dördü', 'beşi', 'altısı', 'yedisi', 'sekizi', 'dokuzu'];
    function locative(w, proper) {
      const lw = low(w), v = (lw.match(/[aıoueiöü](?=[^aıoueiöü]*$)/) || ['e'])[0], back = 'aıou'.includes(v), hard = /[fsthçşkp]$/.test(lw);
      return w + (proper ? "'" : '') + (hard ? 't' : 'd') + (back ? 'a' : 'e');
    }
    function placeName(k) {
      const sk = S.where.get(k);
      if (!sk) return 'bugünde';
      if (sk === 'stack:due' || sk === 'strip') return 'Teslimlerde';
      if (sk === 'stack:wait') return 'Bekleyenlerde';
      if (sk.startsWith('stack:g:')) return locative(sk.slice(8), true);
      if (sk.startsWith('stack:day:')) return low(dayName(+sk.slice(10)));
      return 'bugünde';
    }
    function placesLine(tour) {
      const adds = tour.ops.filter(o => o.type === 'add' && $k(o.t.id));
      if (!adds.length || adds.length !== tour.ops.length) return '';
      const places = [];
      adds.forEach(o => { const n = placeName(o.t.id), pl = places.find(x => x.n === n); if (pl) pl.c++; else places.push({n, c: 1}); });
      if (places.length > 3) return '';
      return cap(places.map(x => `${NOM3[x.c] || num(x.c)} ${x.n}`).join(', ')) + '.';
    }
    const whereOfKey = k => model(S.things, S.shape).where.get(k) || null;
    const pastTense = l => l.replace(/yerleştiriyorum/g, 'yerleştirdim').replace(/kapatıyorum/g, 'kapattım').replace(/koyuyorum/g, 'koydum')
      .replace(/dağıtıyorum/g, 'dağıttım').replace(/Bırakıyorum/g, 'Bıraktım').replace(/Kapatıyorum/g, 'Kapattım').replace(/tutuyorum/g, 'tuttum');

    /* ---------------- input ---------------- */
    function onBot() {
      if (S.tour) finishTour();
      // the bot tapped while a pop is still leaving: the pop goes on leaving, the stage opens from the home
      if (S.closing) detachClosing();
      if (S.scene === 'home') return stageOpen();
      if (S.scene === 'pop') return S.popEntry ? stageOpen(S.popEntry) : undefined;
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
      // a tap on the home while a pop is still closing goes to the home at once (never swallowed)
      if (S.closing && flow.contains(ev.target)) detachClosing();
      if (ev.target.closest('[data-bot]')) return onBot();
      // during the tour the tap finishes it, then goes to what is under the finger now
      let target = ev.target;
      if (S.tour) { finishTour(); const t2 = document.elementFromPoint(ev.clientX, ev.clientY); if (t2 && R.contains(t2)) target = t2; }
      const a = target.closest('[data-act]');
      // the pinned card is one object: a tap on its band or its edges opens the work too (QA-16)
      if (!a && S.scene === 'home' && target.closest('.o-pinned')) return openPop(target.closest('.o-pinned').dataset.k);
      if (!a) {
        if ((S.scene === 'pop' || S.scene === 'past') && !target.closest('.o-pop-card, .o-pop-talk')) closePop();
        else if (S.scene === 'stage' && ST.phase === 'heard') stageClose(ST.res);
        else if (S.scene === 'stage' && ST.phase === 'type') typeMode();
        return;
      }
      // the thing's key: the nearest keyed element that is a thing, not one of its parts (part keys hold a '#')
      let ke = a.closest('[data-k]'); while (ke && ke.dataset.k.includes('#')) ke = ke.parentElement && ke.parentElement.closest('[data-k]');
      const act = a.dataset.act, key = ke ? ke.dataset.k : null;
      switch (act) {
        case 'mark': if (S.scene === 'home') markThing(key); break;
        case 'open': openPop(key); break;
        case 'stack': case 'shape': toggleStack(a.closest('[data-stack]')); break;
        case 'past': openPast(); break;
        case 'pop-close': closePop(); break;
        case 'pop-more': popMore(); break;
        case 'work': if (S.scene === 'home') toggleWork(a.closest('.o-pinned').dataset.k); break;
        case 'day': if (S.scene === 'home') toggleDay(); break;
        case 'dl-all': if (!(flow.querySelector('.o-dl-view') || {})._sc || !flow.querySelector('.o-dl-view')._sc.dragged) openDue(); break;
        case 'dl-open': {
          const view = flow.querySelector('.o-dl-view');
          if (view && view._sc && view._sc.dragged && view.contains(a)) { view._sc.dragged = false; break; }
          if (S.scene === 'past' && a.dataset.id) { const id = a.dataset.id; closePop().then(() => openPop('dl:' + id)); break; }
          openPop(a.dataset.k); break;
        }
        case 'menu': menuChoose(+a.dataset.i); break;
        case 'menu-back': menuBack(); break;
        case 'say': if (S.scene === 'pop' && !S.closing) stageOpen(S.popEntry); break;
        case 'ask-say': answerBySpeech(); break;
        case 'step': tickStep(+a.dataset.step); break;
        case 'week': switchWeek(); break;
        case 'ctl-key': typeMode(); break;
        case 'ctl-talk': talkMode(); break;
      }
    }
    R.addEventListener('click', onClick);
    // press: the finger gets an answer on touch-down, before the result (SYSTEMS §1, point 8). It uses the
    // independent `scale` property, so it composes with whatever motion the element is in.
    const PRESS = '.o-menu-part,.o-menu-head,.o-ctl,.o-stack-title,.o-past-line,.o-pop-close,.o-past-more,.o-pop-more,.o-menu-or,.o-pinned-head,.o-thing,.o-done,.o-dropped';
    let pressed = null, pressAt = null;
    function pressTarget(t) {
      if (t.closest('[data-bot]')) return {el: botBody, k: .9};
      const mk = t.closest('.o-mark'); if (mk && mk.querySelector('.o-mark-dot') && mk.closest('[data-act="mark"], .o-step')) return {el: mk.querySelector('.o-mark-dot'), k: .78};
      const el = t.closest(PRESS); if (!el || !R.contains(el)) return null;
      return {el: el.closest('.o-pinned') && el.classList.contains('o-thing') ? el : el, k: el.matches('.o-thing,.o-done,.o-dropped,.o-stack-title') ? .985 : .965};
    }
    function release() { if (!pressed) return; const el = pressed; pressed = null; if (ctx.reduced) { el.style.filter = ''; return; } FX.to(el, {ps: 1}, springFor('press')).then(r => { if (r.done) FX.clear(el, ['ps']); }); }
    R.addEventListener('pointerdown', ev => {
      I.lastTouch = performance.now();
      if (I.botMood === 'sleep') botWake();
      else if (clay() && clay().state.activity && clay().state.activity !== 'stretch') { clay().stopAct(); BL.next = Math.max(BL.next, performance.now() + 8000); }
      release();
      const p = pressTarget(ev.target); if (!p) return;
      pressed = p.el; pressAt = {x: ev.clientX, y: ev.clientY};
      if (ctx.reduced) { p.el.style.filter = 'brightness(1.08)'; return; }
      FX.to(p.el, {ps: p.k}, springFor('press'));
    }, {passive: true});
    R.addEventListener('pointermove', ev => { if (pressed && pressAt && Math.hypot(ev.clientX - pressAt.x, ev.clientY - pressAt.y) > 8) release(); }, {passive: true});
    ['pointerup', 'pointercancel', 'pointerleave'].forEach(t => R.addEventListener(t, release, {passive: true}));
    // the bot's own scroll (the end of a tour) must not take its line away; a later scroll by the finger does
    home.addEventListener('scroll', () => { release(); if (performance.now() - floatT > 1200 && !S.tour) hushFloat(); emit('scroll', {target: 'home', y: home.scrollTop, max: home.scrollHeight - home.clientHeight, h: home.clientHeight}); }, {passive: true});
    home.addEventListener('wheel', () => { if (S.tour) finishTour(); }, {passive: true});
    home.addEventListener('touchmove', () => { if (S.tour) finishTour(); }, {passive: true});
    R.addEventListener('pointerdown', ev => { if (floatSayEl.classList.contains('is-on') && performance.now() - floatT > 400 && !ev.target.closest('[data-bot]')) hushFloat(); }, {passive: true});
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
    I.lastTouch = performance.now();
    const sleepI = setInterval(() => { if (I.botMood === 'idle' && S.scene === 'home' && !S.tour && performance.now() - I.lastTouch > 60000) botSet('sleep'); }, 5000);
    const lifeI = setInterval(lifeTick, 1000);
    // back after a long time away: it is asleep, the first touch wakes it ("Hepsi yerinde.")
    let hiddenAt = 0;
    const onAway = () => { if (document.hidden) hiddenAt = performance.now(); else if (hiddenAt && performance.now() - hiddenAt > 30 * 60000) { BL.away = true; if (S.scene === 'home') botSet('sleep'); } };
    document.addEventListener('visibilitychange', onAway);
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
      // prototype: an empty day is the light day with today's things taken away
      if (S.load === 'empty') { const m = model(S.things, S.shape), ids = new Set(), walk = e => { if (!e) return; (e.items || []).forEach(walk); if (e.share) walk(e.share); if (e.t) ids.add(e.t.id); }; m.today.forEach(walk); S.things = S.things.filter(t => !ids.has(t.id)); }
      blClear(); BL.next = performance.now() + 5000; BL.emptyFor = -1; BL.mood = ''; if (clay()) clay().stopAct();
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
      // prototype: a skin's own options (Kil: zemin kil | kum | kadife, warm 0..1), read by its background
      setSkinOption(k, v) { I.skinOpt = Object.assign({}, I.skinOpt, {[k]: v}); I.lastEvent = performance.now(); loop(); return api; },
      get skinOption() { return Object.assign({}, I.skinOpt); },
      setLoad(load) { reset(load === 'packed' || load === 'empty' ? load : 'light'); return api; },
      // the bot's look: one object (form, color, eyes, size, head, face, body, cheeks, pers), for a later settings screen
      setBotLook(o = {}) { I.botLook = Object.assign({}, I.botLook, o); if (clay()) clay().setLook(I.botLook); return api; },
      get botLook() { return Object.assign({}, I.botLook); },
      setBotLife(on) { BL.on = !!on; if (!on && clay()) clay().stopAct(); else BL.next = performance.now() + 2000; return api; },
      get botLife() { return BL.on; },
      // prototype: the fake clock never reaches night, and the app is never away long in a review
      setNight(on) { BL.night = !!on; R.dataset.night = on ? 'on' : ''; if (clay()) { if (on) { clay().stopAct(); if (I.botMood === 'idle') { clay().setMood('sleepy'); blLater(1800, () => clay() && clay().react('yawn')); } } else if (I.botMood === 'idle') clay().setMood('idle'); } return api; },
      awayReturn() { BL.away = true; if (S.scene === 'home') botSet('sleep'); return api; },
      get botState() { return clay() ? clay().state : null; },
      reset() { reset(); return api; },
      destroy() {
        S.gen++; stClear(); ro.disconnect(); if (io) io.disconnect(); clearInterval(sleepI); clearInterval(lifeI); blClear(); document.removeEventListener('visibilitychange', onAway); clearInterval(I.levelI);
        cancelAnimationFrame(I.raf); I.running = false;
        document.removeEventListener('pointerdown', onDown, true); document.removeEventListener('keydown', onKey); document.removeEventListener('visibilitychange', onVis);
        if (I.bg && I.bg.destroy) try { I.bg.destroy(); } catch (e) { /* ignore */ }
        if (I.bot && I.bot.destroy) try { I.bot.destroy(); } catch (e) { /* ignore */ }
        R.remove();
      },
      aid() { runAid(); return api; },
      // prototype: force a quality level ('auto' | 0–3) or the 2D fallback ('2d')
      setQuality(v) {
        const was2d = I.q.twoD; I.q.twoD = v === '2d'; I.q.forced = v === 'auto' || v == null ? null : v === '2d' ? 2 : Math.max(0, Math.min(3, +v));
        if (was2d !== I.q.twoD) applyTheme(I.theme.id);
        qShown = -1; requality(); loop(); return api;
      },
      get quality() { return {level: qNow(), auto: I.q.forced == null, fallback: !!(I.eng && I.eng.fallback), bg: R.dataset.bg}; },
      // test seam (probes only): fire a background/sound event as core would at a contact
      _emit(type, data) { emit(type, data || {}); return api; },
      // test seam (probes only): add things to a group by name, then render as any change would
      _add(group, titles) { titles.forEach((t, i) => S.things.push(T('x' + S.things.length + '_' + i, t, {group, plan: 0, area: 'ev', c: 'rose'}))); render(); return api; },
      _open(key, on = true) { const el = $k(key); if (el) setStack(el, on); return api; },
      // the owner's choice of the bot (prototype: from the shell): form and colour only
      setBot(o = {}) { I.botChoice = Object.assign({}, I.botChoice, o); if (I.rig) { applyTheme(I.theme.id); render(); botHome({instant: true}); } return api; },
      get bot() { return I.rigInfo && I.rig ? Object.assign({}, I.rigInfo, {mood: I.rig.mood}) : null; },
      get aidKind() { return I.aid || null; },
      get theme() { return I.theme && I.theme.id; },
      get load() { return S.load; },
      get state() { return {scene: S.scene, phase: ST.phase, busy: S.busy, turn: S.turn, bot: I.botState}; }
    };
    return api;
  };
})();
