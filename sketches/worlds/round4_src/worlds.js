/* Worlds, round 4 (dictation 59): Erik's three kept rooms unchanged; Lagün and Derin deniz on the curved
   light with reef marks, each with three container treatments where every plate state is retuned for the
   water: resting plate, quiet plate, group stack, strip card and box, work backing, pop card and cream parts.
   Containers only: marks, light, room and text stay as in the bar of each row. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  G.PAGE_TITLE = 'Ortamlar · 4. tur';
  G.ROWS = true; G.SWATCH = true; G.OPEN_WAIT = true; G.PLACE_AT = '.o-dl-label';
  G.BARS = {erik: 'erik', lagun: 'lagun', derin: 'derin'};
  G.SECTIONS = {
    erik: ['Erik ve kayısı', 'çıta, lamba, mücevher: değişmedi'],
    lagun: ['Lagün', 'kıvrık ışık, mercan işaretler; çıta solda, sonra üç kap: ıslak cam, köpük, yosun mürekkebi'],
    derin: ['Derin deniz', 'aynı üç kap koyu suda']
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
  const DERIN_S = {top: [.28, .05, 246], mid: [.185, .035, 248], deep: [.1, .025, 250], light: [.82, .075, 205], glow: [.55, .1, 262],
    surfH: 246, surfC: .024, fgH: 220, creamH: 80, accent: [.85, .08, 196], bot: [.85, .045, 62]};
  const derinC = OKC.derive({s: DERIN_S, marks: ERIK_MARKS}); delete derinC.marks;
  const REEF = {lilac: [.75, .14, 312], butter: [.88, .15, 100], apricot: [.75, .16, 40], sky: [.74, .13, 148], rose: [.72, .18, 352], sand: [.92, .035, 82]};
  const CURVED = {sw: .75, sc: 1, speed: .9, mode: 3};

  // three container treatments; d shifts the hue toward the world (Derin is bluer)
  const rgba = (v, a) => { const h = X(v); return `rgba(${[1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).join(',')},${a})`; };
  const TREAT = {
    // (a) wet glass: deep teal plates that sit in the water; a cool, wet rim; quiet = a darker pool of the same
    cam: d => ({surface: X([.315, .06, 200 + d]), surface2: X([.29, .052, 202 + d]), surface3: X([.37, .06, 200 + d]), box: X([.165, .035, 208 + d]),
      ctl: X([.36, .04, 200 + d]), on: X([.24, .04, 210 + d]), rimc: [.92, .06, 188 + d], rimA: .12,
      quietBg: X([.235, .032, 206 + d]), quietRim: rgba([.85, .07, 190 + d], .16),
      creamA: X([.95, .03, 92]), creamB: X([.87, .045, 86]), cshade: X([.42, .04, 200 + d]), fg3: X([.75, .03, 195 + d]), fg4: X([.61, .03, 200 + d]),
      mklo: X([.27, .06, 215 + d]), shade: X([.07, .03, 220 + d])}),
    // (b) sea foam: pale, light plates that float on the water; quiet = the foam thinned out, with a pale rim
    kopuk: d => ({surface: X([.38, .028, 178 + d]), surface2: X([.35, .026, 180 + d]), surface3: X([.44, .028, 178 + d]), box: X([.28, .026, 186 + d]),
      ctl: X([.42, .028, 178 + d]), on: X([.26, .03, 190 + d]), rimc: [.99, .015, 170], rimA: .34,
      quietBg: X([.29, .028, 182 + d]), quietRim: rgba([.97, .02, 170], .38),
      creamA: X([.965, .02, 82]), creamB: X([.9, .03, 76]), cshade: X([.5, .03, 175 + d]), fg3: X([.82, .02, 172 + d]), fg4: X([.68, .02, 176 + d]),
      mklo: X([.36, .05, 190 + d]), shade: X([.1, .03, 205 + d])}),
    // (c) kelp ink: dark green-black plates with a clear cool rim; quiet = an inked outline on the dark
    yosun: d => ({surface: X([.245, .026, 165 + d * .5]), surface2: X([.225, .024, 165 + d * .5]), surface3: X([.29, .028, 165 + d * .5]), box: X([.14, .02, 172 + d * .5]),
      ctl: X([.28, .026, 165 + d * .5]), on: X([.2, .03, 170]), rimc: [.88, .09, 182 + d * .5], rimA: .24,
      quietBg: X([.18, .02, 172 + d * .5]), quietRim: rgba([.8, .1, 182 + d * .5], .3),
      creamA: X([.95, .022, 140]), creamB: X([.88, .03, 150]), cshade: X([.4, .04, 165]), fg3: X([.73, .03, 172 + d * .5]), fg4: X([.6, .03, 172]),
      mklo: X([.22, .05, 175]), shade: X([.05, .02, 185])})
  };
  const sea = (id, name, group, base, d, t, feel) => ({id, name, group, feel, why: 'Kaplar suya göre.', mat: 2, u: CURVED,
    spk: group === 'derin' ? ['#a9f1ff', '#c9b4ff'] : ['#f4ecd8', '#b9efe6'], c: t ? Object.assign({}, base, TREAT[t](d)) : base, marks: REEF});

  G.WORLDS = [
    {id: 'erik', name: 'Erik ve kayısı', group: 'erik', feel: 'Varsayılan.', why: 'Şimdiki oda.', mat: 1, u: {sw: 1.12, sc: .95, speed: 1.12}, c: ERIK_C, marks: ERIK_MARKS},
    {id: 'erik-lamba', name: 'Erik · lamba', group: 'erik', feel: 'Seçenek, 3b ile aynı.', why: 'Daha sıcak.', mat: 1, u: {sw: 1.3, sc: .95, speed: 1.0, warm: .55}, pull: [50, .15],
      s: {top: [.42, .075, 10], mid: [.27, .045, 4], deep: [.15, .026, 8], light: [.87, .12, 58], glow: [.68, .1, 32],
        surfH: 12, surfC: .034, fgH: 70, creamH: 68, accent: [.82, .12, 55], bot: [.8, .11, 52]},
      marks: {lilac: [.78, .1, 305], butter: [.87, .11, 88], apricot: [.8, .12, 50], sky: [.8, .07, 248], rose: [.76, .11, 10], sand: [.82, .06, 72]}},
    {id: 'erik-mucevher', name: 'Erik · mücevher', group: 'erik', feel: 'Seçenek, 3b ile aynı.', why: 'Daha zengin.', mat: 1, u: {sw: 1.4, sc: .9, speed: 1.05},
      s: {top: [.35, .085, 18], mid: [.22, .05, 8], deep: [.11, .026, 0], light: [.88, .1, 55], glow: [.6, .11, 30],
        surfH: 6, surfC: .036, fgH: 72, creamH: 72, accent: [.8, .13, 48], bot: [.8, .1, 48]},
      marks: {lilac: [.73, .14, 304], butter: [.86, .14, 86], apricot: [.74, .15, 46], sky: [.73, .12, 250], rose: [.7, .16, 8], sand: [.8, .08, 120]}},

    sea('lagun', 'Lagün · mercan', 'lagun', LAGUN_C, 0, '', 'Çıta: kıvrık ışık, mercan işaretler, kaplar hâlâ kil için ayarlı.'),
    sea('lagun-cam', 'Lagün · ıslak cam', 'lagun', LAGUN_C, 0, 'cam', 'Kaplar koyu deniz camı: suyun içinde duruyor; ıslak, serin kenar.'),
    sea('lagun-kopuk', 'Lagün · köpük', 'lagun', LAGUN_C, 0, 'kopuk', 'Kaplar açık deniz köpüğü: suyun üstünde yüzüyor.'),
    sea('lagun-yosun', 'Lagün · yosun mürekkebi', 'lagun', LAGUN_C, 0, 'yosun', 'Kaplar koyu yosun-mürekkep, net serin kenar.'),

    sea('derin', 'Derin · mercan', 'derin', derinC, 0, '', 'Çıta: kıvrık ışık, mercan işaretler, kaplar kil için ayarlı.'),
    sea('derin-cam', 'Derin · ıslak cam', 'derin', derinC, 18, 'cam', 'Koyu deniz camı, daha mavi.'),
    sea('derin-kopuk', 'Derin · köpük', 'derin', derinC, 18, 'kopuk', 'Açık köpük kaplar koyu suda.'),
    sea('derin-yosun', 'Derin · yosun mürekkebi', 'derin', derinC, 18, 'yosun', 'Yosun-mürekkep kaplar, serin kenar.')
  ];
})(typeof window !== 'undefined' ? window : globalThis);
