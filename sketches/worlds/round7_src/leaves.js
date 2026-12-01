/* ---------- round 7: wood's light is the shadow of a tree on earth ----------
   Real leaf and twig silhouettes, one family (Fagaceae: the beech's ovate leaf with a drawn-out tip, set in two
   rows along a twig, so a spray lies flat and reads as a leaf even when soft), drawn ONCE at load into a few soft
   shadow layers: black, alpha = how much of the sun the leaf takes. A box blur gives each layer its penumbra (a
   leaf near the ground or wall is crisp, a far one soft). The page never draws them again: every frame only moves
   the layers (a transform: the sway of a branch about its base) and the slider only fades them (opacity).

   Region: every layer is RW x RH points, placed at (OX, OY) in the 390-point scene, PX pixels per point.
   Two readings ("kinds"):
     zemin  (A) dappled shade from above on a forest floor: three low branches spread flat, a soft canopy far above
     duvar  (B) one branch's shadow thrown across a wall by late sun through a window: larger, fewer, diagonal
   Layers per kind: near (twigs and the first leaves), leaves (the rest of the same branches' leaves), far (a
   softer, farther canopy or branch), sun (where the sun falls: a window for B, an open sky for A). */
const LEAF = (() => {
  const PX = 1.25, RW = 480, RH = 1040, OX = -45, OY = -98;
  const rng = s => () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };

  // a beech leaf: base at the origin, pointing along +x, length L, half width W; a short stalk first
  function leaf(c, x, y, a, L, W, tw) {
    c.save(); c.translate(x, y); c.rotate(a);
    const st = L * .13;
    c.beginPath(); c.moveTo(0, -.55); c.lineTo(st, -.35); c.lineTo(st, .35); c.lineTo(0, .55); c.fill();
    c.translate(st, 0); c.scale(L, W);
    const u = 1 + tw * .08, d = 1 - tw * .08;   // a little asymmetry, as a real blade
    c.beginPath(); c.moveTo(0, 0);
    c.bezierCurveTo(.02, .55 * u, .2, 1.02 * u, .42, 1 * u);
    c.bezierCurveTo(.66, .98 * u, .86, .42, 1, .04 * tw);
    c.bezierCurveTo(.86, -.4, .66, -.96 * d, .42, -.98 * d);
    c.bezierCurveTo(.2, -1 * d, .02, -.5 * d, 0, 0);
    c.fill(); c.restore();
  }
  // a tapered stroke along a polyline
  function stroke(c, P, w0, w1) {
    c.lineCap = 'round'; c.lineJoin = 'round';
    for (let i = 1; i < P.length; i++) { c.lineWidth = w0 + (w1 - w0) * i / (P.length - 1); c.beginPath(); c.moveTo(P[i - 1].x, P[i - 1].y); c.lineTo(P[i].x, P[i].y); c.stroke(); }
  }
  // grow a gently bending line: n steps of ds, the heading bending by `bend` per point plus a little wander, and
  // pulled toward `down` (gravity, for a branch seen on a wall; 0 seen from above)
  function grow(R, x, y, a, len, bend, down) {
    const P = [{x, y, a}], n = Math.max(3, Math.round(len / 6)), ds = len / n;
    for (let i = 0; i < n; i++) {
      a += bend * ds + (R() - .5) * .06;
      if (down) a += Math.sin(Math.PI / 2 - a) * down * ds;   // turns the heading toward +y
      x += Math.cos(a) * ds; y += Math.sin(a) * ds; P.push({x, y, a});
    }
    return P;
  }
  const at = (P, s) => P[Math.min(P.length - 1, Math.round(s * (P.length - 1)))];

  // a spray: a twig with leaves in two rows, alternate, the middle ones the largest, one at the tip
  function spray(R, out, x, y, a, len, L, o) {
    const P = grow(R, x, y, a, len, (R() - .5) * .006, o.down * .6);
    out.twigs.push({P, w0: o.tw, w1: o.tw * .45});
    const n = Math.max(2, Math.round(len / (L * .5)));
    for (let i = 0; i < n; i++) {
      const s = (i + .7) / (n + .5), q = at(P, s), side = i % 2 ? 1 : -1;
      const size = L * (.62 + .38 * Math.sin(Math.PI * (.2 + .7 * s))) * (.85 + .3 * R());
      const tilt = .72 + .28 * R();   // seen at an angle: the blade is narrower
      out.leaves.push({x: q.x, y: q.y, a: q.a + side * (.62 + .4 * R()) + (o.down ? .25 * side * Math.cos(q.a) : 0), L: size, W: size * .3 * tilt, tw: side * R(), r: R()});
    }
    const q = P[P.length - 1];
    out.leaves.push({x: q.x, y: q.y, a: q.a + (R() - .5) * .3, L: L * .78, W: L * .78 * .32, tw: R() - .5, r: R()});
  }
  // a branch: a limb tapering from w, sprays off both sides (alternate), now and then a side limb with its own
  function branch(R, out, x, y, a, len, w, o, depth = 0) {
    const P = grow(R, x, y, a, len, o.bend * (R() < .5 ? -1 : 1), o.down);
    out.twigs.push({P, w0: w, w1: w * .35});
    const n = Math.max(3, Math.round(len / o.gap));
    for (let i = 1; i <= n; i++) {
      const s = i / (n + .4), q = at(P, s), side = i % 2 ? 1 : -1, ang = q.a + side * (.55 + .45 * R());
      if (depth === 0 && i % 3 === 2 && len > 200) branch(R, out, q.x, q.y, ang, len * (.42 + .2 * R()) * (1 - s * .5), w * .55, o, 1);
      else spray(R, out, q.x, q.y, ang, o.spray * (.7 + .5 * R()) * (1 - s * .35), o.leaf, o);
    }
    const q = P[P.length - 1];
    spray(R, out, q.x, q.y, q.a, o.spray * .8, o.leaf * .9, o);
  }

  // 3 box passes on the alpha channel (about a Gaussian of sigma r): the penumbra
  function blur(id, w, h, r) {
    if (r < .5) return;
    r = Math.round(r);
    const A = new Float32Array(w * h), T = new Float32Array(w * h), d = id.data;
    for (let i = 0; i < w * h; i++) A[i] = d[i * 4 + 3];
    const pass = (src, dst, n, m, step, line) => {   // along n items, m lines
      const k = 1 / (2 * r + 1);
      for (let j = 0; j < m; j++) {
        const o = j * line; let acc = 0;
        for (let i = -r; i <= r; i++) acc += src[o + Math.min(n - 1, Math.max(0, i)) * step];
        for (let i = 0; i < n; i++) {
          dst[o + i * step] = acc * k;
          acc += src[o + Math.min(n - 1, i + r + 1) * step] - src[o + Math.max(0, i - r) * step];
        }
      }
    };
    for (let p = 0; p < 3; p++) { pass(A, T, w, h, 1, w); pass(T, A, h, w, w, 1); }
    for (let i = 0; i < w * h; i++) { d[i * 4] = d[i * 4 + 1] = d[i * 4 + 2] = 0; d[i * 4 + 3] = A[i]; }
  }
  // one layer: draw in scene points, blur, hand back a blob URL (decoded once, shared by every phone)
  function layer(draw, soft) {
    const w = Math.round(RW * PX), h = Math.round(RH * PX), cv = document.createElement('canvas'); cv.width = w; cv.height = h;
    const c = cv.getContext('2d');
    c.setTransform(PX, 0, 0, PX, -OX * PX, -OY * PX); c.fillStyle = c.strokeStyle = '#000';
    draw(c);
    c.setTransform(1, 0, 0, 1, 0, 0);
    const id = c.getImageData(0, 0, w, h); blur(id, w, h, soft * PX); c.putImageData(id, 0, 0);
    return new Promise(res => cv.toBlob(b => res(URL.createObjectURL(b)), 'image/png'));
  }
  const paint = (c, S, pick) => { for (const t of S.twigs) if (pick(t, 1)) stroke(c, t.P, t.w0, t.w1); for (const l of S.leaves) if (pick(l, 0)) leaf(c, l.x, l.y, l.a, l.L, l.W, l.tw); };

  // ---- the two readings ----
  const FIRST = .15;   // the share of leaves the bare stop already has (rank below it): the rest come in with fullness
  const KINDS = {
    // B: one branch from the upper left, beyond the window, diagonally across the wall; a second, farther one
    duvar: {
      pivots: {near: [-40, -30], far: [440, -70]},
      make() {
        const R = rng(7), near = {twigs: [], leaves: []}, far = {twigs: [], leaves: []};
        const o = {bend: .0005, down: .0003, gap: 50, spray: 130, leaf: 60, tw: 2.4};
        branch(R, near, -40, 10, .66, 640, 9, o);
        branch(R, near, 40, -70, 1.15, 380, 5, Object.assign({}, o, {spray: 100, leaf: 50}));
        const R2 = rng(19), of = {bend: .0005, down: .0003, gap: 56, spray: 150, leaf: 66, tw: 3};
        branch(R2, far, 440, -70, 2.25, 680, 12, of);
        return {
          near: [c => paint(c, near, (x, tw) => tw || x.r < FIRST), 1.1],
          leaves: [c => paint(c, near, (x, tw) => !tw && x.r >= FIRST), 1.5],
          far: [c => paint(c, far, () => true), 6],
          // the window: two by two panes, thin bars; the stop's transform throws it on the wall
          sun: [c => { const x0 = 75, y0 = 257, pw = 117, ph = 160, bar = 7;
            for (let j = 0; j < 2; j++) for (let i = 0; i < 2; i++) c.fillRect(x0 + i * (pw + bar), y0 + j * (ph + bar), pw, ph); }, 6]
        };
      }
    },
    // A: seen from above: three low branches spread flat (leaves face the sky, so their shadows are whole), and a
    // canopy far above whose shadow is soft and broken
    zemin: {
      pivots: {near: [195, 380], far: [195, 420]},
      make() {
        const R = rng(3), near = {twigs: [], leaves: []}, far = {twigs: [], leaves: []};
        const o = {bend: .0007, down: 0, gap: 42, spray: 100, leaf: 42, tw: 2};
        branch(R, near, -50, 120, .25, 420, 6, o);
        branch(R, near, 450, 40, 2.6, 360, 5, o);
        branch(R, near, 420, 700, 3.6, 380, 6, o);
        branch(R, near, -40, 560, -.35, 300, 5, o);
        const R2 = rng(11), of = {bend: .0007, down: 0, gap: 30, spray: 90, leaf: 44, tw: 3};
        for (let k = 0; k < 12; k++) branch(R2, far, -40 + (k % 3) * 160 + R2() * 80, -90 + Math.floor(k / 3) * 250 + R2() * 90, R2() * 6.3, 220 + R2() * 140, 6, of);
        return {
          near: [c => paint(c, near, (x, tw) => tw || x.r < FIRST), 1.3],
          leaves: [c => paint(c, near, (x, tw) => !tw && x.r >= FIRST), 1.7],
          far: [c => paint(c, far, () => true), 7],
          // open sky: the whole floor, a little less toward the bottom
          sun: [c => { const g = c.createLinearGradient(0, -60, 0, 900); g.addColorStop(0, 'rgba(0,0,0,1)'); g.addColorStop(.6, 'rgba(0,0,0,.92)'); g.addColorStop(1, 'rgba(0,0,0,.6)'); c.fillStyle = g; c.fillRect(OX, OY, RW, RH); }, 0]
        };
      }
    }
  };
  const cache = {};
  function build(kind) {
    if (cache[kind]) return cache[kind];
    const K = KINDS[kind], L = K.make(), names = Object.keys(L);
    return (cache[kind] = Promise.all(names.map(n => layer(L[n][0], L[n][1]))).then(urls => ({kind, pivots: K.pivots, url: Object.fromEntries(names.map((n, i) => [n, urls[i]]))})));
  }
  return {PX, RW, RH, OX, OY, KINDS, build};
})();
