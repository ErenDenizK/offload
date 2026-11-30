/* Worlds, round 3b (dictation 57 + "I could not see the changes"): one row per group, the bar first, bold
   steps. Erik: three different rooms of the same house. Sea: coral marks with real reef saturation, and the
   plates and cream parts move too (wet stone, sand cream), so the whole room reads underwater. Light: the
   current light and both nets side by side. Same format as gallery_src/worlds.js. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  G.PAGE_TITLE = 'Ortamlar · 3. tur b';
  G.ROWS = true; G.SWATCH = true;
  G.BARS = {erik: 'erik', lagun: 'lagun', derin: 'derin', isik: 'isik-0'};
  G.SECTIONS = {
    erik: ['Erik ve kayısı', 'çıta solda; üç ayrı oda: lamba, mücevher, kadife'],
    lagun: ['Lagün', 'çıta solda; mercan işaretler, sonra plakalar ve krem de suya göre'],
    derin: ['Derin deniz', 'çıta solda; aynı iki adım'],
    isik: ['Işık', 'aynı Lagün, üç ışık']
  };

  const ERIK_C = {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6', ink: '#1b151d', surface: '#2e2531', surface2: '#2a2130', surface3: '#3a3040',
    fg: '#f7eee4', fg2: '#ddd0d4', fg3: '#ad9fae', fg4: '#857889', on: '#2d2030', accent: '#f4b08e', ctl: '#37303d', mklo: '#3a1a36',
    creamA: '#f8efe3', creamB: '#e6d9c8', hi: '#fff0e4', shade: '#08040e', cshade: '#50323c',
    bot: '#f4b08e', botHi: '#fadbcc', botHi2: '#f7c6ae', botLo: '#d18d71', botSh: '#8c422c', botEye: '#3b2431', botBlush: '#ec8c8a'};
  const ERIK_MARKS = {lilac: '#c8acef', butter: '#efd28d', apricot: '#f4b08e', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3'};

  const LAGUN_C = {top: '#1d5a62', mid: '#0e2a31', deep: '#040e12', light: '#a6f1e1', glow: '#4f9fc4', ink: '#0f1a1e', surface: '#1e3137', surface2: '#1a2a30', surface3: '#2a3e44',
    fg: '#eef6f1', fg2: '#c7dad6', fg3: '#8ea9a9', fg4: '#678384', on: '#16282d', accent: '#93ddd0', ctl: '#293c42', mklo: '#0e343b',
    creamA: '#f4eddd', creamB: '#ddd3bd', hi: '#ecfaf4', shade: '#020a0e', cshade: '#284448',
    bot: '#efcdb0', botHi: '#f7e6d8', botHi2: '#f2d8c2', botLo: '#cdb097', botSh: '#7f4a34', botEye: '#1c2c30', botBlush: '#e69a8c'};
  const LAGUN_R2 = {lilac: [.80, .085, 292], butter: [.89, .1, 98], apricot: [.78, .115, 38], sky: [.85, .075, 192], rose: [.79, .085, 356], sand: [.80, .05, 66]};
  const DERIN_S = {top: [.28, .05, 246], mid: [.185, .035, 248], deep: [.1, .025, 250], light: [.82, .075, 205], glow: [.55, .1, 262],
    surfH: 246, surfC: .024, fgH: 220, creamH: 80, accent: [.85, .08, 196], bot: [.85, .045, 62]};
  const DERIN_R2 = {lilac: [.78, .1, 302], butter: [.88, .1, 100], apricot: [.79, .11, 40], sky: [.85, .085, 196], rose: [.77, .1, 352], sand: [.82, .04, 80]};

  // the reef, by area: Okul sea fan, Resmi anemone, Sosyal coral red-orange, İş kelp, Ev hot-pink coral, Kendim shell
  const REEF = {lilac: [.70, .15, 312], butter: [.88, .15, 100], apricot: [.70, .17, 36], sky: [.74, .13, 148], rose: [.72, .18, 352], sand: [.92, .035, 82]};
  // the room under it: plates of wet stone (warm grey, a little sand), cream parts of sand, bot a shell
  const STONE = {surface: X([.31, .011, 85]), surface2: X([.29, .011, 85]), surface3: X([.36, .013, 85]), ctl: X([.34, .011, 85]), on: X([.27, .02, 60]),
    creamA: X([.95, .03, 88]), creamB: X([.87, .045, 82]), cshade: X([.42, .04, 70]), fg3: X([.72, .02, 80]), fg4: X([.6, .02, 80]), mklo: X([.3, .05, 40])};

  const LAGUN = {mat: 2, u: {sw: 1.42, sc: .78, speed: .98}, spk: ['#f4ecd8', '#b9efe6']};
  const DERIN = {mat: 2, u: {sw: .8, sc: 1.2, speed: .6, mode: 2}, spk: ['#a9f1ff', '#c9b4ff']};
  const derinC = OKC.derive({s: DERIN_S, marks: DERIN_R2}); delete derinC.marks;

  G.WORLDS = [
    {id: 'erik', name: 'Erik ve kayısı', group: 'erik', feel: 'Çıta.', why: 'Şimdiki oda.', mat: 1, u: {sw: 1.12, sc: .95, speed: 1.12}, c: ERIK_C, marks: ERIK_MARKS},
    {id: 'erik-lamba', name: 'Erik · lamba', group: 'erik', feel: 'Akşam lambası kilin üstünde: ışık kayısı-amber ve güçlü, plakalar sıcak erik-kahve, krem ılık.',
      why: 'Daha dolgun, daha sıcak.', mat: 1, u: {sw: 1.3, sc: .95, speed: 1.0, warm: .55}, pull: [50, .15],
      s: {top: [.42, .075, 10], mid: [.27, .045, 4], deep: [.15, .026, 8], light: [.87, .12, 58], glow: [.68, .1, 32],
        surfH: 12, surfC: .034, fgH: 70, creamH: 68, accent: [.82, .12, 55], bot: [.8, .11, 52]},
      marks: {lilac: [.78, .1, 305], butter: [.87, .11, 88], apricot: [.8, .12, 50], sky: [.8, .07, 248], rose: [.76, .11, 10], sand: [.82, .06, 72]}},
    {id: 'erik-mucevher', name: 'Erik · mücevher', group: 'erik', feel: 'Koyu şarap zemin, güçlü ışık karşıtlığı, doygun işaretler: garnet, kehribar, safir.',
      why: 'Zengin ama mora değil kırmızı-kahveye.', mat: 1, u: {sw: 1.4, sc: .9, speed: 1.05},
      s: {top: [.35, .085, 18], mid: [.22, .05, 8], deep: [.11, .026, 0], light: [.88, .1, 55], glow: [.6, .11, 30],
        surfH: 6, surfC: .036, fgH: 72, creamH: 72, accent: [.8, .13, 48], bot: [.8, .1, 48]},
      marks: {lilac: [.73, .14, 304], butter: [.86, .14, 86], apricot: [.74, .15, 46], sky: [.73, .12, 250], rose: [.7, .16, 8], sand: [.8, .08, 120]}},
    {id: 'erik-kadife', name: 'Erik · kadife', group: 'erik', feel: 'Kadife zemin, yumuşak ve alçak ışık, tozlu gül-kahve; her şey biraz daha sessiz.',
      why: 'Sıcak ama yorgun gözü yormayan.', mat: 5, u: {sw: .95, sc: 1.15, speed: .75, mode: 1}, pull: [30, .15],
      s: {top: [.41, .045, 25], mid: [.275, .028, 18], deep: [.155, .018, 15], light: [.86, .07, 58], glow: [.7, .07, 15],
        surfH: 22, surfC: .022, fgH: 72, creamH: 66, accent: [.83, .08, 52], bot: [.83, .075, 50]},
      marks: {lilac: [.79, .075, 305], butter: [.88, .085, 90], apricot: [.8, .09, 48], sky: [.8, .06, 245], rose: [.76, .085, 8], sand: [.82, .045, 75]}},

    {id: 'lagun', name: 'Lagün', group: 'lagun', feel: 'Çıta.', why: 'Beğendiğin hali.', ...LAGUN, c: LAGUN_C, marks: LAGUN_R2},
    {id: 'lagun-mercan', name: 'Lagün · mercan', group: 'lagun', feel: 'Sadece işaretler: mercan kırmızı-turuncu, sıcak pembe, anemon sarısı, yelpaze moru, yosun yeşili, kabuk kreması.',
      why: 'Soğuk suya karşı sıcak resif.', ...LAGUN, c: LAGUN_C, marks: REEF},
    {id: 'lagun-tas', name: 'Lagün · mercan + taş', group: 'lagun', feel: 'Mercan işaretler, plakalar ıslak taş, takvim ve krem parçalar kum-krem.',
      why: 'Odanın tamamı su altı.', ...LAGUN, c: Object.assign({}, LAGUN_C, STONE), marks: REEF},

    {id: 'derin', name: 'Derin deniz', group: 'derin', feel: 'Çıta (2. tur).', why: 'En çok beğendiğin.', ...DERIN, c: derinC, marks: DERIN_R2},
    {id: 'derin-mercan', name: 'Derin · mercan', group: 'derin', feel: 'Sadece işaretler mercan.', why: 'Koyu suda resif.', ...DERIN, c: derinC, marks: REEF},
    {id: 'derin-tas', name: 'Derin · mercan + taş', group: 'derin', feel: 'Mercan işaretler, ıslak taş plakalar, kum-krem.', why: 'Odanın tamamı.', ...DERIN,
      c: Object.assign({}, derinC, STONE, {surface: X([.27, .01, 85]), surface2: X([.25, .01, 85]), surface3: X([.32, .012, 85])}), marks: REEF},

    {id: 'isik-0', name: 'Şimdiki', group: 'isik', feel: 'İskeletin ışığı.', why: 'Beğendiğin ışık.', ...LAGUN, c: LAGUN_C, marks: LAGUN_R2},
    {id: 'isik-ag', name: 'Ağ', group: 'isik', feel: '2. turun ağı: hücre kenarları düz parçalı.', why: 'Dikte 57: fazla düz.',
      mat: 2, u: {sw: .75, sc: 1, speed: .9, mode: 2}, spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_R2},
    {id: 'isik-kivrik', name: 'Kıvrık', group: 'isik', feel: 'Gürültünün eş-yükselti eğrileri: hiç düz parça yok.', why: 'Dikte 57.',
      mat: 2, u: {sw: .75, sc: 1, speed: .9, mode: 3}, spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_R2}
  ];
})(typeof window !== 'undefined' ? window : globalThis);
