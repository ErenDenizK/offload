/* Offload kit: shared fake data. Fake on purpose; no real tasks. Exposes OL.data.
   Today is Cumartesi 28 Kasım, day offset 0. Offsets: 1 Pazar … 6 Cuma, 9 = no day ("Sonra"). */
(function(){
  const OL = window.OL;

  // a thing: see CONTRACT.md for the shape
  const T = (id, t, k, c, x = {}) => Object.assign({
    id, t, k, c, due:null, plan:null, win:'', h:'', m:'', desc:'', subs:[], parts:[], doneHours:0,
    area:'Kişisel', done:false, dropped:false
  }, x);
  const S = (...ts) => ts.map(t => ({t, done:false}));

  const light = () => [
    T('l1', 'Duş', 'now', 'sky', {plan:0, area:'Kişisel'}),
    T('l2', 'Masayı topla', 'now', 'sand', {plan:0, area:'Ev'})
  ];

  const packed = () => [
    T('p1', 'Fizik lab raporu', 'due', 'sage', {due:0, m:'bu gece 23:59', area:'Okul',
      desc:'Deney 4. Şablon dersin sayfasında.', subs:S('Grafikleri çiz', 'Sonuç bölümünü yaz')}),
    T('p17', 'Dönem projesi', 'due', 'sage', {due:6, plan:0, m:'Cuma teslim · bugün 3 saat', area:'Okul',
      desc:'20 saatlik iş. 6 saati bitti, kalanı beş güne böldüm.', subs:S('Literatür özeti', 'Veri temizliği', 'Sunum taslağı'),
      parts:[[0,3],[1,4],[2,2],[3,2],[4,3]], doneHours:6}),
    T('l1', 'Duş', 'now', 'sky', {plan:0}),
    T('l2', 'Masayı topla', 'now', 'sand', {plan:0, area:'Ev'}),
    T('p4', 'Staj maili', 'loose', 'peach', {plan:0, m:"Perşembe'den beri", area:'Okul'}),
    T('p5', 'Market', 'loose', 'peach', {plan:0, area:'Alışveriş'}),
    T('p6', 'Çamaşır', 'now', 'sand', {plan:0, area:'Ev'}),
    T('p7', 'Annemi ara', 'loose', 'butter', {plan:0}),
    T('p8', 'Kitap iade', 'loose', 'sand', {plan:1, area:'Okul'}),
    T('p9', 'Haftalık plan', 'loose', 'sky', {plan:1}),
    T('p13', 'Lineer cebir quiz', 'due', 'sage', {due:4, m:'Çarşamba', area:'Okul'}),
    T('p16', 'Kira', 'due', 'butter', {due:5, m:'Perşembe', area:'Ev'}),
    T('p18', 'Doğum günü hediyesi', 'loose', 'peach', {plan:6, win:'Cumaya kadar', area:'Alışveriş'}),
    T('p19', 'Pasaport yenile', 'loose', 'sand'),
    T('p20', 'Bisiklet tamiri', 'loose', 'sand')
  ];

  // the five things the scripted brain-dump creates
  const dump = () => [
    T('n2', "Coffs'ta çalış", 'block', 'sage', {plan:0, h:'19:00', m:'ödev için', area:'Okul'}),
    T('n1', 'Algoritma ödevi', 'due', 'sage', {due:1, m:'Pazar teslim', area:'Okul'}),
    T('n4', 'Ekran koruyucu al', 'loose', 'peach', {plan:2, win:'2 gün içinde', m:'2 gün içinde', area:'Alışveriş'}),
    T('n5', 'Online randevu', 'fixed', 'lilac', {plan:2, h:'16:00'}),
    T('n3', 'Sticker al', 'loose', 'peach', {m:'acelesi yok', area:'Alışveriş'})
  ];
  const WHEN = {n2:'bugün 19:00', n1:'Pazar', n4:'2 gün içinde', n5:'Pzt 16:00', n3:'acelesi yok'};

  // shape: the fixed schedule. A first-year computer engineering week, Monday to Friday.
  const C = (h, end, t, c = 'sky') => ({h, end, t, c});
  const WEEK = {
    2: [C('09:00','10:50','Calculus I'), C('11:00','12:50','Fizik I'), C('14:00','15:50','Programlamaya giriş')],
    3: [C('10:00','11:50','Lineer cebir'), C('13:00','15:50','Fizik lab')],
    4: [C('09:00','10:50','Calculus I'), C('13:00','14:50','Programlama lab')],
    5: [C('10:00','11:50','Fizik I'), C('14:00','15:50','Ayrık matematik')],
    6: [C('09:00','10:50','Lineer cebir'), C('11:00','12:50','Türk dili')]
  };
  // one-offs that only exist in the packed week
  const PACKED_EXTRA = {
    0: [C('17:00','18:00','Grup toplantısı','lilac'), C('17:00','18:30','Spor','butter')],
    4: [C('15:30','16:00','Diş hekimi','lilac')],
    5: [C('16:00','16:30','Proje sunumu','sage')]
  };

  // shape(day, load): weekly classes on weekdays in both loads; today's clash and the one-offs only when 'packed'
  const shape = (day, load = 'packed') => {
    const out = (WEEK[day] || []).concat(load === 'packed' ? (PACKED_EXTRA[day] || []) : []);
    return out.map(e => ({...e})).sort((a, b) => a.h.localeCompare(b.h));
  };

  // a spoken line: plain words, and the spans the app catches (with the color of the thing they become)
  const SCRIPT_DUMP = [
    [['Ya şimdi,'], ['algoritma ödevi pazara kadar,', 'sage'], ['unutmayayım.']],
    [['Akşam'], ["Coffs'ta çalışırım", 'sage'], ['herhalde.']],
    [['Ha bir de'], ['sticker alacaktım', 'peach'], ['kaç haftadır,']],
    [['screen protector', 'peach'], ['da lazım.']],
    [['Pazartesi dörtte', 'lilac'], ['online randevum', 'lilac'], ['var.']]
  ];
  const SCRIPT_DONE = [[['Duş', 'sky'], ['tamam,']], [['masayı da topladım.', 'sand']]];

  OL.data = {
    items: load => load === 'light' ? light() : packed(),
    shape, dump, WHEN, SCRIPT_DUMP, SCRIPT_DONE
  };
})();
