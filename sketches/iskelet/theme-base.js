/* Offload İskelet — theme "Düz": the quiet default and the reference implementation of the theme API.
   Feeling: a calm desk lamp in a dark room. Neutral graphite, one soft pool of light in the empty top,
   clear type hierarchy, quiet tag colours, soft depth. Nothing decorative; structure reads at a glance. */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  const tokens = {
    // colour: a warm-neutral graphite, never pure grey
    ink: '#111213', fg: '#eeebe5', 'fg-2': 'rgba(238,235,229,.7)', 'fg-3': 'rgba(238,235,229,.47)', 'fg-4': 'rgba(238,235,229,.27)',
    surface: 'rgba(255,252,246,.055)', 'surface-2': '#1b1c1e', 'surface-3': '#292a2d',
    line: 'rgba(255,252,246,.075)', 'line-2': 'rgba(255,252,246,.15)', scrim: 'rgba(9,9,10,.4)', accent: '#f3efe7',
    'tag-sand': '#cfbd9b', 'tag-peach': '#dba68e', 'tag-sage': '#9fbe9b', 'tag-butter': '#d8cb8c', 'tag-sky': '#95b4d8', 'tag-lilac': '#b6a6d6', 'tag-apricot': '#e2aa8e', 'tag-rose': '#dba3ad',
    // type: one family, real weight contrast, a clear scale
    'font-ui': '-apple-system, "SF Pro Text", Inter, system-ui, sans-serif',
    'font-display': '-apple-system, "SF Pro Display", "Inter Display", Inter, system-ui, sans-serif',
    'fs-micro': '11px', 'fs-small': '13px', 'fs-body': '15px', 'fs-title': '17px', 'fs-lead': '20px', 'fs-display': '32px', 'fs-lyric': '29px', 'fs-lyric-old': '20px',
    'fw-body': '450', 'fw-strong': '600', 'fw-display': '700', 'track-display': '-.025em',
    // space, edges, depth
    u: '4px', gutter: '20px', 'r-thing': '14px', 'r-work': '18px', 'r-pop': '26px', 'r-menu': '20px', 'r-join': '4px',
    blur: '16px', 'depth-1': 'inset 0 1px 0 rgba(255,255,255,.035), 0 8px 20px -14px rgba(0,0,0,.7)',
    'depth-2': 'inset 0 1px 0 rgba(255,255,255,.05), 0 30px 70px -20px rgba(0,0,0,.7)', 'depth-3': '0 12px 30px -10px rgba(0,0,0,.55)',
    // motion: unhurried, no bounce except the bot
    'd-quick': '240ms', 'd-pop': '340ms', 'd-stack': '380ms', 'd-travel': '620ms', 'd-word': '240ms', 'd-think': '1500ms',
    'e-move': 'cubic-bezier(.32,.72,.18,1)', 'e-enter': 'cubic-bezier(.2,.8,.2,1)', 'e-exit': 'cubic-bezier(.5,0,.75,.3)', 'e-spring': 'cubic-bezier(.3,1.4,.5,1)',
    'bot-size': '56px',
    // the grain core draws at device pixels over the light: fine and quiet
    grain: '.03', 'grain-tint': '#fffaf0'
  };

  // skins on the stable class names; nested under .oli[data-theme="duz"] by core
  const css = `
.o-sentence{font-weight:700}
.o-date{letter-spacing:.02em}
.o-shape-line{color:var(--o-fg-2)}
/* one surface for every plate; a container is never brighter than what it holds (dictation 13) */
:not(.o-pinned)>.o-thing:not(.is-quiet),.o-stack,.o-pinned{background:linear-gradient(180deg,rgba(255,252,246,.064),rgba(255,252,246,.042))}
.o-stack.is-open>.o-stack-body .o-thing:not(.is-quiet){background:linear-gradient(180deg,rgba(255,252,246,.06),rgba(255,252,246,.045))}
/* the stack: two quiet plates under it say "more inside". They hang below the container and never overlap
   it, so no translucent layer adds up into a brighter band. */
.o-stack:not(.o-stack-past)::before,.o-stack:not(.o-stack-past)::after{content:"";position:absolute;left:10px;right:10px;top:100%;height:4px;border-radius:0 0 10px 10px;background:rgba(255,252,246,.035);z-index:-1;
  transition:opacity var(--o-d-stack) var(--o-e-move)}
.o-stack::after{left:20px;right:20px;top:calc(100% + 4px);height:3px;background:rgba(255,252,246,.02)}
.o-stack[data-n="1"]::before,.o-stack[data-n="1"]::after,.o-stack[data-n="2"]::after,.o-stack[data-n="0"]::before,.o-stack[data-n="0"]::after{display:none}
.o-stack{margin-bottom:6px}
&[data-dense] .o-stack{margin-bottom:3px}
.o-stack.is-open::before,.o-stack.is-open::after{opacity:0}
.o-stack-name{font-weight:620}
.o-stack-count{color:var(--o-fg-2)}
.o-mark .o-mark-dot{width:15px;height:15px}
@media (hover:hover){.o-mark:hover .o-mark-dot{box-shadow:inset 0 0 0 1.75px var(--o-c),0 0 0 6px rgba(255,255,255,.05)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name{color:#fff}
  .o-menu-part:hover:not(:disabled){background:#38393e}}
.o-pop-card{border:1px solid rgba(255,252,246,.06)}
.o-pop-kind{color:var(--o-fg-3)}
.o-menu{filter:drop-shadow(0 10px 22px rgba(0,0,0,.35))}
.o-menu>:first-child{border-top-left-radius:6px}
.o-menu-part{background:#2f3034}
.o-heard-row{background:rgba(255,252,246,.06)}
.o-ctl{background:rgba(255,252,246,.06)}
.o-lyric-line.is-current{letter-spacing:-.015em}

/* the bot is core's rig (design Fener by default); nothing to skin here */
`;

  // The background. Feeling: someone left a lamp on for you in a quiet room. It is the meaning of the empty
  // top: the lamp's place and warmth follow the hour (morning cool and high on the left, afternoon warm on
  // the right, night low and dim). It is lighting a real wall: a fine plaster texture shows only where the
  // light falls, as material does. When you speak the light leans to your words and swells with your
  // voice; while the bot thinks, time almost stops and the pool narrows; behind an opened thing the room
  // dims around it; the light stays with the top as you scroll; where something settles or lands, a ring of
  // light opens in that thing's colour at the moment of contact (done: a full ring; dropped: a short faint
  // one; a whole work: two; the end of a placing: one wide, slow breath of light from the bot).
  const fragment = `
vec3 shade() {
  vec2 q = uv(), p = pos();
  float asp = u_css.x / u_css.y;
  vec3 col = mix(vec3(0.092, 0.096, 0.100), vec3(0.050, 0.054, 0.058), smoothstep(0.0, 1.0, q.y));
  col = mix(col, col * 0.85, u_night);
  float day = clamp((u_day * 24.0 - 6.0) / 14.0, 0.0, 1.0);
  vec3 tint = mix(mix(vec3(0.925, 0.933, 0.945), vec3(0.975, 0.925, 0.84), clamp(day * 2.0, 0.0, 1.0)), vec3(0.985, 0.84, 0.67), clamp(day * 2.0 - 1.0, 0.0, 1.0));
  vec2 home = vec2(0.22 + 0.56 * day, 0.1 + 0.12 * abs(day - 0.5));
  vec2 L = mix(home, vec2(0.34, 0.27), u_scene.z);
  L.y -= u_scroll * 0.45 * (1.0 - u_scene.z);
  L += vec2(noise(vec2(u_time * 0.07, 3.0)) - 0.5, noise(vec2(5.0, u_time * 0.05)) - 0.5) * 0.04;
  float breathe = 1.0 + 0.06 * (fbm(vec2(u_time * 0.18, 1.3)) - 0.5) * 2.0;
  float R = (0.56 + 0.1 * u_listen + 0.22 * u_level - 0.18 * u_think) * breathe;
  vec2 d = (q - L) * vec2(asp, 1.0);
  float pool = exp(-dot(d, d) / (R * R) * 2.4);
  float a = mix(0.15, 0.075, u_night) * (1.0 + 0.5 * u_listen + 0.8 * u_level) * (1.0 - 0.45 * u_scene.y);
  // the wall: plaster at 2-6 css px, only visible where it is lit
  float tex = fbm(p * 0.34 + u_seed) * 0.7 + noise(p * 1.1 + u_seed) * 0.3;
  col += tint * a * pool * (0.8 + 0.4 * tex);
  // a faint light where the bot is, following its glow
  vec2 b = (q - u_bot) * vec2(asp, 1.0);
  col += tint * 0.035 * u_botGlow * exp(-dot(b, b) / 0.004);
  // impulses: rings of light at contacts, in the thing's colour
  for (int i = 0; i < 8; i++) {
    vec4 m = u_imp[i];
    if (m.z > 3.9) continue;
    float age = m.z, k = m.w, r = length(p - m.xy);
    float dropped = step(1.5, k) * step(k, 2.5), held = step(8.5, k), work = step(2.5, k) * step(k, 3.5);
    float reach = mix(mix(96.0, 44.0, dropped), 240.0, held);
    float rad = 12.0 + reach * (1.0 - exp(-age * mix(2.6, 1.1, held)));
    float w = 2.5 + age * mix(9.0, 30.0, held);
    float e1 = (r - rad) / w, e2 = (r - rad * 0.62) / w;
    float ring = exp(-e1 * e1) * exp(-age * mix(1.7, 0.9, held));
    ring += work * exp(-e2 * e2) * exp(-age * 2.2);
    float amp = mix(mix(0.2, 0.07, dropped), 0.09, held) * step(0.5, k);
    col += mix(u_impColor[i], tint, 0.25 + 0.5 * dropped) * ring * amp * (1.0 - 0.5 * u_scene.y);
  }
  return col;
}`;
  // the same picture in 2D, for a phone without WebGL (or the forced fallback); drawn at half resolution
  function paint2d(g, u) {
    const W = u.w, H = u.h, hr = (u.day || 0) * 24, day = Math.max(0, Math.min(1, (hr - 6) / 14));
    const lg = g.createLinearGradient(0, 0, 0, H); lg.addColorStop(0, '#17181a'); lg.addColorStop(1, '#0d0e0f');
    g.fillStyle = lg; g.fillRect(0, 0, W, H);
    const sc = u.scene || [1, 0, 0], hx = .22 + .56 * day, hy = .1 + .12 * Math.abs(day - .5);
    const lx = (hx + (.34 - hx) * sc[2]) * W, ly = ((hy + (.27 - hy) * sc[2]) - (u.scroll || 0) * .45 * (1 - sc[2])) * H;
    const R = H * (.56 + .1 * u.listen + .22 * (u.level || 0) - .18 * u.think) * .8;
    const a = (u.night ? .075 : .15) * (1 + .5 * u.listen + .8 * (u.level || 0)) * (1 - .45 * sc[1]);
    const t = day < .5 ? [236, 238, 241] : [249, 225, 200];
    const rg = g.createRadialGradient(lx, ly, 0, lx, ly, R); rg.addColorStop(0, `rgba(${t},${a})`); rg.addColorStop(.5, `rgba(${t},${a * .3})`); rg.addColorStop(1, `rgba(${t},0)`);
    g.fillStyle = rg; g.fillRect(0, 0, W, H);
    (u.imps || []).forEach(m => {
      const dropped = m.kind === 2, held = m.kind === 9, reach = held ? 240 : dropped ? 44 : 96;
      const r = 12 + reach * (1 - Math.exp(-m.age * (held ? 1.1 : 2.6))), al = (held ? .09 : dropped ? .07 : .2) * 1.4 * Math.exp(-m.age * (held ? .9 : 1.7));
      g.beginPath(); g.arc(m.x, m.y, r, 0, Math.PI * 2); g.strokeStyle = `rgba(${m.color.map(v => Math.round(v * 255))},${al})`; g.lineWidth = 2 + m.age * 6; g.stroke();
    });
  }
  const background = {fragment, paint2d};

  const notes = `Düz, temel tema: karanlık bir odada tek bir masa lambası.
Üstteki boşluğun anlamı lamba: yeri ve sıcaklığı saate göre değişiyor (sabah serin ve solda, öğleden sonra sıcak ve sağda, gece kısık). Işık gerçek bir duvara vuruyor: ince sıva dokusu yalnızca ışığın düştüğü yerde görünüyor. Konuşurken ışık sözlerine eğilip sesinle büyüyor, bot düşünürken zaman neredeyse duruyor, açılan bir şeyin arkasında oda kararıyor, sayfayı kaydırınca ışık üstte kalıyor.
Bir şey kapanınca ya da yerine konunca, o şeyin renginde bir halka açılıyor; dokunma anında, hareketin başında değil.
Hareketler yay (spring) çalışma zamanında: her hareket ortasında tersine dönebilir, hız kaybolmaz.`;

  // the bot: core's rig. Düz is a lamp in a dark room, so its bot is Fener (a small lantern with its own
  // light); the owner may choose another form and colour.
  const bot = {params: {design: 'fener'}};

  OLI.theme({id: 'duz', name: 'Düz', tokens, css, background, bot, notes,
    // no hooks: Düz runs on the spring runtime with the default springs; a calm character, no bounce for show
    motion: {springs: {}, character: {lean: .4, squash: .3, arc: .4, wordBlur: 1, stagger: .5}}, words: {}});
})();
