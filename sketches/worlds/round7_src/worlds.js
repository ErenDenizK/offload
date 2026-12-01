/* Worlds, round 7 (ledger T90#3): wood again, from the ground up. His verdict on round 6: the ground must feel like
   EARTH, and on it the real shadow of a tree: leaves, or a tree's shadow on a room's wall.
   The passage is a journey of the tree whose shadow falls on the earth: Fidan → Dal → Koru.
     Fidan (0)   pale, dry earth; a cool morning sun; a bare young branch, few thin shadows
     Dal (.5)    loam; a warmer sun; the branch in leaf
     Koru (1)    deep, rich red-brown earth; amber late sun; a full canopy, the light only in gaps
   Two readings of the same journey (the same colours; the light differs): A zemin (dappled shade from above, a
   forest floor) and B duvar (a branch thrown across a wall by late sun through a window). The light is drawn by
   round7_src/leaves.js (pre-rendered shadow layers) and moved in page.js; the shader's own light (uMode 5,
   light.glsl) is empty: the GL pass draws only the earth and its grain. */
(function (G) {
  'use strict';
  const X = v => OKC.toHex(v);
  const rgba = (v, a) => { const h = X(v); return `rgba(${[1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)).join(',')},${a})`; };
  G.PAGE_TITLE = 'Ortamlar · 7. tur · ağaç';

  // the plate, "pişmiş kil": matte fired clay a step lighter than the earth it lies on, in the earth's own hue (bisque
  // at Fidan, terracotta at Koru), a warm rim, the box behind things pressed darker; cream follows the sun
  const CLAY = (h, L, C, rim, cream) => ({
    over: {surface: [L, C, h], fg2: [.885, .016, h + 20], fg3: [.76, .02, h]},   // the second line and the date a step lighter: they sit on sunlit earth
    extra: {box: X([L - .15, C * .8, h + 4]), rimc: X(rim), rimA: .14, quietBg: X([L - .08, C * .8, h + 2]), quietRim: rgba(rim, .16),
      creamA: X([.95, .03, cream]), creamB: X([.875, .045, cream - 6]), cshade: X([.42, .04, h]), mklo: X([L - .04, .06, h + 6]), shade: X([.07, .022, h])}
  });
  // the six marks: heather, resin gold, fox, bluebell, wild rose, lichen (the one green of the world is a mark). Round
  // 6's set, kept: its closest pair is .129 everywhere and it holds on every earth plate (checked in the notes)
  const MARKS = {lilac: [.76, .13, 308], butter: [.87, .13, 80], apricot: [.74, .145, 48], sky: [.77, .105, 240], rose: [.69, .15, 0], sand: [.85, .085, 150]};
  // the light's numbers (page.js reads them; every one mixes linearly along the slider):
  //   sunA            the sun's strength on the earth (screen blend of the stop's light colour)
  //   nearA leavesA farA   the shadow layers' opacity: twigs and first leaves, the other leaves, the far canopy
  //   sway            the wind (amplitude of every motion)
  //   ptx pty prot pskew psx psy   B only: where the window's light falls (translate, rotate, skew, scale)
  const U = {sw: 1, sc: 1, speed: 1, mode: 5, warm: 0, sunA: .2, nearA: 1, leavesA: 0, farA: 0, sway: 1, ptx: 0, pty: 0, prot: 0, pskew: 0, psx: 1, psy: 1};
  const ROOM = {
    fidan: {top: [.25, .022, 88], mid: [.2, .017, 82], deep: [.12, .012, 74], light: [.93, .04, 112], glow: [.5, .025, 230],
      surfH: 90, surfC: .05, fgH: 88, creamH: 90, accent: [.86, .07, 92], bot: [.86, .025, 86]},
    dal: {top: [.245, .036, 60], mid: [.19, .03, 54], deep: [.11, .02, 48], light: [.9, .09, 80], glow: [.5, .05, 40],
      surfH: 70, surfC: .06, fgH: 84, creamH: 80, accent: [.84, .1, 72], bot: [.85, .05, 68]},
    koru: {top: [.235, .054, 42], mid: [.17, .044, 38], deep: [.095, .027, 34], light: [.84, .15, 60], glow: [.5, .09, 36],
      surfH: 54, surfC: .07, fgH: 80, creamH: 72, accent: [.82, .13, 58], bot: [.83, .075, 52]}
  };
  const PLATE = {fidan: [90, .3, .05, [.9, .03, 96], 90], dal: [70, .3, .06, [.88, .08, 72], 80], koru: [54, .295, .07, [.86, .12, 60], 72]};
  const NAME = {fidan: 'Fidan', dal: 'Dal', koru: 'Koru'};
  const FEEL = {fidan: 'Sabah: kuru, soluk toprak; serin güneş; çıplak genç bir dalın ince gölgesi.',
    dal: 'Öğleden sonra: tınlı toprak; ılık güneş; dal yapraklanmış.',
    koru: 'Akşamüstü: koyu, zengin kızıl-kahve toprak; kehribar güneş; dolu bir taç, ışık sadece aralarda.'};
  // per reading: the light only
  const LIGHT = {
    zemin: {fidan: {sunA: .12, nearA: .8, leavesA: 0, farA: 0, sway: .7},
      dal: {sunA: .21, nearA: 1, leavesA: .85, farA: .45, sway: 1},
      koru: {sunA: .25, nearA: 1, leavesA: 1, farA: .9, sway: 1.15}},
    duvar: {fidan: {sunA: .16, nearA: .85, leavesA: 0, farA: 0, sway: .7, ptx: -10, pty: -150, prot: -6, pskew: -10, psx: 1.25, psy: .95},
      dal: {sunA: .23, nearA: 1, leavesA: .85, farA: .4, sway: 1, ptx: 0, pty: -110, prot: -12, pskew: -22, psx: 1.4, psy: 1.15},
      koru: {sunA: .27, nearA: 1, leavesA: 1, farA: .85, sway: 1.15, ptx: 15, pty: -70, prot: -20, pskew: -34, psx: 1.55, psy: 1.4}}
  };
  const stop = (kind, k) => {
    const W = CLAY(...PLATE[k]);
    return {id: k + '-' + kind, name: NAME[k], group: 'agac', feel: FEEL[k], why: 'Ağaç.', mat: 1, u: Object.assign({}, U, LIGHT[kind][k]),
      s: Object.assign({}, ROOM[k], {over: W.over}), extra: W.extra, marks: MARKS};
  };
  G.WORLDS = [];
  for (const kind of ['zemin', 'duvar']) for (const k of ['fidan', 'dal', 'koru']) G.WORLDS.push(stop(kind, k));
  // the two readings; rec marks the lead's pick
  G.FAMILIES = [
    {id: 'agac-zemin', key: 'A', kind: 'zemin', name: 'Zemin', feel: 'Yukarıdan, orman tabanına düşen yaprak gölgesi: alçak dallar, uzakta yumuşak bir taç.', stops: ['fidan-zemin', 'dal-zemin', 'koru-zemin']},
    {id: 'agac-duvar', key: 'B', kind: 'duvar', name: 'Duvar', feel: 'Pencereden giren akşam güneşi, toprak sıvalı bir duvara bir dalın gölgesini düşürüyor: büyük, az, çapraz.', stops: ['fidan-duvar', 'dal-duvar', 'koru-duvar'], rec: true}
  ];
  G.WORLDS.forEach(w => { if (w.extra) { const c = OKC.derive(w), m = c.marks; delete c.marks; Object.assign(c, w.extra); w.c = c; w.marks = m; delete w.s; delete w.extra; } });
})(typeof window !== 'undefined' ? window : globalThis);
