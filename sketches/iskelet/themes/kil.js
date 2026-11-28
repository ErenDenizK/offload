/* Offload İskelet — theme "Kil" (round 2 of the Kil direction).
   Feeling: joy you can touch, held calmly. A dark table of hand-smoothed clay under afternoon window
   light; on it, calm matte slabs. Clay lives only on what is alive: the bot, the mark under your thumb,
   the menu that speaks to you, the controls you press, today's piece of a spread work.
   Background meaning: the table is soft clay with a palm-sized hollow pressed into its top, the cup that
   holds what you put down. A soft lamp slowly circles it, so the rim's light turns. Listening, the hollow
   opens and deepens with a breath; thinking, the clay is kneaded and the light dims; on the stage the hollow
   moves under the words; behind a pop it goes shallow. Where something settles a thumbprint is pressed in
   and smooths away; where a stack spreads the clay lifts a little. The table holds things. Texture is fine and dense, drawn at device pixels, so it reads as material.
   Motion: press in fast, puff back with one soft overshoot. Springy, calm, never childish.
   Intended iOS faces: SF Pro Rounded (display Bold, text Medium). */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  /* ---------- springs sampled into CSS linear(): one soft overshoot, normalized to any duration ---------- */
  function spring(zeta) {
    const n = 40, T = 1, w0 = Math.log(250) / (zeta * T), wd = w0 * Math.sqrt(1 - zeta * zeta), pts = [];
    for (let i = 0; i <= n; i++) {
      const t = T * i / n;
      const x = 1 - Math.exp(-zeta * w0 * t) * (Math.cos(wd * t) + (zeta * w0 / wd) * Math.sin(wd * t));
      pts.push(i === n ? '1' : x.toFixed(4));
    }
    return 'linear(' + pts.join(',') + ')';
  }
  const SP = {
    puff: spring(.5),    // clay comes back after a press: one soft overshoot (~16%) on a small squash
    settle: spring(.62), // something lands and rests
    calm: spring(.82),   // a move that must not bounce visibly
    press: 'cubic-bezier(.3,0,.5,1)',
    tuck: 'cubic-bezier(.55,0,.75,.2)'
  };
  // the highlight rolls out through a registered number, so each line's strip can close on itself
  try { CSS.registerProperty({name: '--kil-p', syntax: '<number>', inherits: false, initialValue: '0'}); } catch (e) { /* already registered or unsupported: it then appears without rolling */ }

  const tokens = {
    // colour: a dusk-plum clay table, warm cream ink, pastel clay
    ink: '#1c1820', fg: '#f6eee4', 'fg-2': '#d8cdd3', 'fg-3': '#ab9fae', 'fg-4': '#908596',
    surface: '#2a2530', 'surface-2': '#2c2733', 'surface-3': '#efe4d5',
    line: 'rgba(255,240,228,.08)', 'line-2': 'rgba(255,240,228,.16)', scrim: 'rgba(20,15,24,.42)', accent: '#f2b498',
    'tag-sand': '#e3cba6', 'tag-peach': '#f2b498', 'tag-sage': '#b1d0a0', 'tag-butter': '#eed493', 'tag-sky': '#a9c5ec', 'tag-lilac': '#c8b2ec',
    // type: rounded, soft, a little chunky; generous sizes
    'font-ui': 'ui-rounded, "SF Pro Rounded", "Nunito", "Quicksand", -apple-system, Inter, system-ui, sans-serif',
    'font-display': 'ui-rounded, "SF Pro Rounded", "Nunito", "Quicksand", -apple-system, "Inter Display", Inter, system-ui, sans-serif',
    'font-lyric': 'ui-rounded, "SF Pro Rounded", "Nunito", -apple-system, "Inter Display", Inter, system-ui, sans-serif',
    'fs-micro': '11px', 'fs-small': '13.5px', 'fs-body': '16px', 'fs-title': '18px', 'fs-lead': '21px', 'fs-display': '32px', 'fs-lyric': '30px', 'fs-lyric-old': '20px',
    'fw-body': '500', 'fw-strong': '620', 'fw-display': '700', 'lh-body': '1.4', 'lh-tight': '1.12', 'track-display': '-.02em',
    // space: roomy
    u: '4.25px', gutter: '20px', 'r-thing': '18px', 'r-work': '22px', 'r-pop': '30px', 'r-menu': '26px', 'r-join': '6px', 'r-ctl': '999px',
    blur: '14px',
    'depth-1': 'inset 0 1px 0 rgba(255,240,228,.06), 0 1px 1px rgba(8,4,14,.45), 0 10px 18px -12px rgba(8,4,14,.8)',
    'depth-2': 'inset 0 1px 0 rgba(255,240,228,.08), 0 2px 3px rgba(8,4,14,.4), 0 34px 64px -20px rgba(8,4,14,.85)',
    'depth-3': '0 14px 26px -10px rgba(8,4,14,.6)',
    'hl-h': '.26em',
    // motion
    'd-quick': '260ms', 'd-pop': '380ms', 'd-stack': '440ms', 'd-travel': '680ms', 'd-word': '260ms', 'd-think': '1600ms',
    'e-move': 'cubic-bezier(.3,.75,.2,1)', 'e-enter': 'cubic-bezier(.2,.8,.2,1)', 'e-exit': SP.tuck, 'e-spring': SP.puff,
    'bot-size': '58px'
  };

  /* clay recipes, reused below */
  const NUB = `radial-gradient(circle at 32% 26%, rgba(255,250,242,.5), rgba(255,250,242,0) 60%),
    radial-gradient(circle at 68% 88%, rgba(58,26,54,.32), rgba(58,26,54,0) 64%), var(--o-c)`;
  const NUB_SH = 'inset 0 -2px 3px rgba(50,24,48,.28), inset 0 1px 1px rgba(255,250,242,.3), 0 2px 2px rgba(8,4,14,.5), 0 5px 8px -3px rgba(8,4,14,.5)';
  const WELL = 'inset 0 1.5px 2.5px rgba(8,4,14,.6), 0 1px 0 rgba(255,240,228,.06)';
  const CREAM = `linear-gradient(180deg, rgba(255,253,248,.5) 0%, rgba(255,253,248,0) 34%, rgba(90,60,70,0) 66%, rgba(90,60,70,.13) 100%),
    radial-gradient(120% 140% at 15% 0%, #f8efe3, #efe4d5 60%, #e0d3c3)`;
  const SLAB = (k = 6) => `linear-gradient(180deg, rgba(255,240,228,.028), rgba(255,240,228,0) 60%), color-mix(in oklab, var(--o-surface) ${100 - k}%, var(--o-c, var(--o-surface)))`;

  const css = `
&{--k-puff:${SP.puff};--k-settle:${SP.settle};--k-press:${SP.press};--k-on:#2c2030;--k-voice:color-mix(in oklab, var(--o-tag-peach) 52%, var(--o-fg));--k-p1:#3a3440;--k-p2:#2e2934;
  font-feature-settings:"ss01" 0;}

/* ---------- overview ---------- */
.o-date{letter-spacing:.05em;font-weight:600}
.o-sentence{letter-spacing:-.022em}
.o-sub{font-weight:500}
.o-shape-line{color:var(--o-fg-2)}
.o-shape-sep{color:var(--o-fg-4)}
.o-label{letter-spacing:.1em;padding-left:4px}
.o-past-line{padding-left:4px}

/* the rail: a thin pressed groove, "now" is a small apricot clay bead */
.o-rail-row::before{width:2px;border-radius:1px;background:rgba(8,4,14,.45);box-shadow:1px 0 0 rgba(255,240,228,.05)}
.o-rail-row::after{background:var(--o-ink);box-shadow:inset 0 1px 1.5px rgba(8,4,14,.7),0 0 0 1px rgba(255,240,228,.08)}
.o-rail-row.is-fixed::after{background:radial-gradient(circle at 35% 30%,#fff8ee,#d9cdbf);box-shadow:0 1px 1px rgba(8,4,14,.5)}
.o-rail-row.is-now::after{width:10px;height:10px;left:0;margin-top:-5px;background:radial-gradient(circle at 34% 28%,rgba(255,250,242,.6),rgba(255,250,242,0) 60%),var(--o-accent);box-shadow:0 1px 2px rgba(8,4,14,.6),0 0 0 4px rgba(242,180,152,.1)}

/* ---------- rows: calm matte slabs, each with its own body and a breath of its colour ---------- */
.o-thing{background:${SLAB(6)};min-height:54px}
.o-thing-title{font-weight:600}
.o-small .o-thing-body{padding:13px 16px 13px 0}
.o-share .o-thing-title{font-weight:650;letter-spacing:-.005em}
.o-share .o-thing-meta{color:var(--o-fg-2)}
.o-thing.is-passed .o-thing-meta,.o-thing.is-soon .o-thing-meta{color:color-mix(in oklab, var(--o-c) 55%, var(--o-fg-2));font-weight:600}
/* kept in today without a date: no slab, a hairline outline, the clay not yet coloured */
.o-thing.is-quiet{background:transparent;box-shadow:inset 0 0 0 1.25px rgba(255,240,228,.11)}
.o-thing.is-quiet .o-thing-title{color:var(--o-fg-2)}
.o-thing.is-quiet .o-thing-meta{color:var(--o-fg-3)}

/* the mark: a fat pastel clay button under your thumb */
.o-mark .o-mark-dot{width:22px;height:22px;border-radius:50% 52% 48% 50% / 52% 48% 52% 48%;background:${NUB};box-shadow:${NUB_SH};
  transform-origin:50% 62%;transition:transform 520ms var(--k-puff),box-shadow 300ms ease}
.o-share .o-mark .o-mark-dot,.o-work .o-mark .o-mark-dot{width:25px;height:25px}
.o-mark:active .o-mark-dot{transform:scale(1.1,.78) translateY(1px);transition:transform 110ms var(--k-press)}
.o-thing.is-quiet .o-mark .o-mark-dot{width:18px;height:18px;background:radial-gradient(circle at 34% 28%,rgba(255,250,242,.35),rgba(255,250,242,0) 60%),#4a4250;
  box-shadow:inset 0 -1.5px 2px rgba(8,4,14,.35),0 1.5px 2px rgba(8,4,14,.5),inset 0 0 0 1.5px color-mix(in oklab, var(--o-c) 45%, transparent)}
@media (hover:hover){.o-mark:hover .o-mark-dot{transform:translateY(-1px) scale(1.04)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name,.o-pinned-head:hover .o-pinned-title{color:#fff}}

/* ---------- the pinned work: a larger slab, the band is a groove with today as a clay bead ---------- */
.o-pinned{background:${SLAB(9)};box-shadow:var(--o-depth-1),inset 0 0 0 1px rgba(255,240,228,.03)}
.o-pinned-title{font-weight:650;color:var(--o-fg-2)}
.o-pinned .o-share,.o-pinned .o-share.is-quiet{background:none;box-shadow:none}
.o-pinned>.o-done,.o-pinned>.o-dropped{width:calc(100% - 16px);margin:2px 8px 4px;border-radius:14px}
.o-band{height:7px;gap:3px}
.o-band-cell{border-radius:4px;background:rgba(8,4,14,.32);box-shadow:${WELL}}
.o-band-cell.is-done{background:color-mix(in oklab, var(--o-c) 55%, var(--o-surface));box-shadow:inset 0 1px 1.5px rgba(8,4,14,.35)}
.o-band-cell.is-today{background:${NUB};box-shadow:0 1px 1.5px rgba(8,4,14,.55),inset 0 -1px 1px rgba(50,24,48,.25)}
.o-band-cell b{background:color-mix(in oklab, var(--o-c) 55%, var(--o-surface))}

/* ---------- the quiet endings, told apart by their body ---------- */
/* done: the slab sank into the table and left an imprint; the button is pressed into it, a check in the clay */
.o-done{background:rgba(8,4,14,.17);box-shadow:inset 0 1.5px 3px rgba(8,4,14,.4),inset 0 -1px 0 rgba(255,240,228,.035);min-height:44px}
.o-done>.o-mark-dot{position:relative;width:17px;height:17px;margin:0 15px 0 13.5px;opacity:1;background:color-mix(in oklab, var(--o-c) 48%, var(--o-ink));
  box-shadow:inset 0 2px 3px rgba(8,4,14,.6),0 1px 0 rgba(255,240,228,.08)}
.o-done>.o-mark-dot::after{content:"";position:absolute;left:5.6px;top:3.6px;width:4px;height:7.5px;border-right:2px solid color-mix(in oklab, var(--o-c) 70%, #fff);border-bottom:2px solid color-mix(in oklab, var(--o-c) 70%, #fff);border-radius:0 0 1.5px 0;transform:rotate(42deg);opacity:.9}
.o-done-title{color:var(--o-fg-3)}
/* a closed share: today's piece is pressed, the work goes on: the well is half filled, the next piece is named */
.o-done.is-share>.o-mark-dot{background:linear-gradient(0deg, color-mix(in oklab, var(--o-c) 70%, var(--o-ink)) 50%, rgba(8,4,14,.35) 50%)}
.o-done.is-share>.o-mark-dot::after{display:none}
.o-done.is-share .o-done-title{color:var(--o-fg-2)}
.o-done.is-share .o-done-note{color:var(--o-fg-2)}
/* dropped: it left the table: no imprint, only a short groove where it was */
.o-dropped{background:transparent;min-height:44px}
.o-dropped>.o-mark-dot{width:15px;height:4px;margin:0 16px 0 14.5px;border-radius:2px;background:rgba(8,4,14,.45);box-shadow:inset 0 1px 1px rgba(8,4,14,.7),0 1px 0 rgba(255,240,228,.08)}
.o-dropped .o-done-title{color:var(--o-fg-4)}
.o-done-note{color:var(--o-fg-3)}
.o-dropped .o-done-note{color:var(--o-fg-4)}

/* ---------- stacks: slabs laid on slabs ---------- */
.o-stack-title{background:${SLAB(4)};min-height:58px;
  box-shadow:0 9px 0 -4px var(--k-p1),0 17px 0 -9px var(--k-p2),var(--o-depth-1);
  transition:box-shadow var(--o-d-stack) var(--o-e-move)}
.o-stack[data-n="1"] .o-stack-title,.o-stack[data-n="0"] .o-stack-title{box-shadow:0 0 0 -4px var(--k-p1),0 0 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack[data-n="2"] .o-stack-title{box-shadow:0 9px 0 -4px var(--k-p1),0 0 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack:not(.is-open){margin-bottom:4px}
.o-stack.is-open:not(.is-gathering)>.o-stack-title{box-shadow:0 0 0 -4px var(--k-p1),0 0 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack-name{font-weight:650}
.o-stack-count{color:var(--o-fg-3);font-weight:600}
.o-stack-hint{color:var(--o-fg-3)}
.o-stack-body{margin:4px 7px 0;border-radius:12px 12px 22px 22px;background:rgba(8,4,14,.2);box-shadow:inset 0 2px 5px rgba(8,4,14,.5),inset 0 -1px 0 rgba(255,240,228,.045)}
.o-stack-inner{padding:7px 7px 8px;gap:6px}
/* things inside a stack sit in its tray: a little smaller, a little lower, so they belong to it */
.o-stack-inner>.o-thing{min-height:46px;border-radius:15px;box-shadow:inset 0 1px 0 rgba(255,240,228,.05),0 1px 1px rgba(8,4,14,.45),0 6px 10px -8px rgba(8,4,14,.7)}
.o-stack-inner>.o-thing .o-thing-body{padding-top:11px;padding-bottom:11px}
.o-stack-inner>.o-thing .o-thing-title{font-size:15px}
.o-stack-inner>.o-thing .o-mark .o-mark-dot{width:19px;height:19px}
.o-stack-inner>.o-done,.o-stack-inner>.o-dropped{min-height:40px;border-radius:14px}
.o-stack-chev::before{content:"";position:absolute;left:50%;top:50%;width:26px;height:26px;margin:-13px;border-radius:50%;background:rgba(8,4,14,.22);box-shadow:${WELL};z-index:-1}
.o-stack-chev{right:16px}
/* Teslimler: dated slips piled loosely, offset to the right */
.o-stack-due .o-stack-title{box-shadow:6px 9px 0 -4px var(--k-p1),12px 17px 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack-due[data-n="2"] .o-stack-title{box-shadow:6px 9px 0 -4px var(--k-p1),0 0 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack-due[data-n="1"] .o-stack-title,.o-stack-due.is-open:not(.is-gathering)>.o-stack-title{box-shadow:0 0 0 -4px var(--k-p1),0 0 0 -9px var(--k-p2),var(--o-depth-1)}
.o-stack-due .o-stack-name{color:color-mix(in oklab, var(--o-tag-butter) 40%, var(--o-fg))}
/* Bekleyenler: things resting in a hollow of the table, held */
.o-stack-wait .o-stack-title,.o-stack-wait[data-n] .o-stack-title,.o-stack-wait.is-open:not(.is-gathering)>.o-stack-title{background:rgba(8,4,14,.2);
  box-shadow:inset 0 2px 5px rgba(8,4,14,.5),inset 0 -1px 0 rgba(255,240,228,.04),0 1px 0 rgba(255,240,228,.04)}
.o-stack-wait .o-stack-name{color:var(--o-fg-2);font-weight:600}
.o-stack-wait:not(.is-open){margin-bottom:0}
/* day stacks: plain slabs, a little quieter */
.o-stack-day .o-stack-title{background:${SLAB(0)}}
.o-stack-shape{color:var(--o-fg-3)}

/* ---------- the opened thing ---------- */
.o-pop-card{background:linear-gradient(180deg, rgba(255,240,228,.035), rgba(255,240,228,0) 40%),color-mix(in oklab, var(--o-surface-2) 92%, var(--o-c, var(--o-surface-2)))}
.o-pop-kind{display:flex;align-items:center;gap:9px;color:var(--o-fg-3)}
.o-pop-kind::before{content:"";flex:none;width:12px;height:12px;border-radius:50%;background:${NUB};box-shadow:0 1px 1.5px rgba(8,4,14,.55),inset 0 -1px 1px rgba(50,24,48,.25)}
.o-past-card .o-pop-kind::before{--o-c:#d9cdbf}
.o-pop-title{letter-spacing:-.018em}
.o-pop-close{color:var(--o-fg-3)}
.o-pop-close{background:rgba(8,4,14,.2);box-shadow:${WELL};width:36px;height:36px;top:14px;right:14px}
.o-explain-text{color:var(--o-fg-2)}

/* the share bar: later days are hollows, today is a clay piece, done days are pressed flat */
.o-sharebar{gap:4px}
.o-sharebar-cell{gap:6px;min-width:31px}
.o-sharebar-cell.is-today{min-width:38px}
.o-sharebar-cell>i{height:32px;border-radius:12px 12px 11px 13px / 12px 13px 12px 11px;background:rgba(8,4,14,.28);box-shadow:inset 0 2px 3px rgba(8,4,14,.55),0 1px 0 rgba(255,240,228,.06)}
.o-sharebar-cell>i>em{font-size:12px;font-weight:650;letter-spacing:-.01em;white-space:nowrap;color:var(--o-fg-2)}
.o-sharebar-cell.is-today>i{background:radial-gradient(120% 90% at 30% 10%, rgba(255,252,246,.55), rgba(255,252,246,0) 50%),radial-gradient(circle at 70% 100%, rgba(58,26,54,.28), transparent 70%),var(--o-c);
  box-shadow:inset 0 -2px 3px rgba(50,24,48,.26),0 2px 2px rgba(8,4,14,.55),0 6px 8px -3px rgba(8,4,14,.5)}
.o-sharebar-cell.is-today>i>em{color:var(--k-on)}
.o-sharebar-cell.is-done>i{background:color-mix(in oklab, var(--o-c) 50%, var(--o-surface-2));box-shadow:inset 0 2px 3px rgba(8,4,14,.4),0 1px 0 rgba(255,240,228,.07)}
.o-sharebar-cell.is-done>i>em{color:var(--o-fg)}
.o-sharebar-cell>i>b{background:color-mix(in oklab, var(--o-c) 60%, #3a3040);box-shadow:inset 0 2px 3px rgba(8,4,14,.35)}
.o-sharebar-cell>u{font-size:11.5px;color:var(--o-fg-3);text-align:center}
.o-sharebar-cell.is-today>u{color:var(--o-fg)}
.o-sharebar-end>i{width:3px;height:32px;border-radius:2px;background:linear-gradient(90deg,#d9cdbf,#a69aa6);box-shadow:0 1px 1px rgba(8,4,14,.5)}

/* steps */
.o-steps-label{color:var(--o-fg-3)}
.o-step .o-mark .o-mark-dot{width:20px;height:20px}
.o-step.is-done .o-mark .o-mark-dot{position:relative;background:color-mix(in oklab, var(--o-c) 48%, var(--o-surface-2));box-shadow:inset 0 2px 3px rgba(8,4,14,.6),0 1px 0 rgba(255,240,228,.08);transform:scale(.92)}
.o-step.is-done .o-mark .o-mark-dot::after{content:"";position:absolute;left:6.4px;top:3.6px;width:4px;height:8px;border-right:2px solid color-mix(in oklab, var(--o-c) 70%, #fff);border-bottom:2px solid color-mix(in oklab, var(--o-c) 70%, #fff);transform:rotate(42deg)}

/* ---------- the bot speaks: its line is in its own warm voice ---------- */
.o-say{color:var(--k-voice);font-weight:650;letter-spacing:-.005em}
.o-say.is-float{color:var(--k-voice);text-shadow:0 1px 10px rgba(20,15,24,.9),0 0 2px rgba(20,15,24,.8)}
.o-stage .o-stage-say{color:var(--k-voice);font-weight:650}

/* ---------- the choice menu: one bar of cream clay, cut into pieces with a knife ---------- */
.o-menu{gap:3px;max-width:none;filter:drop-shadow(0 10px 14px rgba(8,4,14,.45))}
.o-menu-part{min-height:54px;padding:0 22px;font-size:17px;font-weight:650;color:var(--k-on);background:${CREAM};
  box-shadow:inset 0 -2px 3px rgba(80,50,60,.15),inset 0 1px 0 rgba(255,255,255,.55);transform-origin:50% 60%;
  transition:transform 560ms var(--k-puff),background-color var(--o-d-quick),opacity var(--o-d-quick),filter var(--o-d-quick)}
.o-menu-part:active:not(:disabled){transform:scale(.985,.92);transition:transform 110ms var(--k-press)}
.o-menu-part.is-chosen{color:var(--k-on);background:linear-gradient(180deg,rgba(90,60,70,.16),rgba(90,60,70,0) 45%),#ddd0bf;box-shadow:inset 0 2px 4px rgba(80,50,60,.3);transform:scale(.99,.95)}
.o-menu-part:disabled:not(.is-chosen){opacity:.5;filter:saturate(.6) brightness(.86)}
/* the chosen step stays as a pressed piece at the top of the same bar; tap it to go back */
.o-menu-head{min-height:40px;padding:0 18px;color:#5b4a58;font-size:var(--o-fs-small);font-weight:650;background:linear-gradient(180deg,rgba(90,60,70,.14),rgba(90,60,70,0) 50%),#d8cab8;box-shadow:inset 0 2px 3px rgba(80,50,60,.26)}
@media (hover:hover){.o-menu-part:hover:not(:disabled){filter:brightness(1.04)}.o-menu-head:hover{filter:brightness(1.04)}}
.o-menu-or{color:var(--o-fg-3);padding-left:22px}

/* ---------- the past pop ---------- */
.o-past-card .o-stack-title{background:${SLAB(0)}}
.o-past-more{color:var(--o-fg-2);font-weight:600}

/* ---------- the stage ---------- */
.o-listen-hint{color:var(--o-fg-4)}
.o-lyric-line{letter-spacing:-.012em}
.o-lyric-line.is-current{letter-spacing:-.018em}
/* caught meaning: a rolled coil of pastel clay under the words; every line's piece closes on itself with round ends */
.o-block{padding-bottom:.14em;-webkit-box-decoration-break:clone;box-decoration-break:clone;--kil-t:.3em;
  background:
    radial-gradient(circle closest-side, var(--o-c) 86%, transparent 100%) left calc(100% * var(--kil-p)) bottom .03em / var(--kil-t) var(--kil-t) no-repeat,
    linear-gradient(180deg, rgba(255,252,246,.5), rgba(255,252,246,0)) left calc(var(--kil-t) * .7) bottom calc(.03em + var(--kil-t) * .5) / calc((100% - var(--kil-t) * 1.4) * var(--kil-p)) calc(var(--kil-t) * .36) no-repeat,
    linear-gradient(var(--o-c), var(--o-c)) left calc(var(--kil-t) / 2) bottom .03em / calc((100% - var(--kil-t)) * var(--kil-p)) var(--kil-t) no-repeat,
    radial-gradient(circle closest-side, var(--o-c) 86%, transparent 100%) left 0 bottom .03em / var(--kil-t) var(--kil-t) no-repeat;
  --kil-p:0;transition:--kil-p 640ms var(--k-settle), opacity 200ms}
.o-block:not(.is-caught){background-image:none}
.o-block.is-caught{--kil-p:1}
.o-lyric-line:not(.is-current) .o-block.is-caught{opacity:.8}
.o-ex-said .o-block{--kil-p:1;--kil-t:.24em;opacity:.75}
.o-caret{width:3px;border-radius:2px;background:var(--o-accent)}
.o-type-hint{color:var(--o-fg-4)}

/* heard rows: the understood things, as slabs */
.o-heard-row{background:${SLAB(7)};box-shadow:var(--o-depth-1);font-weight:600}
.o-heard-row>.o-mark-dot,.o-ex .o-heard-row>.o-mark-dot{width:14px;height:14px;background:${NUB};box-shadow:0 1px 1.5px rgba(8,4,14,.55),inset 0 -1px 1px rgba(50,24,48,.25)}
.o-heard-where{color:var(--o-fg-2)}
.o-ex .o-heard-row{background:none;box-shadow:none}
.o-ex-day{letter-spacing:.1em}

/* the two small controls: dark clay pebbles under the thumb */
.o-ctl{width:44px;height:44px;color:var(--o-fg-2);background:radial-gradient(circle at 34% 26%, rgba(255,240,228,.14), rgba(255,240,228,0) 60%),#37303d;
  box-shadow:inset 0 -2px 3px rgba(8,4,14,.35),inset 0 1px 0 rgba(255,240,228,.08),0 2px 3px rgba(8,4,14,.5),0 8px 12px -6px rgba(8,4,14,.6);
  transition:transform 520ms var(--k-puff),background-color var(--o-d-quick),color var(--o-d-quick)}
.o-ctl:active{transform:scale(1.06,.88);transition:transform 110ms var(--k-press)}
.o-ctl.is-on{color:var(--k-on);background:${CREAM}}

/* ---------- the bot: a small apricot clay dumpling ---------- */
.kil-bot{position:absolute;left:0;top:0;width:56px;height:56px;transform-origin:0 0;pointer-events:none}
.kil-bot i{position:absolute;display:block}
.kb-shadow{left:11px;right:11px;bottom:0;height:8px;border-radius:50%;background:radial-gradient(closest-side, rgba(8,4,14,.7), rgba(8,4,14,0));animation:kil-shadow 5.2s ease-in-out infinite}
.kb-bob{left:0;right:0;top:0;bottom:4px;animation:kil-bob 5.2s ease-in-out infinite}
.kb-tilt{inset:0;transform-origin:50% 92%;transition:transform 700ms var(--k-puff)}
.kb-sq{inset:0;transform-origin:50% 100%}
.kb-clay{left:3px;right:3px;bottom:2px;height:46px;transform-origin:50% 100%;border-radius:50% 50% 46% 46% / 58% 58% 42% 42%;
  background:radial-gradient(circle at 32% 22%, rgba(255,250,242,.46), rgba(255,250,242,0) 48%),
    radial-gradient(ellipse 70% 50% at 50% 104%, rgba(255,214,190,.3), transparent 70%),
    radial-gradient(circle at 70% 78%, rgba(140,66,44,.4), rgba(140,66,44,0) 60%),
    radial-gradient(circle at 46% 40%, #f8c9a4, #f3b48e 52%, #db9270 100%);
  box-shadow:inset -4px -6px 10px rgba(130,60,40,.28), inset 3px 4px 8px rgba(255,236,222,.4), 0 1px 2px rgba(8,4,14,.3);
  animation:kil-breathe 4.4s ease-in-out infinite}
.kb-print{right:7px;top:14px;width:12px;height:16px;border-radius:50%;transform:rotate(-18deg);background:radial-gradient(closest-side at 46% 40%, rgba(130,56,58,.2), transparent 80%);box-shadow:1px 1px 1px rgba(255,236,222,.16)}
.kb-face{left:0;right:0;top:20px;height:16px;transform:translate(var(--lx,0px),var(--ly,0px));transition:transform 600ms var(--k-puff)}
.kb-eyes{inset:0;transform-origin:50% 50%}
.kb-eye{top:0;width:6.5px;height:11px;border-radius:50%;background:radial-gradient(circle at 62% 26%, rgba(255,246,236,.9) 0 1.1px, transparent 1.6px),#3b2431;box-shadow:inset 0 1.5px 1px rgba(0,0,0,.45), 0 1px 0 rgba(255,232,216,.5);
  transition:height 320ms var(--k-puff), top 320ms var(--k-puff), width 320ms var(--k-puff), border-radius 320ms ease}
.kb-eye.l{left:16px}.kb-eye.r{right:16px}
.kb-blush{top:14px;width:8px;height:4px;border-radius:50%;background:rgba(236,140,138,.2);filter:blur(1px);transition:opacity 400ms}
.kb-blush.l{left:8px}.kb-blush.r{right:8px}
.kil-bot.is-listen .kb-tilt{transform:rotate(7deg) translateX(1.5px)}
.kil-bot.is-listen .kb-eye{height:12px;top:-1px}
.kil-bot.is-listen .kb-bob{animation-duration:3.4s}
.kil-bot.is-listen .kb-sq{animation:kil-hum 1.7s ease-in-out infinite}
.kil-bot.is-think .kb-clay{animation:kil-knead 1.5s ease-in-out infinite}
.kil-bot.is-think .kb-eye{height:6px;width:6px;top:0}
.kil-bot.is-think .kb-face{animation:kil-ponder 3s ease-in-out infinite}
.kil-bot.is-think .kb-tilt{transform:rotate(-4deg)}
.kil-bot.is-speak .kb-eye,.kil-bot.is-nod .kb-eye{height:6px;top:3px;border-radius:50% 50% 40% 40% / 85% 85% 15% 15%}
.kil-bot.is-speak .kb-sq{animation:kil-chat .46s ease-in-out infinite}
.kil-bot.is-speak .kb-tilt{transform:rotate(-3deg)}
.kil-bot.is-nod .kb-blush{opacity:1.6}
.kil-bot.is-travel .kb-tilt{transform:rotate(var(--kil-tilt,0deg)) scale(.94,1.07);transition:transform 260ms var(--o-e-move)}
.kil-bot.is-travel .kb-bob,.kil-bot.is-travel .kb-shadow{animation-play-state:paused}
.kil-bot.tl .kb-tilt{transform:rotate(-9deg)}
.kil-bot.tr .kb-tilt{transform:rotate(8deg) translateX(1px)}
@keyframes kil-bob{0%,100%{transform:translateY(-1px)}50%{transform:translateY(-4px)}}
@keyframes kil-shadow{0%,100%{transform:scale(1);opacity:.85}50%{transform:scale(.86);opacity:.6}}
@keyframes kil-breathe{0%,100%{transform:scale(1,1)}50%{transform:scale(1.025,.965)}}
@keyframes kil-hum{0%,100%{transform:none}50%{transform:translateY(1px) scale(1.02,.975)}}
@keyframes kil-chat{0%,100%{transform:none}40%{transform:translateY(-1.5px) scale(.985,1.025)}75%{transform:scale(1.025,.97)}}
@keyframes kil-knead{0%,100%{transform:scale(1,1);border-radius:50% 50% 46% 46% / 58% 58% 42% 42%}
  30%{transform:scale(1.06,.93);border-radius:54% 46% 48% 44% / 52% 60% 40% 48%}
  65%{transform:scale(.96,1.05);border-radius:46% 54% 44% 48% / 62% 54% 46% 40%}}
@keyframes kil-ponder{0%,100%{transform:translate(-3px,-3px)}45%,55%{transform:translate(3px,-4px)}}

@media (prefers-reduced-motion: reduce){
  .kil-bot *{animation:none!important}
  .o-block{transition:none}
}
`;

  /* =====================================================================
     the background: a table of soft clay with a hand-pressed hollow that holds what you put down
     ===================================================================== */
  const CACHE = {};
  // a fine, tileable relief: the tooth of hand-smoothed clay, lit from the upper right. Device pixels, 1:1.
  function makeTooth(size) {
    if (CACHE['tooth' + size]) return CACHE['tooth' + size];
    const P = 64, rnd = new Float32Array(P * P);
    let s = 7; const rand = () => (s = (s * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < rnd.length; i++) rnd[i] = rand();
    const sm = t => t * t * (3 - 2 * t);
    const vn = (x, y, per) => { // periodic value noise
      const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, m = per;
      const a = rnd[((yi % m + m) % m) * P + ((xi % m + m) % m)], b = rnd[((yi % m + m) % m) * P + (((xi + 1) % m + m) % m)];
      const c = rnd[(((yi + 1) % m + m) % m) * P + ((xi % m + m) % m)], d = rnd[(((yi + 1) % m + m) % m) * P + (((xi + 1) % m + m) % m)];
      const u = sm(xf), v = sm(yf);
      return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
    };
    const N = size, H = new Float32Array(N * N);
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      // features of a few device pixels: 64, then 32 cells across the tile; slightly smeared sideways like a palm stroke
      const u = x / N, v = y / N;
      const w = vn(u * 8, v * 8, 8);
      H[y * N + x] = vn(u * 128, v * 128, 64) * .5 + vn(u * 64 + w * 1.5, v * 48, 64) * .35 + vn(u * 32 + w * 2, v * 32, 32) * .15;
    }
    const cv = document.createElement('canvas'); cv.width = cv.height = N;
    const g = cv.getContext('2d'), img = g.createImageData(N, N), L = [.48, -.58, .66];
    for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const xl = (x + N - 1) % N, xr = (x + 1) % N, yu = (y + N - 1) % N, yd = (y + 1) % N;
      const dx = (H[y * N + xr] - H[y * N + xl]) * 3.2, dy = (H[yd * N + x] - H[yu * N + x]) * 3.2;
      const il = 1 / Math.hypot(dx, dy, 1), d = (-dx * L[0] - dy * L[1] + L[2]) * il;
      const v = Math.max(0, Math.min(255, 128 + (d - L[2]) * 230)), i = (y * N + x) * 4;
      img.data[i] = img.data[i + 1] = img.data[i + 2] = v; img.data[i + 3] = 255;
    }
    g.putImageData(img, 0, 0);
    return (CACHE['tooth' + size] = cv);
  }
  // film grain, one value per device pixel, zero mean
  function makeGrain() {
    if (CACHE.grain) return CACHE.grain;
    const N = 192, cv = document.createElement('canvas'); cv.width = cv.height = N;
    const g = cv.getContext('2d'), img = g.createImageData(N, N);
    for (let i = 0; i < img.data.length; i += 4) { const up = Math.random() < .5, a = Math.random() * 13; img.data[i] = img.data[i + 1] = img.data[i + 2] = up ? 255 : 0; img.data[i + 3] = a; }
    g.putImageData(img, 0, 0);
    return (CACHE.grain = cv);
  }
  // the tooth and the grain in one device-pixel layer, centred on mid grey, laid over the table with 'overlay'
  function makeFine() {
    if (CACHE.fine) return CACHE.fine;
    const t = makeTooth(256), N = 256, cv = document.createElement('canvas'); cv.width = cv.height = N;
    const g = cv.getContext('2d'); g.drawImage(t, 0, 0);
    const gr = makeGrain(); g.fillStyle = g.createPattern(gr, 'repeat'); g.globalAlpha = 1; g.fillRect(0, 0, N, N);
    return (CACHE.fine = cv);
  }

  const background = {
    create(layer, ctx) {
      const cv = layer.canvas, g = cv.getContext('2d');
      const S = 5; // the relief is smooth: it is solved on a 5-point grid and drawn up; fine texture is added at device pixels
      let W = 390, H = 780, D = 1, gw = 0, gh = 0, hf = null, small = null, sg = null, img = null, finePat = null;
      const fine = makeFine();
      // the hollow: where it sits, how deep, how wide; the light that rakes across it
      const P = {cx: .6, cy: .15, tcx: .6, tcy: .15, A: 1, tA: 1, rx: .46, trx: .46, I: 1, tI: 1};
      let think = 0, thinkK = 0, listen = 0, listenK = 0, phase = 0, wob = 0;
      const marks = [];
      let acc = 0, drawn = false;
      function size() {
        gw = Math.ceil(W / S) + 2; gh = Math.ceil(H / S) + 2;
        hf = new Float32Array(gw * gh);
        small = document.createElement('canvas'); small.width = gw; small.height = gh;
        sg = small.getContext('2d'); img = sg.createImageData(gw, gh);
        finePat = g.createPattern(fine, 'repeat');
      }
      const target = () => {
        const sc = ctx.scene;
        if (sc === 'stage') { P.tcx = .3; P.tcy = .24; P.tA = 1.15; P.trx = .5; P.tI = 1.05; }
        else if (sc === 'pop' || sc === 'past') { P.tcx = .6; P.tcy = .13; P.tA = .55; P.trx = .44; P.tI = .7; }
        else { P.tcx = .6; P.tcy = .15; P.tA = 1; P.trx = .46; P.tI = 1; }
      };
      function paint(t, dt, p) {
        const still = ctx.reduced, k = still ? 1 : Math.min(1, dt * 1.5);
        P.cx += (P.tcx - P.cx) * k; P.cy += (P.tcy - P.cy) * k; P.A += (P.tA - P.A) * k; P.rx += (P.trx - P.rx) * k; P.I += (P.tI - P.I) * k;
        listenK += (listen - listenK) * (still ? 1 : Math.min(1, dt * 2.2));
        thinkK += (think - thinkK) * (still ? 1 : Math.min(1, dt * 1.6));
        // the clay is slowly settling; kneaded faster while the bot thinks
        if (!still) { phase += dt * (.05 + thinkK * .7); wob += dt * (1 + thinkK * 2.2); }
        const breath = still ? 0 : Math.sin(t * 2.4) * .12 * listenK;
        const A = 15 * P.A * (1 + listenK * .45 + breath), rx = W * P.rx * (1 + listenK * .1), ry = H * .19 * (1 + listenK * .08);
        const cx = P.cx * W + (p.x / W - .5) * 6 + Math.cos(wob) * 5 * thinkK, cy = P.cy * H + Math.sin(wob * 1.3) * 4 * thinkK;
        // heights: the cupped hollow with its soft rim, palm strokes that smoothed the clay, dents and swells
        for (let j = 0; j < gh; j++) {
          const y = (j - 1) * S, fadeY = Math.exp(-Math.pow(y / (H * .62), 2));
          if (y > H * .76) { hf.fill(0, j * gw, (j + 1) * gw); continue; } // flat below: nothing to solve
          for (let i = 0; i < gw; i++) {
            const x = (i - 1) * S, dx = (x - cx) / rx, dy = (y - cy) / ry, q = dx * dx + dy * dy;
            // a cup pressed by a palm: a smooth bowl, a soft raised rim, slightly uneven like a hand made it
            const th = Math.atan2(dy, dx), rr = Math.sqrt(q) / (1 + .07 * Math.sin(2 * th + .6) + .04 * Math.sin(3 * th - 1.1));
            let h = rr < 1 ? -A * (1 - rr * rr) * (1 - rr * rr) : 0;
            const rim = (rr - 1.03) / .2;
            h += A * .3 * Math.exp(-rim * rim);
            // the palm strokes that smoothed the table: long, fine, very shallow
            const u = x * .93 + y * .37 + 14 * Math.sin(y * .005 + x * .003);
            h += .14 * Math.sin(u * .33 + phase) * (.6 + .4 * Math.sin(y * .008 + x * .002 + phase * .3)) * fadeY;
            hf[j * gw + i] = h;
          }
        }
        for (let m = marks.length - 1; m >= 0; m--) {
          const d = marks[m]; d.t += dt;
          const inn = Math.min(1, d.t / .16), a = inn * Math.exp(-Math.max(0, d.t - .25) / 1.7) * d.a;
          if (a < .02 && d.t > .5) { marks.splice(m, 1); continue; }
          const r2 = d.r * d.r, i0 = Math.max(0, Math.floor((d.x - d.r * 2.4) / S) + 1), i1 = Math.min(gw - 1, Math.ceil((d.x + d.r * 2.4) / S) + 1);
          const j0 = Math.max(0, Math.floor((d.y - d.r * 2.4) / S) + 1), j1 = Math.min(gh - 1, Math.ceil((d.y + d.r * 2.4) / S) + 1);
          for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
            const ex = (i - 1) * S - d.x, ey = (j - 1) * S - d.y, q = (ex * ex + ey * ey) / r2;
            hf[j * gw + i] += d.depth * a * (-Math.exp(-q) + .45 * Math.exp(-q * .4));
          }
        }
        // light: a soft lamp that slowly circles the hollow, so the rim's lit side turns; warmer when listening, dimmer under a passing thought
        const az = -.85 + (still ? 0 : Math.sin(t * .045) * .55), el = .62;
        const Lx = Math.cos(az) * Math.cos(el), Ly = Math.sin(az) * Math.cos(el), Lz = Math.sin(el);
        const I = Math.max(0, P.I * (1 + listenK * .3 + breath * .6 - thinkK * (.22 + (still ? 0 : Math.sin(t * 1.7) * .06))));
        const warm = listenK;
        const data = img.data;
        for (let j = 0; j < gh; j++) {
          const y = (j - 1) * S, v = y / H, jm = Math.max(0, j - 1), jp = Math.min(gh - 1, j + 1);
          // the table: lighter far away under the lamp, falling into shade toward you
          const br = 39 - 13 * Math.min(1, v / .45) - 8 * Math.max(0, (v - .45) / .55);
          for (let i = 0; i < gw; i++) {
            const im = Math.max(0, i - 1), ip = Math.min(gw - 1, i + 1);
            const hx = (hf[j * gw + ip] - hf[j * gw + im]) / (2 * S), hy = (hf[jp * gw + i] - hf[jm * gw + i]) / (2 * S);
            const il = 1 / Math.sqrt(hx * hx + hy * hy + 1), sh = ((-hx * Lx - hy * Ly + Lz) * il - Lz) * I;
            const x = (i - 1) * S, ddx = (x - cx) / (rx * 1.5), ddy = (y - cy) / (ry * 1.9);
            const pool = Math.exp(-(ddx * ddx + ddy * ddy)) * I; // the lamp's light pooling in the cup
            const lit = sh * 175, o = (j * gw + i) * 4;
            data[o] = br + 3 + pool * (24 + warm * 10) + lit * 1.05;
            data[o + 1] = br - 4 + pool * (16 + warm * 6) + lit * .9;
            data[o + 2] = br + 6 + pool * (13 + warm * 2) + lit * .8;
            data[o + 3] = 255;
          }
        }
        sg.putImageData(img, 0, 0);
        blit();
      }
      function blit() {
        g.setTransform(D, 0, 0, D, 0, 0);
        g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
        g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high';
        g.drawImage(small, -S * 1.5, -S * 1.5, gw * S, gh * S);
        // the clay's tooth and the film grain, one value per device pixel
        g.setTransform(1, 0, 0, 1, 0, 0);
        g.globalCompositeOperation = 'overlay'; g.globalAlpha = .16;
        g.fillStyle = finePat; g.fillRect(0, 0, cv.width, cv.height);
        g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1;
      }
      return {
        resize(w, h, dpr) { W = w; H = h; D = dpr; size(); drawn = false; },
        event(type, d) {
          if (type === 'scene' || type === 'stage' || type === 'pop') target();
          if (type === 'listening') listen = d.on ? 1 : 0;
          if (type === 'thinking') think = d.on ? 1 : 0;
          if (d && d.x != null && !ctx.reduced && (type === 'settle' || type === 'gather' || type === 'spread')) {
            if (marks.length > 9) marks.shift();
            // settle: a thumbprint pressed in; gather: things pressed back into the pile; spread: the clay lifts a little where they come out
            marks.push({x: d.x, y: d.y, t: 0, r: type === 'settle' ? 26 : 34, depth: type === 'spread' ? -4 : type === 'settle' ? 7 : 4.5, a: 1});
          }
        },
        frame(t, dt, p) {
          if (!hf) size();
          // the relief changes slowly: solve it about 30 times a second, draw it every frame
          acc += dt;
          if (acc >= 1 / 32 || ctx.reduced || !drawn) { const t0 = performance.now(); paint(t, acc, p); acc = 0; drawn = true; if (window.__kilProbe) window.__kilProbe.push(performance.now() - t0); }
        },
        destroy() { g.setTransform(1, 0, 0, 1, 0, 0); g.globalCompositeOperation = 'source-over'; g.globalAlpha = 1; g.clearRect(0, 0, cv.width, cv.height); hf = null; }
      };
    }
  };

  /* =====================================================================
     the bot: a small apricot clay dumpling. Core moves the host; this draws the states.
     ===================================================================== */
  const bot = {
    create(host, ctx) {
      const el = document.createElement('span');
      el.className = 'kil-bot';
      el.innerHTML = '<i class="kb-shadow"></i><i class="kb-bob"><i class="kb-tilt"><i class="kb-sq"><i class="kb-clay"></i><i class="kb-print"></i>'
        + '<i class="kb-face"><i class="kb-blush l"></i><i class="kb-blush r"></i><i class="kb-eyes"><i class="kb-eye l"></i><i class="kb-eye r"></i></i></i></i></i></i>';
      host.appendChild(el);
      const $ = s => el.querySelector(s), sq = $('.kb-sq'), eyes = $('.kb-eyes'), face = $('.kb-face');
      const fit = () => { const z = parseFloat(getComputedStyle(ctx.root).getPropertyValue('--o-bot-size')) || 58; el.style.transform = `scale(${z / 56})`; };
      fit();
      let st = 'idle', once = 0, dead = false, life = 0, lookT = 0;
      const R = () => ctx.reduced;
      const cls = extra => { el.className = 'kil-bot is-' + st + (extra ? ' is-' + extra : ''); };
      const anim = (node, kf, ms, ease) => R() ? null : node.animate(kf, {duration: ms, easing: ease || SP.puff});
      const look = (x, y) => { face.style.setProperty('--lx', x + 'px'); face.style.setProperty('--ly', y + 'px'); };
      cls();
      // ambient life: blinks, and now and then a small head tilt; never wandering
      (function ambient() {
        if (dead) return;
        life = setTimeout(() => {
          if (dead) return;
          if (!R() && !document.hidden) {
            anim(eyes, [{transform: 'scaleY(1)'}, {transform: 'scaleY(.12)'}, {transform: 'scaleY(1)'}], 190, 'ease-in-out');
            if (st === 'idle' && Math.random() < .35) {
              const side = Math.random() < .5 ? 'tl' : 'tr';
              el.classList.add(side); look(side === 'tl' ? -2 : 2, -1);
              setTimeout(() => { el.classList.remove('tl', 'tr'); look(0, 0); }, 1500);
            }
          }
          ambient();
        }, 2600 + Math.random() * 3400);
      })();
      // a press on the bot squashes it: the thing under your finger
      const btn = host.closest('.o-bot');
      const down = () => { anim(sq, [{transform: 'none'}, {transform: 'scale(1.12,.84)'}], 110, SP.press); sq._held = true; };
      const up = () => { if (!sq._held) return; sq._held = false; anim(sq, [{transform: 'scale(1.12,.84)'}, {transform: 'none'}], 560, SP.puff); };
      // eyes glance toward where you touch, briefly
      const move = e => {
        if (st !== 'idle' || R()) return;
        const r = el.getBoundingClientRect(), dx = e.clientX - (r.left + r.width / 2), dy = e.clientY - (r.top + r.height / 2), d = Math.hypot(dx, dy) || 1;
        look(dx / d * 2.4, dy / d * 1.6); clearTimeout(lookT); lookT = setTimeout(() => look(0, 0), 1400);
      };
      if (btn) { btn.addEventListener('pointerdown', down); btn.addEventListener('pointerup', up); btn.addEventListener('pointerleave', up); btn.addEventListener('pointercancel', up); }
      ctx.root.addEventListener('pointerdown', move);
      return {
        set(state, info) {
          fit();
          if (state === 'nod') {
            clearTimeout(once); cls('nod');
            anim(sq, [{transform: 'none'}, {transform: 'translateY(2px) scale(1.06,.9)', offset: .32}, {transform: 'none'}], 460, 'ease-out');
            once = setTimeout(() => cls(), 520); return;
          }
          if (state === 'settle') {
            clearTimeout(once); look(0, 0); cls();
            anim(sq, [{transform: 'scale(1.14,.84)'}, {transform: 'none'}], 620, SP.puff);
            return;
          }
          if (state === 'travel') {
            const dx = info.to.x - info.from.x, dy = info.to.y - info.from.y;
            el.style.setProperty('--kil-tilt', Math.max(-12, Math.min(12, dx / 18)) + 'deg');
            look(Math.sign(dx) * 2.5, Math.sign(dy) * 1.5);
            clearTimeout(once); cls('travel'); return;
          }
          st = state; clearTimeout(once);
          if (st === 'listen') look(2, 1); else if (st === 'think') look(0, 0); else if (st === 'speak') look(1, 0); else look(0, 0);
          cls();
        },
        destroy() {
          dead = true; clearTimeout(once); clearTimeout(life); clearTimeout(lookT);
          if (btn) { btn.removeEventListener('pointerdown', down); btn.removeEventListener('pointerup', up); btn.removeEventListener('pointerleave', up); btn.removeEventListener('pointercancel', up); }
          ctx.root.removeEventListener('pointerdown', move);
          el.remove();
        }
      };
    }
  };

  /* =====================================================================
     motion: press in fast, puff back with one soft overshoot
     ===================================================================== */
  const done = a => a && a.finished ? a.finished.catch(() => {}) : Promise.resolve();
  const cur = el => { const cs = getComputedStyle(el); return {t: cs.transform === 'none' ? 'none' : cs.transform, o: +cs.opacity}; };
  const stop = els => els.forEach(e => e && e.getAnimations().forEach(a => a.cancel()));
  const T_OF = (r, el) => `translate(${r.x}px,${r.y}px) scale(${r.w / (el.offsetWidth || 1)},${r.h / (el.offsetHeight || 1)})`;

  const motion = {
    // the row is pressed and sinks into the table; the button stays down
    settle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.defaults.settle.call(c, el, from);
      el.style.overflow = 'hidden';
      const d = c.dur('quick') * 1.3;
      const a = el.animate([
        {height: (from ? from.h : to.h) + 'px', transform: `translateY(${from ? from.y - to.y : 0}px) scale(1,.97)`, opacity: .5},
        {height: to.h + 'px', transform: 'none', opacity: 1}], {duration: d, easing: SP.settle});
      const dot = el.querySelector('.o-mark-dot');
      if (dot) dot.animate([{transform: 'scale(1.3,.7)'}, {transform: 'none'}], {duration: d * 1.6, easing: SP.puff});
      return done(a).then(() => { el.style.overflow = ''; });
    },
    // it puffs back up out of the table
    unsettle(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.defaults.unsettle.call(c, el, from);
      el.style.overflow = 'hidden';
      const d = c.dur('quick') * 1.3;
      const a = el.animate([{height: (from ? from.h : to.h) + 'px', transform: 'scale(1,.96)', opacity: .5}, {height: to.h + 'px', transform: 'none', opacity: 1}], {duration: d, easing: SP.settle});
      const dot = el.querySelector('.o-mark-dot');
      if (dot) dot.animate([{transform: 'scale(.6)'}, {transform: 'none'}], {duration: d * 1.6, easing: SP.puff});
      return done(a).then(() => { el.style.overflow = ''; });
    },
    // the thing lifts out of its place and grows; a slight stretch as it rises, a soft squash as it arrives
    pop(el, from, open) {
      const c = this;
      if (!open || c.reduced) return c.defaults.pop.call(c, el, from, open);
      const now = cur(el); stop([el]);
      const to = c.rel(el), d = c.dur('pop');
      const at = from ? T_OF({x: from.x - to.x, y: from.y - to.y, w: from.w, h: from.h}, el) : 'translateY(10px) scale(.96)';
      el.classList.add('is-veiled');
      setTimeout(() => el.classList.remove('is-veiled'), d * .45);
      const start = now.t !== 'none' ? now.t : at;
      return done(el.animate([
        {transform: start, opacity: now.t !== 'none' ? now.o : .45, borderRadius: '20px'},
        {transform: 'translateY(-3px) scale(.992,1.008)', opacity: 1, offset: .62},
        {transform: 'translateY(0) scale(1.004,.993)', offset: .84},
        {transform: 'none', opacity: 1}], {duration: d * 1.15, easing: c.ease('move')}));
    },
    // the things come out of the title and puff into their places
    spread(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      if (c.reduced) return c.defaults.spread.call(c, stack, kids);
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      body.style.height = 'auto';
      const h1 = body.offsetHeight, tr = c.rel(title), d = c.dur('stack');
      body.style.overflow = 'visible';
      if (title) title.animate([{transform: 'scale(1.012,.95)'}, {transform: 'none'}], {duration: d * 1.2, easing: SP.puff});
      const a = body.animate([{height: h0 + 'px'}, {height: h1 + 'px'}], {duration: d, easing: SP.calm});
      kids.forEach((k, i) => {
        const r = c.rel(k), mid = now[i].t !== 'none' && now[i].o < .99;
        const from = mid ? now[i] : {t: `translate(0px,${tr.y + 8 - r.y}px) scale(.92,.6)`, o: 0};
        k.style.transformOrigin = '50% 0';
        k.animate([{transform: from.t, opacity: from.o}, {opacity: 1, offset: .22}, {transform: 'none', opacity: 1}],
          {duration: d * 1.15, delay: Math.min(i, 5) * 34, easing: SP.settle, fill: 'backwards'});
      });
      return done(a).then(() => { body.style.height = ''; body.style.overflow = ''; kids.forEach(k => { k.style.transformOrigin = ''; }); });
    },
    // they tuck back into the title without bounce; the pile receives them with a small squash
    gather(stack, kids) {
      const c = this, body = stack.querySelector('[data-body]'), title = stack.querySelector('[data-title]');
      if (c.reduced) return c.defaults.gather.call(c, stack, kids);
      const h0 = body.getBoundingClientRect().height / c.scale(), now = kids.map(cur);
      stop([body, ...kids]);
      const tr = c.rel(title), d = c.dur('stack'), n = kids.length;
      body.style.overflow = 'visible';
      kids.forEach((k, i) => {
        const r = c.rel(k);
        k.animate([{transform: now[i].t, opacity: now[i].o}, {transform: `translate(0px,${tr.y + 8 - r.y}px) scale(.94,.7)`, opacity: .2, offset: .78}, {transform: `translate(0px,${tr.y + 8 - r.y}px) scale(.9,.6)`, opacity: 0}],
          {duration: d * .9, delay: Math.min(n - 1 - i, 5) * 18, easing: c.ease('move'), fill: 'forwards'});
      });
      const total = d * .9 + Math.min(n - 1, 5) * 18;
      setTimeout(() => { if (title && stack.classList.contains('is-gathering')) title.animate([{transform: 'scale(1.018,.94)'}, {transform: 'none'}], {duration: 560, easing: SP.puff}); }, total * .8);
      return done(body.animate([{height: h0 + 'px'}, {height: '0px'}], {duration: total, easing: c.ease('move'), fill: 'forwards'}));
    },
    // a thing comes from the bot, lands, squashes a little and rests
    land(el, from) {
      const c = this, to = c.rel(el);
      if (c.reduced) return c.defaults.land.call(c, el, from);
      const fx = from ? from.x + from.w / 2 - (to.x + to.w / 2) : 0, fy = from ? from.y + from.h / 2 - (to.y + to.h / 2) : -10;
      el.style.transformOrigin = '50% 100%';
      return done(el.animate([
        {transform: `translate(${fx}px,${fy}px) scale(.3)`, opacity: 0},
        {transform: `translate(${fx * .3}px,${fy * .3 - 10}px) scale(.9,1.04)`, opacity: 1, offset: .5},
        {transform: 'translate(0,0) scale(1.02,.95)', offset: .78},
        {transform: 'none', opacity: 1}], {duration: c.dur('travel') * .85, easing: 'cubic-bezier(.35,.2,.3,1)'})).then(() => { el.style.transformOrigin = ''; });
    },
    // a word sets down like a small soft piece
    word(el) {
      const c = this;
      if (c.reduced) return c.defaults.word.call(c, el);
      el.style.transformOrigin = '50% 90%';
      return done(el.animate([{opacity: 0, transform: 'translateY(.3em) scale(.94,.72)'}, {opacity: 1, offset: .35}, {opacity: 1, transform: 'none'}],
        {duration: c.dur('word') * 1.6, easing: SP.settle}));
    },
    highlight(block) {
      block.classList.add('is-caught');
      return new Promise(r => setTimeout(r, this.dur('stack')));
    },
    // the bar grows to its new size; the pieces puff in from flat
    menuStep(menu, dir, prevH) {
      const c = this, h = menu.offsetHeight, d = c.dur('quick');
      if (c.reduced) return c.defaults.menuStep.call(c, menu, dir, prevH);
      stop([menu, ...menu.children]);
      menu.style.overflow = 'hidden';
      const a = menu.animate([{height: prevH + 'px'}, {height: h + 'px'}], {duration: d * 1.35, easing: SP.calm});
      [...menu.children].forEach((p, i) => p.animate([
        {opacity: 0, transform: `translateY(${dir === 'back' ? -6 : 6}px) scale(.96,.4)`}, {opacity: 1, offset: .25}, {opacity: 1, transform: 'none'}],
        {duration: d * 2, delay: 30 + i * 46, easing: SP.puff, fill: 'backwards'}));
      return done(a).then(() => { menu.style.overflow = ''; });
    },
    // home sinks a little into the table, the stage rises; no blur
    sceneChange(from, to, L) {
      const c = this, d = c.dur('pop') * 1.2, e = c.ease('move');
      if (c.reduced) return c.defaults.sceneChange.call(c, from, to, L);
      const under = [L.home].concat(from === 'pop' || to === 'pop' ? [L.pop, L.scrim] : []);
      if (to === 'stage') {
        under.forEach(x => x.animate([{opacity: 1, transform: 'none'}, {opacity: 0, transform: 'translateY(8px) scale(.985)'}], {duration: d, easing: e}));
        return done(L.stage.animate([{opacity: 0, visibility: 'visible', transform: 'translateY(12px)'}, {opacity: 1, visibility: 'visible', transform: 'none'}], {duration: d, easing: e}));
      }
      under.forEach(x => x.animate([{opacity: 0, transform: 'translateY(8px) scale(.985)'}, {opacity: 1, transform: 'none'}], {duration: d, easing: e}));
      return done(L.stage.animate([{opacity: 1, visibility: 'visible'}, {opacity: 0, visibility: 'visible', transform: 'translateY(-8px)'}], {duration: d * .8, easing: e}));
    }
  };

  OLI.theme({id: 'kil', name: 'Kil', tokens, css, background, bot, motion,
    words: {listening: 'anlat, dinliyorum', typeHint: 'yaz…', botLabel: 'Asistan'}});
})();
