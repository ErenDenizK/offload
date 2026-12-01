/* Worlds, round 6 (ledger T72#2-3): wood only. The passage runs çam gölgesi → yosun → a new full end
   (zeytinlik is out). Three candidates for that end, each shown as the whole passage. One light for the whole
   world ("yaprak arası": sun flecks through leaves, uMode 5, round6_src/light.glsl), one floor (flat clay), one
   plate material ("yağlı ahşap": matte wood-toned clay, warmer than the room, a warm rim) and one mark palette,
   so the slider changes the room and nothing jumps. The light's speed, scale and floor are the same at every
   stop: a moving slider never scrubs the light's clock. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  const rgba = (v, a) => { const h = X(v); return `rgba(${[1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).join(',')},${a})`; };
  G.PAGE_TITLE = 'Ortamlar · 6. tur · orman';

  // the plate material, "reçineli kil": matte clay in the room's own green (as round 5's çam and yosun plates,
  // which he liked), with a warm resin edge a little stronger than stone's rim, a honey cream, and the box behind
  // things pressed darker. A wood-brown plate was tried first and dropped: between a green room and a brown plate
  // OKLab passes through khaki, the zeytinlik green he rejected (NOTES.md)
  const WOOD = (h, L, C, rim, cream) => ({
    over: {surface: [L, C, h]},
    extra: {box: X([L - .15, C * .8, h + 6]), rimc: X(rim), rimA: .15, quietBg: X([L - .08, C * .8, h + 4]), quietRim: rgba(rim, .17),
      creamA: X([.95, .03, cream]), creamB: X([.875, .045, cream - 6]), cshade: X([.42, .04, h]), mklo: X([L - .04, .06, h + 10]), shade: X([.07, .025, h + 10])}
  });
  // the wood world's own six marks, one set for the whole passage (calibrated in round 6: told apart on every
  // plate along the slider; the check is in the notes and beside the live phone)
  const MARKS = {lilac: [.76, .13, 308], butter: [.87, .13, 80], apricot: [.74, .145, 48], sky: [.77, .105, 240], rose: [.69, .15, 0], sand: [.85, .085, 150]};
  const U = {sw: 1.05, sc: 1, speed: .8, mode: 5, warm: .15};
  const stop = (id, name, feel, s, wood, u) => {
    const W = WOOD(...wood);
    return {id, name, group: 'orman', feel, why: 'Orman.', mat: 1, u: Object.assign({}, U, u || {}), s: Object.assign(s, {over: W.over}), extra: W.extra, marks: MARKS};
  };

  G.WORLDS = [
    // the two stops he liked (round 5), rooms unchanged; plates, marks and light are wood's own now
    stop('cam', 'Çam gölgesi', 'Alacakaranlıkta çamlar: mavi-yeşil gölge, gövdeler arasından alçak kehribar.',
      {top: [.36, .045, 178], mid: [.24, .032, 182], deep: [.13, .02, 186], light: [.86, .085, 70], glow: [.62, .06, 200],
        surfH: 175, surfC: .032, fgH: 85, creamH: 85, accent: [.84, .1, 70], bot: [.85, .05, 75]},
      [172, .295, .035, [.88, .09, 72], 86]),
    stop('yosun', 'Yosun', 'Orman tabanı, yosun: derin yeşil, yeşil-altın ışık.',
      {top: [.33, .06, 145], mid: [.22, .04, 150], deep: [.12, .025, 155], light: [.88, .09, 112], glow: [.6, .07, 160],
        surfH: 142, surfC: .04, fgH: 100, creamH: 100, accent: [.86, .1, 105], bot: [.86, .05, 95]},
      [142, .3, .045, [.9, .085, 100], 98]),
    // A: deeper, not warmer: the forest floor under old trees, humus and gold flecks
    stop('taban', 'Orman tabanı', 'Yaşlı ağaçların altı: koyu zümrüt, toprak; ışık altın lekeler halinde.',
      {top: [.265, .075, 168], mid: [.178, .05, 172], deep: [.095, .03, 176], light: [.87, .11, 84], glow: [.5, .1, 172],
        surfH: 150, surfC: .042, fgH: 92, creamH: 88, accent: [.85, .11, 82], bot: [.86, .055, 80]},
      [168, .26, .055, [.88, .1, 84], 88], {warm: .3, sw: .9}),
    // B: the light turns to resin: the room stays deep green, the flecks and the haze go amber, the plates honey wood
    stop('recine', 'Reçine', 'Akşamüstü güneşi gövdelerde: oda koyu yeşil kalır; ışık lekeleri, kenarlar ve krem kehribara döner.',
      {top: [.35, .065, 148], mid: [.22, .045, 152], deep: [.115, .026, 156], light: [.9, .14, 66], glow: [.66, .12, 56],
        surfH: 146, surfC: .04, fgH: 80, creamH: 78, accent: [.84, .13, 62], bot: [.85, .07, 66]},
      [146, .3, .045, [.9, .13, 66], 78], {warm: .6, sw: 1.35}),
    // C: from the leaves to the bark: the room itself turns to cedar
    stop('sedir', 'Sedir kabuğu', 'Ağacın kendisi: sedir kabuğu, sıcak koyu kahve; ışık bal rengi.',
      {top: [.33, .055, 48], mid: [.22, .038, 44], deep: [.12, .022, 40], light: [.88, .1, 72], glow: [.6, .085, 40],
        surfH: 44, surfC: .036, fgH: 75, creamH: 76, accent: [.84, .11, 62], bot: [.85, .06, 62]},
      [48, .3, .032, [.9, .09, 70], 76], {warm: .35})
  ];
  // the passages (the live phone's choice and the three rows); rec marks the lead's pick
  G.FAMILIES = [
    {id: 'orman-taban', key: 'A', name: 'Orman tabanı', stops: ['cam', 'yosun', 'taban']},
    {id: 'orman-recine', key: 'B', name: 'Reçine', stops: ['cam', 'yosun', 'recine'], rec: true},
    {id: 'orman-sedir', key: 'C', name: 'Sedir', stops: ['cam', 'yosun', 'sedir']}
  ];
  // the "extra" plate parts go on top of the derived tokens
  G.WORLDS.forEach(w => { if (w.extra) { const c = OKC.derive(w), m = c.marks; delete c.marks; Object.assign(c, w.extra); w.c = c; w.marks = m; delete w.s; delete w.extra; } });
})(typeof window !== 'undefined' ? window : globalThis);
