/* Worlds, round 5 (dictation 70, decision §57): three materials, two controls. Each material is a row of
   stops; the "dolgunluk" slider moves continuously through them (live.js). Stone: Erik, lamba, mücevher
   (its plates retuned). Water: Lagün and Derin deniz, both on the curved light, ıslak cam plates, reef marks.
   Wood: new, three takes on a leaf-shade light, each with its own plates and marks. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  const rgba = (v, a) => { const h = X(v); return `rgba(${[1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).join(',')},${a})`; };
  G.PAGE_TITLE = 'Ortamlar · 5. tur';
  G.ROWS = true; G.SWATCH = true; G.OPEN_WAIT = true; G.PLACE_AT = '.o-dl-label';
  G.BARS = {tas: 'erik', su: 'lagun', orman: 'zeytin'};
  G.SECTIONS = {
    tas: ['Taş', 'dolgunluk: Erik → lamba → mücevher'],
    su: ['Su', 'dolgunluk: Lagün → Derin deniz; ıslak cam, mercan'],
    orman: ['Orman', 'yeni; dolgunluk: zeytinlik → çam gölgesi → yosunlu orman tabanı']
  };
  G.FAMILIES = [
    {id: 'tas', name: 'Taş', stops: ['erik', 'erik-lamba', 'erik-mucevher']},
    {id: 'su', name: 'Su', stops: ['lagun', 'derin']},
    {id: 'orman', name: 'Orman', stops: ['zeytin', 'cam', 'yosun']}
  ];

  const ERIK_C = {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6', ink: '#1b151d', surface: '#2e2531', surface2: '#2a2130', surface3: '#3a3040',
    fg: '#f7eee4', fg2: '#ddd0d4', fg3: '#bbacbc', fg4: '#857889', on: '#2d2030', accent: '#f4b08e', ctl: '#37303d', mklo: '#3a1a36',
    creamA: '#f8efe3', creamB: '#e6d9c8', hi: '#fff0e4', shade: '#08040e', cshade: '#50323c',
    bot: '#f4b08e', botHi: '#fadbcc', botHi2: '#f7c6ae', botLo: '#d18d71', botSh: '#8c422c', botEye: '#3b2431', botBlush: '#ec8c8a'};
  const ERIK_MARKS = {lilac: '#c8acef', butter: '#efd28d', apricot: '#f4b08e', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3'};
  const LAGUN_C = {top: '#1d5a62', mid: '#0e2a31', deep: '#040e12', light: '#a6f1e1', glow: '#4f9fc4', ink: '#0f1a1e', surface: '#1e3137', surface2: '#1a2a30', surface3: '#2a3e44',
    fg: '#eef6f1', fg2: '#cfe2de', fg3: '#8ea9a9', fg4: '#678384', on: '#16282d', accent: '#93ddd0', ctl: '#293c42', mklo: '#0e343b',
    creamA: '#f4eddd', creamB: '#ddd3bd', hi: '#ecfaf4', shade: '#020a0e', cshade: '#284448',
    bot: '#efcdb0', botHi: '#f7e6d8', botHi2: '#f2d8c2', botLo: '#cdb097', botSh: '#7f4a34', botEye: '#1c2c30', botBlush: '#e69a8c'};
  const DERIN_S = {top: [.28, .05, 246], mid: [.185, .035, 248], deep: [.1, .025, 250], light: [.82, .075, 205], glow: [.55, .1, 262],
    surfH: 246, surfC: .024, fgH: 220, creamH: 80, accent: [.85, .08, 196], bot: [.85, .045, 62]};
  const derinC = OKC.derive({s: DERIN_S, marks: ERIK_MARKS}); delete derinC.marks;
  const REEF = {lilac: [.75, .14, 312], butter: [.88, .15, 100], apricot: [.75, .16, 40], sky: [.74, .13, 148], rose: [.72, .18, 352], sand: [.92, .035, 82]};
  // ıslak cam (round 4), d shifts the hue toward the world
  const CAM = d => ({surface: X([.315, .06, 200 + d]), surface2: X([.29, .052, 202 + d]), surface3: X([.37, .06, 200 + d]), box: X([.165, .035, 208 + d]),
    ctl: X([.36, .04, 200 + d]), on: X([.24, .04, 210 + d]), rimc: X([.92, .06, 188 + d]), rimA: .12,
    quietBg: X([.235, .032, 206 + d]), quietRim: rgba([.85, .07, 190 + d], .16),
    creamA: X([.95, .03, 92]), creamB: X([.87, .045, 86]), cshade: X([.42, .04, 200 + d]), fg3: X([.75, .03, 195 + d]), fg4: X([.61, .03, 200 + d]),
    mklo: X([.27, .06, 215 + d]), shade: X([.07, .03, 220 + d])});
  // plates that belong to a place: plate, box, rim, quiet, cream, from a hue and a lightness
  const PLATES = (h, L, C, rim, cream) => ({box: X([L - .15, C * .8, h + 6]), rimc: X(rim), rimA: .12,
    quietBg: X([L - .08, C * .8, h + 4]), quietRim: rgba(rim, .16), creamA: X([.95, .03, cream]), creamB: X([.875, .045, cream - 6]),
    cshade: X([.42, .04, h]), mklo: X([L - .04, .06, h + 10]), shade: X([.07, .025, h + 10])});
  const CURVED = {sw: .75, sc: 1, speed: .9, mode: 3};
  /* Contrast (decision log §87): the third text tone lifted in its own hue (OKLab lightness only, from the 8-bit
     colour) until its worst measured case reads 4.5 to 1: stone +.043, water +.024; in water the second tone by the
     same step, so the ladder stays apart. Written as the resulting colours, per stop. Before: Erik #ad9fae (above),
     Lamba #ad9b9c, Mücevher #c2a79e; Lagün fg3 #99b4b4 and fg2 #c7dad6 (above), Derin fg3 #99b3b9 and fg2 #c8d5dd. */
  const TONES = {lamba: {fg3: '#bba8a9'}, mucevher: {fg3: '#d0b4ab'}, lagun: {fg3: '#a0bcbc'}, derin: {fg2: '#d0dde5', fg3: '#a0bbc1'}};

  G.WORLDS = [
    {id: 'erik', name: 'Erik ve kayısı', group: 'tas', feel: 'Bir uç: bugünkü varsayılan.', why: 'Taş.', mat: 1, u: {sw: 1.12, sc: .95, speed: 1.12}, c: ERIK_C, marks: ERIK_MARKS},
    {id: 'erik-lamba', name: 'Lamba', group: 'tas', feel: 'Orta: daha dolgun, daha sıcak; 4. turla aynı.', why: 'Taş.', mat: 1, u: {sw: 1.3, sc: .95, speed: 1.0, warm: .55}, pull: [50, .15],
      s: {top: [.42, .075, 10], mid: [.27, .045, 4], deep: [.15, .026, 8], light: [.87, .12, 58], glow: [.68, .1, 32],
        surfH: 12, surfC: .034, fgH: 70, creamH: 68, accent: [.82, .12, 55], bot: [.8, .11, 52], over: TONES.lamba},
      marks: {lilac: [.78, .1, 305], butter: [.87, .11, 88], apricot: [.8, .12, 50], sky: [.8, .07, 248], rose: [.76, .11, 10], sand: [.82, .06, 72]}},
    // mücevher: the room's colour kept; plates retuned to garnet clay with a warm gold rim, so the blocks
    // belong to the wine room instead of sitting on it as grey-brown boxes
    {id: 'erik-mucevher', name: 'Mücevher', group: 'tas', feel: 'Öbür uç: renk aynı; plakalar artık garnet kil, kenarları altın, krem bal rengi.', why: 'Taş.',
      mat: 1, u: {sw: 1.4, sc: .9, speed: 1.05},
      s: {top: [.35, .085, 18], mid: [.22, .05, 8], deep: [.11, .026, 0], light: [.88, .1, 55], glow: [.6, .11, 30],
        surfH: 10, surfC: .036, fgH: 72, creamH: 72, accent: [.8, .13, 48], bot: [.8, .1, 48],
        over: {surface: [.31, .05, 14], surface2: [.285, .045, 12], surface3: [.37, .05, 16], ctl: [.34, .045, 14], fg3: TONES.mucevher.fg3, fg4: [.62, .035, 30]}},
      extra: Object.assign(PLATES(10, .31, .045, [.9, .07, 70], 76), {quietBg: X([.235, .04, 12])}),
      marks: {lilac: [.75, .13, 304], butter: [.87, .13, 86], apricot: [.76, .14, 50], sky: [.75, .11, 250], rose: [.72, .15, 6], sand: [.82, .07, 125]}},

    {id: 'lagun', name: 'Lagün', group: 'su', feel: 'Bir uç: sığ su, ıslak cam, mercan.', why: 'Su.', mat: 2, u: CURVED, spk: ['#f4ecd8', '#b9efe6'],
      c: Object.assign({}, LAGUN_C, CAM(0), TONES.lagun), marks: REEF},
    {id: 'derin', name: 'Derin deniz', group: 'su', feel: 'Öbür uç: koyu su, aynı cam, aynı mercan.', why: 'Su.', mat: 2, u: CURVED, spk: ['#a9f1ff', '#c9b4ff'],
      c: Object.assign({}, derinC, CAM(18), TONES.derin), marks: REEF},

    // wood: one light (leaf shade, mode 4) and one floor (clay: velvet made each light gap glitter like a stain) for all three, so the slider moves without a cut
    {id: 'zeytin', name: 'Zeytinlik', group: 'orman', feel: 'Akşam zeytinliği: gümüş-yeşil, ılık altın ışık; plakalar zeytin ağacı kabuğu.', why: 'Orman, en açık.',
      mat: 1, u: {sw: 1.1, sc: 1.1, speed: .7, mode: 4, warm: .15},
      s: {top: [.43, .04, 112], mid: [.285, .03, 118], deep: [.16, .02, 122], light: [.9, .075, 85], glow: [.7, .05, 130],
        surfH: 115, surfC: .036, fgH: 90, creamH: 90, accent: [.86, .09, 88], bot: [.86, .05, 85], over: {surface: [.33, .036, 115]}},
      extra: PLATES(115, .33, .036, [.93, .05, 92], 92),
      marks: {lilac: [.76, .1, 300], butter: [.88, .12, 100], apricot: [.75, .12, 45], sky: [.78, .08, 238], rose: [.74, .12, 356], sand: [.84, .045, 125]}},
    {id: 'cam', name: 'Çam gölgesi', group: 'orman', feel: 'Alacakaranlıkta çamlar: mavi-yeşil gölge, gövdeler arasından alçak kehribar.', why: 'Orman, orta.',
      mat: 1, u: {sw: 1.1, sc: 1.0, speed: .7, mode: 4, warm: .2},
      s: {top: [.36, .045, 178], mid: [.24, .032, 182], deep: [.13, .02, 186], light: [.86, .085, 70], glow: [.62, .06, 200],
        surfH: 175, surfC: .032, fgH: 85, creamH: 85, accent: [.84, .1, 70], bot: [.85, .05, 75], over: {surface: [.295, .035, 172]}},
      extra: PLATES(172, .295, .035, [.88, .09, 72], 86),
      marks: {lilac: [.75, .11, 310], butter: [.86, .13, 82], apricot: [.74, .14, 45], sky: [.76, .1, 252], rose: [.71, .15, 8], sand: [.85, .05, 132]}},
    {id: 'yosun', name: 'Yosunlu orman', group: 'orman', feel: 'Orman tabanı, yosun: derin yeşil, yeşil-altın ışık lekeleri; plakalar keçe yosun.', why: 'Orman, en derin.',
      mat: 1, u: {sw: 1.15, sc: .95, speed: .7, mode: 4},
      s: {top: [.33, .06, 145], mid: [.22, .04, 150], deep: [.12, .025, 155], light: [.88, .09, 112], glow: [.6, .07, 160],
        surfH: 142, surfC: .04, fgH: 100, creamH: 100, accent: [.86, .1, 105], bot: [.86, .05, 95], over: {surface: [.3, .045, 142]}},
      extra: PLATES(142, .3, .045, [.9, .08, 118], 100),
      marks: {lilac: [.75, .12, 300], butter: [.87, .13, 92], apricot: [.75, .14, 50], sky: [.76, .1, 262], rose: [.71, .15, 4], sand: [.88, .04, 96]}}
  ];
  // the "extra" plate parts go on top of the derived tokens
  G.WORLDS.forEach(w => { if (w.extra) { const c = OKC.derive(w), m = c.marks; delete c.marks; Object.assign(c, w.extra); w.c = c; w.marks = m; delete w.s; delete w.pull; delete w.extra; } });
})(typeof window !== 'undefined' ? window : globalThis);
