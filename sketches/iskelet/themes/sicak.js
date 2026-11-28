/* Offload İskelet — theme "Sıcak".
   Feeling: warm evening light in a room. The lamp is on, the low sun comes through a window and lies on the
   wall above you; a little dust turns slowly in the beam. Someone is holding your things, and they are glad to.
   The current clear system, made a little happy: a warm dusk base (warm where the light falls, a soft violet in
   the shadows, never brown mud), sand, peach, sage, butter and soft blue as the living colours of things and their
   groups, soft rounded type with real weight contrast, generous friendly proportions.
   Texture lives only in the background (the beam, the dust, a fine quiet grain). Surfaces stay clean.
   Colour always rides with a second carrier: a name, a count, a shape. */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  const ID = 'sicak';
  const ROUND = 'ui-rounded, "SF Pro Rounded", "Nunito", "Varela Round", -apple-system, "SF Pro Text", Inter, system-ui, sans-serif';

  const tokens = {
    // colour: a warm dusk, cream text, pastel tags with a little more life than the default
    ink: '#191416', fg: '#f7eee4', 'fg-2': 'rgba(247,238,228,.76)', 'fg-3': 'rgba(247,238,228,.56)', 'fg-4': 'rgba(247,238,228,.4)',
    surface: 'rgba(255,236,222,.07)', 'surface-2': '#2a2025', 'surface-3': '#3a2d32',
    line: 'rgba(255,236,222,.08)', 'line-2': 'rgba(255,236,222,.17)', scrim: 'rgba(22,14,16,.42)', accent: '#fbe7c6',
    'tag-sand': '#e2c9a0', 'tag-peach': '#f0ab8e', 'tag-sage': '#a9cf9f', 'tag-butter': '#f1d98a', 'tag-sky': '#9fc0ea', 'tag-lilac': '#c4b0e6',
    // type: soft rounded, heavy display against a calm body
    'font-ui': ROUND, 'font-display': ROUND, 'font-lyric': ROUND,
    'fs-micro': '11.5px', 'fs-small': '13.5px', 'fs-body': '15.5px', 'fs-title': '17.5px', 'fs-lead': '20.5px', 'fs-display': '33px', 'fs-lyric': '30px', 'fs-lyric-old': '20.5px',
    'fw-body': '480', 'fw-strong': '640', 'fw-display': '780', 'lh-body': '1.42', 'lh-tight': '1.12', 'track-display': '-.022em',
    // space, edges, depth: generous and round
    u: '4px', gutter: '20px', 'r-thing': '17px', 'r-work': '22px', 'r-pop': '30px', 'r-menu': '24px', 'r-join': '5px', 'r-ctl': '999px',
    blur: '18px',
    'depth-1': 'inset 0 1px 0 rgba(255,240,225,.06), 0 0 0 1px rgba(255,236,222,.045), 0 10px 22px -14px rgba(8,3,6,.75)',
    'depth-2': 'inset 0 1px 0 rgba(255,240,225,.07), 0 0 0 1px rgba(255,236,222,.06), 0 34px 70px -24px rgba(6,2,4,.8)',
    'depth-3': '0 14px 30px -12px rgba(6,2,4,.6)',
    'hl-h': '.11em',
    // motion: unhurried and soft, with one small warm bounce where something lands
    'd-quick': '260ms', 'd-pop': '360ms', 'd-stack': '400ms', 'd-travel': '660ms', 'd-word': '230ms', 'd-think': '1600ms',
    'e-move': 'cubic-bezier(.3,.75,.2,1)', 'e-enter': 'cubic-bezier(.22,.85,.25,1)', 'e-exit': 'cubic-bezier(.5,0,.75,.3)', 'e-spring': 'cubic-bezier(.34,1.5,.55,1)',
    'bot-size': '56px'
  };

  // a stack shows the colours of what it holds as a small pile of marks; CSS reads them from the children
  const TAGS = ['sand', 'peach', 'sage', 'butter', 'sky', 'lilac'];
  const pile = [1, 2, 3].map(n => TAGS.map(c =>
    `.o-stack:has(>.o-stack-body>.o-stack-inner>:nth-child(${n} of [style*="--o-c"])[style*="tag-${c}"]){--sk-c${n}:var(--o-tag-${c});--sk-r${n}:var(--sk-ring)}`).join('\n')).join('\n');

  const css = `
&{--sk-r1:transparent;--sk-r2:transparent;--sk-r3:transparent;--sk-plate:rgba(255,236,222,.075);--sk-plate-2:rgba(255,236,222,.045);--sk-ring:#231b1d;--sk-c1:transparent;--sk-c2:transparent;--sk-c3:transparent}
/* ---------- overview ---------- */
.o-date{font-weight:650;letter-spacing:.01em;color:var(--o-fg-3)}
.o-sentence{text-shadow:0 2px 24px rgba(20,10,12,.35)}
.o-sub{color:var(--o-fg-2)}
.o-label{text-transform:none;letter-spacing:.01em;font-size:var(--o-fs-small);font-weight:700;color:var(--o-fg-3);padding-left:4px}
.o-past-line{color:var(--o-fg-3);font-weight:560}

/* ---------- the shape of the day ---------- */
.o-shape-line{color:var(--o-fg-2)}
.o-shape-time{font-weight:720;color:var(--o-fg)}
.o-rail-row::before{background:rgba(255,236,222,.14);width:2px;border-radius:1px}
.o-rail-row::after{background:var(--o-ink);box-shadow:inset 0 0 0 2px rgba(255,236,222,.22)}
.o-rail-row.is-fixed::after{background:var(--o-tag-sand);box-shadow:none}
.o-rail-row.is-now::after{background:var(--o-accent);box-shadow:0 0 0 4px rgba(251,231,198,.13),0 0 14px 2px rgba(251,215,160,.35)}
.o-rail-row.is-free .o-rail-text{color:var(--o-tag-sage)}

/* ---------- a thing: a soft raised plate; its own colour glows in from the mark like light ---------- */
.o-thing{min-height:50px;background:
  radial-gradient(170px 80px at 0 50%,color-mix(in oklab,var(--o-c) 25%,transparent),transparent 74%),
  linear-gradient(180deg,rgba(255,238,224,.082),rgba(255,236,222,.056))}
.o-thing-body{padding-top:13px;padding-bottom:13px}
.o-thing-title{font-weight:640}
.o-thing-meta{color:var(--o-fg-3)}
.o-mark .o-mark-dot{width:17px;height:17px;background:color-mix(in oklab,var(--o-c) 16%,transparent);box-shadow:inset 0 0 0 2px var(--o-c)}
.o-share .o-thing-title{font-weight:680;letter-spacing:-.005em}
.o-share .o-thing-meta{color:var(--o-fg-2)}
/* a deadline that has passed: no alarm, only an honest warm line */
.o-thing.is-passed .o-thing-meta{color:color-mix(in oklab,var(--o-tag-butter) 55%,var(--o-fg-2))}
/* quiet (no date, kept in today): held loosely, an outline instead of a plate */
.o-thing.is-quiet{background:transparent;box-shadow:inset 0 0 0 1.25px rgba(255,236,222,.13)}
.o-thing.is-quiet .o-thing-title{color:var(--o-fg-2);font-weight:560}
.o-thing.is-quiet .o-mark-dot{background:transparent;box-shadow:inset 0 0 0 1.75px color-mix(in oklab,var(--o-c) 60%,transparent)}
@media (hover:hover){
  .o-mark:hover .o-mark-dot{background:color-mix(in oklab,var(--o-c) 32%,transparent)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name,.o-pinned-head:hover .o-pinned-title{color:#fffaf3}
  .o-menu-part:hover:not(:disabled):not(.is-chosen){background:#43373a}
  .o-ctl:hover{background:rgba(255,236,222,.12)}}

/* ---------- the pinned work: the biggest plate, lit by its own colour ---------- */
.o-pinned{background:
  radial-gradient(260px 120px at 8% 0,color-mix(in oklab,var(--o-c) 17%,transparent),transparent 75%),
  linear-gradient(180deg,rgba(255,238,224,.09),rgba(255,236,222,.055));box-shadow:var(--o-depth-1),0 18px 34px -22px rgba(8,3,6,.8)}
.o-pinned-head{padding-top:16px}
.o-pinned-title{color:var(--o-fg);font-weight:700}
.o-pinned-meta{color:var(--o-fg-3);font-weight:560}
.o-band{height:6px;gap:3px}
.o-band-cell{border-radius:3px;background:rgba(255,236,222,.12)}
.o-band-cell.is-today{background:rgba(255,236,222,.16);box-shadow:0 0 0 1.5px var(--o-fg-2)}
.o-pinned .o-share{background:transparent;box-shadow:none}
.o-pinned .o-share::before{content:"";position:absolute;left:14px;right:14px;top:0;height:1px;background:rgba(255,236,222,.07)}

/* ---------- the four quiet forms, each its own silhouette ---------- */
/* done: a flat settled plate, its mark filled, a small check */
.o-done{min-height:44px;background:color-mix(in oklab,var(--o-c) 7%,rgba(255,236,222,.025));color:var(--o-fg-3)}
.o-done>.o-mark-dot{position:relative;width:17px;height:17px;margin:0 15px 0 14px;background:var(--o-c);opacity:.82}
.o-done>.o-mark-dot::after{content:"";position:absolute;left:5.5px;top:3.6px;width:4px;height:7.5px;border:solid var(--sk-ring);border-width:0 2px 2px 0;transform:rotate(42deg);border-radius:0 0 1px 0}
.o-done .o-done-title{font-weight:540}
.o-done .o-done-note{color:var(--o-fg-3)}
/* a closed share: today's part is done, the work goes on, so the mark is half full */
.o-done.is-share>.o-mark-dot{background:linear-gradient(90deg,var(--o-c) 50%,transparent 50%);box-shadow:inset 0 0 0 2px var(--o-c);opacity:.9}
.o-done.is-share>.o-mark-dot::after{display:none}
.o-done.is-share .o-done-note{color:var(--o-fg-2)}
/* dropped: no plate at all, a soft dash, the name let go */
.o-dropped{min-height:40px;background:transparent}
.o-dropped>.o-mark-dot{width:13px;height:2.5px;margin:0 17px 0 16px;border-radius:2px;background:rgba(255,236,222,.3)}
.o-dropped .o-done-title{color:var(--o-fg-3);font-weight:460}
.o-dropped .o-done-note{color:var(--o-fg-3);font-style:italic;font-weight:460}
.o-pinned .o-done{background:transparent}

/* ---------- the stack: a plate with paper-thin plates under it and a little pile of the colours inside ---------- */
.o-stack-title{--sk-dots:radial-gradient(circle at 23px 50%,var(--sk-c1) 0 5px,var(--sk-r1) 5px 7px,transparent 7.5px),
    radial-gradient(circle at 31px 50%,var(--sk-c2) 0 5px,var(--sk-r2) 5px 7px,transparent 7.5px),
    radial-gradient(circle at 39px 50%,var(--sk-c3) 0 5px,var(--sk-r3) 5px 7px,transparent 7.5px);min-height:56px;padding-left:56px;
  background:
    var(--sk-dots),
    linear-gradient(180deg,rgba(255,238,224,.082),rgba(255,236,222,.056));
  box-shadow:0 8px 0 -4px var(--sk-plate),0 15px 0 -9px var(--sk-plate-2),var(--o-depth-1);
  transition:box-shadow var(--o-d-stack) var(--o-e-move),background-color var(--o-d-quick)}
.o-stack[data-n="2"] .o-stack-title{box-shadow:0 8px 0 -4px var(--sk-plate),0 0 0 0 transparent,var(--o-depth-1)}
.o-stack[data-n="1"] .o-stack-title,.o-stack[data-n="0"] .o-stack-title{box-shadow:0 0 0 0 transparent,0 0 0 0 transparent,var(--o-depth-1)}
.o-stack.is-open:not(.is-gathering) .o-stack-title{box-shadow:0 0 0 0 transparent,0 0 0 0 transparent,var(--o-depth-1)}
.o-stack:not(.is-open){margin-bottom:8px}
.o-stack-name{font-weight:700}
.o-stack-count{color:var(--o-fg-2);font-weight:600}
.o-stack-hint{color:var(--o-fg-3)}
.o-stack-inner{padding-left:10px;gap:calc(var(--o-u) * 2)}
.o-stack-shape{padding-left:6px}
.o-stack-shape b{color:var(--o-fg)}
/* Teslimler: dates that matter, a warmer plate washed with butter light from the right */
.o-stack-due>.o-stack-title{background:
    var(--sk-dots),
    radial-gradient(180px 80px at 100% 0,rgba(241,217,138,.13),transparent 75%),
    linear-gradient(180deg,rgba(255,238,224,.09),rgba(255,236,222,.06))}
.o-stack-due .o-stack-count{color:var(--o-tag-butter)}
/* Bekleyenler: things without a date are held loosely: an outline, the plate under it an outline too */
.o-stack-wait>.o-stack-title{--sk-ring:#1d1619;background:var(--sk-dots);box-shadow:inset 0 0 0 1.25px rgba(255,236,222,.14)}
.o-stack-wait:not(.is-open)>.o-stack-title::after{content:"";position:absolute;left:5px;right:5px;bottom:-5px;height:12px;border:1.25px solid rgba(255,236,222,.09);border-top:0;border-radius:0 0 15px 15px;pointer-events:none}
.o-stack-wait[data-n="1"]>.o-stack-title::after,.o-stack-wait[data-n="0"]>.o-stack-title::after{display:none}
.o-stack-wait .o-stack-name{font-weight:620;color:var(--o-fg-2)}
.o-stack-wait .o-stack-count{color:var(--o-fg-3)}
${pile}

/* ---------- the opened thing ---------- */
.o-pop-card{background:
  radial-gradient(360px 190px at 0 0,color-mix(in oklab,var(--o-c) 19%,transparent),transparent 72%),
  linear-gradient(180deg,#2e2328,#261e23)}
.o-pop-close{color:var(--o-fg-3);background:rgba(255,236,222,.06)}
.o-pop-kind{color:var(--o-fg-3);font-weight:650}
.o-pop-kind::before{content:"";display:inline-block;width:9px;height:9px;margin-right:8px;border-radius:50%;background:var(--o-c);vertical-align:.02em}
.o-pop-title{font-weight:780}
.o-explain-label{color:var(--o-fg-3);font-weight:560}
.o-explain-text{color:var(--o-fg-2)}
.o-sharebar{gap:4px}
.o-sharebar-cell>i{height:28px;border-radius:10px;background:rgba(255,236,222,.07)}
.o-sharebar-cell.is-done>i{background:var(--o-c)}
.o-sharebar-cell.is-done>i>em{color:#2a1f20}
.o-sharebar-cell.is-today>i{box-shadow:inset 0 0 0 2px color-mix(in oklab,var(--o-c) 80%,#fff)}
.o-sharebar-cell.is-today>i>em{color:var(--o-fg)}
.o-sharebar-cell>u{font-weight:620}
.o-sharebar-end>i{width:2px;border-radius:1px;background:var(--o-fg-3)}
.o-steps-label{font-weight:620}
.o-step .o-mark-dot{width:17px;height:17px;box-shadow:inset 0 0 0 2px var(--o-c);background:color-mix(in oklab,var(--o-c) 12%,transparent)}
.o-step.is-done .o-mark-dot{background:var(--o-c);box-shadow:none}
.o-step-title{font-weight:620}

/* the bot beside the thing, its line and the menu bubble */
.o-say{font-weight:680;letter-spacing:-.005em}
.o-say.is-float{font-weight:640;text-shadow:0 1px 14px rgba(20,10,12,.9),0 0 3px rgba(20,10,12,.6)}
/* the menu: one warm bubble, parts as wide as the bot's column, flat joins inside */
.o-menu{max-width:320px;gap:2px;filter:drop-shadow(0 14px 26px rgba(8,3,6,.42))}
.o-menu-part{min-height:52px;padding:0 20px;font-size:var(--o-fs-body);font-weight:660;background:linear-gradient(180deg,#403237,#3a2d32);box-shadow:inset 0 1px 0 rgba(255,240,225,.05)}
.o-menu>:first-child{border-top-left-radius:8px}
.o-menu-head{min-height:40px;background:#2b2126;box-shadow:inset 0 0 0 1.25px #413338;color:var(--o-fg-2);font-weight:600}
.o-menu-part.is-chosen{background:var(--o-accent);color:#2a1f20;box-shadow:0 6px 18px -6px rgba(251,215,160,.35)}
.o-menu-or{color:var(--o-fg-3);font-weight:560}
/* the past pop */
.o-past-range{font-weight:560}
.o-past-card .o-stack-title{--sk-ring:#2e2426;background:var(--sk-dots),rgba(255,236,222,.06)}
.o-past-more{font-weight:620}

/* ---------- the stage ---------- */
.o-listen-hint{color:var(--o-fg-3)}
.o-lyric-line{font-weight:740;letter-spacing:-.012em}
.o-lyric-line.is-current{letter-spacing:-.018em}
/* caught meaning: a soft pastel light behind the block that closes, round, on every line */
.o-block{padding:0 .12em;margin:0 -.12em;border-radius:.34em;
  background:linear-gradient(180deg,transparent 34%,color-mix(in oklab,var(--o-c,var(--o-fg)) 16%,transparent) 58%,color-mix(in oklab,var(--o-c,var(--o-fg)) 38%,transparent)) 0 0/0% 100% no-repeat}
.o-block.is-caught{background-size:100% 100%}
.o-ex-said .o-block{background-size:100% 100%}
.o-stage .o-stage-say{font-weight:640}
.o-heard-row{min-height:54px;background:
  radial-gradient(110px 60px at 0 50%,color-mix(in oklab,var(--o-c) 15%,transparent),transparent 72%),
  linear-gradient(180deg,rgba(255,238,224,.082),rgba(255,236,222,.056));box-shadow:var(--o-depth-1);font-weight:640}
.o-heard-row>.o-mark-dot{width:15px;height:15px;background:var(--o-c);box-shadow:none}
.o-heard-where{color:var(--o-fg-2)}
.o-ex .o-heard-row{background:none;box-shadow:none}
.o-ex .o-heard-row>.o-mark-dot{width:10px;height:10px}
.o-ex-day{text-transform:none;letter-spacing:.01em;font-size:var(--o-fs-small);font-weight:700}
.o-ctl{width:46px;height:46px;background:rgba(255,236,222,.08);box-shadow:inset 0 0 0 1px rgba(255,236,222,.08);color:var(--o-fg-2)}
.o-ctl svg{width:19px;height:19px;stroke-width:1.8}
.o-ctl.is-on{background:color-mix(in oklab,var(--o-tag-butter) 26%,#2d2426);color:var(--o-fg)}

/* ---------- the bot: a small warm bun of evening light ---------- */
.sk-bot{position:absolute;inset:0;display:block;overflow:visible;--lx:0px;--ly:0px}
.sk-bot svg{display:block;width:100%;height:100%;overflow:visible}
.sk-bot .bob{animation:sicak-bob 5.6s ease-in-out infinite;transform-box:view-box;transform-origin:28px 48px}
.sk-bot .lean{transform-box:view-box;transform-origin:28px 50px;transition:transform .6s var(--o-e-move)}
.sk-bot .sq{transform-box:view-box;transform-origin:28px 50px}
.sk-bot .halo{fill:url(#sicak-halo);transform-box:view-box;transform-origin:28px 30px;transform:scale(.7);opacity:.45;transition:opacity .6s,transform .7s var(--o-e-move)}
.sk-bot .body{fill:url(#sicak-body)}
.sk-bot .rim{fill:none;stroke:rgba(255,250,236,.55);stroke-width:1.2;stroke-linecap:round}
.sk-bot .cheek{fill:#f19a86;opacity:.3;transition:opacity .4s}
.sk-bot .face{transform:translate(var(--lx),var(--ly));transition:transform .5s var(--o-e-move)}
.sk-bot .eyes{transform-box:view-box;transform-origin:28px 26px;animation:sicak-blink 6.4s infinite}
.sk-bot .eye{fill:#2e1f1f;transform-box:fill-box;transform-origin:center;transition:transform .35s var(--o-e-spring),opacity .2s}
.sk-bot .glint{fill:#fffaf0;opacity:.9}
.sk-bot .happy{fill:none;stroke:#2e1f1f;stroke-width:2.3;stroke-linecap:round;opacity:0;transition:opacity .16s}
.sk-bot .mouth{fill:none;stroke:#3a2524;stroke-width:1.7;stroke-linecap:round;transition:opacity .25s}
.sk-bot .talk{fill:#3a2524;opacity:0;transform-box:fill-box;transform-origin:center}
.sk-bot .mote{fill:#fff3d6;opacity:0;transition:opacity .4s}
/* listen: leans in, eyes open a little, the halo warms and breathes */
.sk-bot.is-listen .lean{transform:rotate(6deg)}
.sk-bot.is-listen .eye{transform:scale(1.12,1.2)}
.sk-bot.is-listen .halo{opacity:1;transform:scale(1);animation:sicak-breathe 2.6s ease-in-out infinite}
.sk-bot.is-listen .bob{animation-duration:3.8s}
/* think: eyes up to one side, the mouth rests, one mote of light circles it */
.sk-bot.is-think{--lx:2.5px;--ly:-2.5px}
.sk-bot.is-think .eye{transform:scale(.92,.7)}
.sk-bot.is-think .mouth{opacity:.35}
.sk-bot.is-think .lean{transform:rotate(-4deg)}
.sk-bot.is-think .orbit{animation:sicak-orbit 1.6s linear infinite;transform-box:view-box;transform-origin:28px 28px}
.sk-bot.is-think .mote{opacity:1}
.sk-bot.is-think .halo{opacity:.7;transform:scale(.86)}
/* speak: a small round mouth that moves, eyes soften */
.sk-bot.is-speak .mouth{opacity:0}
.sk-bot.is-speak .talk{opacity:1;animation:sicak-talk .46s ease-in-out infinite}
.sk-bot.is-speak .eye{transform:scale(1,.9)}
.sk-bot.is-speak .halo{opacity:.75;transform:scale(.9)}
/* travel: it stretches into the move and looks where it goes */
.sk-bot.is-travel .bob{animation:none}
.sk-bot.is-travel .lean{transform:rotate(var(--sk-tilt,0deg));transition-duration:.25s}
.sk-bot.is-travel .sq{transform:scale(.95,1.06)}
.sk-bot.is-travel .sq,.sk-bot.is-settle .sq,.sk-bot.is-nod .sq{transition:transform .25s var(--o-e-move)}
.sk-bot.is-settle .sq{animation:sicak-settle .5s var(--o-e-move)}
/* nod: a small glad dip, eyes turn into soft arcs */
.sk-bot.is-nod .bob{animation:sicak-nod .5s var(--o-e-move)}
.sk-bot.is-nod .eye,.sk-bot.is-nod .glint{opacity:0}
.sk-bot.is-nod .happy{opacity:1}
.sk-bot.is-nod .cheek{opacity:.55}
@keyframes sicak-bob{50%{transform:translateY(-2px) rotate(-2deg)}}
@keyframes sicak-blink{0%,93%,100%{transform:scaleY(1)}95.5%{transform:scaleY(.1)}}
@keyframes sicak-breathe{50%{transform:scale(1.13);opacity:.62}}
@keyframes sicak-orbit{to{transform:rotate(360deg)}}
@keyframes sicak-talk{0%,100%{transform:scale(1,.45)}50%{transform:scale(1,1)}}
@keyframes sicak-settle{0%{transform:scale(1.08,.9)}55%{transform:scale(.97,1.04)}100%{transform:none}}
@keyframes sicak-nod{40%{transform:translateY(3px) rotate(2deg)}100%{transform:none}}
@media (prefers-reduced-motion:reduce){.sk-bot .bob,.sk-bot .eyes,.sk-bot.is-listen .halo,.sk-bot.is-think .orbit,.sk-bot.is-speak .talk{animation:none}}
`;

  /* ---------- the background: a room at dusk, low sun through a window ----------
     A warm wall where the light falls and a violet shade below; four soft panes of window light lie on the wall
     in the empty top; a shaft runs to them from the window off-screen, with dust turning slowly in it; a fine
     quiet grain over all. The light is the app's mood: it brightens and leans in while you speak, stills and
     breathes while it thinks, draws back while a thing is open, and where a thing settles a little dust lifts. */
  const background = {
    create(layer, ctx) {
      const cv = layer.canvas, g = cv.getContext('2d');
      let W = 390, H = 780, D = 1, grain = null, panes = null, PW = 0, PH = 0;
      const hour = new Date().getHours();
      const night = hour >= 21 || hour < 6 ? 1 : 0;           // late: the same room, a little dimmer and rosier
      const L = {pk: 1, tpk: 1, k: 1, tk: 1, x: 0, tx: 0, y: 0, ty: 0, still: 0, tstill: 0, wind: 0, lean: 0, tlean: 0};
      const motes = [], puffs = [], glows = [];
      let seed = 7;
      const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
      // the beam geometry (in css px), recomputed on resize
      let B = null;
      function geometry() {
        // panes centre on the upper right of the wall, in the empty top third
        const cx = W * .66, cy = Math.min(H * .15, 140), pw = Math.min(W * .25, 120), ph = pw * 1.18;
        // the window is off-screen at the upper left; the shaft runs from it to the panes
        B = {cx, cy, pw, ph, sx: -W * .25, sy: -H * .16};
      }
      function makeGrain() {
        const n = document.createElement('canvas'); n.width = n.height = 192;
        const c = n.getContext('2d'), img = c.createImageData(192, 192);
        for (let i = 0; i < img.data.length; i += 4) {
          const v = 120 + Math.random() * 135;
          img.data[i] = v; img.data[i + 1] = v * .94; img.data[i + 2] = v * .88; img.data[i + 3] = Math.random() < .5 ? 0 : 11;
        }
        c.putImageData(img, 0, 0);
        grain = n;
      }
      // the light itself (the shaft and the four panes) is softened once into an offscreen canvas at half
      // resolution; shadow-blur gives soft edges everywhere, and each frame only draws the image with an alpha
      const M = 80, S = .5;
      function makePanes() {
        PW = Math.ceil((W + M * 2) * S); PH = Math.ceil((H * .62 + M) * S);
        panes = document.createElement('canvas'); panes.width = PW; panes.height = PH;
        const c = panes.getContext('2d');
        const soft = (blur, col, draw) => { c.save(); c.translate(-20000, 0); c.shadowOffsetX = 20000 * 1; c.shadowBlur = blur * S; c.shadowColor = col; c.fillStyle = '#000'; draw(); c.restore(); };
        const X = x => (x + M) * S, Y = y => (y + M) * S;
        // the shaft: from the window off-screen to the panes, widening, fading near the window
        const a0 = shaftPt(0, 0), a1 = shaftPt(0, 1), b0 = shaftPt(1, -.08), b1 = shaftPt(1, 1.08);
        soft(70, 'rgba(255,196,140,.34)', () => { c.beginPath(); c.moveTo(X(a0.x), Y(a0.y)); c.lineTo(X(b0.x), Y(b0.y)); c.lineTo(X(b1.x), Y(b1.y)); c.lineTo(X(a1.x), Y(a1.y)); c.closePath(); c.fill(); });
        // the panes on the wall, slanted the way the low sun comes in
        const gap = B.pw * .11, w = (B.pw - gap) / 2, h = (B.ph - gap) / 2;
        soft(15, 'rgba(255,200,138,1)', () => {
          c.translate(X(B.cx), Y(B.cy)); c.transform(1, .1, -.3, 1, 0, 0);
          for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) {
            const x = (-B.pw / 2 + i * (w + gap)) * S, y = (-B.ph / 2 + j * (h + gap)) * S;
            c.beginPath(); c.roundRect ? c.roundRect(x, y, w * S, h * S, 6 * S) : c.rect(x, y, w * S, h * S); c.fill();
          }
        });
      }
      // the wall and its grain at device resolution: one blit per frame
      let room = null;
      function makeRoom() {
        room = document.createElement('canvas'); room.width = cv.width || Math.round(W * D); room.height = cv.height || Math.round(H * D);
        const c = room.getContext('2d');
        const bg = c.createLinearGradient(0, 0, 0, room.height);
        bg.addColorStop(0, night ? '#271a22' : '#2c1b20'); bg.addColorStop(.3, '#22161c'); bg.addColorStop(.62, '#1a131b'); bg.addColorStop(1, '#14111b');
        c.fillStyle = bg; c.fillRect(0, 0, room.width, room.height);
        c.fillStyle = c.createPattern(grain, 'repeat'); c.fillRect(0, 0, room.width, room.height);
      }
      function seedMotes() {
        motes.length = 0;
        for (let i = 0; i < 46; i++) motes.push({u: rnd(), v: rnd(), z: .35 + rnd() * .65, ph: rnd() * 6.28, sp: .4 + rnd() * .6});
      }
      geometry(); makeGrain(); seedMotes();
      // where along / across the shaft a point is: u along (0 window → 1 panes), v across (0..1)
      function shaftPt(u, v, t) {
        const ax = B.sx, ay = B.sy, bx = B.cx, by = B.cy;
        const px = ax + (bx - ax) * u, py = ay + (by - ay) * u;
        const nx = -(by - ay), ny = bx - ax, nl = Math.hypot(nx, ny);
        const half = (14 + u * B.pw * .95) * (v - .5) * 2;
        return {x: px + nx / nl * half, y: py + ny / nl * half};
      }
      let ready = false;
      return {
        resize(w, h, dpr) { W = w; H = h; D = dpr; geometry(); makePanes(); room = null; ready = true; },
        event(type, d) {
          if (type === 'listening') { L.tk = d.on ? 1.45 : 1; L.tlean = d.on ? 1 : 0; }
          if (type === 'thinking') L.tstill = d.on ? 1 : 0;
          if (type === 'pop') L.tk = d.open ? .62 : 1;
          if (type === 'stage') { L.tpk = d.open ? .5 : 1; L.tx = d.open ? W * .06 : 0; L.ty = d.open ? -H * .05 : 0; L.tk = d.open ? 1.12 : 1; if (!d.open) { L.tlean = 0; L.tstill = 0; } }
          if (type === 'scene' && d.to === 'home') { L.tk = 1; L.tpk = 1; L.tx = 0; L.ty = 0; }
          if ((type === 'spread' || type === 'gather')) L.wind += type === 'spread' ? .9 : -.9;
          if (type === 'settle' && d.x != null) {
            if (glows.length < 5) glows.push({x: d.x, y: d.y, t: 0});
            for (let i = 0; i < 7 && puffs.length < 40; i++) puffs.push({x: d.x - 30 + rnd() * 60, y: d.y + 6 - rnd() * 12, vx: (rnd() - .5) * 14, vy: -10 - rnd() * 16, t: 0, life: 1.6 + rnd() * 1.2, r: .7 + rnd() * .9});
          }
        },
        frame(t, dt, p) {
          if (!ready) { geometry(); makePanes(); ready = true; }
          const still = ctx.reduced;
          const k = still ? 1 : Math.min(1, dt * 1.8);
          L.k += (L.tk - L.k) * k; L.pk += (L.tpk - L.pk) * k; L.x += (L.tx - L.x) * k; L.y += (L.ty - L.y) * k;
          L.still += (L.tstill - L.still) * k; L.lean += (L.tlean - L.lean) * k;
          L.wind *= still ? 0 : Math.max(0, 1 - dt * 1.4);
          const dim = night ? .82 : 1;
          g.setTransform(D, 0, 0, D, 0, 0);
          // the room (warm wall above, a violet dusk shade below) with its fine grain, cached once per size
          if (!room) makeRoom();
          g.setTransform(1, 0, 0, 1, 0, 0); g.drawImage(room, 0, 0); g.setTransform(D, 0, 0, D, 0, 0);
          // a slow cloud passing the sun: the light breathes over ~23 s, gently
          const cloud = still ? 1 : .9 + .1 * Math.sin(t * .27) * Math.sin(t * .11 + 1);
          const think = 1 + L.still * .12 * Math.sin(t * 2.4);
          const K = L.k * cloud * think * dim;
          const home = layer.root.querySelector('.o-home'), sc = home ? Math.min(1, home.scrollTop / 520) : 0;
          const px = (p.x / W - .5) * 6, cx = B.cx + L.x + px, cy = B.cy + L.y;
          // the warm wash of the low sun around the panes
          const wr = Math.max(W, H) * .62;
          const wg = g.createRadialGradient(cx, cy, 0, cx, cy, wr);
          wg.addColorStop(0, `rgba(255,178,126,${.15 * K})`); wg.addColorStop(.32, `rgba(240,150,128,${.065 * K})`); wg.addColorStop(1, 'rgba(190,130,160,0)');
          g.fillStyle = wg; g.fillRect(0, 0, W, H);
          const br = B.pw * 1.5, bl = g.createRadialGradient(cx, cy, 0, cx, cy, br);
          bl.addColorStop(0, `rgba(255,190,128,${.1 * K})`); bl.addColorStop(1, 'rgba(255,190,128,0)');
          g.fillStyle = bl; g.fillRect(cx - br, cy - br, br * 2, br * 2);
          // the shaft from the window off-screen to the panes
          g.save();
          g.globalCompositeOperation = 'lighter';
          if (panes) { g.globalAlpha = Math.min(1, .34 * K * L.pk * (1 - sc * .5)); g.drawImage(panes, -M + L.x + px, -M + L.y, PW / S, PH / S); g.globalAlpha = 1; }
          // dust in the beam: slow, lit only where the light is
          const sp = still ? 0 : (1 - L.still * .75) * (1 + L.lean * .6);
          for (const m of motes) {
            m.u += dt * sp * .006 * m.sp; m.v += dt * sp * (.004 * Math.sin(t * .3 + m.ph) + L.wind * .01);
            if (m.u > 1.02) m.u -= 1; if (m.v > 1) m.v -= 1; if (m.v < 0) m.v += 1;
            const q = shaftPt(m.u, m.v); q.x += L.x; q.y += L.y;
            const wob = still ? 0 : Math.sin(t * .6 * m.sp + m.ph) * 3;
            const edge = Math.sin(m.v * Math.PI), along = Math.min(1, m.u * 2.2) * (m.u > .92 ? (1.02 - m.u) * 10 : 1);
            const tw = .6 + .4 * Math.sin(t * 1.3 * m.sp + m.ph * 2);
            const al = .34 * edge * along * tw * m.z * Math.min(1.5, K);
            if (al < .01) continue;
            g.fillStyle = `rgba(255,236,206,${al})`;
            g.beginPath(); g.arc(q.x + wob + px * m.z, q.y + wob * .4, .55 + m.z * 1.05, 0, 6.283); g.fill();
          }
          g.restore();
          // where a thing settled: a soft warm glow, a little dust lifting
          for (let i = glows.length - 1; i >= 0; i--) {
            const o = glows[i]; o.t += still ? 1 : dt; const q = o.t / 1.3;
            if (q >= 1) { glows.splice(i, 1); continue; }
            const r = 40 + q * 60, gg = g.createRadialGradient(o.x, o.y, 0, o.x, o.y, r);
            gg.addColorStop(0, `rgba(255,214,170,${.09 * Math.sin(q * Math.PI)})`); gg.addColorStop(1, 'rgba(255,214,170,0)');
            g.fillStyle = gg; g.fillRect(o.x - r, o.y - r, r * 2, r * 2);
          }
          for (let i = puffs.length - 1; i >= 0; i--) {
            const m = puffs[i]; m.t += still ? m.life : dt;
            if (m.t >= m.life) { puffs.splice(i, 1); continue; }
            m.x += m.vx * dt; m.y += m.vy * dt; m.vy *= 1 - dt * .6; m.vx *= 1 - dt * .8;
            const q = m.t / m.life;
            g.fillStyle = `rgba(255,232,200,${.5 * Math.sin(Math.min(1, q * 4) * Math.PI / 2) * (1 - q)})`;
            g.beginPath(); g.arc(m.x, m.y, m.r, 0, 6.283); g.fill();
          }
        },
        destroy() { g.setTransform(1, 0, 0, 1, 0, 0); g.clearRect(0, 0, cv.width, cv.height); motes.length = puffs.length = glows.length = 0; }
      };
    }
  };

  /* ---------- the bot ---------- */
  const SVG = '<svg viewBox="0 0 56 56" aria-hidden="true"><defs>'
    + '<radialGradient id="sicak-body" cx="36%" cy="28%" r="78%"><stop offset="0" stop-color="#fff1cf"/><stop offset=".5" stop-color="#fbd3a4"/><stop offset="1" stop-color="#ec9f86"/></radialGradient>'
    + '<radialGradient id="sicak-halo" cx="50%" cy="50%" r="50%"><stop offset=".45" stop-color="rgba(255,206,150,.34)"/><stop offset="1" stop-color="rgba(255,190,140,0)"/></radialGradient></defs>'
    + '<circle class="halo" cx="28" cy="30" r="29"/>'
    + '<g class="bob"><g class="lean"><g class="sq">'
    + '<path class="body" d="M28 7.5c12.4 0 21.5 8.6 21.5 21 0 12-8.6 20.5-21.5 20.5S6.5 40.5 6.5 28.5C6.5 16.1 15.6 7.5 28 7.5z"/>'
    + '<path class="rim" d="M14.5 17.5c2.6-3.7 6.6-6 11-6.6"/>'
    + '<g class="face">'
    + '<ellipse class="cheek" cx="15.6" cy="33.2" rx="3.6" ry="2.3"/><ellipse class="cheek" cx="40.4" cy="33.2" rx="3.6" ry="2.3"/>'
    + '<g class="eyes"><ellipse class="eye" cx="21.4" cy="26.6" rx="2.7" ry="3.9"/><ellipse class="eye" cx="34.6" cy="26.6" rx="2.7" ry="3.9"/>'
    + '<circle class="glint" cx="22.4" cy="25" r=".95"/><circle class="glint" cx="35.6" cy="25" r=".95"/></g>'
    + '<path class="happy" d="M18.4 27.6q3-3.8 6 0M31.6 27.6q3-3.8 6 0"/>'
    + '<path class="mouth" d="M25.3 33.4q2.7 2.3 5.4 0"/><ellipse class="talk" cx="28" cy="34.2" rx="2.3" ry="1.9"/>'
    + '</g></g></g></g>'
    + '<g class="orbit"><circle class="mote" cx="28" cy="3" r="1.7"/></g></svg>';

  const bot = {
    create(host, ctx) {
      const el = document.createElement('span');
      el.className = 'sk-bot';
      el.innerHTML = SVG;
      host.appendChild(el);
      let st = 'idle', once = 0, look = 0;
      const cls = extra => { el.className = 'sk-bot is-' + st + (extra ? ' is-' + extra : ''); };
      cls();
      // idle curiosity: now and then it glances somewhere and back (never while busy)
      const glance = () => {
        look = setTimeout(() => {
          if (st === 'idle' && !ctx.reduced) {
            el.style.setProperty('--lx', ((Math.random() < .5 ? -1 : 1) * (1.2 + Math.random() * 1.2)).toFixed(1) + 'px');
            el.style.setProperty('--ly', (Math.random() * 1.6 - .6).toFixed(1) + 'px');
            setTimeout(() => { el.style.removeProperty('--lx'); el.style.removeProperty('--ly'); }, 1400);
          }
          glance();
        }, 5200 + Math.random() * 5000);
      };
      glance();
      return {
        set(state, info) {
          if (state === 'nod' || state === 'settle') {
            clearTimeout(once); cls(state);
            once = setTimeout(() => { el.style.removeProperty('--lx'); el.style.removeProperty('--ly'); cls(); }, state === 'nod' ? 620 : 520);
            return;
          }
          if (state === 'travel') {
            const dx = info && info.to ? info.to.x - info.from.x : 0, dy = info && info.to ? info.to.y - info.from.y : 0;
            el.style.setProperty('--sk-tilt', Math.max(-12, Math.min(12, dx / 18)).toFixed(1) + 'deg');
            el.style.setProperty('--lx', Math.max(-2.5, Math.min(2.5, dx / 40)).toFixed(1) + 'px');
            el.style.setProperty('--ly', Math.max(-2, Math.min(2, dy / 60)).toFixed(1) + 'px');
            cls('travel'); return;
          }
          st = state;
          if (st !== 'think') { el.style.removeProperty('--lx'); el.style.removeProperty('--ly'); }
          cls();
        },
        destroy() { clearTimeout(once); clearTimeout(look); el.remove(); }
      };
    }
  };

  /* ---------- motion: the defaults, with a softer, warmer landing ---------- */
  const motion = {
    // a closed thing settles with a small glad pulse in its mark
    settle(el, from) {
      const c = this;
      const p = c.defaults.settle.call(c, el, from);
      if (!c.reduced) {
        const dot = el.querySelector('.o-mark-dot');
        if (dot) dot.animate([{boxShadow: '0 0 0 0 rgba(255,220,170,.45)'}, {boxShadow: '0 0 0 9px rgba(255,220,170,0)'}], {duration: c.dur('quick') * 2.2, easing: c.ease('enter')});
      }
      return p;
    },
    // a new thing arrives from the bot and sits down softly: a little over, a little under, still
    land(el, from) {
      const c = this;
      const to = c.rel(el);
      if (c.reduced) return el.animate([{opacity: 0}, {opacity: 1}], {duration: c.dur('quick')}).finished.catch(() => {});
      const fx = from ? from.x + from.w / 2 - (to.x + to.w / 2) : 0, fy = from ? from.y + from.h / 2 - (to.y + to.h / 2) : -10;
      return el.animate([
        {transform: `translate(${fx}px,${fy}px) scale(.3)`, opacity: 0},
        {transform: 'translate(0,-3px) scale(1.03)', opacity: 1, offset: .62},
        {transform: 'translate(0,1px) scale(.992,1.004)', offset: .84},
        {transform: 'none', opacity: 1}], {duration: c.dur('travel') * .9, easing: c.ease('move')}).finished.catch(() => {});
    },
    // a word rises into the light
    word(el) {
      const c = this;
      if (c.reduced) return el.animate([{opacity: 0}, {opacity: 1}], {duration: c.dur('word')}).finished.catch(() => {});
      return el.animate([{opacity: 0, transform: 'translateY(.28em) scale(.985)', filter: 'blur(3px)'}, {opacity: 1, transform: 'none', filter: 'blur(0px)'}],
        {duration: c.dur('word'), easing: c.ease('enter')}).finished.catch(() => {});
    }
  };

  OLI.theme({id: ID, name: 'Sıcak', tokens, css, background, bot, motion, words: {listening: 'anlat, dinliyorum', typeHint: 'yaz…', botLabel: 'Asistan'}});
})();
