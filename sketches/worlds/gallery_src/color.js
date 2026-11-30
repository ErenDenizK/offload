/* Colour helpers shared by the gallery page and the node check (check_gallery.js).
   sRGB <-> OKLab / OKLCH, mixing, WCAG contrast, and the world derivation: a world is authored in OKLCH
   (room, light, a few surface hues, the bot, its own six mark colours); the rest is derived the same way
   for every world so all materials adapt together. */
(function (G) {
  'use strict';
  const hexRgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
  const toLin = c => c <= .04045 ? c / 12.92 : Math.pow((c + .055) / 1.055, 2.4);
  const toGam = c => c <= .0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - .055;
  function rgbOk(rgb) {
    const [r, g, b] = rgb.map(toLin);
    const l = Math.cbrt(.4122214708 * r + .5363325363 * g + .0514459929 * b), m = Math.cbrt(.2119034982 * r + .6806995451 * g + .1073969566 * b), s = Math.cbrt(.0883024619 * r + .2817188376 * g + .6299787005 * b);
    return [.2104542553 * l + .793617785 * m - .0040720468 * s, 1.9779984951 * l - 2.428592205 * m + .4505937099 * s, .0259040371 * l + .7827717662 * m - .808675766 * s];
  }
  function okRgb([L, a, b]) {
    const l = (L + .3963377774 * a + .2158037573 * b) ** 3, m = (L - .1055613458 * a - .0638541728 * b) ** 3, s = (L - .0894841775 * a - 1.291485548 * b) ** 3;
    return [4.0767416621 * l - 3.3077115913 * m + .2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s, -.0041960863 * l - .7034186147 * m + 1.707614701 * s]
      .map(c => Math.min(1, Math.max(0, toGam(Math.min(1, Math.max(0, c))))));
  }
  const lch = ([L, C, h]) => [L, C * Math.cos(h * Math.PI / 180), C * Math.sin(h * Math.PI / 180)];
  const okMix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
  const rgbHex = c => '#' + c.map(v => Math.round(v * 255).toString(16).padStart(2, '0')).join('');
  const lum = rgb => { const [r, g, b] = rgb.map(toLin); return .2126 * r + .7152 * g + .0722 * b; };
  const contrast = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + .05) / (Math.min(x, y) + .05); };
  // a colour value in a world: '#rrggbb' or [L, C, h] (OKLCH)
  const toHex = v => typeof v === 'string' ? v : rgbHex(okRgb(lch(v)));

  const AREAS = ['lilac', 'butter', 'apricot', 'sky', 'rose', 'sand'];
  const AREA_NAME = {lilac: 'Okul', apricot: 'Sosyal', butter: 'Resmi', sky: 'İş', rose: 'Ev', sand: 'Kendim'};
  const AREA_SHAPE = {lilac: 'yıldız', apricot: 'yaprak', butter: 'ay', sky: 'damla', rose: 'çiçek', sand: 'bulut'};

  /* derive the full token set of a world from its authored part (explicit hex in w.c wins) */
  // a world's own mark palette: its six authored colours, each hue turned part of the way toward the
  // world's key hue (w.pull = [hue, share], at most 15°); the six stay apart (checked below)
  // If the pull brings two closer than 0.075 (OKLab), they are nudged apart in lightness, a step at a time.
  function marksOf(w) {
    const v = {};
    for (const a of AREAS) {
      let x = w.marks[a];
      if (Array.isArray(x)) { x = x.slice(); if (w.pull) { const d = ((w.pull[0] - x[2] + 540) % 360) - 180; x[2] += Math.max(-15, Math.min(15, d * w.pull[1])); } }   // at most 15°: a yellow never turns green
      v[a] = x;
    }
    if (w.pull) for (let it = 0; it < 20; it++) {
      let best = null;
      for (let i = 0; i < AREAS.length; i++) for (let j = i + 1; j < AREAS.length; j++) {
        const A = lch(v[AREAS[i]]), B = lch(v[AREAS[j]]), d = Math.hypot(A[0] - B[0], A[1] - B[1], A[2] - B[2]);
        if (!best || d < best.d) best = {d, a: AREAS[i], b: AREAS[j]};
      }
      if (best.d >= .075) break;
      const hi = v[best.a][0] >= v[best.b][0] ? best.a : best.b, lo = hi === best.a ? best.b : best.a;
      v[hi][0] = Math.min(.92, v[hi][0] + .008); v[lo][0] = Math.max(.7, v[lo][0] - .008);
    }
    const m = {};
    for (const a of AREAS) m[a] = toHex(v[a]);
    return m;
  }
  function derive(w) {
    if (w.c) return Object.assign({}, w.c, {marks: marksOf(w)});
    const s = w.s, H = s.surfH, C = s.surfC, F = s.fgH, K = s.creamH;
    const c = {
      top: s.top, mid: s.mid, deep: s.deep, light: s.light, glow: s.glow,
      ink: [.19, C * .8, H], surface: [.285, C, H], surface2: [.265, C, H], surface3: [.335, C, H],
      fg: [.955, .014, F], fg2: [.865, .018, (F + H) / 2], fg3: [.705, .022, H], fg4: [.585, .024, H],
      on: [.265, C * 1.1, H], accent: s.accent, ctl: [.32, C, H], mklo: [.3, Math.max(.05, C * 2.2), s.mkloH ?? H],
      creamA: [.955, .022, K], creamB: [.885, .03, K], hi: [.975, .018, F], shade: [.1, C * .8, H], cshade: [.4, .045, K - 10],
      bot: s.bot, botSh: [s.bot[0] - .4, s.bot[1] * 1.1 + .02, s.bot[2] - 8], botEye: [.25, .03, H], botBlush: [.72, .1, 18]
    };
    Object.assign(c, s.over || {});
    const out = {};
    for (const k in c) out[k] = toHex(c[k]);
    out.marks = marksOf(w);
    return out;
  }

  /* contrast of one world. Plate = the theme recipe (surface 88 % + area); at the mark the radial tint adds
     another 13 % of the area, so the mark is measured against that brighter spot. Thresholds: mark 3:1 (a
     shape), area name and fg / fg-2 4.5:1, fg-3 3:1. Distinctness: OKLab distance between the six marks. */
  function check(c) {
    const ok = k => rgbOk(hexRgb(c[k])), surf = ok('surface'), fg = hexRgb(c.fg), fg2 = hexRgb(c.fg2), fg3 = hexRgb(c.fg3);
    const rows = AREAS.map(a => {
      const A = rgbOk(hexRgb(c.marks[a])), plate = okMix(surf, A, .12), atMark = okMix(plate, A, .13);
      const name = okRgb(okMix(A, rgbOk(fg), .25)), P = okRgb(plate);
      return {a, mark: contrast(okRgb(A), okRgb(atMark)), name: contrast(name, P), fg: contrast(fg, P), fg2: contrast(fg2, P), fg3: contrast(fg3, P)};
    });
    let dmin = 9, pair = '', hmin = 999, hpair = '';
    for (let i = 0; i < AREAS.length; i++) for (let j = i + 1; j < AREAS.length; j++) {
      const A = rgbOk(hexRgb(c.marks[AREAS[i]])), B = rgbOk(hexRgb(c.marks[AREAS[j]]));
      const d = Math.hypot(A[0] - B[0], A[1] - B[1], A[2] - B[2]);
      if (d < dmin) { dmin = d; pair = AREA_NAME[AREAS[i]] + '/' + AREA_NAME[AREAS[j]]; }
    }
    const min = k => rows.reduce((m, r) => r[k] < m.v ? {v: r[k], a: r.a} : m, {v: 99, a: ''});
    const r = {mark: min('mark'), name: min('name'), fg: min('fg'), fg2: min('fg2'), fg3: min('fg3'), dmin, pair};
    r.fail = [];
    if (r.mark.v < 3) r.fail.push('işaret');
    if (r.name.v < 4.5) r.fail.push('alan adı');
    if (r.fg.v < 4.5 || r.fg2.v < 4.5) r.fail.push('yazı');
    if (r.fg3.v < 3) r.fail.push('fg-3');
    if (dmin < .07) r.fail.push('iki işaret yakın');
    return r;
  }

  /* every plate state (round 4): text and marks on each. The recipes mirror the theme CSS: resting plate
     surface 88 % + area, a piece of an open group 92 %, a strip card 80 %, the group stack 74 % surface +
     26 % box, the work backing 70/30, the strip box 72/28; a quiet plate is its own fill (or the room's mid
     colour when it has none) and its mark is the muted one (area 58 % + fg-3, then 62 % on the plate). */
  function states(c) {
    const ok = h => rgbOk(hexRgb(h)), S = ok(c.surface), B = ok(c.box || c.deep), Q = ok(c.quietBg || c.mid), fg = hexRgb(c.fg), F3 = ok(c.fg3);
    const out = {};
    const put = (name, plate, textMin, markMin, mark) => {
      const P = okRgb(plate), t = contrast(fg, P), m = contrast(okRgb(mark), P), o = out[name] || (out[name] = {text: 99, mark: 99, a: ''});
      if (t < o.text) o.text = t; if (m < o.mark) { o.mark = m; o.a = AREA_NAME[c._a]; }
    };
    for (const a of AREAS) {
      c._a = a; const A = ok(c.marks[a]);
      put('dinlenen', okMix(A, S, .88), 4.5, 3, A);
      put('grup içi', okMix(A, S, .92), 4.5, 3, A);
      put('şerit kartı', okMix(A, S, .8), 4.5, 3, A);
      put('grup yığını', okMix(B, S, .74), 4.5, 3, A);
      put('iş arkası', okMix(B, S, .7), 4.5, 3, A);
      put('şerit kutusu', okMix(B, S, .72), 4.5, 3, A);
      const qm = okMix(Q, okMix(F3, A, .58), .62);
      put('sessiz', Q, 4.5, 2, qm);
    }
    delete c._a;
    let t = {v: 99}, m = {v: 99};
    for (const k in out) { if (out[k].text < t.v) t = {v: out[k].text, k}; if (k !== 'sessiz' && out[k].mark < m.v) m = {v: out[k].mark, k, a: out[k].a}; }
    return {out, text: t, mark: m, quietMark: out['sessiz'].mark};
  }

  G.OKC = {states, hexRgb, rgbOk, okRgb, okMix, rgbHex, contrast, lch, toHex, AREAS, AREA_NAME, AREA_SHAPE, derive, check};
})(typeof window !== 'undefined' ? window : globalThis);
