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
.o-stack:not(.is-open){margin-bottom:6px}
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

/* the bot: a soft rounded light with two eyes */
.duz-bot{position:absolute;inset:0;display:block;overflow:visible}
.duz-bot svg{display:block;width:100%;height:100%;overflow:visible;animation:duz-bob 5.5s ease-in-out infinite}
.duz-bot .b{fill:url(#duz-g)}
.duz-bot .e{fill:#1b1b1c;transform-box:fill-box;transform-origin:center;transition:transform .32s var(--o-e-spring);animation:duz-blink 6s infinite}
.duz-bot .h{fill:rgba(255,255,255,.55)}
.duz-bot .glow{fill:rgba(243,239,231,.18);transform-origin:28px 28px;transform:scale(.6);opacity:0;transition:opacity .5s,transform .5s var(--o-e-move)}
.duz-bot.is-listen .e{transform:scaleY(1.28)}
.duz-bot.is-listen .glow{opacity:1;transform:scale(1);animation:duz-breathe 2.4s ease-in-out infinite}
.duz-bot.is-think .e{transform:translate(-2.5px,-3px) scaleY(.72)}
.duz-bot.is-think svg{animation:duz-think 1.6s ease-in-out infinite}
.duz-bot.is-speak .e{animation:duz-talk .5s ease-in-out infinite}
.duz-bot.is-travel svg{animation:none;transform:rotate(var(--duz-tilt,0deg)) scale(1.04,.96);transition:transform .25s var(--o-e-move)}
.duz-bot.is-nod svg{animation:duz-nod .34s var(--o-e-move)}
.duz-bot.is-settle svg{animation:duz-settle .42s var(--o-e-spring)}
@keyframes duz-bob{50%{transform:translateY(-2px) rotate(-2.5deg)}}
@keyframes duz-blink{0%,95%,100%{scale:1 1}97.5%{scale:1 .1}}
@keyframes duz-breathe{50%{transform:scale(1.12);opacity:.55}}
@keyframes duz-think{50%{transform:translateY(-2px) rotate(4deg)}}
@keyframes duz-talk{50%{scale:1 .78}}
@keyframes duz-nod{45%{transform:translateY(3px) rotate(3deg)}}
@keyframes duz-settle{0%{transform:scale(1.06,.94)}60%{transform:scale(.97,1.03)}}
`;

  // the background: deep graphite, one soft pool of light that breathes in the empty top,
  // faint grain, and quiet rings where things settle
  const background = {
    create(layer, ctx) {
      const cv = layer.canvas, g = cv.getContext('2d');
      let W = 390, H = 780, D = 1, grain = null;
      const pool = {x: .64, y: .12, tx: .64, ty: .12, k: 1, tk: 1, r: 1};
      const rings = [];
      let think = 0, thinkT = 0;
      function makeGrain() {
        const n = document.createElement('canvas'); n.width = n.height = 128;
        const c = n.getContext('2d'), img = c.createImageData(128, 128);
        for (let i = 0; i < img.data.length; i += 4) { const v = Math.random() * 255; img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 9; }
        c.putImageData(img, 0, 0);
        grain = g.createPattern(n, 'repeat');
      }
      makeGrain();
      return {
        resize(w, h, dpr) { W = w; H = h; D = dpr; },
        event(type, d) {
          if (type === 'listening') pool.tk = d.on ? 1.7 : 1;
          if (type === 'thinking') think = d.on ? 1 : 0;
          if (type === 'stage') { pool.tx = d.open ? .22 : .64; pool.ty = d.open ? .22 : .12; }
          if (type === 'pop') pool.tk = d.open ? .7 : 1;
          if ((type === 'settle') && d.x != null && rings.length < 6) rings.push({x: d.x, y: d.y, t: 0});
        },
        frame(t, dt, p) {
          const k = Math.min(1, dt * 2.2);
          pool.x += (pool.tx + (p.x / W - .5) * .04 - pool.x) * k;
          pool.y += (pool.ty - pool.y) * k;
          pool.k += (pool.tk - pool.k) * k;
          thinkT += dt * (think ? 1 : 0);
          g.setTransform(D, 0, 0, D, 0, 0);
          const bg = g.createLinearGradient(0, 0, 0, H);
          bg.addColorStop(0, '#161718'); bg.addColorStop(.55, '#111213'); bg.addColorStop(1, '#0d0e0f');
          g.fillStyle = bg; g.fillRect(0, 0, W, H);
          const breathe = 1 + Math.sin(t * .45) * .06 + (think ? Math.sin(thinkT * 3.2) * .1 : 0);
          const R = Math.max(W, H) * .62 * breathe, cx = pool.x * W, cy = pool.y * H;
          const lg = g.createRadialGradient(cx, cy, 0, cx, cy, R);
          const a = .07 * pool.k;
          lg.addColorStop(0, `rgba(246,238,224,${a})`); lg.addColorStop(.45, `rgba(246,238,224,${a * .35})`); lg.addColorStop(1, 'rgba(246,238,224,0)');
          g.fillStyle = lg; g.fillRect(0, 0, W, H);
          for (let i = rings.length - 1; i >= 0; i--) {
            const r = rings[i]; r.t += dt;
            const q = r.t / 1.1;
            if (q >= 1) { rings.splice(i, 1); continue; }
            g.beginPath(); g.arc(r.x, r.y, 12 + q * 70, 0, Math.PI * 2);
            g.strokeStyle = `rgba(246,238,224,${.09 * (1 - q) * (1 - q)})`; g.lineWidth = 1.5; g.stroke();
          }
          g.fillStyle = grain; g.fillRect(0, 0, W, H);
        },
        destroy() { g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, cv.width, cv.height); }
      };
    }
  };

  // the bot: core moves the host; the theme draws states
  const bot = {
    create(host) {
      const el = document.createElement('span');
      el.className = 'duz-bot';
      el.innerHTML = '<svg viewBox="0 0 56 56" aria-hidden="true"><defs><radialGradient id="duz-g" cx="38%" cy="30%" r="75%"><stop offset="0" stop-color="#fbf8f2"/><stop offset="1" stop-color="#d9d4ca"/></radialGradient></defs>'
        + '<circle class="glow" cx="28" cy="28" r="27"/><path class="b" d="M28 5c13 0 23 9.6 23 22.6C51 41 41.6 51 28 51S5 41 5 27.6C5 14.6 15 5 28 5z"/>'
        + '<ellipse class="h" cx="20" cy="14" rx="6" ry="3" opacity=".5"/><rect class="e" x="19.5" y="21" width="5" height="12" rx="2.5"/><rect class="e" x="31.5" y="21" width="5" height="12" rx="2.5"/></svg>';
      host.appendChild(el);
      let st = 'idle', once = 0;
      const cls = extra => { el.className = 'duz-bot is-' + st + (extra ? ' is-' + extra : ''); };
      cls();
      return {
        set(state, info) {
          if (state === 'nod' || state === 'settle') { clearTimeout(once); cls(state); once = setTimeout(() => cls(), 440); return; }
          if (state === 'travel') { const dx = info.to.x - info.from.x; el.style.setProperty('--duz-tilt', Math.max(-10, Math.min(10, dx / 20)) + 'deg'); cls('travel'); return; }
          st = state; cls();
        },
        destroy() { clearTimeout(once); el.remove(); }
      };
    }
  };

  OLI.theme({id: 'duz', name: 'Düz', tokens, css, background, bot, motion: {}, words: {}});
})();
