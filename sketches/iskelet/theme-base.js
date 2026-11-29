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
    'tag-sand': '#cfbd9b', 'tag-peach': '#dba68e', 'tag-sage': '#9fbe9b', 'tag-butter': '#d8cb8c', 'tag-sky': '#95b4d8', 'tag-lilac': '#b6a6d6',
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
    'bot-size': '56px'
  };

  // skins on the stable class names; nested under .oli[data-theme="duz"] by core
  const css = `
.o-sentence{font-weight:700}
.o-date{letter-spacing:.02em}
.o-shape-line{color:var(--o-fg-2)}
.o-share .o-thing-title{font-weight:620}
:not(.o-pinned)>.o-thing:not(.is-quiet),.o-stack-title{background:linear-gradient(180deg,rgba(255,252,246,.064),rgba(255,252,246,.042))}
.o-pinned{background:linear-gradient(180deg,rgba(255,252,246,.075),rgba(255,252,246,.045))}
/* the stack: two quiet plates under the title say "more inside" */
.o-stack-title::before,.o-stack-title::after{content:"";position:absolute;left:10px;right:10px;bottom:-4px;height:8px;border-radius:0 0 12px 12px;background:rgba(255,252,246,.04);z-index:-1;
  transition:opacity var(--o-d-stack) var(--o-e-move),transform var(--o-d-stack) var(--o-e-move)}
.o-stack-title::after{left:20px;right:20px;bottom:-8px;background:rgba(255,252,246,.025)}
.o-stack[data-n="1"] .o-stack-title::before,.o-stack[data-n="1"] .o-stack-title::after,.o-stack[data-n="2"] .o-stack-title::after,.o-stack[data-n="0"] .o-stack-title::before,.o-stack[data-n="0"] .o-stack-title::after{display:none}
.o-stack{margin-bottom:6px}
&[data-dense] .o-stack{margin-bottom:3px}
.o-stack.is-open:not(.is-gathering) .o-stack-title::before,.o-stack.is-open:not(.is-gathering) .o-stack-title::after{opacity:0;transform:translateY(-6px)}
.o-stack-name{font-weight:620}
.o-stack-count{color:var(--o-fg-2)}
.o-stack-inner{padding-left:8px}
.o-mark .o-mark-dot{width:15px;height:15px}
@media (hover:hover){.o-mark:hover .o-mark-dot{box-shadow:inset 0 0 0 1.75px var(--o-c),0 0 0 6px rgba(255,255,255,.05)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name{color:#fff}
  .o-menu-part:hover:not(:disabled){background:#323337}}
.o-pop-card{border:1px solid rgba(255,252,246,.06)}
.o-pop-kind{color:var(--o-fg-3)}
.o-menu{filter:drop-shadow(0 10px 22px rgba(0,0,0,.35))}
.o-menu>:first-child{border-top-left-radius:6px}
.o-menu-part{font-size:15px}
.o-heard-row{background:rgba(255,252,246,.06)}
.o-ctl{background:rgba(255,252,246,.06)}
.o-lyric-line.is-current{letter-spacing:-.015em}

/* the bot is core's rig (design Fener by default); nothing to skin here */
`;

  // the background: deep graphite and one lamp. The lamp is the meaning of the empty top: its place and warmth
  // follow the hour (morning cool and high on the left, afternoon warm on the right, night low and dim); it
  // swells and comes to the words while you speak, slows while the bot thinks, and stays with the top of the
  // page as you scroll. Where something settles or lands, a ring opens in that thing's colour, at the contact.
  // Grain is static (lead's decision) and drawn once at device pixels into a DOM layer, not every frame.
  const background = {
    create(layer, ctx) {
      const cv = layer.canvas, g = cv.getContext('2d');
      let W = 390, H = 780, D = 1, base = null;
      const tm = ctx.time || {hour: 14.3}, hr = tm.hour;
      const day = Math.max(0, Math.min(1, (hr - 6) / 14));               // 06:00 → 0, 20:00 → 1
      const night = hr >= 22 || hr < 6 ? 1 : 0;
      const home = {x: .22 + .56 * day, y: .1 + .06 * Math.abs(day - .5) * 2};
      const warm = [[236, 238, 240], [248, 236, 214], [250, 214, 170]];  // morning, afternoon, evening
      const tint = day < .5 ? mix(warm[0], warm[1], day * 2) : mix(warm[1], warm[2], (day - .5) * 2);
      const lamp = {x: home.x, y: home.y, tx: home.x, ty: home.y, k: 1, tk: 1, a: night ? .06 : .12};
      const rings = [];
      let listen = 0, think = 0, scroll = 0, tScroll = 0;
      function mix(a, b, q) { return a.map((v, i) => Math.round(v + (b[i] - v) * q)); }
      function grain(dpr) {
        const n = document.createElement('canvas'), z = 128; n.width = n.height = z;
        const c = n.getContext('2d'), img = c.createImageData(z, z);
        for (let i = 0; i < img.data.length; i += 4) { const v = Math.random() * 255; img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 10; }
        c.putImageData(img, 0, 0);
        layer.dom.style.cssText = `position:absolute;inset:0;background-image:url(${n.toDataURL()});background-size:${z / dpr}px ${z / dpr}px;image-rendering:pixelated`;
      }
      function paintBase() {
        base = document.createElement('canvas'); base.width = Math.round(W * D); base.height = Math.round(H * D);
        const b = base.getContext('2d'), lg = b.createLinearGradient(0, 0, 0, base.height);
        lg.addColorStop(0, night ? '#121314' : '#171819'); lg.addColorStop(.55, '#111213'); lg.addColorStop(1, '#0d0e0f');
        b.fillStyle = lg; b.fillRect(0, 0, base.width, base.height);
      }
      const hex = c => { const m = /^#?([0-9a-f]{6})$/i.exec((c || '').trim()); if (!m) return null; const n = parseInt(m[1], 16); return [n >> 16, (n >> 8) & 255, n & 255]; };
      return {
        resize(w, h, dpr) { W = w; H = h; D = dpr; paintBase(); grain(dpr); },
        event(type, d) {
          if (type === 'listening') listen = d.on ? 1 : 0;
          if (type === 'thinking') think = d.on ? 1 : 0;
          if (type === 'stage') { lamp.tx = d.open ? .3 : home.x; lamp.ty = d.open ? .26 : home.y; }
          if (type === 'pop') lamp.tk = d.open ? .65 : 1;
          if (type === 'scroll' && d.target === 'home') tScroll = d.y / (d.h || H);
          if ((type === 'settle' || type === 'land') && d.x != null && d.kind !== 'held' && rings.length < 6) rings.push({x: d.x, y: d.y, t: 0, c: hex(d.color) || [246, 238, 224], dropped: d.kind === 'dropped'});
        },
        frame(t, dt) {
          const k = Math.min(1, dt * 2.4);
          scroll += (tScroll - scroll) * Math.min(1, dt * 8);
          lamp.x += (lamp.tx - lamp.x) * k; lamp.y += (lamp.ty - lamp.y) * k;
          lamp.k += ((lamp.tk + listen * .9) - lamp.k) * Math.min(1, dt * (listen ? 3 : 1.6));
          if (!base) paintBase();
          g.setTransform(1, 0, 0, 1, 0, 0); g.drawImage(base, 0, 0);
          g.setTransform(D, 0, 0, D, 0, 0);
          // breath: slower and deeper while listening, almost still while thinking
          const br = listen ? Math.sin(t * 2.6) * .08 : think ? Math.sin(t * .9) * .03 : Math.sin(t * .45) * .05;
          const R = Math.max(W, H) * (.5 + .22 * (lamp.k - 1)) * (1 + br), cx = lamp.x * W, cy = lamp.y * H - scroll * H * .45;
          const lg = g.createRadialGradient(cx, cy, 0, cx, cy, R), a = lamp.a * lamp.k * (1 + br);
          lg.addColorStop(0, `rgba(${tint},${a})`); lg.addColorStop(.42, `rgba(${tint},${a * .38})`); lg.addColorStop(1, `rgba(${tint},0)`);
          g.fillStyle = lg; g.fillRect(0, 0, W, H);
          for (let i = rings.length - 1; i >= 0; i--) {
            const r = rings[i]; r.t += dt;
            const q = r.t / 1.3;
            if (q >= 1) { rings.splice(i, 1); continue; }
            const e = 1 - Math.pow(1 - q, 3);
            g.beginPath(); g.arc(r.x, r.y, 14 + e * (r.dropped ? 40 : 84), 0, Math.PI * 2);
            g.strokeStyle = `rgba(${r.c},${(r.dropped ? .1 : .26) * (1 - q) * (1 - q)})`; g.lineWidth = 2; g.stroke();
          }
        },
        destroy() { g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, cv.width, cv.height); layer.dom.style.cssText = ''; }
      };
    }
  };

  const notes = `Düz, temel tema: karanlık bir odada tek bir masa lambası.
Üstteki boşluğun anlamı lamba: yeri ve sıcaklığı saate göre değişiyor (sabah serin ve solda, öğleden sonra sıcak ve sağda, gece kısık). Konuşurken büyüyüp sözlerin yanına geliyor, bot düşünürken yavaşlıyor, sayfayı kaydırınca üstte kalıyor.
Bir şey kapanınca ya da yerine konunca, o şeyin renginde bir halka açılıyor; dokunma anında, hareketin başında değil.
Hareketler yay (spring) çalışma zamanında: her hareket ortasında tersine dönebilir, hız kaybolmaz.`;

  // the bot: core's rig. Düz is a lamp in a dark room, so its bot is Fener (a small lantern with its own
  // light); the owner may choose another form and colour.
  const bot = {params: {design: 'fener'}};

  OLI.theme({id: 'duz', name: 'Düz', tokens, css, background, bot, notes,
    // no hooks: Düz runs on the spring runtime with the default springs; a calm character, no bounce for show
    motion: {springs: {}, character: {lean: .4, squash: .3, arc: .4, wordBlur: 1, stagger: .5}}, words: {}});
})();
