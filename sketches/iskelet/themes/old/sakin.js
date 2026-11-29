/* Offload İskelet — theme "Sakin" (from round 1 "Su").
   Feeling: you arrive tense and are let down into still, deep water. You look up at slow light.
   Things float on it like leaves and lily pads: real, separate objects with weight, each with
   its own pond colour (reed, pollen, lily, mist, dusk, shore). The water is the material and it
   answers: a ripple where a thing settles, light gathering while you speak, stillness while the
   bot thinks, release when it understands. Motion drifts and settles like a leaf on water,
   but starts fast, so frequent actions still feel quick.
   Intended iOS face: Avenir Next (Medium for display, Regular / Demi Bold for text). Here: Inter.
   Background: a WebGL caustic shader at device resolution with fine film grain; a 2D fallback. */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  // the pond colours; the six tag slots keep their structural names
  const C = {
    shore: '#d9c49e',   // sand
    lily: '#ebb3a3',    // peach
    reed: '#a2d2aa',    // sage
    pollen: '#e8d590',  // butter
    mist: '#9fc8d8',    // sky
    dusk: '#bcabe2',    // lilac
    sun: '#efe2ae', jade: '#cfe9dc'
  };

  const tokens = {
    ink: '#04100d', fg: '#eaf3ee', 'fg-2': 'rgba(234,243,238,.76)', 'fg-3': 'rgba(234,243,238,.57)', 'fg-4': 'rgba(234,243,238,.33)',
    surface: 'rgba(24,56,48,.8)', 'surface-2': '#10281f', 'surface-3': '#1d3e35',
    line: 'rgba(214,240,226,.08)', 'line-2': 'rgba(214,240,226,.17)', scrim: 'rgba(2,10,8,.5)', accent: C.sun,
    'tag-sand': C.shore, 'tag-peach': C.lily, 'tag-sage': C.reed, 'tag-butter': C.pollen, 'tag-sky': C.mist, 'tag-lilac': C.dusk,
    'font-ui': '"Avenir Next", Avenir, Inter, system-ui, sans-serif',
    'font-display': '"Avenir Next", Avenir, "Inter Display", Inter, system-ui, sans-serif',
    'font-lyric': '"Avenir Next", Avenir, "Inter Display", Inter, system-ui, sans-serif',
    'fs-micro': '11px', 'fs-small': '13px', 'fs-body': '15px', 'fs-title': '17px', 'fs-lead': '20px', 'fs-display': '33px', 'fs-lyric': '29px', 'fs-lyric-old': '20px',
    'fw-body': '420', 'fw-strong': '600', 'fw-display': '500', 'lh-body': '1.42', 'lh-tight': '1.12', 'track-display': '-.022em',
    u: '4px', gutter: '20px', 'r-thing': '18px', 'r-work': '22px', 'r-pop': '30px', 'r-menu': '22px', 'r-join': '5px', 'r-ctl': '999px',
    blur: '18px',
    'depth-1': 'inset 0 1px 0 rgba(226,250,238,.10), inset 0 -1px 0 rgba(0,8,5,.35), 0 0 0 1px rgba(196,236,216,.045), 0 12px 24px -14px rgba(0,6,4,.9)',
    'depth-2': 'inset 0 1px 0 rgba(226,250,238,.11), 0 0 0 1px rgba(196,236,216,.06), 0 44px 80px -26px rgba(0,5,3,.9)',
    'depth-3': '0 18px 40px -14px rgba(0,5,3,.8)',
    'hl-h': '.15em',
    'd-quick': '260ms', 'd-pop': '400ms', 'd-stack': '460ms', 'd-travel': '760ms', 'd-word': '300ms', 'd-think': '1700ms',
    // fast start, long tail: water takes its time to be still, but answers at once
    'e-move': 'cubic-bezier(.22,.61,.24,1)', 'e-enter': 'cubic-bezier(.16,.84,.3,1)', 'e-exit': 'cubic-bezier(.45,0,.7,.4)', 'e-spring': 'cubic-bezier(.34,1.3,.5,1)',
    'bot-size': '56px'
  };

  // a meaning stack shows the colours of what is inside as a few drops (generated, three slots × six colours)
  const TAGS = ['sand', 'peach', 'sage', 'butter', 'sky', 'lilac'];
  let dropRules = '';
  for (let i = 1; i <= 3; i++) for (const t of TAGS)
    dropRules += `.o-stack:has(>.o-stack-body>.o-stack-inner>:nth-child(${i} of .o-thing,.o-done,.o-dropped)[style*="tag-${t}"]){--sk${i}:var(--o-tag-${t})}\n`;

  const css = `
&{--sk1:transparent;--sk2:transparent;--sk3:transparent;--sk-bot:${C.jade};--sk-row:linear-gradient(180deg,rgba(32,66,62,.86),rgba(21,47,45,.86))}
button:focus-visible{outline:2px solid rgba(239,226,174,.7);outline-offset:2px}
.sk-water,.sk-grain{position:absolute;inset:0;width:100%;height:100%;display:block}
.sk-grain{opacity:.55;mix-blend-mode:soft-light}

/* overview: substance, not hairline */
.o-date{color:rgba(207,233,220,.62);letter-spacing:.03em;font-weight:560}
.o-sentence{font-weight:500;color:#f1f7f3;text-shadow:0 1px 18px rgba(2,12,9,.55)}
.o-sub{color:var(--o-fg-2)}
.o-label{color:rgba(159,200,216,.78);letter-spacing:.11em;padding-left:4px}
.o-past-line{display:flex;align-items:center;gap:10px;color:var(--o-fg-3);padding-left:4px}
.o-past-line::before{content:"";flex:none;width:6px;height:6px;border-radius:50%;background:${C.dusk};opacity:.6;box-shadow:0 0 8px rgba(188,171,226,.45)}

/* the shape of the day: a small sun says "now", then the fixed hours */
.o-shape-line{padding-left:18px;color:var(--o-fg-2)}
.o-shape-line::before{content:"";position:absolute;left:3px;top:50%;width:7px;height:7px;margin-top:-3.5px;border-radius:50%;
  background:radial-gradient(circle at 38% 34%,#fffbe8 0 20%,${C.sun} 60%);box-shadow:0 0 10px 2px rgba(239,226,174,.32)}
.o-shape-time{color:#f1f7f3}
.o-shape-sep{color:rgba(159,200,216,.5)}
.o-rail-row::before{background:linear-gradient(rgba(159,200,216,.32),rgba(159,200,216,.18))}
.o-rail-row::after{background:var(--o-ink);box-shadow:inset 0 0 0 1.5px rgba(159,200,216,.45)}
.o-rail-row.is-fixed::after{background:${C.mist};box-shadow:0 0 8px rgba(159,200,216,.35)}
.o-rail-row.is-now::after{background:${C.sun};box-shadow:0 0 0 4px rgba(239,226,174,.12),0 0 12px rgba(239,226,174,.5)}
.o-rail-row.is-now .o-rail-text{color:${C.sun}}
.o-rail-row.is-free .o-rail-text{color:rgba(159,200,216,.75)}

/* a thing: a leaf on the water — a calm solid with an edge, a shadow, and its colour at the stem */
.o-thing{background:linear-gradient(100deg,color-mix(in srgb,var(--o-c) 20%,transparent) 0,transparent 48%),var(--sk-row);min-height:52px;
  transition:background-color var(--o-d-quick),box-shadow var(--o-d-quick)}
.o-small .o-thing-title{font-weight:560}
.o-thing-meta{color:var(--o-fg-3)}
.o-work,.o-share{background:linear-gradient(100deg,color-mix(in srgb,var(--o-c) 18%,transparent) 0,transparent 50%),linear-gradient(180deg,rgba(34,73,62,.86),rgba(21,51,43,.86))}
.o-share .o-thing-title,.o-work .o-thing-title{font-weight:600;letter-spacing:-.008em}
.o-share .o-thing-meta{color:var(--o-fg-2)}
.o-thing.is-soon .o-thing-meta{color:rgba(232,213,144,.86)}
.o-thing.is-passed .o-thing-meta{color:rgba(188,171,226,.9)}
/* no date, kept in today: not a leaf but a reflection — a thin water film, quieter, resting */
.o-thing.is-quiet{background:linear-gradient(90deg,rgba(159,200,216,.075),rgba(159,200,216,.02) 70%);box-shadow:inset 0 0 0 1px rgba(159,200,216,.11)}
.o-thing.is-quiet .o-thing-title{color:var(--o-fg-2)}
.o-thing.is-quiet .o-thing-meta{color:rgba(159,200,216,.78)}
.o-thing.is-quiet .o-mark-dot{background:radial-gradient(circle,rgba(159,200,216,.6) 0 1.6px,transparent 2.2px);box-shadow:inset 0 0 0 1.5px rgba(159,200,216,.42)}
.o-thing.is-quiet.is-soon .o-thing-meta{color:rgba(232,213,144,.86)}
.o-pinned .o-thing,.o-pinned .o-done,.o-pinned .o-dropped{background:transparent;box-shadow:none}

/* the mark: a small bowl of the thing's colour that fills like a drop */
.o-mark .o-mark-dot{width:17px;height:17px;background:radial-gradient(circle at 50% 72%,color-mix(in srgb,var(--o-c) 22%,transparent),transparent 70%);
  box-shadow:inset 0 0 0 1.75px var(--o-c),inset 0 2px 3px rgba(0,8,5,.45),0 0 12px -3px color-mix(in srgb,var(--o-c) 55%,transparent)}
.o-step.is-done .o-mark-dot,.o-done>.o-mark-dot{background:radial-gradient(circle at 34% 30%,rgba(255,255,248,.92) 0 11%,var(--o-c) 46%,color-mix(in srgb,var(--o-c) 55%,#04100d) 100%);
  box-shadow:0 0 10px -1px color-mix(in srgb,var(--o-c) 50%,transparent);opacity:1}
@media (hover:hover){
  .o-mark:hover .o-mark-dot{box-shadow:inset 0 0 0 1.75px var(--o-c),0 0 0 6px color-mix(in srgb,var(--o-c) 12%,transparent),0 0 14px -2px var(--o-c)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name{color:#fff}
  .o-menu-part:hover:not(:disabled):not(.is-chosen){background:linear-gradient(180deg,#2b5660,#21474f)}
  .o-ctl:hover{color:var(--o-fg)}
  .o-done:hover .o-done-title,.o-dropped:hover .o-done-title{color:var(--o-fg-2)}
}

/* the three quiet forms, told apart at a glance */
.o-done,.o-dropped{min-height:44px;color:var(--o-fg-3)}
.o-done>.o-mark-dot,.o-dropped>.o-mark-dot{width:14px;height:14px;margin:0 17px 0 15px}
.o-done .o-done-note{color:rgba(162,210,170,.7)}
/* a closed share: today's half of the drop is full, the work goes on */
.o-done.is-share{color:var(--o-fg-2)}
.o-done.is-share>.o-mark-dot{background:linear-gradient(90deg,var(--o-c) 0 50%,transparent 50%);box-shadow:inset 0 0 0 1.5px var(--o-c),0 0 10px -2px var(--o-c)}
.o-done.is-share .o-done-note{color:rgba(159,200,216,.85)}
/* dropped: an open ring — let go, drifting off */
.o-dropped>.o-mark-dot{height:14px;border-radius:50%;background:conic-gradient(from 35deg,transparent 0 16%,rgba(188,171,226,.6) 16% 100%);
  -webkit-mask:radial-gradient(circle,transparent 5.3px,#000 5.6px);mask:radial-gradient(circle,transparent 5.3px,#000 5.6px);box-shadow:none;opacity:1}
.o-dropped .o-done-title{color:var(--o-fg-4);text-decoration:line-through;text-decoration-color:rgba(188,171,226,.45);text-decoration-thickness:1px}
.o-dropped .o-done-note{color:rgba(188,171,226,.7)}

/* the pinned work: a lily pad, larger and deeper, its colour across the top */
.o-pinned{background:linear-gradient(180deg,color-mix(in srgb,var(--o-c) 14%,rgba(31,68,58,.9)) 0,rgba(22,52,44,.9) 74px,rgba(17,43,37,.9));
  box-shadow:inset 0 1px 0 rgba(226,250,238,.12),inset 0 0 0 1px color-mix(in srgb,var(--o-c) 12%,transparent),0 18px 34px -16px rgba(0,6,4,.95);padding-bottom:6px}
.o-pinned-head{padding:16px 18px 0}
.o-pinned-title{color:color-mix(in srgb,var(--o-c) 50%,var(--o-fg));font-weight:600}
.o-pinned-meta{color:var(--o-fg-3)}
.o-pinned.is-quiet .o-pinned-title{color:color-mix(in srgb,var(--o-c) 40%,var(--o-fg-2))}
/* the band: pebbles of days; done ones are full of colour, today glows like the sun on it */
.o-band{height:7px;gap:3px;margin:12px 18px 2px}
.o-band-cell{border-radius:4px;background:rgba(200,236,218,.09);box-shadow:inset 0 1px 1px rgba(0,8,5,.4)}
.o-band-cell.is-done{background:linear-gradient(180deg,color-mix(in srgb,var(--o-c) 80%,#fff),var(--o-c));box-shadow:0 0 8px -1px color-mix(in srgb,var(--o-c) 55%,transparent)}
.o-band-cell.is-today{background:rgba(239,226,174,.13);box-shadow:inset 0 0 0 1px rgba(239,226,174,.6),0 0 10px -1px rgba(239,226,174,.4)}
.o-band-cell b,.o-minibar-cell b{background:linear-gradient(90deg,var(--o-c),${C.sun})}
.o-band-cell.is-full{background:linear-gradient(90deg,var(--o-c),${C.sun})}

/* stacks: leaves lying on each other, the drops of what is inside at the stem */
.o-stack-title{padding-left:44px;min-height:58px;background:linear-gradient(100deg,color-mix(in srgb,var(--sk1) 14%,transparent) 0,transparent 46%),var(--sk-row)}
.o-stack-title::before{content:"";position:absolute;left:11px;top:50%;width:22px;height:22px;margin-top:-11px;pointer-events:none;
  background:radial-gradient(circle,var(--sk1) 0 4.2px,transparent 4.9px),radial-gradient(circle,var(--sk2) 0 3.6px,transparent 4.3px),radial-gradient(circle,var(--sk3) 0 3px,transparent 3.7px);
  background-size:10px 10px,9px 9px,8px 8px;background-repeat:no-repeat;background-position:2px 3px,11px 7px,5px 12px;
  filter:drop-shadow(0 0 3px rgba(207,233,220,.18));transition:background-position var(--o-d-stack) var(--o-e-move),opacity var(--o-d-stack)}
.o-stack.is-open:not(.is-gathering)>.o-stack-title::before{background-position:0 0,13px 5px,4px 14px;opacity:.75}
.o-stack[data-n="0"]>.o-stack-title::before{opacity:.35}
.o-stack-title::after{content:"";position:absolute;inset:0;border-radius:inherit;z-index:-1;pointer-events:none;
  box-shadow:0 5px 0 -3px rgba(28,62,53,.9),0 10px 0 -7px rgba(22,50,43,.75);transition:opacity var(--o-d-stack) var(--o-e-move),transform var(--o-d-stack) var(--o-e-move)}
.o-stack[data-n="2"]>.o-stack-title::after{box-shadow:0 5px 0 -3px rgba(28,62,53,.9)}
.o-stack[data-n="1"]>.o-stack-title::after,.o-stack[data-n="0"]>.o-stack-title::after{opacity:0}
.o-stack:not(.is-open){margin-bottom:8px}
.o-stack.is-open:not(.is-gathering)>.o-stack-title::after{opacity:0;transform:translateY(-6px)}
.o-stack-name{font-weight:600}
.o-stack-count{color:var(--o-fg-3)}
.o-stack-inner{padding-left:10px}
.o-stack-chev{color:rgba(207,233,220,.5)}
/* Teslimler: raised and warm, a little dial of pollen light — deadlines, counted down */
.o-stack-due>.o-stack-title{background:linear-gradient(100deg,rgba(232,213,144,.16) 0,transparent 52%),linear-gradient(180deg,rgba(36,70,58,.88),rgba(23,51,42,.88))}
.o-stack-due>.o-stack-title::before{left:13px;width:18px;height:18px;margin-top:-9px;border-radius:50%;background:conic-gradient(from 0deg,rgba(232,213,144,.85) 0 30%,rgba(232,213,144,.18) 30% 100%);
  -webkit-mask:radial-gradient(circle,transparent 5.6px,#000 6.2px);mask:radial-gradient(circle,transparent 5.6px,#000 6.2px);filter:drop-shadow(0 0 4px rgba(232,213,144,.45))}
.o-stack-due.is-open:not(.is-gathering)>.o-stack-title::before{opacity:.8}
.o-stack-due .o-stack-count{color:rgba(232,213,144,.9)}
/* Bekleyenler: sunk, cool and still — pebbles resting on the floor of the pond */
.o-stack-wait>.o-stack-title{background:linear-gradient(180deg,rgba(6,22,19,.55),rgba(10,30,26,.5));box-shadow:inset 0 2px 8px rgba(0,6,4,.55),inset 0 0 0 1px rgba(159,200,216,.12)}
.o-stack-wait>.o-stack-title::before{left:11px;width:24px;height:12px;margin-top:-3px;
  background:radial-gradient(ellipse at 50% 60%,rgba(159,200,216,.72) 0 58%,transparent 66%),radial-gradient(ellipse at 50% 60%,rgba(159,200,216,.5) 0 58%,transparent 66%),radial-gradient(ellipse at 50% 60%,rgba(159,200,216,.34) 0 58%,transparent 66%),
    linear-gradient(90deg,transparent,rgba(159,200,216,.22) 20% 80%,transparent);
  background-size:9px 7px,8px 6px,7px 5px,24px 1px;background-repeat:no-repeat;background-position:1px 4px,9px 5px,16px 6px,0 11px;filter:none}
.o-stack-wait.is-open:not(.is-gathering)>.o-stack-title::before{background-position:0 3px,9px 3px,18px 4px,0 11px}
.o-stack-wait>.o-stack-title::after{box-shadow:none}
.o-stack-wait .o-stack-name{font-weight:560;color:var(--o-fg-2)}
.o-stack-wait .o-stack-count,.o-stack-wait .o-stack-hint{color:rgba(159,200,216,.72)}
/* a later day: a lighter film of mist */
.o-stack-day>.o-stack-title{background:linear-gradient(100deg,rgba(159,200,216,.1) 0,transparent 50%),linear-gradient(180deg,rgba(26,58,52,.72),rgba(18,44,40,.72))}
.o-stack-day .o-stack-name{color:color-mix(in srgb,${C.mist} 35%,var(--o-fg))}
.o-stack-shape{color:rgba(159,200,216,.75);padding-left:34px}
.o-stack-shape b{color:var(--o-fg-2)}
/* the past: dusk */
.o-past-card{--o-c:var(--o-tag-lilac)}
.o-past-card .o-stack-title{background:linear-gradient(100deg,rgba(188,171,226,.12) 0,transparent 50%),linear-gradient(180deg,rgba(30,48,52,.8),rgba(22,38,42,.8))}
.o-past-range{color:rgba(188,171,226,.78)}
.o-past-more{color:var(--o-fg-2)}

/* the opened thing: a deep, still pad of water-green, its colour where the light enters */
.o-pop-card{background:radial-gradient(120% 70% at 0% 0%,color-mix(in srgb,var(--o-c) 15%,transparent),transparent 62%),linear-gradient(180deg,#143229,#0d231d);
  box-shadow:var(--o-depth-2)}
.o-pop-close{color:var(--o-fg-3);background:rgba(200,236,218,.05)}
.o-pop-kind{color:color-mix(in srgb,var(--o-c) 70%,var(--o-fg));font-size:var(--o-fs-micro);letter-spacing:.09em;text-transform:uppercase}
.o-pop-title{font-weight:560;color:#f1f7f3}
.o-explain-label{color:rgba(159,200,216,.72)}
.o-explain-text{color:var(--o-fg-2)}
/* the share bar: pebbles of hours */
.o-sharebar{gap:4px}
.o-sharebar-cell>i{height:26px;border-radius:9px;background:rgba(200,236,218,.08);box-shadow:inset 0 1px 2px rgba(0,8,5,.45),inset 0 0 0 1px rgba(200,236,218,.05)}
.o-sharebar-cell>i>b{background:linear-gradient(90deg,color-mix(in srgb,var(--o-c) 42%,transparent),color-mix(in srgb,var(--o-c) 30%,rgba(239,226,174,.3)))}
.o-sharebar-cell.is-today>i>em{color:var(--o-fg)}
.o-sharebar-cell.is-done>i{background:linear-gradient(180deg,color-mix(in srgb,var(--o-c) 82%,#fff),var(--o-c));box-shadow:0 0 10px -2px var(--o-c)}
.o-sharebar-cell.is-done>i>em{color:#08201a}
.o-sharebar-cell.is-today>i{box-shadow:inset 0 0 0 1.5px rgba(239,226,174,.75),0 0 12px -2px rgba(239,226,174,.45)}
.o-sharebar-cell.is-today>u{color:${C.sun}}
.o-sharebar-end>i{background:rgba(188,171,226,.6);width:2px;border-radius:1px}
.o-sharebar-end>u{color:rgba(188,171,226,.8)}
.o-steps-label{color:rgba(159,200,216,.75)}
.o-steps-count{color:var(--o-fg-2)}
.o-step-title{font-weight:560}

/* the bot's voice is jade: every line it says */
.o-say{color:${C.jade};font-weight:560;letter-spacing:-.005em}
.o-say.is-float{text-shadow:0 1px 12px rgba(2,12,9,.9),0 0 2px rgba(2,12,9,.8)}
/* the menu: one bubble of calm solid parts, small, hanging from the bot's line */
.o-menu{gap:2px;max-width:236px;filter:drop-shadow(0 14px 22px rgba(0,6,4,.5))}
.o-menu-part{min-height:50px;font-size:16px;font-weight:600;color:var(--o-fg);
  background:linear-gradient(180deg,#244a52,#1b3c43);box-shadow:inset 0 1px 0 rgba(226,246,250,.12),inset 0 -1px 0 rgba(0,8,8,.3)}
.o-menu-part.is-chosen{background:linear-gradient(180deg,#f4e9bd,${C.sun});color:#0a231c;box-shadow:inset 0 1px 0 rgba(255,255,255,.5),0 0 18px -4px rgba(239,226,174,.6)}
.o-menu-part:disabled:not(.is-chosen){opacity:.4}
.o-menu-head{min-height:40px;color:${C.jade};background:rgba(18,40,44,.92);box-shadow:inset 0 0 0 1px rgba(159,200,216,.16)}
.o-menu-or{color:rgba(207,233,220,.6)}

/* the stage: the lyric rises out of the water; meaning is caught by a line of its colour, rounded on every line */
.o-listen-hint{color:rgba(207,233,220,.42);font-weight:500}
.o-lyric-line{font-weight:500;color:rgba(234,243,238,.46)}
.o-lyric-line.is-current{color:var(--o-fg-2);letter-spacing:-.014em}
.o-block{padding-bottom:.1em;transition:background-size var(--o-d-stack) var(--o-e-move),background-position var(--o-d-stack) var(--o-e-move);
  background:radial-gradient(circle closest-side,var(--o-c) 92%,transparent) 0 100%/0 0 no-repeat,
    linear-gradient(var(--o-c),var(--o-c)) calc(var(--o-hl-h) / 2) 100%/0 var(--o-hl-h) no-repeat,
    radial-gradient(circle closest-side,var(--o-c) 92%,transparent) 0 100%/0 0 no-repeat}
.o-block.is-caught,.o-ex-said .o-block{background-size:var(--o-hl-h) var(--o-hl-h),calc(100% - var(--o-hl-h)) var(--o-hl-h),var(--o-hl-h) var(--o-hl-h);
  background-position:0 100%,calc(var(--o-hl-h) / 2) 100%,100% 100%}
.o-lyric-line .o-block.is-caught .o-word{color:#f4faf6;text-shadow:0 0 22px color-mix(in srgb,var(--o-c) 45%,transparent)}
.o-caret{background:${C.sun};box-shadow:0 0 8px rgba(239,226,174,.6)}
.o-type-hint{color:rgba(207,233,220,.3)}
.o-stage .o-stage-say{color:${C.jade};font-weight:500}
.o-stage-hint{color:rgba(207,233,220,.6)}
.o-heard-row{background:linear-gradient(100deg,color-mix(in srgb,var(--o-c) 15%,transparent) 0,transparent 46%),var(--sk-row);box-shadow:var(--o-depth-1);font-weight:600}
.o-heard-row>.o-mark-dot{width:15px;height:15px;box-shadow:inset 0 0 0 1.75px var(--o-c),0 0 10px -2px var(--o-c)}
.o-heard-where{color:rgba(159,200,216,.85)}
.o-ex .o-heard-row{background:none;box-shadow:none}
.o-ex-day{color:rgba(159,200,216,.72)}
.o-ex-said{font-weight:500}
.o-ex-line b{color:var(--o-fg-3)}
.o-ctl{width:44px;height:44px;color:var(--o-fg-2);background:linear-gradient(180deg,#22493f,#183a31);box-shadow:inset 0 1px 0 rgba(226,250,238,.12),0 8px 18px -8px rgba(0,6,4,.9)}
.o-ctl.is-on{color:${C.sun};background:linear-gradient(180deg,#2a5348,#1e443a);box-shadow:inset 0 0 0 1.5px rgba(239,226,174,.6),0 0 16px -4px rgba(239,226,174,.5)}

/* the bot: a drop of water with light inside */
.sk-bot{position:absolute;inset:0;display:block;overflow:visible;pointer-events:none}
.sk-bot canvas{position:absolute;left:-50%;top:-50%;width:200%;height:200%;display:block}
${dropRules}`;

  /* ---------------- the water ---------------- */
  // a channel from the motion hooks to the background of the same instance (words and caught meaning)
  const CH = new WeakMap();
  const VS = 'attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}';
  // the caustic net is drawn into a small tileable texture (four animated nets, one per channel);
  // the water samples it at two scales, so the expensive part runs on a tile, not on every screen pixel
  const TS = `precision highp float;
uniform float uT;uniform float uN;uniform float uSize;
vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
float net(vec2 x,float t,float seed){
  float k=6.2831/uN;
  x+=.3*vec2(sin(x.y*k*2.+t*.5+seed),cos(x.x*k*2.-t*.45+seed*1.3));
  vec2 n=floor(x),f=fract(x);float F1=8.,F2=8.;
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){vec2 g=vec2(float(i),float(j));vec2 o=h2(mod(n+g,uN)+seed*7.13);o=.5+.42*sin(t*.9+6.2831*o);
    vec2 r=g+o-f;float d=dot(r,r);if(d<F1){F2=F1;F1=d;}else if(d<F2)F2=d;}
  float e=sqrt(F2)-sqrt(F1);
  return (pow(1.-smoothstep(0.,.2,e),3.)+.22*pow(1.-smoothstep(0.,.5,e),2.))/1.25;}
void main(){vec2 x=gl_FragCoord.xy/uSize*uN;
  gl_FragColor=vec4(net(x,uT*3.,0.),net(x,uT*2.6+1.,1.),net(x,uT*3.6+3.,2.),net(x,uT*3.+2.,3.));}`;
  const FS = `precision highp float;
uniform vec2 uRes;uniform float uScale;uniform float uT;uniform float uRT;
uniform vec4 uRip[8];uniform vec3 uRipC[8];uniform int uRipN;uniform int uRectN;
uniform vec4 uRect[12];uniform vec2 uRectP[12];
uniform float uDim;uniform float uCa;uniform float uGlow;uniform float uStill;uniform float uWord;
uniform vec3 uBot;uniform vec2 uSun;
float sdRB(vec2 p,vec2 b,float r){vec2 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,q.y),0.)-r;}
uniform sampler2D uTile;uniform float uN;
void main(){
  vec2 fc=gl_FragCoord.xy/uScale;vec2 p=vec2(fc.x,uRes.y-fc.y);
  float depth=clamp(p.y/uRes.y,0.,1.);
  vec2 q=p;vec3 ringC=vec3(0.);
  for(int k=0;k<8;k++){if(k>=uRipN)break;vec4 r=uRip[k];float age=uRT-r.z;if(age<0.||age>3.4)continue;
    vec2 d=p-r.xy;float dist=length(d)+.001;float x=dist-age*130.;
    float env=exp(-x*x/900.)*exp(-age*1.15)*r.w*smoothstep(0.,.18,age);float w=sin(x*.16);
    q+=d/dist*w*env*6.;ringC+=uRipC[k]*max(w,0.)*env;}
  float shadow=0.,under=0.;
  for(int k=0;k<12;k++){if(k>=uRectN)break;vec2 P=uRectP[k];vec4 R=uRect[k];vec2 hb=R.zw*.5;vec2 c=R.xy+hb;
    float sdS=sdRB(p-c-vec2(5.,16.),hb,P.x);shadow=max(shadow,(1.-smoothstep(-10.,30.,sdS))*P.y);
    if(P.y>.9&&sdRB(p-c,hb-4.,P.x)<0.)under=1.;}
  float t=uT*.16;
  float sc=mix(24.,34.,depth);
  float ca=0.,ca2=0.;
  // the light is computed only where it can be seen: not under the solid things, not in the dark deep
  if(depth<.82&&under<.5){float fade=1.-smoothstep(.5,.82,depth);
    vec2 u=q/(sc*uN);
    ca=1.25*texture2D(uTile,u).r*(.18+1.56*texture2D(uTile,u/1.17+.31).g)*fade;
    if(depth<.5)ca2=1.56*texture2D(uTile,u/.55+.57).b*texture2D(uTile,u/.62+.13).a*(1.-smoothstep(.12,.5,depth));}
  float patch=.5+.5*sin(q.x*.0105+t*.55+sin(q.y*.006-t*.3)*1.6)*sin(q.y*.0078-t*.42+sin(q.x*.004)*1.2);
  patch=smoothstep(.15,.95,patch);
  vec3 top=vec3(.05,.13,.112);vec3 mid=vec3(.018,.058,.05);vec3 bot=vec3(.006,.018,.022);
  vec3 col=mix(top,mid,smoothstep(0.,.5,depth));col=mix(col,bot,smoothstep(.42,1.,depth));
  vec2 mp=(p-uRes*vec2(.92,.78))/vec2(260.,300.);col+=vec3(.006,.03,.055)*exp(-dot(mp,mp));
  vec2 dp=(p-uRes*vec2(.05,.98))/vec2(240.,200.);col+=vec3(.035,.02,.055)*exp(-dot(dp,dp));
  vec2 lp=(p-uRes*vec2(.86,.2)-vec2(sin(uT*.05)*30.,0.))/vec2(160.,120.);col+=vec3(.06,.032,.028)*exp(-dot(lp,lp))*(1.-uStill*.5);
  vec2 sp=(p-uSun)/vec2(300.,360.);float sun=exp(-dot(sp,sp));
  float breath=.5+.5*sin(uRT*1.6);
  col+=vec3(.16,.2,.12)*sun*(.5+uGlow*(.3+.25*breath)-uStill*.18);
  float ang=p.x*.93+p.y*.36;
  float rays=pow(.5+.5*sin(ang*.017+sin(p.y*.004+t*.8)*1.4+t*.7),6.)*.65+pow(.5+.5*sin(ang*.043-t*1.1+1.3),10.)*.45;
  rays*=(1.-smoothstep(0.,.72,depth))*(.6+.4*sun);
  vec2 gp=(p-uBot.xy)/vec2(240.,200.);float gather=exp(-dot(gp,gp));
  // listening: the light gathers toward the bot and breathes there; the rest of the water quiets a little
  float camt=mix(.34,.07,smoothstep(0.,.9,depth))*(1.+uGlow*(gather*(1.1+.5*breath)-.35)+uWord*.45*(.4+gather))*(1.-uStill*.45)*(.6+.55*patch)*uCa;
  vec3 cc=mix(vec3(.62,.88,.72),vec3(.98,.88,.6),.5+.5*sin(p.x*.007-p.y*.003+t*1.3));
  cc=mix(cc,vec3(.62,.8,.9),smoothstep(.35,1.,depth)*.6);
  col+=cc*(ca*.62+ca2*.2)*camt;
  col+=vec3(.3,.42,.33)*exp(-p.y/70.)*(.14+.12*ca2);
  col+=vec3(.42,.62,.5)*rays*.05;
  col*=1.-shadow*.42;
  col+=ringC*.09;
  vec2 bp=(p-uBot.xy)/vec2(70.,60.);
  col+=vec3(.95,.86,.55)*exp(-dot(bp,bp))*uBot.z*(.09+.06*ca2+uWord*.05);
  col*=uDim;
  vec2 vg=(p/uRes-.5)*vec2(1.1,.9);col*=1.-dot(vg,vg)*.55;
  gl_FragColor=vec4(max(col,0.),1.);}`;

  const hex = h => { const n = parseInt(h.slice(1), 16); return [(n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255]; };
  const parseColor = s => {
    s = (s || '').trim();
    if (s[0] === '#' && s.length === 7) return hex(s);
    const m = s.match(/rgba?\(([^)]+)\)/); if (m) { const v = m[1].split(/[ ,/]+/).map(parseFloat); return [v[0] / 255, v[1] / 255, v[2] / 255]; }
    return hex(C.jade);
  };

  const background = {
    create(layer, ctx) {
      const root = layer.root;
      const cv = document.createElement('canvas'); cv.className = 'sk-water';
      const gc = document.createElement('canvas'); gc.className = 'sk-grain';
      layer.dom.appendChild(cv); layer.dom.appendChild(gc);
      let W = 390, H = 780, D = 1, scale = 1, target = 1, win = 0, wn = 0, every = 1, fi = 0;
      let gl = null, U = {}, TU = {}, prog = null, tprog = null, tex = null, fbo = null, TILE = 256, tileN = 0;
      const NCELL = 8;
      // core already took a 2D context on layer.canvas, so WebGL lives on our own canvas; layer.canvas is the fallback
      try { gl = cv.getContext('webgl', {antialias: false, alpha: false, depth: false, stencil: false, powerPreference: 'low-power'}); } catch (e) { gl = null; }
      if (gl) {
        try {
          const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; };
          const link = fs => { const pr = gl.createProgram(); gl.attachShader(pr, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, fs));
            gl.bindAttribLocation(pr, 0, 'a'); gl.linkProgram(pr); if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(pr)); return pr; };
          prog = link(FS); tprog = link(TS);
          const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
          gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
          gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
          ['uRes', 'uScale', 'uT', 'uRT', 'uRip', 'uRipC', 'uRect', 'uRectP', 'uDim', 'uCa', 'uGlow', 'uStill', 'uWord', 'uBot', 'uSun', 'uTile', 'uN', 'uRipN', 'uRectN'].forEach(n => { U[n] = gl.getUniformLocation(prog, n) || gl.getUniformLocation(prog, n + '[0]'); });
          ['uT', 'uN', 'uSize'].forEach(n => { TU[n] = gl.getUniformLocation(tprog, n); });
          tex = gl.createTexture(); fbo = gl.createFramebuffer();
        } catch (e) { console.info('Sakin: WebGL water unavailable, using the still pool', e.message); gl = null; }
      }
      if (!gl) cv.remove();
      const g2 = gl ? null : layer.canvas.getContext('2d');

      // state: current values ease toward targets
      const s = {dim: 1, tDim: 1, ca: 1, tCa: 1, glow: 0, tGlow: 0, still: 0, tStill: 0, word: 0, sx: .3, sy: -70, tsx: .3, tsy: -70, bz: .5};
      let clock = 40, real = 0;
      const rips = new Float32Array(32), ripC = new Float32Array(24); let ripI = 0;
      const rects = new Float32Array(48), rectP = new Float32Array(24);
      const tracked = new Map(), live = new Float32Array(32), liveC = new Float32Array(24);
      let rectN = 0;
      function ripple(x, y, amp, col) {
        if (ctx.reduced) return;
        const c = col || hex(C.jade);
        rips.set([x, y, real, amp], ripI * 4); ripC.set(c, ripI * 3); ripI = (ripI + 1) % 8;
      }
      function colorAt(x, y) {
        let best = null;
        root.querySelectorAll('[data-k]').forEach(el => { const r = ctx.rel(el); if (x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h && (!best || r.w * r.h < best.a)) best = {el, a: r.w * r.h}; });
        return best ? parseColor(getComputedStyle(best.el).getPropertyValue('--o-c')) : null;
      }
      function makeGrain() {
        // fine film grain at device resolution: one device pixel per grain, quiet
        const w = Math.round(W * D), h = Math.round(H * D);
        gc.width = w; gc.height = h;
        const c = gc.getContext('2d'), tile = document.createElement('canvas'); tile.width = tile.height = 256;
        const tc = tile.getContext('2d'), img = tc.createImageData(256, 256);
        for (let i = 0; i < img.data.length; i += 4) { const v = 128 + (Math.random() + Math.random() - 1) * 70; img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 255; }
        tc.putImageData(img, 0, 0);
        c.fillStyle = c.createPattern(tile, 'repeat'); c.fillRect(0, 0, w, h);
      }
      const SEL = {home: '.o-home .o-thing:not(.is-quiet):not(.is-lifted):not(.is-holding), .o-home .o-pinned:not(.is-lifted), .o-home .o-stack-title',
        pop: '.o-pop-card, .o-pop .o-menu', stage: '.o-heard-row, .o-stage-ask .o-menu'};
      function track(dt) {
        const scene = root.dataset.scene || 'home';
        const k = ctx.reduced ? 1 : 1 - Math.exp(-dt * 7);
        const seen = new Set();
        let sel = SEL[scene] || SEL.home;
        if (scene === 'stage') { const st = root.querySelector('.o-stage'), ph = st && st.dataset.phase; sel = ph === 'heard' ? '.o-heard-row' : ph === 'ask' ? '.o-stage-ask .o-menu' : null; }
        if (sel) root.querySelectorAll(sel).forEach(el => {
          if (seen.size >= 12) return;
          const r = ctx.rel(el);
          if (r.w < 4 || r.h < 4 || r.y > H + 40 || r.y + r.h < -40) return;
          if (el.closest('.o-stack-body') && !el.closest('.o-stack.is-open')) return;
          seen.add(el);
          const e = tracked.get(el) || {a: 0, br: parseFloat(getComputedStyle(el).borderTopLeftRadius) || 16}; e.r = r; e.rad = Math.min(e.br, r.h / 2, r.w / 2); tracked.set(el, e);
        });
        let n = 0;
        tracked.forEach((e, el) => {
          e.a += ((seen.has(el) ? 1 : 0) - e.a) * k;
          if (!seen.has(el) && e.a < .02) { tracked.delete(el); return; }
          if (n >= 12) return;
          rects.set([e.r.x, e.r.y, e.r.w, e.r.h], n * 4); rectP[n * 2] = e.rad; rectP[n * 2 + 1] = e.a; n++;
        });
        for (let i = n; i < 12; i++) rectP[i * 2 + 1] = 0;
        rectN = n;
      }
      function botPos() {
        const b = root.querySelector('.o-bot'); if (!b) return [W - 48, H - 52];
        const r = ctx.rel(b); return [r.x + r.w / 2, r.y + r.h / 2 + 8];
      }
      function draw2d() {
        const g = g2; g.setTransform(D, 0, 0, D, 0, 0);
        const bg = g.createLinearGradient(0, 0, 0, H); bg.addColorStop(0, '#12291f'); bg.addColorStop(.5, '#06130f'); bg.addColorStop(1, '#020806');
        g.fillStyle = bg; g.fillRect(0, 0, W, H);
        const x = s.sx * W, y = s.sy, R = Math.max(W, H) * .7, lg = g.createRadialGradient(x, y, 0, x, y, R);
        lg.addColorStop(0, `rgba(214,236,200,${.16 * s.dim + s.glow * .06})`); lg.addColorStop(1, 'rgba(214,236,200,0)');
        g.fillStyle = lg; g.fillRect(0, 0, W, H);
        if (s.dim < 1) { g.fillStyle = `rgba(2,8,6,${1 - s.dim})`; g.fillRect(0, 0, W, H); }
      }
      function size() {
        if (!gl) return;
        cv.width = Math.round(W * scale); cv.height = Math.round(H * scale);
        // the tile keeps about one texel per device pixel of a cell
        const want = scale > 1.2 ? 512 : 256;
        if (want !== tileN) {
          tileN = TILE = want;
          gl.bindTexture(gl.TEXTURE_2D, tex);
          gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, TILE, TILE, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
          gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
          gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
          gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
          gl.bindFramebuffer(gl.FRAMEBUFFER, null);
        }
      }
      // if a device cannot keep up, draw the water less often first (it moves slowly, so it still reads as water),
      // and only then lower its resolution a little; fine lines must stay crisp, so never below .6
      function adapt(dt) {
        if (!dt) return; win += dt; wn++;
        if (wn < (win / wn > .05 ? 6 : 24)) return;
        const avg = win / wn; win = 0; wn = 0;
        if (avg > .03) { if (every < 4) every++; else if (scale > target * .6) { scale = Math.max(target * .6, scale * .8); size(); } }
        else if (avg < .019) { if (scale < target) { scale = Math.min(target, scale / .8); size(); } else if (every > 1) every--; }
      }
      const api = {
        resize(w, h, dpr) {
          W = w; H = h; D = dpr;
          target = scale = Math.min(2, dpr || 1); // device resolution: the light must be crisp
          size();
          makeGrain();
        },
        event(type, d) {
          if (type === 'scene') { const st = d.to === 'stage'; s.tsx = st ? .14 : .3; s.tsy = st ? -20 : -70; }
          if (type === 'pop') { s.tDim = d.open ? .6 : 1; if (d.open && d.x != null) ripple(d.x, d.y, .45); }
          if (type === 'stage') { s.tDim = d.open ? .86 : 1; s.tCa = d.open ? .55 : 1; }
          if (type === 'listening') s.tGlow = d.on ? 1 : 0;
          if (type === 'thinking') { s.tStill = d.on ? 1 : 0; if (!d.on) { const b = botPos(); ripple(b[0], b[1], .8, hex(C.sun)); } }
          if (type === 'settle' && d.x != null) ripple(d.x, d.y, 1, colorAt(d.x, d.y));
          if (type === 'spread' && d.x != null) ripple(d.x, d.y, .5, hex(C.mist));
          if (type === 'gather' && d.x != null) ripple(d.x, d.y, .32, hex(C.mist));
        },
        pulse(amt, at, col) { s.word = Math.min(1.4, s.word + amt); if (at) ripple(at.x, at.y, .55, col ? parseColor(col) : null); },
        frame(t, dt, p) {
          const red = ctx.reduced, k = red ? 1 : 1 - Math.exp(-dt * 1.8);
          for (const key of ['dim', 'ca', 'glow', 'still']) s[key] += (s['t' + key[0].toUpperCase() + key.slice(1)] - s[key]) * k;
          s.sx += (s.tsx + (p && p.x != null ? (p.x / W - .5) * .03 : 0) - s.sx) * k; s.sy += (s.tsy - s.sy) * k;
          s.word *= red ? 0 : Math.exp(-dt * 2.6);
          const speed = (1 - s.still * .88) * (1 + s.glow * .3) * (s.tDim < .8 ? .6 : 1);
          if (!red) { clock += dt * speed; real += dt; }
          const bz = root.dataset.scene === 'stage' ? (.7 + s.glow * .5) : root.dataset.scene === 'pop' ? .35 : .55;
          s.bz += (bz - s.bz) * k;
          if (!gl) { draw2d(); return; }
          // under the opened thing the water is blurred and dimmed: a fifth of the frames is enough
          const step = root.dataset.scene === 'pop' ? Math.max(5, every) : every;
          if (!red) adapt(dt);
          if (!red && (++fi % step)) return;
          track(dt * step);
          const b = botPos();
          // 1. the tile of moving light
          gl.bindFramebuffer(gl.FRAMEBUFFER, fbo); gl.viewport(0, 0, TILE, TILE); gl.useProgram(tprog);
          gl.uniform1f(TU.uT, clock * .16); gl.uniform1f(TU.uN, NCELL); gl.uniform1f(TU.uSize, TILE);
          gl.drawArrays(gl.TRIANGLES, 0, 3);
          // 2. the water, sampling it
          gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, cv.width, cv.height); gl.useProgram(prog);
          gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, tex); gl.uniform1i(U.uTile, 0); gl.uniform1f(U.uN, NCELL);
          gl.uniform2f(U.uRes, W, H); gl.uniform1f(U.uScale, scale); gl.uniform1f(U.uT, clock); gl.uniform1f(U.uRT, real);
          // only the ripples still moving go to the shader
          let rn = 0;
          for (let i = 0; i < 8; i++) if (rips[i * 4 + 3] > 0 && real - rips[i * 4 + 2] < 3.4) { live.set(rips.subarray(i * 4, i * 4 + 4), rn * 4); liveC.set(ripC.subarray(i * 3, i * 3 + 3), rn * 3); rn++; }
          gl.uniform4fv(U.uRip, live); gl.uniform3fv(U.uRipC, liveC); gl.uniform1i(U.uRipN, rn); gl.uniform1i(U.uRectN, rectN); gl.uniform4fv(U.uRect, rects); gl.uniform2fv(U.uRectP, rectP);
          gl.uniform1f(U.uDim, s.dim); gl.uniform1f(U.uCa, s.ca); gl.uniform1f(U.uGlow, s.glow); gl.uniform1f(U.uStill, s.still); gl.uniform1f(U.uWord, s.word);
          gl.uniform3f(U.uBot, b[0], b[1], s.bz); gl.uniform2f(U.uSun, s.sx * W, s.sy);
          gl.drawArrays(gl.TRIANGLES, 0, 3);
        },
        destroy() {
          CH.delete(root);
          if (gl) { const ext = gl.getExtension('WEBGL_lose_context'); if (ext) ext.loseContext(); }
          cv.remove(); gc.remove();
        }
      };
      CH.set(root, api);
      return api;
    }
  };

  /* ---------------- the bot: a drop of water with light inside ---------------- */
  const EYES = {
    idle:   {lx: -1.4, ly: .4, open: 1, eyeS: 1, happy: 0, wob: .012, hang: 0, glow: .55, cool: 0},
    listen: {lx: 2.2, ly: -.6, open: 1.1, eyeS: 1.12, happy: 0, wob: .022, hang: 0, glow: 1, cool: 0},
    think:  {lx: -2.2, ly: -3, open: .5, eyeS: 1, happy: 0, wob: .006, hang: 1, glow: .5, cool: 1},
    speak:  {lx: 1, ly: 0, open: 1, eyeS: 1.05, happy: .9, wob: .02, hang: 0, glow: .75, cool: 0}
  };
  const bot = {
    create(host, ctx) {
      const wrap = document.createElement('span'); wrap.className = 'sk-bot';
      const cv = document.createElement('canvas'); wrap.appendChild(cv); host.appendChild(wrap);
      const c = cv.getContext('2d');
      const BS = 112, R = 21.5;
      let dpr = Math.min(3, window.devicePixelRatio || 1);
      cv.width = cv.height = BS * dpr;
      const B = {st: 'idle', s: 0, sv: 0, dx: 0, dy: -1, bob: 0, bv: 0, sq: 0, sqv: 0, rest: 1, blinkAt: 2.5, blink: 0, flash: 0, rings: [], ringAt: 0, px: null, py: null};
      Object.assign(B, EYES.idle);
      let t = 0, last = 0, raf = 0, dead = false;
      function step(dt) {
        const r = host.getBoundingClientRect(), z = Math.max(.3, r.width / 56);
        const x = r.left + r.width / 2, y = r.top + r.height / 2;
        let sp = 0;
        if (B.px != null && dt > 0) {
          const vx = (x - B.px) / dt / z, vy = (y - B.py) / dt / z; sp = Math.hypot(vx, vy);
          if (sp > 40) { const a = 1 - Math.exp(-dt * 10); B.dx += (vx / sp - B.dx) * a; B.dy += (vy / sp - B.dy) * a; const l = Math.hypot(B.dx, B.dy) || 1; B.dx /= l; B.dy /= l; }
        }
        B.px = x; B.py = y;
        const tg = Math.min(.42, sp / 1400);
        B.sv += (-(B.s - tg) * 150 - B.sv * 11) * dt; B.s += B.sv * dt;
        B.bv += (-B.bob * 140 - B.bv * 11) * dt; B.bob += B.bv * dt;
        B.sqv += (-B.sq * 170 - B.sqv * 9) * dt; B.sq += B.sqv * dt;
        const T = EYES[B.st] || EYES.idle, f = 1 - Math.exp(-dt * 6);
        for (const k in T) B[k] += (T[k] - B[k]) * f;
        B.rest += ((sp > 50 ? 0 : 1) - B.rest) * (1 - Math.exp(-dt * 3));
        B.flash = Math.max(0, B.flash - dt * 1.6);
        if (t > B.blinkAt) { B.blink = 1; B.blinkAt = t + 3 + Math.random() * 4; }
        if (B.blink > 0) B.blink = Math.max(0, B.blink - dt / .18);
        if (B.st === 'listen' && t > B.ringAt) { B.rings.push(0); B.ringAt = t + 1.3; }
        B.rings = B.rings.map(q => q + dt / 2.2).filter(q => q < 1);
      }
      function draw() {
        const still = ctx.reduced;
        c.setTransform(dpr, 0, 0, dpr, 0, 0); c.clearRect(0, 0, BS, BS);
        const fy = still ? 0 : Math.sin(t * .9) * 1.8 * B.rest + B.bob, fx = still ? 0 : Math.sin(t * .47) * .8 * B.rest;
        c.translate(BS / 2 + fx, BS / 2 + fy);
        // listening: slow rings spread from the drop, as on water
        for (const q of B.rings) { c.beginPath(); c.arc(0, 0, R + 4 + q * 26, 0, 6.283); c.strokeStyle = `rgba(239,226,174,${.32 * (1 - q) * (1 - q)})`; c.lineWidth = 1.2; c.stroke(); }
        // the light it casts below itself
        const gy = R + 10 - fy * .4, fg = c.createRadialGradient(0, gy, 0, 0, gy, R);
        fg.addColorStop(0, `rgba(242,228,170,${.16 * B.rest + .05 + B.flash * .2})`); fg.addColorStop(1, 'rgba(242,228,170,0)');
        c.save(); c.translate(0, gy); c.scale(1, .24); c.beginPath(); c.arc(0, 0, R * .95, 0, 6.283); c.fillStyle = fg; c.fill(); c.restore();
        // shape: a drop that stretches along its travel and squashes when it lands
        const s = B.s, dx = B.dx, dy = B.dy, hang = B.hang * (.6 + .4 * Math.sin(t * 1.4)), N = 44, P = [];
        const sq = B.sq;
        for (let i = 0; i < N; i++) {
          const th = i / N * 6.28318;
          const rr = R * (1 + B.wob * (.6 * Math.sin(3 * th + t * 2.1) + .4 * Math.sin(5 * th - t * 1.7)) + .012 * Math.sin(2 * th + t * .8));
          let x = Math.cos(th) * rr * (1 + sq * .5), y = Math.sin(th) * rr * (1 - sq * .5);
          if (y > 0) { y *= 1 - .07 * B.rest; x *= 1 + .05 * B.rest * (y / R); }
          if (y < 0) { x *= 1 - .08 * hang * (-y / R); y *= 1 + .06 * hang; }
          let A = x * dx + y * dy, Bb = -x * dy + y * dx; const k2 = 1 + s;
          A *= k2; Bb /= Math.sqrt(Math.max(.55, k2));
          if (A < 0 && s > 0) { const u = -A / (R * k2); A -= s * R * 1.2 * Math.pow(u, 3); Bb *= 1 - s * .7 * u * u; }
          P.push([A * dx - Bb * dy, A * dy + Bb * dx]);
        }
        c.beginPath(); c.moveTo(P[0][0], P[0][1]);
        for (let i = 0; i < N; i++) {
          const p0 = P[(i + N - 1) % N], p1 = P[i], p2 = P[(i + 1) % N], p3 = P[(i + 2) % N];
          c.bezierCurveTo(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6, p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1]);
        }
        c.closePath();
        const cool = B.cool;
        const g = c.createRadialGradient(-R * .35, -R * .45, 1, 0, 0, R * 1.3);
        g.addColorStop(0, 'rgba(236,250,240,.98)');
        g.addColorStop(.4, cool > .5 ? 'rgba(170,212,222,.96)' : 'rgba(178,222,200,.96)');
        g.addColorStop(.8, cool > .5 ? 'rgba(84,138,150,.94)' : 'rgba(88,150,128,.94)');
        g.addColorStop(1, 'rgba(38,86,74,.94)');
        c.fillStyle = g; c.fill();
        c.save(); c.clip();
        // light gathers inside: warm pollen when it listens, mist when it thinks (and slowly circles)
        const orbit = still ? 0 : t * 1.1;
        const lx = R * (.08 + .3 * hang * Math.cos(orbit)), ly = R * (.6 - .5 * hang * (.5 + .5 * Math.sin(orbit)));
        const g2 = c.createRadialGradient(lx, ly, 0, lx, ly, R * .85);
        const gl = Math.min(1, B.glow + B.flash * .5);
        g2.addColorStop(0, cool > .5 ? `rgba(200,232,244,${.6 * gl + .2})` : `rgba(252,236,176,${.75 * gl + .15})`);
        g2.addColorStop(.55, cool > .5 ? 'rgba(170,210,226,.2)' : 'rgba(240,224,160,.26)'); g2.addColorStop(1, 'rgba(240,226,166,0)');
        c.fillStyle = g2; c.fillRect(-R * 2, -R * 2, R * 4, R * 4);
        // fine caustic threads refracted inside
        c.strokeStyle = 'rgba(250,255,240,.2)'; c.lineWidth = .9;
        for (let q = 0; q < 3; q++) {
          const o = (still ? 2 : t) * (.3 + q * .17) + q * 2.1;
          c.beginPath(); c.moveTo(-R, R * (.1 + .25 * Math.sin(o)));
          c.quadraticCurveTo(0, R * (.45 * Math.cos(o * 1.3) + .05 * q), R, R * (.2 + .2 * Math.sin(o * .8 + 1))); c.stroke();
        }
        c.restore();
        const lg = c.createLinearGradient(0, -R, 0, R);
        lg.addColorStop(0, 'rgba(246,255,249,.8)'); lg.addColorStop(.5, 'rgba(246,255,249,.1)'); lg.addColorStop(1, 'rgba(250,238,190,.4)');
        c.strokeStyle = lg; c.lineWidth = 1.1; c.stroke();
        c.save(); c.translate(-R * .42 + dx * s * R * .3, -R * .44 + dy * s * R * .3); c.rotate(-.75);
        c.fillStyle = 'rgba(255,255,255,.9)'; c.beginPath(); c.ellipse(0, 0, R * .2, R * .1, 0, 0, 6.283); c.fill(); c.restore();
        c.fillStyle = 'rgba(255,255,255,.55)'; c.beginPath(); c.arc(-R * .1, -R * .68, 1.3, 0, 6.283); c.fill();
        // eyes: two short slanted strokes; they look where it goes
        const ex = B.lx + dx * s * R * .35, ey = -R * .02 + B.ly + dy * s * R * .35 + hang * 1.4;
        const bl = B.blink > 0 ? Math.max(.08, Math.abs(1 - 2 * B.blink)) : 1, open = Math.max(.08, B.open * bl), sep = R * .36;
        c.fillStyle = '#0b2620'; c.strokeStyle = '#0b2620'; c.lineCap = 'round';
        for (let sd = -1; sd <= 1; sd += 2) {
          const cx = ex + sd * sep;
          if (B.happy < .98) {
            c.save(); c.globalAlpha = 1 - B.happy; c.translate(cx, ey); c.rotate(sd * .13);
            const w = 5 * B.eyeS; let h = Math.max(w * .5, 11.5 * B.eyeS * open); if (open < .3) h = 2.2;
            c.beginPath(); if (c.roundRect) c.roundRect(-w / 2, -h / 2, w, h, w / 2); else c.rect(-w / 2, -h / 2, w, h); c.fill(); c.restore();
          }
          if (B.happy > .02) { c.save(); c.globalAlpha = B.happy; c.lineWidth = 2.5; c.beginPath(); c.arc(cx, ey + 2.6, 3.5, Math.PI * 1.15, Math.PI * 1.85); c.stroke(); c.restore(); }
        }
      }
      function loop(now) {
        raf = 0; if (dead) return;
        const dt = last ? Math.min(.05, (now - last) / 1000) : 0; last = now; t += dt;
        if (!document.hidden) { step(dt); draw(); }
        if (!ctx.reduced) raf = requestAnimationFrame(loop);
      }
      const kick = () => { if (!raf && !dead) { last = 0; raf = requestAnimationFrame(loop); } };
      let once = 0;
      kick();
      return {
        set(state) {
          if (state === 'settle') { B.sqv += 4; B.flash = .6; }
          else if (state === 'nod') { B.bv += 34; B.flash = 1; clearTimeout(once); const keep = B.st; B.happy = 1; once = setTimeout(() => { if (B.st === keep) B.happy = (EYES[keep] || EYES.idle).happy; }, 420); }
          else if (state !== 'travel' && EYES[state]) { B.st = state; if (state !== 'listen') B.rings = B.rings.filter(q => q < .6); }
          if (ctx.reduced) { Object.assign(B, EYES[B.st] || EYES.idle); B.s = 0; B.sq = 0; draw(); } else kick();
        },
        destroy() { dead = true; clearTimeout(once); if (raf) cancelAnimationFrame(raf); wrap.remove(); }
      };
    }
  };

  /* ---------------- motion: drift and settle like a leaf on water ---------------- */
  const cur = el => { const cs = getComputedStyle(el); return {t: cs.transform === 'none' ? 'none' : cs.transform, o: +cs.opacity}; };
  const stop = els => els.forEach(e => e && e.getAnimations().forEach(a => a.cancel()));
  const done = a => a && a.finished ? a.finished.catch(() => {}) : Promise.resolve();
  const motion = {
    // closing: the row folds quickly into its quiet form, then bobs once and comes to rest; the drop fills
    settle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.defaults.settle.call(c, el, from);
      el.style.overflow = 'hidden';
      const dy = from ? from.y - to.y : 0, h0 = (from ? from.h : to.h) + 'px', h1 = to.h + 'px';
      const a = el.animate([
        {height: h0, transform: `translateY(${dy}px)`, opacity: .5},
        {height: h1, transform: 'translateY(2.5px)', opacity: 1, offset: .5},
        {height: h1, transform: 'translateY(-.6px)', offset: .78},
        {height: h1, transform: 'none', opacity: 1}], {duration: c.dur('quick') * 2.3, easing: 'cubic-bezier(.25,.7,.3,1)'});
      const dot = el.querySelector('.o-mark-dot');
      if (dot) dot.animate([{transform: 'scale(.3)', opacity: .3}, {transform: 'scale(1.18)', opacity: 1, offset: .45}, {transform: 'scale(1)', opacity: 1}],
        {duration: c.dur('quick') * 2, easing: c.ease('move')});
      return done(a).then(() => { el.style.overflow = ''; });
    },
    // a stack opens: the things drift out from under the title like leaves, slightly turned, then lie flat
    spread(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      body.style.height = 'auto';
      const h1 = body.offsetHeight, tr = c.rel(title), d = c.dur('stack');
      if (c.reduced) { kids.forEach(k => k.animate([{opacity: 0}, {opacity: 1}], {duration: d})); return Promise.resolve(); }
      body.style.overflow = 'visible';
      const a = body.animate([{height: h0 + 'px'}, {height: h1 + 'px'}], {duration: d, easing: c.ease('move')});
      kids.forEach((k, i) => {
        const r = c.rel(k);
        const from = now[i].t !== 'none' && now[i].o < .99 ? now[i] : {t: `translate(6px,${tr.y + 8 - r.y}px) rotate(${i % 2 ? .9 : -.9}deg) scale(.95)`, o: 0};
        k.animate([{transform: from.t, opacity: from.o}, {opacity: 1, offset: .5}, {transform: 'none', opacity: 1}],
          {duration: d * 1.15, delay: Math.min(i, 5) * 38, easing: c.ease('move'), fill: 'backwards'});
      });
      return done(a).then(() => { body.style.height = ''; body.style.overflow = ''; });
    },
    // a stack closes: the things drift back under the title and the body folds away
    gather(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      const tr = c.rel(title), d = c.dur('stack');
      if (c.reduced) return done(body.animate([{opacity: 1}, {opacity: 0}], {duration: d, fill: 'forwards'}));
      body.style.overflow = 'visible';
      const n = kids.length;
      kids.forEach((k, i) => {
        const r = c.rel(k), at = `translate(4px,${tr.y + 8 - r.y}px) rotate(${i % 2 ? .7 : -.7}deg)`;
        k.animate([{transform: now[i].t, opacity: now[i].o}, {transform: at + ' scale(.95)', opacity: .2, offset: .72}, {transform: at + ' scale(.92)', opacity: 0}],
          {duration: d, delay: Math.min(n - 1 - i, 5) * 26, easing: c.ease('move'), fill: 'forwards'});
      });
      return done(body.animate([{height: h0 + 'px'}, {height: '0px'}], {duration: d + Math.min(n - 1, 5) * 26, easing: c.ease('move'), fill: 'forwards'}));
    },
    // a new thing falls from the bot like a drop, touches the water, dips and rests
    land(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.defaults.land.call(c, el, from);
      const fx = from ? from.x + from.w / 2 - (to.x + to.w / 2) : 0, fy = from ? from.y + from.h / 2 - (to.y + to.h / 2) : -12;
      return done(el.animate([
        {transform: `translate(${fx}px,${fy}px) scale(.3)`, opacity: 0},
        {transform: 'translate(0,0) scale(1)', opacity: 1, offset: .58},
        {transform: 'translateY(3px) scale(1.01,.985)', offset: .76},
        {transform: 'none', opacity: 1}], {duration: c.dur('travel') * .95, easing: c.ease('move')}));
    },
    // each word: a small swell of light in the water (the light follows the words)
    word(el) {
      const bg = CH.get(this.root); if (bg) bg.pulse(.32);
      return this.defaults.word.call(this, el);
    },
    // a whole block of meaning: the line draws under it and the water lights up in its colour beneath
    highlight(block) {
      const bg = CH.get(this.root);
      if (bg) { const r = this.rel(block); bg.pulse(.7, {x: r.x + r.w / 2, y: r.y + r.h}, getComputedStyle(block).getPropertyValue('--o-c')); }
      return this.defaults.highlight.call(this, block);
    }
  };

  OLI.theme({id: 'sakin', name: 'Sakin', tokens, css, background, bot, motion, words: {}});
})();
