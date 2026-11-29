/* Offload İskelet: skin "Kil" (core pass 5). The one version, built from the owner's picks.
   Feeling: a warm plum room at the bottom of calm water; light moves softly over a clay floor and shows its
   grain only where it falls. Things are small clay pieces you can hold: warm, matte, quiet, readable.
   Picks (decision log §34–§37): palette "Erik ve kayısı"; marks = the refined Yıldız family, the shape is
   the thing's area and the area's name is written beside it; today's share closed = the cream tick bead;
   the calendar leaf wherever a thing has a deadline; the sea-floor light ("Dip ışığı", swell and speed 1.12,
   scale 0.95) on "Işıkla beliren kil"; Kil's apricot clay bot; the old Kil's buttons; no edge glow anywhere;
   two type sizes on rows (16 and 13.5). Stage highlight for now: "Aydınlık zemin" (one token set, swappable).
   The old Kil look is kept in themes/kil_old.js, out of the build. */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  /* ---------- palette: Erik ve kayısı ---------- */
  const PA = {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', ink: '#1b151d', surface: '#2e2531', fg: '#f7eee4', fg2: '#ddd0d4', fg3: '#ad9fae', fg4: '#857889', on: '#2d2030',
    light: '#ffbf9e', glow: '#b58ad6', c: {lilac: '#c8acef', apricot: '#f4b08e', butter: '#efd28d', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3'}};
  const SLAB = (k = 12) => `linear-gradient(180deg,rgba(255,240,228,.034),rgba(255,240,228,0) 60%),color-mix(in oklab,${PA.surface} ${100 - k}%,var(--o-c,${PA.surface}))`;
  const LIFT = 'inset 0 1px 0 rgba(255,240,228,.065),0 1px 1px rgba(8,4,14,.45),0 10px 18px -12px rgba(8,4,14,.8)';
  const WELL = 'inset 0 1.5px 2.5px rgba(8,4,14,.6),0 1px 0 rgba(255,240,228,.06)';
  const CREAM = `linear-gradient(180deg,rgba(255,253,248,.5) 0%,rgba(255,253,248,0) 34%,rgba(90,60,70,0) 66%,rgba(90,60,70,.13) 100%),radial-gradient(120% 140% at 15% 0%,#f8efe3,#efe4d5 60%,#e0d3c3)`;
  const FONT = 'ui-rounded, "SF Pro Rounded", -apple-system, Inter, system-ui, sans-serif';

  const tokens = {
    ink: PA.ink, fg: PA.fg, 'fg-2': PA.fg2, 'fg-3': PA.fg3, 'fg-4': PA.fg4,
    surface: PA.surface, 'surface-2': '#2a2130', 'surface-3': '#3a3040', line: 'rgba(255,240,228,.08)', 'line-2': 'rgba(255,240,228,.15)',
    scrim: 'rgba(15,10,17,.42)', accent: PA.c.apricot, 'stage-veil': 'rgba(15,10,17,.34)',
    'tag-lilac': PA.c.lilac, 'tag-apricot': PA.c.apricot, 'tag-butter': PA.c.butter, 'tag-sky': PA.c.sky, 'tag-rose': PA.c.rose, 'tag-sand': PA.c.sand,
    'tag-peach': PA.c.apricot, 'tag-sage': '#bcc79f',
    'font-ui': FONT, 'font-display': FONT, 'font-lyric': FONT,
    // two type sizes on rows: 16 and 13.5
    'fs-micro': '11.5px', 'fs-small': '13.5px', 'fs-body': '16px', 'fs-title': '17px', 'fs-lead': '20px', 'fs-display': '31px', 'fs-lyric': '30px', 'fs-lyric-old': '20px',
    'fw-body': '500', 'fw-strong': '620', 'fw-display': '700', 'track-display': '-.022em',
    u: '4px', gutter: '16px', 'r-thing': '18px', 'r-work': '20px', 'r-pop': '26px', 'r-menu': '22px', 'r-join': '5px',
    blur: '16px', 'depth-1': LIFT, 'depth-2': '0 1px 1px rgba(8,4,14,.5),0 30px 60px -20px rgba(8,4,14,.85)', 'depth-3': '0 10px 22px -10px rgba(8,4,14,.7)',
    'd-quick': '240ms', 'd-pop': '340ms', 'd-stack': '400ms', 'd-travel': '640ms', 'd-word': '240ms', 'd-think': '1500ms',
    'e-move': 'cubic-bezier(.3,.75,.2,1)', 'e-enter': 'cubic-bezier(.2,.8,.2,1)', 'e-exit': 'cubic-bezier(.5,0,.75,.3)', 'e-spring': 'cubic-bezier(.3,1.35,.5,1)',
    'bot-size': '56px', grain: '0'
  };

  /* ---------- marks: the refined Yıldız family (material2, family b, share b) ---------- */
  const f2 = n => Math.round(n * 100) / 100;
  const circ = (cx, cy, r) => `M${f2(cx - r)} ${f2(cy)}a${r} ${r} 0 1 0 ${f2(2 * r)} 0a${r} ${r} 0 1 0 ${f2(-2 * r)} 0Z`;
  function roundPoly(pts, rs) {
    let d = ''; const n = pts.length;
    for (let i = 0; i < n; i++) {
      const p = pts[i], a = pts[(i + n - 1) % n], b = pts[(i + 1) % n], r = Array.isArray(rs) ? rs[i % rs.length] : rs;
      const la = Math.hypot(a[0] - p[0], a[1] - p[1]), lb = Math.hypot(b[0] - p[0], b[1] - p[1]), ra = Math.min(r, la / 2), rb = Math.min(r, lb / 2);
      const p1 = [p[0] + (a[0] - p[0]) * ra / la, p[1] + (a[1] - p[1]) * ra / la], p2 = [p[0] + (b[0] - p[0]) * rb / lb, p[1] + (b[1] - p[1]) * rb / lb];
      d += (i ? 'L' : 'M') + f2(p1[0]) + ' ' + f2(p1[1]) + 'Q' + f2(p[0]) + ' ' + f2(p[1]) + ' ' + f2(p2[0]) + ' ' + f2(p2[1]);
    }
    return d + 'Z';
  }
  function star(cx, cy, R, r, n) { const pts = []; for (let i = 0; i < n * 2; i++) { const a = -Math.PI / 2 + i * Math.PI / n, rr = i % 2 ? r : R; pts.push([cx + Math.cos(a) * rr, cy + Math.sin(a) * rr]); } return roundPoly(pts, [2.3, 1.2]); }
  function crescent() {
    const A = [11.2, 12.6, 9.6], B = [16.2, 8.4, 7.9], dx = B[0] - A[0], dy = B[1] - A[1], d = Math.hypot(dx, dy);
    const a = (A[2] * A[2] - B[2] * B[2] + d * d) / (2 * d), h = Math.sqrt(A[2] * A[2] - a * a), mx = A[0] + a * dx / d, my = A[1] + a * dy / d;
    const P1 = [mx + h * dy / d, my - h * dx / d], P2 = [mx - h * dy / d, my + h * dx / d];
    return `M${f2(P1[0])} ${f2(P1[1])}A${A[2]} ${A[2]} 0 1 0 ${f2(P2[0])} ${f2(P2[1])}A${B[2]} ${B[2]} 0 0 1 ${f2(P1[0])} ${f2(P1[1])}Z`;
  }
  // one shape per area (slot): Okul a star, İş a drop, Resmi işler a crescent, Ev a flower, Sosyal a leaf, Kendim a cloud
  const SHAPE = {
    lilac: star(12, 12.8, 11.2, 5.4, 5),
    sky: 'M12 2.4C13.7 5.3 19.6 10.6 19.6 15.1A7.6 7.6 0 0 1 4.4 15.1C4.4 10.6 10.3 5.3 12 2.4Z',
    butter: crescent(),
    rose: [0, 1, 2, 3, 4].map(k => { const a = -Math.PI / 2 + k * 2 * Math.PI / 5; return circ(12 + Math.cos(a) * 5.4, 12.4 + Math.sin(a) * 5.4, 4.8); }).join('') + circ(12, 12.4, 4.4),
    apricot: 'M4.6 19.4C3.4 11.4 8.4 4.6 19.2 4.2Q20 4.2 20 5C20.2 15.4 13.6 20.6 5.6 20.2Q4.7 20.2 4.6 19.4Z',
    sand: circ(7.6, 14.6, 4.6) + circ(12.4, 10.8, 5.9) + circ(17.1, 14.1, 4.5) + circ(10.6, 16.4, 4.2) + circ(14.8, 16.5, 4.1)
  };
  SHAPE.peach = SHAPE.apricot; SHAPE.sage = SHAPE.lilac;
  const CHECK_D = 'M8.1 12.5l2.7 2.7 5.1-5.6';
  // the gradients the marks share, defined once in the document
  if (!document.getElementById('kil-mk-defs')) {
    const d = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    d.id = 'kil-mk-defs'; d.setAttribute('width', '0'); d.setAttribute('height', '0'); d.setAttribute('aria-hidden', 'true'); d.style.cssText = 'position:absolute;width:0;height:0;overflow:hidden';
    d.innerHTML = '<defs><radialGradient id="mk-hi" cx=".34" cy=".24" r=".62"><stop offset="0" stop-color="#fffaf2" stop-opacity=".62"/><stop offset=".58" stop-color="#fffaf2" stop-opacity="0"/></radialGradient>'
      + '<radialGradient id="mk-lo" cx=".7" cy=".96" r=".78"><stop offset="0" stop-color="#3a1a36" stop-opacity=".42"/><stop offset=".7" stop-color="#3a1a36" stop-opacity="0"/></radialGradient>'
      + '<linearGradient id="mk-rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffaf2" stop-opacity=".55"/><stop offset=".5" stop-color="#fffaf2" stop-opacity="0"/><stop offset="1" stop-color="#3a1a36" stop-opacity=".35"/></linearGradient>'
      + '<linearGradient id="mk-press" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#08040e" stop-opacity=".62"/><stop offset=".48" stop-color="#08040e" stop-opacity="0"/><stop offset=".86" stop-color="#fff0e4" stop-opacity="0"/><stop offset="1" stop-color="#fff0e4" stop-opacity=".16"/></linearGradient></defs>';
    (document.body || document.documentElement).appendChild(d);
  }
  function mark(slot, state) {
    const d = SHAPE[slot] || SHAPE.sand, c = `var(--o-tag-${slot})`;
    const raised = `<path d="${d}" style="fill:${c}"/><path d="${d}" fill="url(#mk-lo)"/><path d="${d}" fill="url(#mk-hi)"/><path d="${d}" fill="none" stroke="url(#mk-rim)" stroke-width=".9"/>`;
    let body, cls = 'kil-mk-r';
    if (state === 'open') body = raised;
    else if (state === 'done') { body = `<path d="${d}" style="fill:color-mix(in oklab,${c} 40%,var(--o-ink))"/><path d="${d}" fill="url(#mk-press)"/><path d="${CHECK_D}" fill="none" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" style="stroke:color-mix(in oklab,${c} 62%,#fff)"/>`; cls = ''; }
    // waiting (pass 8, message 27): the same filled mark at the same optical size, only quieter: its colour
    // drawn toward the plate, a softer light, no lift; never an outline (an outline read odd and too big)
    else if (state === 'undated') { body = `<path d="${d}" style="fill:color-mix(in oklab,color-mix(in oklab,${c} 58%,var(--o-fg-3)) 62%,${PA.surface})"/><path d="${d}" fill="url(#mk-lo)" opacity=".7"/><path d="${d}" fill="url(#mk-hi)" opacity=".45"/>`; cls = 'kil-mk-q'; }
    else if (state === 'dropped') { body = '<rect x="6" y="11.2" width="12" height="3.4" rx="1.7" style="fill:rgba(8,4,14,.55)"/><rect x="6.5" y="14.4" width="11" height="1" rx=".5" style="fill:rgba(255,240,228,.09)"/>'; cls = ''; }
    else body = `<g transform="translate(12 12) scale(.88) translate(-12 -12) translate(-1 -1)">${raised}</g><circle cx="18.6" cy="18.4" r="5" fill="#f4ead9" stroke="rgba(8,4,14,.35)" stroke-width=".6"/><circle cx="18.6" cy="18.4" r="5" fill="url(#mk-hi)"/><path d="M16.4 18.5l1.5 1.5 2.9-3.1" fill="none" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" style="stroke:${PA.on}"/>`;
    return `<svg class="kil-mk ${cls}" width="25" height="25" viewBox="0 0 24 24" aria-hidden="true">${body}</svg>`;
  }

  /* ---------- the light: "Dip ışığı" on "Işıkla beliren kil" (light2: two passes) ---------- */
  const HEAD = `
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
const float W = 390., TAU = 6.2831853;
uniform vec2 uRes, uOrig, uSpan;
#define H (uSpan.y)
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6. - 15.) + 10.);
  float a = hash(i), b = hash(i + vec2(1, 0)), c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1)); return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
vec2 ptOf(vec2 frag) { vec2 uv = frag / uRes; return uOrig + vec2(uv.x, 1. - uv.y) * uSpan; }
`;
  const LIGHT = HEAD + `
uniform float uT, uSw, uSc, uListen, uThink;
uniform vec3 uSet;
void wv(vec2 p, float t, float ang, float lam, float m, float ph, inout vec2 g, inout vec3 j) {
  vec2 d = vec2(cos(ang), sin(ang)); float k = TAU / lam, w = sqrt(k) * 2.1;
  float a = k * dot(d, p) - w * t + ph, s = sin(a), c = cos(a); g += (m / k) * c * d; j += m * s * vec3(d.x * d.x, d.x * d.y, d.y * d.y); }
void swell(vec2 p, float t, float sc, float m, float beat, inout vec2 g, inout vec3 j) {
  wv(p, t, .35, 310. * sc, m * .34, 0., g, j); wv(p, t, 2.04, 240. * sc, m * .28, 1.7, g, j);
  wv(p, t, 4.36, 410. * sc, m * .22, 4.1, g, j); wv(p, t, 1.13, 175. * sc, m * .16, 2.6, g, j);
  if (beat > 0.) wv(p, t, .43, 283. * sc, m * beat, .9, g, j); }
float det1(vec3 j) { return (1. - j.x) * (1. - j.z) - j.y * j.y; }
vec2 caus2(vec2 p, float t, float sc, float m, float beat) {
  vec2 g = vec2(0.); vec3 j = vec3(0.); swell(p, t, sc, m, beat, g, j);
  vec2 g0 = g, gw = vec2(0.), gc = vec2(0.); vec3 jw = vec3(0.), jc = vec3(0.);
  swell(p - g0, t, sc, m, beat, gw, jw); swell(p - g0 * .9, t, sc * 1.03, m * .9, beat, gc, jc);
  return vec2(1. / max(det1(jw), .15), 1. / max(det1(jc), .15)); }
float local(vec2 p) {   // a thing settling: the light gathers briefly where it happened, then calms (no ring)
  if (uSet.z < 0.) return 1.;
  float age = uSet.z, env = smoothstep(0., .9, age) * exp(-max(age - .9, 0.) / 1.3);
  vec2 d = (p - uSet.xy) / (150. + age * 22.); return 1. + .9 * env * exp(-dot(d, d)); }
void main() {
  vec2 p = ptOf(gl_FragCoord.xy); float ty = p.y / H;
  float sw = uSw * (1. + .3 * uListen) * (1. - .5 * uThink) * local(p), mask = mix(.15, 1., exp(-ty / .2));
  float m = min(.44 * sw, .9), r = 9. + 16. * smoothstep(.1, .6, ty);
  vec2 o = vec2(r, r * .4), o2 = vec2(-o.y, o.x);
  vec2 I = .25 * (caus2(p + o, uT, uSc, m, .2) + caus2(p - o, uT, uSc, m, .2) + caus2(p + o2, uT, uSc, m, .2) + caus2(p - o2, uT, uSc, m, .2));
  vec2 L = vec2(.9 * (I.x - 1.), .45 * (I.y - 1.)) * mask * (1. + .12 * uListen);
  // thinking: the waves settle and the light gathers into one broad pool (a Gaussian: no edge to trace)
  vec2 dd = (p - vec2(205., 175.)) / vec2(200., 150.);
  L = L * (1. - .55 * uThink) + vec2(.2, .06) * uThink * exp(-dot(dd, dd));
  float n1 = vnoise(p / 480. + vec2(uT * .004, 2.7));
  gl_FragColor = vec4(clamp(L * .4 + .35, 0., 1.), .5, n1);
}`;
  const COMPOSITE = HEAD + `
uniform sampler2D uL, uTile;
uniform float uT, uMat, uWarm;
uniform vec3 cTop, cMid, cDeep, cLight0, cGlow;
void main() {
  // light warmth (owner's slider): from the current light toward a warmer apricot, never toward plum
  vec3 cLight = mix(cLight0, vec3(1., .78, .56), uWarm * .45);
  vec2 p = ptOf(gl_FragCoord.xy), uv = gl_FragCoord.xy / uRes; float ty = p.y / H;
  vec4 l = texture2D(uL, uv); vec2 L = (l.rg - .35) / .4; float n1 = l.a;
  vec4 T = texture2D(uTile, gl_FragCoord.xy / 512.);
  vec3 b = mix(cTop, mix(cMid, cTop, .35), smoothstep(0., .3, ty)); b = mix(b, cMid, smoothstep(.3, .6, ty)); b = mix(b, cDeep, smoothstep(.6, 1., ty));
  vec2 s1 = (p - vec2(270., -40.)) / vec2(330., 250.), s2 = (p - vec2(40., 240.)) / vec2(280., 230.);
  b += cLight * .13 * exp(-dot(s1, s1)) + cGlow * .07 * exp(-dot(s2, s2));
  // the floor (Zemin, light2): 1 flat clay, its even tooth everywhere with a trace more where the light
  // falls (so nothing looks bare in the dark); 2 sea sand; 5 velvet
  vec3 Lc = cLight * L.x + cGlow * L.y; float la = clamp(L.x * 1.6, 0., 1.), tooth = T.r - .5, grain = T.g - .5;
  vec3 col;
  if (uMat < 1.5) { col = b + Lc * (1. - b * .6); col *= 1. + tooth * (.14 + .07 * la); }
  else if (uMat < 2.5) { col = b + Lc * (1. - b * .6); col *= 1. + grain * (.16 + .3 * la);
    vec3 sc = mix(vec3(1., .82, .64), vec3(.8, .72, 1.), step(.5, T.a)); col += sc * T.b * (.05 + .65 * la) * (1. - smoothstep(.1, .7, ty) * .85); }
  else { vec3 bd = b * .9; col = bd + Lc * (1. - bd * .6) + cLight * pow(la, 1.6) * .3; col *= 1. + grain * (.1 + .4 * la); }
  float e = smoothstep(.26, 1., ty); col = mix(col, cDeep, .62 * e * e * (3. - 2. * e));
  col += (hash(gl_FragCoord.xy) - .5) / 255.;
  gl_FragColor = vec4(max(col, 0.), 1.);
}`;
  // the material tile (light2): r = clay tooth relief at device pixels; made once, when the skin is first shown
  let TILE = null;
  function makeTile() {
    const P = 256, rnd = new Float32Array(P * P); let s = 11;
    const rand = () => (s = (s * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < rnd.length; i++) rnd[i] = rand();
    const sm = t => t * t * (3 - 2 * t);
    const vn = (x, y, m) => { const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, w = q => ((q % m) + m) % m;
      const a = rnd[w(yi) * P + w(xi)], b = rnd[w(yi) * P + w(xi + 1)], c = rnd[w(yi + 1) * P + w(xi)], d = rnd[w(yi + 1) * P + w(xi + 1)];
      const u = sm(xf), v = sm(yf); return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v; };
    const N = 512, Hh = new Float32Array(N * N), out = new Uint8Array(N * N * 4);
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const u = x / N, v = y / N, w = vn(u * 16, v * 16, 16);
      Hh[y * N + x] = vn(u * 256, v * 256, 256) * .5 + vn(u * 128 + w * 1.5, v * 128, 128) * .35 + vn(u * 64 + w * 2, v * 64, 64) * .15; }
    const L = [.48, -.58, .66], wn = new Float32Array(N * N);
    for (let i = 0; i < wn.length; i++) wn[i] = rand();
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const i = y * N + x, xm = (x + N - 1) % N, xp = (x + 1) % N, ym = (y + N - 1) % N, yp = (y + 1) % N;
      const dx = (Hh[y * N + xp] - Hh[y * N + xm]) * 3.2, dy = (Hh[yp * N + x] - Hh[ym * N + x]) * 3.2;
      const d = (-dx * L[0] - dy * L[1] + L[2]) / Math.hypot(dx, dy, 1);
      out[i * 4] = Math.max(0, Math.min(255, 128 + (d - L[2]) * 230 + (wn[i] - .5) * 26));
      // g: fine grain (sand, velvet), one or two pixels, never a pattern
      const g = (4 * wn[i] + 2 * (wn[y * N + xm] + wn[y * N + xp] + wn[ym * N + x] + wn[yp * N + x]) + wn[ym * N + xm] + wn[ym * N + xp] + wn[yp * N + xm] + wn[yp * N + xp]) / 16;
      out[i * 4 + 1] = Math.max(0, Math.min(255, 128 + (g - .5) * 560));
    }
    // b, a: sparse soft specks for the sand, warm or cool
    const spk = new Float32Array(N * N), hue = new Uint8Array(N * N), count = Math.round(N * N * .004);
    for (let k = 0; k < count; k++) {
      const cx = rand() * N, cy = rand() * N, r = .55 + rand() * .7, br = .35 + rand() * .65, hu = rand() < .5 ? 0 : 255;
      for (let yy = Math.floor(cy - 3); yy <= cy + 3; yy++) for (let xx = Math.floor(cx - 3); xx <= cx + 3; xx++) {
        const v = br * Math.exp(-((xx + .5 - cx) ** 2 + (yy + .5 - cy) ** 2) / (r * r)); if (v < .02) continue;
        const j = ((yy + N) % N) * N + ((xx + N) % N); if (v > spk[j]) { spk[j] = v; hue[j] = hu; }
      }
    }
    for (let i = 0; i < N * N; i++) { out[i * 4 + 2] = Math.min(255, spk[i] * 255); out[i * 4 + 3] = hue[i]; }
    return out;
  }
  const hex3 = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
  const COL = {cTop: hex3(PA.top), cMid: hex3(PA.mid), cDeep: hex3(PA.deep), cLight: hex3(PA.light), cGlow: hex3(PA.glow)};
  const COMP = {cTop: COL.cTop, cMid: COL.cMid, cDeep: COL.cDeep, cLight0: COL.cLight, cGlow: COL.cGlow};
  const ZEMIN = {kil: 1, kum: 2, kadife: 5};
  const passes = {
    light: LIGHT, composite: COMPOSITE, lightRes: .5, fps: 30,
    get tile() { if (!TILE) TILE = makeTile(); return {data: TILE, n: 512}; },
    // tuned: swell 1.12, speed 1.12, scale 0.95; listening lifts the swell a little; thinking nearly stops it
    // skin options (prototype, from the tool strip): zemin kil | kum | kadife, warm 0..1
    uniforms(st, u) {
      const o = (u && u.skin) || {};
      return {light: {uT: st.time * 1.12 + 14, uSw: 1.12, uSc: .95, uListen: st.listen, uThink: st.think, uSet: st.settle},
        composite: Object.assign({uT: st.time, uMat: ZEMIN[o.zemin] || 1, uWarm: Math.max(0, Math.min(1, +o.warm || 0))}, COMP)};
    }
  };
  // the 2D fallback (light study): soft pools on the plum depth, darkening downward; no lines
  const rgb = (c, a) => `rgba(${c.map(x => Math.round(x * 255)).join(',')},${a})`;
  function paint2d(g, u) {
    const W = u.w, Hh = u.h, t = u.time * .045 * 1.12, C = {top: COL.cTop, mid: COL.cMid, deep: COL.cDeep, light: COL.cLight, glow: COL.cGlow};
    const gr = g.createLinearGradient(0, 0, 0, Hh);
    gr.addColorStop(0, rgb(C.top, 1)); gr.addColorStop(.3, rgb(C.mid.map((v, i) => v + (C.top[i] - v) * .35), 1)); gr.addColorStop(.6, rgb(C.mid, 1)); gr.addColorStop(1, rgb(C.deep, 1));
    g.fillStyle = gr; g.fillRect(0, 0, W, Hh);
    g.globalCompositeOperation = 'lighter';
    const sw = 1.12 * (1 + .3 * (u.listen || 0)) * (1 - .5 * (u.think || 0));
    [[.3, .08, .7, 1.1, 0], [.75, .14, .55, .8, 1], [.5, .26, .6, 1.4, 0], [.15, .3, .5, .9, 1], [.85, .03, .45, 1.2, 0]].forEach(([x, y, r, sp, cool], i) => {
      const cx = W * (x + .12 * Math.sin(t * sp + i * 2.1)), cy = Hh * (y + .04 * Math.cos(t * sp * .8 + i)), R = W * r * .95;
      const a = (.1 + .05 * Math.sin(t * sp * 1.3 + i * 4)) * Math.min(sw, 2) * (1 - y * 1.6);
      const pg = g.createRadialGradient(cx, cy, 0, cx, cy, R); pg.addColorStop(0, rgb(cool ? C.glow : C.light, a)); pg.addColorStop(1, rgb(C.light, 0));
      g.fillStyle = pg; g.fillRect(0, 0, W, Hh);
    });
    g.globalCompositeOperation = 'source-over';
    const dk = g.createLinearGradient(0, Hh * .26, 0, Hh);
    for (let i = 0; i <= 10; i++) { const q = i / 10, e = q * q * (3 - 2 * q); dk.addColorStop(q, rgb(C.deep, .62 * e)); }
    g.fillStyle = dk; g.fillRect(0, Hh * .26, W, Hh * .74);
  }

  /* ---------- the stage highlight, swappable by one token set: A "Aydınlık zemin" ---------- */
  try { CSS.registerProperty({name: '--kil-p', syntax: '<number>', inherits: false, initialValue: '0'}); } catch (e) { /* already there or unsupported: it then appears at once */ }
  const HL = `
&{--kil-hl-ground:color-mix(in oklab,color-mix(in oklab,var(--o-c,${PA.c.apricot}) 72%,var(--o-fg)) 40%,#2a1f2c);--kil-hl-word:#fffaf4;--kil-hl-dim:var(--o-fg-3)}
.o-lyric-line.is-current{color:var(--kil-hl-dim)}
.o-lyric-line .o-block{--o-hl-c:transparent;background:
    radial-gradient(closest-side,var(--kil-hl-ground) 94%,transparent) left calc(100% * var(--kil-p)) top 0 / calc(.72em * var(--kil-p)) 100% no-repeat,
    linear-gradient(var(--kil-hl-ground),var(--kil-hl-ground)) left .36em top 0 / calc((100% - .72em) * var(--kil-p)) 100% no-repeat,
    radial-gradient(closest-side,var(--kil-hl-ground) 94%,transparent) left 0 top 0 / calc(.72em * var(--kil-p)) 100% no-repeat;
  -webkit-box-decoration-break:clone;box-decoration-break:clone;border-radius:.36em;padding:0 .16em;margin:0 .04em;--kil-p:0;
  transition:--kil-p .7s cubic-bezier(.3,.75,.2,1)}
.o-lyric-line .o-block.is-caught{--kil-p:1}
.o-lyric-line .o-block.is-caught .o-word,.o-lyric-line:not(.is-current) .o-block.is-caught .o-word{color:var(--kil-hl-word);text-shadow:0 1px 2px rgba(20,10,24,.35)}
.o-ex-said .o-block{--kil-p:1;transition:none}
.o-ex-said .o-block.is-caught .o-word{color:var(--o-fg)}
`;

  const css = `
&{background:${PA.deep};color:var(--o-fg);letter-spacing:-.003em;--o-work-today:${PA.c.apricot};--kil-on:${PA.on}}
.o-sentence{font-weight:700}
.o-date{font-size:13.5px;letter-spacing:.04em}
.o-sub{font-size:16px}
.o-label{color:var(--o-fg-3);letter-spacing:.09em}
/* plates: matte clay, faintly tinted by the thing's area; front things lighter, backs darker. No edge glow. */
.o-thing:not(.is-quiet),.o-stack{background:radial-gradient(90px 70px at 26px 50%,color-mix(in oklab,var(--o-c,${PA.surface}) 13%,transparent),transparent),${SLAB()};box-shadow:${LIFT};border-radius:18px}
.o-thing.is-quiet{background:transparent;box-shadow:inset 0 0 0 1.25px rgba(255,240,228,.11)}
.o-thing.is-quiet .o-thing-title{color:var(--o-fg-2)}
.o-done,.o-dropped{min-height:48px;background:rgba(8,4,14,.17);box-shadow:inset 0 1.5px 3px rgba(8,4,14,.4),inset 0 -1px 0 rgba(255,240,228,.035);border-radius:16px;color:var(--o-fg-3)}
.o-done-title{font-weight:560}
.o-thing-title{font-weight:620}
.o-mark .kil-mk,.o-mark-dot.is-drawn{display:block}
.kil-mk{display:block;overflow:visible}
.kil-mk-r{filter:drop-shadow(0 1px 1px rgba(8,4,14,.55)) drop-shadow(0 3px 3px rgba(8,4,14,.3))}
.kil-mk-q{filter:drop-shadow(0 1px 1px rgba(8,4,14,.35))}
.o-mark:active .o-mark-dot{transform:scale(1.08,.84) translateY(1px);transition:transform 110ms ease}
.o-area{color:color-mix(in oklab,var(--o-c) 75%,var(--o-fg));font-weight:650}
/* the calendar leaf */
.o-leaf{width:36px;height:40px;border-radius:9px;color:var(--kil-on);
  background:radial-gradient(120% 90% at 30% 10%,rgba(255,253,248,.55),rgba(255,253,248,0) 50%),linear-gradient(180deg,#f8efe3,#e6d9c8);
  box-shadow:inset 0 -2px 3px rgba(80,50,60,.18),0 1.5px 1.5px rgba(8,4,14,.55),0 5px 8px -3px rgba(8,4,14,.5)}
.o-leaf>b{color:var(--kil-on);background:linear-gradient(180deg,rgba(255,252,246,.4),rgba(255,252,246,0)),var(--o-c)}
.o-due-hr{font-size:13.5px;font-weight:620;color:var(--o-fg-2)}
/* a closed group: the pile "Dengeli üçlü" (one in front, one up-right, one back-left), back layers darker and narrower */
.o-stack:not(.is-open),.o-stack.is-gathering{margin-bottom:11px;box-shadow:0 7px 0 -4px color-mix(in oklab,${PA.surface} 54%,${PA.deep}),0 13px 0 -8px color-mix(in oklab,${PA.surface} 40%,${PA.deep}),${LIFT}}
/* the plates behind take part in the motion (pass 8, message 27): opening, they slide up under the front plate
   as the body grows (they ride its bottom edge); closing, they come back out from under it while the pieces tuck
   in. Same layers in both states, so the shadow list interpolates; no fade, no swap */
.o-stack{transition:box-shadow var(--o-d-stack) var(--o-e-move),margin-bottom var(--o-d-stack) var(--o-e-move)}
.o-stack.is-open:not(.is-gathering){box-shadow:0 0 0 -4px color-mix(in oklab,${PA.surface} 54%,${PA.deep}),0 0 0 -8px color-mix(in oklab,${PA.surface} 40%,${PA.deep}),${LIFT}}
.o-stack{background:linear-gradient(180deg,rgba(255,240,228,.03),rgba(255,240,228,0) 40%),color-mix(in oklab,${PA.surface} 74%,${PA.deep})}
.o-stack-sign{width:48px;height:34px}
.o-stack-sign>.o-pile-0{left:12px;top:13px}
.o-stack-sign>.o-pile-1{left:26px;top:2px;transform:rotate(9deg);filter:brightness(.9) saturate(.97) drop-shadow(0 1px 1.75px rgba(8,4,14,.35))}
.o-stack-sign>.o-pile-2{left:2px;top:4px;transform:rotate(-8deg);filter:brightness(.78) saturate(.94) drop-shadow(0 .75px 1.25px rgba(8,4,14,.25))}
.o-stack-sign>.o-pile-0{filter:drop-shadow(0 1.5px 2.5px rgba(8,4,14,.5))}
.o-stack-sign>.o-pile-0 .kil-mk{width:21px;height:21px}.o-stack-sign>.o-pile-1 .kil-mk{width:18px;height:18px}.o-stack-sign>.o-pile-2 .kil-mk{width:17px;height:17px}
.o-stack-sign .kil-mk-r{filter:none}
.o-stack-sign[data-n="1"]>.o-pile-0{left:12px;top:6px}
.o-stack-sign[data-n="2"]>.o-pile-1{left:24px;top:4px}
.o-stack-name{font-weight:620}
.o-stack-count{font-size:13.5px;color:var(--o-fg-2)}
/* pieces of an open group */
.o-stack.is-open>.o-stack-body .o-thing:not(.is-quiet){border-radius:12px;background:linear-gradient(180deg,rgba(255,240,228,.03),rgba(255,240,228,0) 60%),color-mix(in oklab,${PA.surface} 92%,var(--o-c));box-shadow:0 1px 1px rgba(8,4,14,.4),0 6px 10px -8px rgba(8,4,14,.8)}
.o-stack-inner{gap:4px}
&[data-dense] .o-stack:not(.is-open),&[data-dense] .o-stack.is-gathering{margin-bottom:9px}
/* the work: today's share in front, the whole behind it, narrower and darker; tap grows the week */
.o-work-back{background:linear-gradient(180deg,rgba(255,240,228,.03),rgba(255,240,228,0) 50%),color-mix(in oklab,${PA.surface} 70%,${PA.deep});box-shadow:0 1px 1px rgba(8,4,14,.4)}
.o-work-title{font-weight:620}
.o-wd{background:rgba(8,4,14,.3);box-shadow:inset 0 1px 2px rgba(8,4,14,.5)}
.o-wd.is-done{background:radial-gradient(circle at 30% 0%,rgba(255,250,242,.18),rgba(255,250,242,0) 60%),color-mix(in oklab,var(--o-c) 50%,${PA.surface});box-shadow:0 1px 1.5px rgba(8,4,14,.5)}
.o-wd.is-today{background:radial-gradient(circle at 32% 10%,rgba(255,250,242,.5),rgba(255,250,242,0) 60%),${PA.c.apricot};box-shadow:0 1px 1.5px rgba(8,4,14,.55),inset 0 -1px 1px rgba(50,24,48,.25)}
.o-work.is-open .o-wd:not(.is-done):not(.is-today){background:rgba(8,4,14,.26);box-shadow:inset 0 1.5px 3px rgba(8,4,14,.55)}
.o-pinned.o-work.is-open>.o-thing{border-top-left-radius:8px;border-top-right-radius:8px}
.o-pinned.o-work .o-share{background:radial-gradient(90px 70px at 26px 50%,color-mix(in oklab,var(--o-c) 13%,transparent),transparent),${SLAB()};box-shadow:${LIFT}}
/* the deadline strip */
.o-dl-box{background:linear-gradient(180deg,rgba(255,240,228,.035),rgba(255,240,228,0) 40%),color-mix(in oklab,${PA.surface} 72%,${PA.deep});box-shadow:inset 0 1px 0 rgba(255,240,228,.06),0 1px 1px rgba(8,4,14,.4)}
.o-dl-card{border-radius:16px;background:linear-gradient(180deg,rgba(255,240,228,.06),rgba(255,240,228,0)),color-mix(in oklab,${PA.surface} 80%,var(--o-c));box-shadow:inset 0 1px 0 rgba(255,240,228,.07),0 2px 3px rgba(8,4,14,.45)}
.o-dl-more{background:rgba(8,4,14,.18);box-shadow:${WELL}}
.o-due-row{background:${SLAB()};box-shadow:${LIFT}}
/* the opened thing and the menu: the old Kil's buttons (cream clay parts) */
.o-pop-card{background:linear-gradient(180deg,rgba(255,240,228,.04),rgba(255,240,228,0) 30%),#2a2130;box-shadow:0 1px 1px rgba(8,4,14,.5),0 30px 60px -20px rgba(8,4,14,.85)}
/* pop design A: the card has the row's own ground, so the head is the row; only its depth changes as it lifts
   forward (is-landing = the row's lift) and settles back */
.o-pop-a .o-pop-card{background:radial-gradient(90px 70px at 26px 32px,color-mix(in oklab,var(--o-c,${PA.surface}) 13%,transparent),transparent),${SLAB()};box-shadow:0 1px 1px rgba(8,4,14,.5),0 30px 60px -20px rgba(8,4,14,.85),inset 0 1px 0 rgba(255,240,228,.065);transition:box-shadow var(--o-d-pop) var(--o-e-move)}
.o-pop-a .o-pop-card.is-landing{box-shadow:0 1px 1px rgba(8,4,14,.45),0 10px 18px -12px rgba(8,4,14,.8),inset 0 1px 0 rgba(255,240,228,.065)}
.o-pop-close{background:rgba(8,4,14,.2);box-shadow:${WELL};color:var(--o-fg-3)}
.o-menu{gap:3px;max-width:none;filter:drop-shadow(0 10px 14px rgba(8,4,14,.45))}
.o-menu-part{min-height:54px;padding:0 22px;font-size:17px;font-weight:650;color:var(--kil-on);background:${CREAM};box-shadow:inset 0 -2px 3px rgba(80,50,60,.15),inset 0 1px 0 rgba(255,255,255,.55)}
.o-menu-part.is-chosen{color:var(--kil-on);background:linear-gradient(180deg,rgba(90,60,70,.16),rgba(90,60,70,0) 45%),#ddd0bf;box-shadow:inset 0 2px 4px rgba(80,50,60,.3)}
.o-menu-head{min-height:44px;color:#5b4a58;font-weight:650;background:linear-gradient(180deg,rgba(90,60,70,.14),rgba(90,60,70,0) 50%),#d8cab8;box-shadow:inset 0 2px 3px rgba(80,50,60,.26)}
@media (hover:hover){.o-menu-part:hover:not(:disabled){filter:brightness(1.04)}}
.o-menu-or{color:var(--o-fg-3);padding-left:22px}
.o-ctl{color:var(--o-fg-2);background:radial-gradient(circle at 34% 26%,rgba(255,240,228,.14),rgba(255,240,228,0) 60%),#37303d;box-shadow:inset 0 -2px 3px rgba(8,4,14,.35),inset 0 1px 0 rgba(255,240,228,.08),0 2px 3px rgba(8,4,14,.5),0 8px 12px -6px rgba(8,4,14,.6)}
.o-ctl.is-on{color:var(--kil-on);background:${CREAM}}
.o-ctl-talk.is-on{color:var(--kil-on);background:${CREAM}}
.o-heard-row{background:${SLAB(6)};box-shadow:${LIFT}}
.o-say.is-float{background:#2a2130;box-shadow:0 1px 1px rgba(8,4,14,.5),0 10px 22px -10px rgba(8,4,14,.7)}
.o-shape-line{color:var(--o-fg-2)}
.o-stage::before{background:var(--o-stage-veil)}
` + HL;

  const notes = `Kil, tek sürüm: senin seçtiklerin bir arada.
Erik ve kayısı paleti; işaretler Yıldız ailesinin incelmiş hâli: biçim alanı gösteriyor, alanın adı satırın altında, kendi renginde. Bugünkü pay kapanınca küçük krem tik boncuğu.
Tarihi olan her şeyde takvim yaprağı, yalnız orada. Teslimler üstte, kayan kartlar hâlinde; etikete ya da şeridin sonuna dokununca hepsi takvim gibi öne geliyor.
Arka plan dip ışığı: kil zemin karanlıkta pürüzsüz, ışığın düştüğü yerde dişi çıkıyor. Konuşurken dalga biraz büyüyor, bot düşünürken dalgalar neredeyse duruyor ve ışık geniş tek bir havuzda toplanıyor, bir şey kapanınca ışık oraya kısaca toplanıyor. Kenar parıltısı hiçbir yerde yok.
Sahnede yakalanan sözler için şimdilik "Aydınlık zemin": sözün arkasında açık bir zemin, yakalanan sözler beyaz, gerisi geride.`;

  OLI.theme({id: 'kil', name: 'Kil', tokens, css, notes,
    marks: {render: mark},
    background: {passes, paint2d},
    bot: {params: {design: 'kil'}},
    motion: {springs: {}, character: {lean: .5, squash: .45, arc: .5, wordBlur: 1, stagger: .5}},
    words: {}});
})();
