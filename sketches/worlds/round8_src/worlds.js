/* Worlds, round 8 (ledger T92, T93): wood on GREEN ground, lit through a DENSE canopy whose shadow is his own
   photographs (textures/w8_*, built by textures/compose_round8.py), used as colourless masks; every colour comes
   from here. One passage, three stops, one canopy filling:
     Çam gölgesi (0)   pine shade: blue-green, cool pale sun; half the canopy and one near twig: already leafy
     Yosun (.5)        moss: deep green, green-gold sun; most of the canopy, a second near spray, the far crown
     Koru (1)          the grove: deepest emerald, a low honey sun only in the gaps; the full canopy
   The ground is the SHADOW colour: the leaves are the ground itself, the sun is the only thing added (screen), so
   the world is as dark as stone and water and the sun between the leaves is its one brightness. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  const rgba = (v, a) => { const h = X(v); return `rgba(${[1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).join(',')},${a})`; };
  G.PAGE_TITLE = 'Ortamlar · 8. tur · ağaç';

  // the plate, "yağlı ceviz" (oiled walnut): wood's own material, matte and flat, a dark honey-brown a step lighter
  // than the ground; a honey rim; the box behind things pressed darker. Its hue (82-90, chroma .07) is yellow and
  // strong enough that Okul's lilac (12 % on a resting plate, 20 % on a strip card) leaves it brown: the Okul plate's
  // OKLCH hue stays 65-74 deg, the strip card's 49-58 deg (mauve would be below ~20; checked in the notes)
  const WOOD = (h, L, C, rim, cream) => ({
    over: {surface: [L, C, h], fg2: [.885, .016, h + 20], fg3: [.8, .02, h + 10]},   // the date and the sub line a step lighter: they sit on the canopy
    extra: {box: X([L - .14, C * .8, h + 4]), rimc: X(rim), rimA: .13, quietBg: X([L - .075, C * .8, h + 2]), quietRim: rgba(rim, .15),
      creamA: X([.95, .03, cream]), creamB: X([.875, .045, cream - 6]), cshade: X([.42, .04, h]), mklo: X([L - .04, .06, h + 6]), shade: X([.07, .02, 160])}
  });
  // the six marks: heather, resin gold, fox, bluebell, wild rose, lichen. Round 6's set, kept: closest pair .129
  // (Resmi/Kendim) at every position (the marks do not move with the slider), checked on the walnut plates
  const MARKS = {lilac: [.76, .13, 308], butter: [.87, .13, 80], apricot: [.74, .145, 48], sky: [.77, .105, 240], rose: [.69, .15, 0], sand: [.85, .085, 150]};
  // the light's numbers (page.js reads them; each mixes linearly along the slider):
  //   sunA          the sun's strength (screen of room.light at this alpha); textK the sun left behind text (x)
  //   canF nearF farF   the canopy's, the near sprays' and the far crown's reveal threshold, in rank units: a leaf
  //                 cell whose rank is below it is there (textures/compose_round8.py writes the ranks)
  //   farA          the far crown's strength; sway the wind; glowA the skeleton's warm glow (x room.light)
  const U = {sw: 1, sc: 1, speed: 1, mode: 5, warm: 0, sunA: .3, textK: .3, canF: .5, nearF: .1, farF: .1, farA: .4, sway: 1, glowA: .45};
  const STOPS = {
    cam: {name: 'Çam gölgesi', feel: 'Çam gölgesi: mavi-yeşil serin gölge, soluk sabah güneşi; tacın yarısı ve yakında bir dal.',
      room: {top: [.27, .036, 188], mid: [.2, .028, 186], deep: [.11, .018, 190], light: [.9, .05, 112], glow: [.5, .03, 200],
        surfH: 70, surfC: .035, fgH: 95, creamH: 88, accent: [.85, .08, 92], bot: [.86, .035, 88]},
      plate: [90, .305, .07, [.86, .06, 96], 88],
      u: {sunA: .26, textK: .32, canF: .6, nearF: .1, farF: .12, farA: .4, sway: .85}},
    yosun: {name: 'Yosun', feel: 'Yosun: derin yeşil, yeşil-altın güneş; tac dolmuş, ikinci bir dal, uzakta yumuşak bir taç.',
      room: {top: [.265, .05, 152], mid: [.195, .04, 154], deep: [.105, .025, 158], light: [.9, .085, 102], glow: [.5, .05, 150],
        surfH: 70, surfC: .04, fgH: 92, creamH: 86, accent: [.85, .1, 88], bot: [.85, .05, 82]},
      plate: [88, .3, .072, [.87, .085, 86], 84],
      u: {sunA: .34, textK: .4, canF: .84, nearF: .62, farF: .55, farA: .5, sway: 1}},
    koru: {name: 'Koru', feel: 'Koru: en koyu zümrüt, yaşlı ağaçların altı; alçak bal rengi güneş sadece aralardan.',
      room: {top: [.245, .056, 164], mid: [.18, .045, 164], deep: [.095, .03, 168], light: [.88, .12, 80], glow: [.5, .07, 120],
        surfH: 68, surfC: .045, fgH: 85, creamH: 78, accent: [.84, .12, 74], bot: [.84, .07, 70]},
      plate: [86, .295, .074, [.87, .11, 74], 78],
      u: {sunA: .44, textK: .48, canF: 1.08, nearF: 1.06, farF: 1.08, farA: .6, sway: 1.1}}
  };
  const stop = k => {
    const S = STOPS[k], W = WOOD(...S.plate);
    return {id: k, name: S.name, group: 'agac', feel: S.feel, why: 'Ağaç.', mat: 1, u: Object.assign({}, U, S.u),
      s: Object.assign({}, S.room, {over: W.over}), extra: W.extra, marks: MARKS};
  };
  G.WORLDS = ['cam', 'yosun', 'koru'].map(stop);
  G.FAMILIES = [{id: 'agac-yaprak', key: 'A', name: 'Yaprak gölgesi', feel: 'Tek bir taç doluyor: aynı yapraklar yerinde kalır, aralarına yenileri gelir.', stops: ['cam', 'yosun', 'koru'], rec: true}];
  G.WORLDS.forEach(w => { if (w.extra) { const c = OKC.derive(w), m = c.marks; delete c.marks; Object.assign(c, w.extra); w.c = c; w.marks = m; delete w.s; delete w.extra; } });
})(typeof window !== 'undefined' ? window : globalThis);
