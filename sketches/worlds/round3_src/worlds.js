/* Worlds, round 3 (dictation 57): a fuller, warmer Erik in three small steps; Lagün and Derin deniz with
   two reef ("mercan") mark palettes each (only the colour of the same clay marks changes); one more caustic
   net with curved filaments. Same format as gallery_src/worlds.js. */
(function (G) {
  'use strict';
  G.PAGE_TITLE = 'Ortamlar · 3. tur';
  G.SECTIONS = {
    erik: ['Erik ve kayısı', 'çıta + üç küçük adım: daha dolgun, daha ılık; daha mor değil'],
    lagun: ['Lagün', 'şimdiki ışık; işaretler mercan renginde (şekil ve kil aynı)'],
    derin: ['Derin deniz', 'aynısı; iki mercan paleti'],
    ag: ['Işık ağı', 'solda 2. turun ağı, sağda kıvrık çizgili yeni deneme']
  };

  const ERIK_C = {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6', ink: '#1b151d', surface: '#2e2531', surface2: '#2a2130', surface3: '#3a3040',
    fg: '#f7eee4', fg2: '#ddd0d4', fg3: '#ad9fae', fg4: '#857889', on: '#2d2030', accent: '#f4b08e', ctl: '#37303d', mklo: '#3a1a36',
    creamA: '#f8efe3', creamB: '#e6d9c8', hi: '#fff0e4', shade: '#08040e', cshade: '#50323c',
    bot: '#f4b08e', botHi: '#fadbcc', botHi2: '#f7c6ae', botLo: '#d18d71', botSh: '#8c422c', botEye: '#3b2431', botBlush: '#ec8c8a'};
  const ERIK_MARKS = {lilac: '#c8acef', butter: '#efd28d', apricot: '#f4b08e', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3'};
  const ERIK_U = {sw: 1.12, sc: .95, speed: 1.12};
  // the three takes are derived (colour.js derive) from a few OKLCH anchors; the bar's surfaces sit at hue
  // ~318 (purple-grey: the cold part), its glow is lilac (310). Each step moves surfaces and glow toward a
  // warm plum-brown and the light and cream parts toward apricot, with only a little more chroma.
  const erikTake = (o) => ({top: [.389, .067, 338], mid: [.257, .032, 324], deep: [.155, .017, 316], light: [.855, .086, 48], glow: [.70, .117, 310],
    surfH: 318, surfC: .025, fgH: 71, creamH: 75, accent: [.813, .092, 48], bot: [.813, .092, 48], ...o});

  const LAGUN_C = {top: '#1d5a62', mid: '#0e2a31', deep: '#040e12', light: '#a6f1e1', glow: '#4f9fc4', ink: '#0f1a1e', surface: '#1e3137', surface2: '#1a2a30', surface3: '#2a3e44',
    fg: '#eef6f1', fg2: '#c7dad6', fg3: '#8ea9a9', fg4: '#678384', on: '#16282d', accent: '#93ddd0', ctl: '#293c42', mklo: '#0e343b',
    creamA: '#f4eddd', creamB: '#ddd3bd', hi: '#ecfaf4', shade: '#020a0e', cshade: '#284448',
    bot: '#efcdb0', botHi: '#f7e6d8', botHi2: '#f2d8c2', botLo: '#cdb097', botSh: '#7f4a34', botEye: '#1c2c30', botBlush: '#e69a8c'};
  const LAGUN_R2 = {lilac: [.80, .085, 292], butter: [.89, .1, 98], apricot: [.78, .115, 38], sky: [.85, .075, 192], rose: [.79, .085, 356], sand: [.80, .05, 66]};
  const DERIN_S = {top: [.28, .05, 246], mid: [.185, .035, 248], deep: [.1, .025, 250], light: [.82, .075, 205], glow: [.55, .1, 262],
    surfH: 246, surfC: .024, fgH: 220, creamH: 80, accent: [.85, .08, 196], bot: [.85, .045, 62]};
  const DERIN_R2 = {lilac: [.78, .1, 302], butter: [.88, .1, 100], apricot: [.79, .11, 40], sky: [.85, .085, 196], rose: [.77, .1, 352], sand: [.82, .04, 80]};
  // reef palettes, by area: Okul = sea fan, Resmi = anemone, Sosyal = orange coral, İş = deep water / sea glass,
  // Ev = pink coral, Kendim = kelp (A) or shell (B)
  const REEF_A = {lilac: [.74, .125, 318], butter: [.88, .125, 102], apricot: [.75, .14, 42], sky: [.72, .1, 240], rose: [.77, .12, 6], sand: [.76, .1, 152]};
  const REEF_B = {lilac: [.80, .095, 308], butter: [.91, .1, 96], apricot: [.80, .12, 52], sky: [.83, .075, 205], rose: [.74, .13, 14], sand: [.85, .04, 70]};
  const LAGUN = {mat: 2, u: {sw: 1.42, sc: .78, speed: .98}, spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C};
  const DERIN = {mat: 2, u: {sw: .8, sc: 1.2, speed: .6, mode: 2}, spk: ['#a9f1ff', '#c9b4ff'], s: DERIN_S};

  G.WORLDS = [
    {id: 'erik', name: 'Erik ve kayısı', group: 'erik', feel: 'Çıta, olduğu gibi.', why: 'Şimdiki oda.', mat: 1, u: ERIK_U, c: ERIK_C, marks: ERIK_MARKS},
    {id: 'erik-1', name: 'Erik · 1 ılık', group: 'erik', feel: 'Plakalar mor-griden erik-kahveye bir adım; ışık biraz daha kayısı.',
      why: 'Soğukluk plakaların mor-grisinden geliyor.', mat: 1, u: ERIK_U, marks: ERIK_MARKS,
      s: erikTake({surfH: 345, surfC: .029, mid: [.26, .036, 338], deep: [.155, .02, 340], glow: [.69, .1, 332], light: [.85, .1, 52], creamH: 70})},
    {id: 'erik-2', name: 'Erik · 2 dolgun', group: 'erik', feel: 'Oda biraz daha dolgun erik; parıltı lila değil gül-mürdüm; krem şeftali.',
      why: 'Dolgunluk: biraz daha renk, ama mora değil sıcağa.', mat: 1, u: ERIK_U, marks: ERIK_MARKS,
      s: erikTake({top: [.40, .072, 345], mid: [.265, .04, 345], deep: [.16, .023, 350], surfH: 356, surfC: .033, glow: [.68, .095, 348],
        light: [.845, .105, 55], accent: [.81, .1, 50], creamH: 66})},
    {id: 'erik-3', name: 'Erik · 3 kor erik', group: 'erik', feel: 'Erik, altında kor: kahveye yakın plakalar, amber ışık.',
      why: 'En sıcak adım; kahverengiye kaymadan durabildiği yer.', mat: 1, u: Object.assign({warm: .25}, ERIK_U), marks: ERIK_MARKS,
      s: erikTake({top: [.39, .07, 355], mid: [.26, .04, 2], deep: [.16, .026, 12], surfH: 6, surfC: .03, glow: [.66, .09, 18],
        light: [.835, .115, 60], accent: [.8, .105, 52], creamH: 64, bot: [.8, .1, 50]})},

    {id: 'lagun', name: 'Lagün', group: 'lagun', feel: '2. turun paleti, şimdiki ışık.', why: 'Beğendiğin hali.', ...LAGUN, marks: LAGUN_R2},
    {id: 'lagun-a', name: 'Lagün · mercan A', group: 'lagun', feel: 'Derin resif: deniz yelpazesi moru, anemon sarısı, turuncu ve pembe mercan, derin su mavisi, yosun yeşili.',
      why: 'Mercan, doygun.', ...LAGUN, marks: REEF_A},
    {id: 'lagun-b', name: 'Lagün · mercan B', group: 'lagun', feel: 'Sığ resif: daha açık; Kendim yosun değil deniz kabuğu kreması, İş cam göbeği.',
      why: 'Mercan, ışıklı.', ...LAGUN, marks: REEF_B},

    {id: 'derin', name: 'Derin deniz', group: 'derin', feel: '2. turdaki gibi.', why: 'En çok beğendiğin.', ...DERIN, marks: DERIN_R2},
    {id: 'derin-a', name: 'Derin deniz · mercan A', group: 'derin', feel: 'Derin resif paleti.', why: 'Mercan, doygun.', ...DERIN, marks: REEF_A},
    {id: 'derin-b', name: 'Derin deniz · mercan B', group: 'derin', feel: 'Sığ resif paleti.', why: 'Mercan, ışıklı.', ...DERIN, marks: REEF_B},

    {id: 'ag-2', name: 'Lagün · 2. tur ağı', group: 'ag', feel: 'Karşılaştırma için: hücre kenarları düz parçalı.', why: 'Dikte 57: çizgiler fazla düz.',
      mat: 2, u: {sw: .75, sc: 1, speed: .9, mode: 2}, spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_R2},
    {id: 'ag-3', name: 'Lagün · kıvrık ağ', group: 'ag', feel: 'Çizgiler gürültünün eş-yükselti eğrileri: hiç düz parça yok, hareket aynı sakinlikte.',
      why: 'Dikte 57.', mat: 2, u: {sw: .75, sc: 1, speed: .9, mode: 3}, spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_R2}
  ];
})(typeof window !== 'undefined' ? window : globalThis);
