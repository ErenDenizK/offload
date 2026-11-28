/* Kil — soft clay on a dark table.
   Feeling: things you can touch, press and leave; the table holds them.
   Motion personality: squash and stretch, springy but calm. A thumb presses in
   fast (110 ms), the clay puffs back slowly with one soft overshoot.
   Intended iOS faces: SF Pro Rounded (display Semibold, text Medium).
   Sketch only — throwaway study, never product code. */
(function () {
  window.OLD = window.OLD || { list: [] };

  /* ---------- motion tokens: damped springs sampled into CSS linear() ---------- */
  function spring(zeta, hz, tail) {
    const w0 = 2 * Math.PI * hz, wd = w0 * Math.sqrt(1 - zeta * zeta);
    const T = Math.log(1 / (tail || 0.004)) / (zeta * w0);
    const pts = [];
    for (let i = 0; i <= 40; i++) {
      const t = (T * i) / 40;
      const x = 1 - Math.exp(-zeta * w0 * t) * (Math.cos(wd * t) + ((zeta * w0) / wd) * Math.sin(wd * t));
      pts.push(i === 40 ? '1' : x.toFixed(4));
    }
    return { ease: 'linear(' + pts.join(',') + ')', ms: Math.round(T * 1000) };
  }
  const M = {
    press: { ease: 'cubic-bezier(.3,0,.5,1)', ms: 110 },   // the thumb goes in
    puff: spring(0.5, 1.8),                                 // clay comes back, one soft overshoot
    settle: spring(0.68, 1.5),                              // something lands and rests
    arrive: spring(0.58, 2.1),                              // a spoken word sets down
    tuck: { ease: 'cubic-bezier(.55,0,.75,.2)', ms: 260 },  // folding away, no bounce
    recede: { ease: 'cubic-bezier(.2,.7,.2,1)', ms: 900 }
  };

  /* ---------- procedural textures (data-URI SVG, rendered once, cached) ---------- */
  const svg = s => 'url("data:image/svg+xml;utf8,' + s.replace(/#/g, '%23').replace(/"/g, "'").replace(/\n\s*/g, '') + '")';
  // the table: a hand-smoothed slab of dark clay, relief lit from the upper left
  const RELIEF = svg(`<svg xmlns="http://www.w3.org/2000/svg" width="390" height="780" viewBox="0 0 390 780">
    <filter id="f" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB">
      <feTurbulence type="fractalNoise" baseFrequency="0.0055 0.009" numOctaves="2" seed="11"/>
      <feGaussianBlur stdDeviation="9"/>
      <feDiffuseLighting surfaceScale="34" diffuseConstant="1.05" lighting-color="#fff">
        <feDistantLight azimuth="240" elevation="42"/>
      </feDiffuseLighting><feGaussianBlur stdDeviation="2.2"/>
    </filter><rect width="390" height="780" filter="url(#f)"/></svg>`);
  // matte grain: the tooth of the clay
  const GRAIN = svg(`<svg xmlns="http://www.w3.org/2000/svg" width="180" height="180">
    <filter id="g"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" stitchTiles="stitch"/>
    <feColorMatrix values="0.33 0.33 0.33 0 0 0.33 0.33 0.33 0 0 0.33 0.33 0.33 0 0 0 0 0 0 1"/></filter>
    <rect width="180" height="180" filter="url(#g)"/></svg>`);
  // fine relief for clay objects: tiny tool marks, lit
  const TOOTH = svg(`<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120">
    <filter id="t" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" stitchTiles="stitch" seed="3"/>
    <feDiffuseLighting surfaceScale="1.6" lighting-color="#fff"><feDistantLight azimuth="240" elevation="55"/></feDiffuseLighting></filter>
    <rect width="120" height="120" filter="url(#t)"/></svg>`);

  const css = `
.d-kil{
  /* color — a dusk-violet clay table, pastel clay objects, cream ink */
  --k-table-hi:#2b2532; --k-table:#1f1b25; --k-table-lo:#16131b;
  --k-slab:#2d2834; --k-slab-lo:#25212b;
  --k-ink:#f6eee4; --k-ink-2:#cdc1cb; --k-ink-3:#a69ba9; --k-ink-on:#2c2030;
  --k-apricot:#f2b498; --k-butter:#eed493; --k-sage:#b1d0a0; --k-sky:#a9c5ec; --k-lilac:#c8b2ec; --k-rose:#ebb2c4; --k-cream:#efe4d5;
  --k-shadow:8,4,14;
  /* type — rounded, soft, a little chunky */
  --k-font: ui-rounded, "SF Pro Rounded", "Nunito", "Quicksand", "Avenir Next", Inter, system-ui, sans-serif;
  /* motion */
  --k-press:${M.press.ms}ms ${M.press.ease};
  --k-puff-e:${M.puff.ease}; --k-puff-t:${M.puff.ms}ms;
  --k-settle-e:${M.settle.ease}; --k-settle-t:${M.settle.ms}ms;
  --k-recede:${M.recede.ms}ms ${M.recede.ease};
  position:relative; overflow:hidden; isolation:isolate;
  background:var(--k-table); color:var(--k-ink);
  font-family:var(--k-font); font-feature-settings:"tnum" 0;
  -webkit-font-smoothing:antialiased; -webkit-tap-highlight-color:transparent;
  user-select:none; -webkit-user-select:none; cursor:default;
}
.d-kil *{box-sizing:border-box}
.d-kil button{font:inherit;color:inherit;background:none;border:0;padding:0;margin:0;cursor:pointer;-webkit-tap-highlight-color:transparent}
.d-kil.k-off *, .d-kil .k-scene:not(.k-on) *{animation-play-state:paused !important}

/* ---------- the table: living material with light ---------- */
.d-kil .k-table{position:absolute;inset:0;z-index:0;pointer-events:none;
  background:
    radial-gradient(120% 60% at 50% 118%, rgba(var(--k-shadow),.55), transparent 60%),
    linear-gradient(180deg, var(--k-table-hi) 0%, var(--k-table) 42%, var(--k-table-lo) 100%);}
.d-kil .k-relief{position:absolute;inset:-2%;background:${RELIEF} center/cover;
  mix-blend-mode:soft-light;opacity:.62;
  -webkit-mask-image:linear-gradient(180deg,#000 0%,rgba(0,0,0,.75) 45%,rgba(0,0,0,.35) 100%);
          mask-image:linear-gradient(180deg,#000 0%,rgba(0,0,0,.75) 45%,rgba(0,0,0,.35) 100%);}
/* a soft window light lying across the top of the table; it drifts like a slow afternoon */
.d-kil .k-light{position:absolute;left:-30%;top:-26%;width:150%;height:78%;
  background:
    radial-gradient(46% 42% at 60% 46%, rgba(255,214,186,.20), rgba(255,214,186,.07) 55%, transparent 75%),
    radial-gradient(30% 34% at 30% 40%, rgba(200,178,236,.13), transparent 70%);
  mix-blend-mode:screen;animation:kil-drift 26s ease-in-out infinite alternate;will-change:transform}
/* the window: a slanted patch of late light lying on the table, edges soft */
.d-kil .k-light2{position:absolute;left:14%;top:4%;width:62%;height:26%;border-radius:40px;
  background:linear-gradient(160deg, rgba(255,222,196,.30), rgba(255,206,176,.14) 60%, rgba(236,196,200,.06));
  filter:blur(26px);transform-origin:30% 0;mix-blend-mode:screen;
  animation:kil-window 22s ease-in-out infinite alternate;will-change:transform,opacity}
.d-kil .k-light2::after{content:"";position:absolute;left:47%;top:-10%;width:5%;height:120%;background:var(--k-table);opacity:.55;border-radius:8px}
@keyframes kil-drift{0%{transform:translate3d(-4%,0,0) scale(1)}100%{transform:translate3d(6%,3%,0) scale(1.06)}}
@keyframes kil-window{0%{transform:skewX(-18deg) rotate(-4deg) translate3d(-6%,0,0);opacity:.75}100%{transform:skewX(-24deg) rotate(-2deg) translate3d(8%,6%,0);opacity:1}}
/* three thumb dimples pressed into the lit table: where the day's things were lifted from */
.d-kil .k-dimple{position:absolute;border-radius:50%;transform:rotate(var(--a,-18deg));
  background:linear-gradient(140deg, rgba(var(--k-shadow),.42) 0%, rgba(var(--k-shadow),.10) 45%, rgba(255,236,220,.0) 60%, rgba(255,236,220,.10) 85%);
  -webkit-mask-image:radial-gradient(closest-side, #000 55%, transparent 100%);mask-image:radial-gradient(closest-side, #000 55%, transparent 100%);
  animation:kil-dim 9s ease-in-out infinite alternate}
@keyframes kil-dim{0%{opacity:.55}100%{opacity:1}}
.d-kil .k-grain{position:absolute;inset:0;z-index:50;pointer-events:none;background:${GRAIN};background-size:180px;
  mix-blend-mode:soft-light;opacity:.42}

/* ---------- scenes ---------- */
.d-kil .k-scene{position:absolute;inset:0;z-index:2;opacity:0;visibility:hidden;transition:opacity 420ms ease, visibility 0s 420ms}
.d-kil .k-scene.k-on{opacity:1;visibility:visible;transition:opacity 420ms ease, visibility 0s}
.d-kil .k-scroll{position:absolute;inset:0;overflow-y:auto;overflow-x:hidden;scrollbar-width:none;overscroll-behavior:contain}
.d-kil .k-scroll::-webkit-scrollbar{display:none}

/* ---------- overview: a 4/8 rhythm, left aligned at 24 ---------- */
.d-kil .k-head{padding:256px 24px 0 28px}
.d-kil .k-date{font-size:13px;line-height:16px;font-weight:600;letter-spacing:.06em;color:var(--k-ink-3)}
.d-kil .k-say{margin:8px 0 0;font-size:32px;line-height:36px;font-weight:700;letter-spacing:-.018em;color:var(--k-ink)}
.d-kil .k-held{margin-top:4px;font-size:17px;line-height:24px;font-weight:500;color:var(--k-ink-2)}
.d-kil .k-held b{font-weight:600;color:var(--k-ink-2)}
/* the shape of the day: a thin rolled coil of clay with two beads on it */
.d-kil .k-day{position:relative;margin-top:16px;height:28px;display:flex;align-items:center;gap:8px;font-size:14px;line-height:18px;color:var(--k-ink-2);font-weight:500;white-space:nowrap}
.d-kil .k-day b{font-weight:650;color:var(--k-ink);font-variant-numeric:tabular-nums}
.d-kil .k-coil{flex:0 0 22px;height:4px;border-radius:4px;background:linear-gradient(180deg,#4a4352,#2f2a36);box-shadow:0 1px 1px rgba(var(--k-shadow),.6), inset 0 1px 0 rgba(255,240,228,.12)}
.d-kil .k-tb{flex:0 0 auto;width:10px;height:10px;border-radius:50%}

/* ---------- clay primitives ---------- */
.d-kil .k-ball{background:
    radial-gradient(circle at 32% 26%, rgba(255,250,242,.42), rgba(255,250,242,0) 62%),
    radial-gradient(circle at 66% 86%, rgba(60,28,56,.30), rgba(60,28,56,0) 64%),
    var(--c);
  box-shadow:inset 0 -1.5px 2px rgba(50,24,48,.28), 0 1.5px 2px rgba(var(--k-shadow),.55), 0 4px 6px -2px rgba(var(--k-shadow),.4)}

/* a card is a slab of dark clay, tinted a breath toward its color, edges rolled by hand */
.d-kil .k-card{position:relative;border-radius:var(--r,22px);transform-origin:50% 100%;
  background:
    radial-gradient(140% 100% at 18% -10%, rgba(255,236,222,.075), transparent 55%),
    linear-gradient(180deg, color-mix(in oklab, var(--k-slab) 88%, var(--c)) 0%, color-mix(in oklab, var(--k-slab-lo) 92%, var(--c)) 100%);
  box-shadow:
    inset 0 1px 0 rgba(255,240,228,.10),
    inset 0 12px 16px -12px rgba(255,236,222,.10),
    inset 0 -8px 12px -6px rgba(var(--k-shadow),.42),
    0 1px 1px rgba(var(--k-shadow),.55),
    0 8px 12px -4px rgba(var(--k-shadow),.40),
    0 22px 34px -16px rgba(var(--k-shadow),.70);
  transition:box-shadow 760ms var(--k-settle-e)}
.d-kil .k-card::after{content:"";position:absolute;inset:0;border-radius:inherit;pointer-events:none;
  background:${TOOTH};background-size:120px;mix-blend-mode:soft-light;opacity:.22}
.d-kil .k-card::before{content:"";position:absolute;inset:0;border-radius:inherit;pointer-events:none;
  background:var(--k-table);opacity:0;transition:opacity 760ms ease}

/* the thing itself */
.d-kil .k-flow{position:relative;padding:20px 16px 120px;display:flex;flex-direction:column;gap:10px}
.d-kil .k-thing{display:flex;align-items:flex-start;padding:12px 16px 12px 8px;min-height:64px}
.d-kil .k-body{flex:1;min-width:0;padding-top:9px;position:relative;z-index:1}
.d-kil .k-title{font-size:17px;line-height:22px;font-weight:650;letter-spacing:-.005em;color:var(--k-ink);transition:color 600ms ease}
.d-kil .k-meta{margin-top:2px;font-size:13.5px;line-height:18px;font-weight:500;color:var(--k-ink-2);transition:color 600ms ease}
.d-kil .k-due{color:color-mix(in oklab, var(--c) 62%, var(--k-ink));font-weight:600}
.d-kil .k-steps{display:flex;gap:8px;margin-top:10px;flex-wrap:wrap}
.d-kil .k-step{display:inline-flex;align-items:center;gap:6px;height:24px;padding:0 10px 0 8px;border-radius:12px;
  font-size:13px;font-weight:500;color:var(--k-ink-2);
  background:rgba(var(--k-shadow),.26);
  box-shadow:inset 0 1.5px 2px rgba(var(--k-shadow),.5), 0 1px 0 rgba(255,240,228,.06)}
.d-kil .k-step i{width:8px;height:8px;border-radius:50%;--c:inherit}

/* the mark: a fat pastel clay button you press with your thumb */
.d-kil .k-mark{position:relative;flex:0 0 44px;width:44px;height:44px;display:grid;place-items:center;z-index:1}
.d-kil .k-nub{width:26px;height:26px;border-radius:50% 52% 48% 50% / 52% 48% 52% 48%;position:relative;transform-origin:50% 60%;
  background:
    radial-gradient(circle at 32% 26%, rgba(255,250,242,.46), rgba(255,250,242,0) 64%),
    radial-gradient(circle at 68% 88%, rgba(58,26,54,.34), rgba(58,26,54,0) 66%),
    var(--c);
  box-shadow:inset 0 -2px 3px rgba(50,24,48,.30), inset 0 1px 1px rgba(255,250,242,.28),
    0 2px 2px rgba(var(--k-shadow),.55), 0 6px 8px -3px rgba(var(--k-shadow),.5);
  transition:box-shadow 500ms ease, background 500ms ease}
.d-kil .k-nub svg{position:absolute;inset:0;width:100%;height:100%;overflow:visible}
.d-kil .k-nub path{fill:none;stroke:color-mix(in oklab, var(--c) 40%, #1c1420);stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round;
  stroke-dasharray:16;stroke-dashoffset:16;filter:drop-shadow(0 .8px 0 rgba(255,246,236,.35))}
/* the done form: the button is pressed flat into the slab, a groove left where the thumb went */
.d-kil .k-done .k-nub{
  background:radial-gradient(circle at 50% 78%, rgba(255,250,244,.22), rgba(255,250,244,0) 58%),
             color-mix(in oklab, var(--c) 46%, var(--k-slab));
  box-shadow:inset 0 2.5px 4px rgba(var(--k-shadow),.62), inset 0 -1px 1px rgba(255,246,236,.16), 0 1px 0 rgba(255,240,228,.07)}
.d-kil .k-done .k-nub path{stroke-dashoffset:0;transition:stroke-dashoffset 420ms 120ms ease-out}
.d-kil .k-card.k-done{box-shadow:
    inset 0 1px 0 rgba(255,240,228,.05), inset 0 -3px 6px -3px rgba(var(--k-shadow),.3),
    0 1px 1px rgba(var(--k-shadow),.4), 0 2px 4px -1px rgba(var(--k-shadow),.25), 0 4px 8px -6px rgba(var(--k-shadow),.3)}
.d-kil .k-card.k-done::before{opacity:.42}
.d-kil .k-done .k-title{color:var(--k-ink-3)}
.d-kil .k-done .k-meta, .d-kil .k-done .k-due{color:var(--k-ink-3)}
.d-kil .k-done .k-step{color:var(--k-ink-3);opacity:.7}

/* the share row: today's piece pinched off a bigger lump */
.d-kil .k-share-mini{position:absolute;right:0;top:16px;display:flex;gap:3px}
.d-kil .k-share-mini i{width:14px;height:6px;border-radius:3px;background:rgba(var(--k-shadow),.35);box-shadow:inset 0 1px 1px rgba(var(--k-shadow),.5)}
.d-kil .k-share-mini i.k-today{width:22px;background:var(--c);box-shadow:inset 0 -1px 1px rgba(50,24,48,.3), 0 1px 1px rgba(var(--k-shadow),.5)}
.d-kil .k-share-mini i.k-past{background:color-mix(in oklab, var(--c) 34%, var(--k-slab))}

/* the smart stack: three slabs of clay laid one on another */
.d-kil .k-stack{position:relative;margin-bottom:14px}
.d-kil .k-stack-head{display:flex;align-items:center;gap:12px;padding:10px 16px 10px 16px;min-height:60px;z-index:3;cursor:pointer}
.d-kil .k-pile{position:relative;flex:0 0 28px;width:28px;height:28px}
.d-kil .k-pile i{position:absolute;width:14px;height:14px;border-radius:50%}
.d-kil .k-pile i:nth-child(1){left:1px;top:12px}
.d-kil .k-pile i:nth-child(2){left:13px;top:12px}
.d-kil .k-pile i:nth-child(3){left:7px;top:2px}
.d-kil .k-stack-txt{flex:1;min-width:0}
.d-kil .k-stack-txt .k-meta{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.d-kil .k-count{font-weight:600;color:var(--k-ink-3)}
.d-kil .k-chev{width:24px;height:24px;border-radius:50%;display:grid;place-items:center;
  background:rgba(var(--k-shadow),.28);box-shadow:inset 0 1.5px 2px rgba(var(--k-shadow),.55), 0 1px 0 rgba(255,240,228,.06);transition:transform var(--k-puff-t) var(--k-puff-e)}
.d-kil .k-chev::before{content:"";width:6px;height:6px;border-right:2px solid var(--k-ink-3);border-bottom:2px solid var(--k-ink-3);border-radius:0 0 2px 0;transform:translateY(-1.5px) rotate(45deg)}
.d-kil .k-stack.k-open .k-chev{transform:rotate(180deg)}
.d-kil .k-peek{position:absolute;height:24px;bottom:-8px;left:10px;right:10px;z-index:2;--r:0 0 18px 18px / 0 0 14px 14px;
  border-radius:0 0 18px 18px / 0 0 14px 14px;transition:opacity 260ms ease}
.d-kil .k-peek.k-p2{bottom:-15px;left:22px;right:22px;z-index:1;border-radius:0 0 16px 16px / 0 0 12px 12px;filter:brightness(.82)}
.d-kil .k-peek.k-card{transform-origin:50% 0}
.d-kil .k-stack.k-open .k-peek{opacity:0}
.d-kil .k-kids{position:relative;height:0;overflow:visible;z-index:1}
.d-kil .k-kids-in{display:flex;flex-direction:column;gap:6px;padding:8px 8px 0 20px}
.d-kil .k-kids .k-thing{min-height:46px;padding:1px 16px 1px 2px;align-items:center;--r:16px 18px 17px 15px / 17px 15px 18px 16px;
  box-shadow:inset 0 1px 0 rgba(255,240,228,.08), inset 0 -5px 8px -4px rgba(var(--k-shadow),.38), 0 1px 1px rgba(var(--k-shadow),.5), 0 6px 10px -5px rgba(var(--k-shadow),.55)}
.d-kil .k-kids .k-thing.k-done{box-shadow:inset 0 1px 0 rgba(255,240,228,.04), 0 1px 1px rgba(var(--k-shadow),.35)}
.d-kil .k-kids .k-nub{width:22px;height:22px}
.d-kil .k-kids .k-body{padding-top:0}
.d-kil .k-kids .k-title{font-size:15px;font-weight:600}
.d-kil .k-stack:not(.k-open) .k-kids .k-thing{opacity:0;pointer-events:none}

/* the small thing: a little pinched pill */
.d-kil .k-chip{display:inline-flex;align-self:flex-start;align-items:center;padding:0 20px 0 0;min-height:44px;--r:24px 26px 25px 23px / 24px 23px 26px 25px}
.d-kil .k-chip .k-title{font-size:16px;font-weight:600}

/* ---------- the bot: a small clay dumpling ---------- */
.d-kil .k-bot{position:absolute;width:56px;height:64px;z-index:20;cursor:pointer}
.d-kil .k-bot-shadow{position:absolute;left:8px;right:8px;bottom:0;height:10px;border-radius:50%;
  background:radial-gradient(closest-side, rgba(var(--k-shadow),.75), rgba(var(--k-shadow),0));
  animation:kil-shadow 5.2s ease-in-out infinite}
.d-kil .k-bot-bob{position:absolute;left:0;right:0;bottom:8px;height:56px;animation:kil-bob 5.2s ease-in-out infinite}
.d-kil .k-bot-tilt{position:absolute;inset:0;transform-origin:50% 90%;transition:transform 900ms var(--k-puff-e)}
.d-kil .k-bot-sq{position:absolute;inset:0;transform-origin:50% 100%}
.d-kil .k-bot-clay{position:absolute;left:2px;right:2px;bottom:0;height:50px;transform-origin:50% 100%;
  border-radius:50% 50% 46% 46% / 58% 58% 42% 42%;
  background:
    radial-gradient(circle at 32% 22%, rgba(255,250,242,.46), rgba(255,250,242,0) 48%),
    radial-gradient(ellipse 70% 50% at 50% 104%, rgba(255,214,190,.35), transparent 70%),
    radial-gradient(circle at 70% 78%, rgba(122,52,58,.45), rgba(122,52,58,0) 60%),
    radial-gradient(circle at 46% 40%, #f6c3a8, var(--k-apricot) 52%, #d98f78 100%);
  box-shadow:inset -4px -6px 10px rgba(120,48,52,.30), inset 3px 4px 8px rgba(255,236,222,.40), 0 2px 3px rgba(var(--k-shadow),.35);
  animation:kil-breathe 4.4s ease-in-out infinite}
.d-kil .k-bot-clay::after{content:"";position:absolute;inset:0;border-radius:inherit;background:${TOOTH};background-size:60px;mix-blend-mode:soft-light;opacity:.35}
/* a thumbprint left on its back when it was made */
.d-kil .k-bot-print{position:absolute;right:5px;top:18px;width:14px;height:18px;border-radius:50%;transform:rotate(-18deg);
  background:radial-gradient(closest-side at 46% 40%, rgba(130,56,58,.20), transparent 80%);
  box-shadow:1px 1px 1px rgba(255,236,222,.18)}
.d-kil .k-bot-face{position:absolute;left:0;right:0;top:20px;height:16px;transform:translate(var(--lx,0px),var(--ly,0px));transition:transform 700ms var(--k-puff-e)}
.d-kil .k-bot-eyes{position:absolute;inset:0;transform-origin:50% 50%}
.d-kil .k-eye{position:absolute;top:2px;width:6.5px;height:10px;border-radius:50%;background:#3b2431;
  box-shadow:inset 0 1.5px 1px rgba(0,0,0,.45), 0 1px 0 rgba(255,232,216,.55);
  transition:height 320ms var(--k-puff-e), top 320ms var(--k-puff-e), border-radius 320ms ease, transform 320ms var(--k-puff-e)}
.d-kil .k-eye:nth-child(1){left:18px}.d-kil .k-eye:nth-child(2){right:18px}
.d-kil .k-blush{position:absolute;top:13px;width:9px;height:5px;border-radius:50%;background:rgba(232,128,130,.30);filter:blur(1px)}
.d-kil .k-blush.k-l{left:11px}.d-kil .k-blush.k-r{right:11px}
@keyframes kil-bob{0%,100%{transform:translateY(-6px)}50%{transform:translateY(-10px)}}
@keyframes kil-shadow{0%,100%{transform:scale(1);opacity:.85}50%{transform:scale(.86);opacity:.62}}
@keyframes kil-breathe{0%,100%{transform:scale(1,1)}50%{transform:scale(1.025,.965)}}
/* listen: leans toward your words, eyes open a little wider */
.d-kil .k-bot[data-s=listen] .k-bot-tilt{transform:rotate(7deg) translateX(2px)}
.d-kil .k-bot[data-s=listen] .k-eye{height:11px;top:1px}
.d-kil .k-bot[data-s=listen] .k-bot-bob{animation-duration:3.6s}
/* think: kneads itself slowly, eyes half closed looking up */
.d-kil .k-bot[data-s=think] .k-bot-clay{animation:kil-knead 1.5s ease-in-out infinite}
.d-kil .k-bot[data-s=think] .k-eye{height:7px;width:6px;top:0}
.d-kil .k-bot[data-s=think] .k-bot-face{animation:kil-ponder 3s ease-in-out infinite}
.d-kil .k-bot[data-s=think] .k-bot-tilt{transform:rotate(-4deg)}
@keyframes kil-knead{
  0%,100%{transform:scale(1,1);border-radius:50% 50% 46% 46% / 58% 58% 42% 42%}
  30%{transform:scale(1.06,.93);border-radius:54% 46% 48% 44% / 52% 60% 40% 48%}
  65%{transform:scale(.96,1.05);border-radius:46% 54% 44% 48% / 62% 54% 46% 40%}}
@keyframes kil-ponder{0%,100%{transform:translate(-3px,-3px)}45%,55%{transform:translate(3px,-4px)}}
/* speak: soft happy squint, small hops come from JS */
.d-kil .k-bot[data-s=speak] .k-eye{height:6px;top:3px;border-radius:50% 50% 40% 40% / 80% 80% 20% 20%}
.d-kil .k-bot[data-s=speak] .k-bot-tilt{transform:rotate(-3deg)}
.d-kil .k-bot.k-tiltl .k-bot-tilt{transform:rotate(-9deg)}
.d-kil .k-bot.k-tiltr .k-bot-tilt{transform:rotate(8deg) translateX(1px)}

/* ---------- ev ---------- */
.d-kil .k-ev .k-bot{right:20px;bottom:24px}

/* ---------- sahne: lyrics ---------- */
.d-kil .k-sahne .k-table-dim{position:absolute;inset:0;background:radial-gradient(90% 60% at 30% 20%, transparent, rgba(var(--k-shadow),.35))}
.d-kil .k-lyrics{position:absolute;left:24px;right:22px;top:120px;font-size:30px;line-height:38px;font-weight:700;letter-spacing:-.018em}
.d-kil .k-lspace{float:left;width:68px;height:38px}
.d-kil .k-sahne .k-bot{left:20px;top:105px}
.d-kil .k-sahne .k-bot-shadow{display:none}
.d-kil .k-line{margin:0 0 22px;color:var(--k-ink);transition:color var(--k-recede);transform-origin:0 50%}
/* older lines sink into the table; what was caught stays up, held */
.d-kil .k-line.k-back1{color:rgba(246,238,228,.44)}
.d-kil .k-line.k-back2{color:rgba(246,238,228,.24)}
.d-kil .k-line.k-back2 .k-ph.k-caught{filter:saturate(.8) brightness(.86)}
.d-kil .k-w{display:inline-block;opacity:0;transform-origin:50% 90%}
.d-kil .k-w.k-in{opacity:1}
/* the highlight: a pastel clay strip rolled out under the phrase, one continuous piece */
.d-kil .k-ph{border-radius:12px;padding:0 6px;margin:0 -3px;
  -webkit-box-decoration-break:slice;box-decoration-break:slice;
  background-image:
    linear-gradient(180deg, rgba(255,252,246,.48) 0%, rgba(255,252,246,0) 38%, rgba(60,28,56,0) 62%, rgba(60,28,56,.22) 100%),
    linear-gradient(var(--c),var(--c));
  background-repeat:no-repeat;background-size:0% 100%;
  transition:background-size 620ms cubic-bezier(.3,.9,.3,1.04), color 360ms ease 300ms, box-shadow 400ms ease 200ms, filter 900ms ease}
.d-kil .k-ph.k-caught{background-size:100% 100%;color:var(--k-ink-on);
  box-shadow:0 3px 6px -2px rgba(var(--k-shadow),.6), inset 0 -2px 3px rgba(50,24,48,.18)}
.d-kil .k-reply{position:absolute;left:24px;right:24px;font-size:24px;line-height:30px;font-weight:650;color:var(--k-apricot);letter-spacing:-.01em}
.d-kil .k-reply .k-w{color:color-mix(in oklab, var(--k-apricot) 70%, var(--k-ink))}
.d-kil .k-bead{position:absolute;left:0;top:0;width:16px;height:16px;margin:-8px 0 0 -8px;border-radius:50%;z-index:30;pointer-events:none}
.d-kil .k-hint{position:absolute;left:0;right:0;bottom:36px;text-align:center;font-size:13px;line-height:16px;font-weight:500;color:var(--k-ink-3);letter-spacing:.02em}

/* ---------- soru ---------- */
.d-kil .k-behind{position:absolute;inset:0;filter:blur(7px) brightness(.48) saturate(.75);transform:scale(.97);transform-origin:50% 40%;pointer-events:none}
.d-kil .k-behind .k-bot{display:none}
.d-kil .k-veil{position:absolute;inset:0;background:radial-gradient(120% 80% at 50% 30%, rgba(31,27,37,.15), rgba(16,13,20,.55))}
.d-kil .k-col{position:absolute;inset:0;padding:108px 16px 0;display:flex;flex-direction:column}
.d-kil .k-pop{padding:20px 20px 16px 22px;--r:30px 32px 30px 28px / 30px 28px 32px 30px;transform-origin:0 0;
  box-shadow:inset 0 1px 0 rgba(255,240,228,.12), inset 0 14px 18px -14px rgba(255,236,222,.12), inset 0 -10px 14px -8px rgba(var(--k-shadow),.45),
    0 2px 2px rgba(var(--k-shadow),.5), 0 16px 24px -6px rgba(var(--k-shadow),.55), 0 40px 60px -20px rgba(var(--k-shadow),.8)}
.d-kil .k-pop-top{display:flex;align-items:center;gap:10px}
.d-kil .k-pop-top .k-ball{width:14px;height:14px;border-radius:50%}
.d-kil .k-pop h2{margin:0;font-size:26px;line-height:32px;font-weight:700;letter-spacing:-.015em}
.d-kil .k-pop .k-meta{margin-top:4px;font-size:14px;line-height:20px;padding-left:24px}
.d-kil .k-bar{display:flex;gap:6px;margin-top:20px}
.d-kil .k-pel{flex:1;display:flex;flex-direction:column;align-items:center;gap:6px}
.d-kil .k-pel i{display:grid;place-items:center;width:100%;height:32px;border-radius:12px 12px 11px 13px / 12px 13px 12px 11px;font-style:normal;
  font-size:13px;font-weight:650;color:var(--k-ink-2);background:rgba(var(--k-shadow),.28);box-shadow:inset 0 2px 3px rgba(var(--k-shadow),.55), 0 1px 0 rgba(255,240,228,.06);transform-origin:50% 100%}
.d-kil .k-pel.k-now i{color:var(--k-ink-on);background:
    radial-gradient(120% 90% at 30% 10%, rgba(255,252,246,.6), rgba(255,252,246,0) 50%),
    radial-gradient(circle at 70% 100%, rgba(58,26,54,.3), transparent 70%), var(--c);
  box-shadow:inset 0 -2px 3px rgba(50,24,48,.28), 0 2px 2px rgba(var(--k-shadow),.55), 0 6px 8px -3px rgba(var(--k-shadow),.5)}
.d-kil .k-pel.k-pressed i{color:var(--k-ink-3);background:color-mix(in oklab, var(--c) 30%, var(--k-slab));box-shadow:inset 0 2.5px 4px rgba(var(--k-shadow),.6), 0 1px 0 rgba(255,240,228,.07)}
.d-kil .k-pel span{font-size:12px;line-height:14px;font-weight:600;color:var(--k-ink-3)}
.d-kil .k-pel.k-now span{color:var(--k-ink-2)}
.d-kil .k-psteps{margin-top:18px;display:flex;flex-direction:column;gap:2px}
.d-kil .k-ps{display:flex;align-items:center;gap:12px;height:30px;font-size:15px;font-weight:550;color:var(--k-ink-2)}
.d-kil .k-ps i{width:12px;height:12px;border-radius:50%;margin-left:1px}
.d-kil .k-ps.k-psdone{color:var(--k-ink-3)}
.d-kil .k-ps.k-psdone i{background:color-mix(in oklab, var(--c) 40%, var(--k-slab));box-shadow:inset 0 1.5px 2px rgba(var(--k-shadow),.6), 0 1px 0 rgba(255,240,228,.08)}
.d-kil .k-ps.k-psnow{color:var(--k-ink)}
.d-kil .k-ps small{font-size:12px;font-weight:600;color:var(--k-ink-3);margin-left:-4px}
.d-kil .k-ask{position:relative;display:flex;align-items:center;gap:12px;margin-top:24px;min-height:64px}
.d-kil .k-ask .k-bot{position:relative;flex:0 0 56px}
.d-kil .k-q{font-size:21px;line-height:26px;font-weight:650;letter-spacing:-.01em;color:var(--k-ink);padding-top:2px}
/* the choice menu: one bar of cream clay, cut into pieces with a knife */
.d-kil .k-menu{margin-top:12px;display:flex;flex-direction:column;gap:3px;filter:drop-shadow(0 10px 14px rgba(var(--k-shadow),.45))}
.d-kil .k-opt{position:relative;display:flex;align-items:center;height:56px;padding:0 22px;text-align:left;
  font-size:18px;font-weight:650;letter-spacing:-.005em;color:var(--k-ink-on);border-radius:7px;transform-origin:50% 50%;
  background:
    linear-gradient(180deg, rgba(255,253,248,.55) 0%, rgba(255,253,248,0) 34%, rgba(90,60,70,0) 66%, rgba(90,60,70,.16) 100%),
    radial-gradient(120% 140% at 15% 0%, #f8efe3, var(--k-cream) 60%, #ddd0c0);
  box-shadow:inset 0 -2px 3px rgba(80,50,60,.18), inset 0 1px 0 rgba(255,255,255,.6), 0 1px 1px rgba(var(--k-shadow),.4)}
.d-kil .k-opt::after{content:"";position:absolute;inset:0;border-radius:inherit;background:${TOOTH};background-size:90px;mix-blend-mode:multiply;opacity:.18;pointer-events:none}
.d-kil .k-opt:first-child{border-radius:26px 28px 7px 7px / 26px 26px 7px 7px}
.d-kil .k-opt:last-child{border-radius:7px 7px 28px 26px / 7px 7px 26px 26px}
.d-kil .k-opt .k-sub{margin-left:auto;font-size:13px;font-weight:600;color:#6c5866}
.d-kil .k-or{margin-top:16px;padding-left:22px;font-size:14px;line-height:18px;font-weight:500;color:var(--k-ink-3)}

@media (prefers-reduced-motion: reduce){
  .d-kil *{animation:none !important}
  .d-kil .k-ph, .d-kil .k-line, .d-kil .k-bot-tilt, .d-kil .k-bot-face, .d-kil .k-eye{transition-duration:1ms !important}
}
`;

  /* ---------- markup ---------- */
  const R = ['22px 24px 23px 21px / 23px 21px 24px 22px', '24px 21px 22px 24px / 22px 24px 21px 23px', '21px 23px 24px 22px / 24px 22px 23px 21px'];
  const nub = c => `<button class="k-mark" aria-label="Tamamla"><span class="k-nub" style="--c:var(--k-${c})"><svg viewBox="0 0 26 26"><path d="M8.2 13.6l3.2 3.1 6.4-7"/></svg></span></button>`;
  const botHTML = () => `<div class="k-bot" data-s="idle"><div class="k-bot-shadow"></div><div class="k-bot-bob"><div class="k-bot-tilt"><div class="k-bot-sq">
    <div class="k-bot-clay"><i class="k-bot-print"></i></div>
    <div class="k-bot-face"><i class="k-blush k-l"></i><i class="k-blush k-r"></i><div class="k-bot-eyes"><i class="k-eye"></i><i class="k-eye"></i></div></div>
  </div></div></div></div>`;
  const homeHTML = () => `
  <div class="k-scroll"><header class="k-head">
    <div class="k-date">Cumartesi, 28 Kasım</div>
    <h1 class="k-say">Bugün beş şey sende.</h1>
    <div class="k-held">Yedi şey daha bende.</div>
    <div class="k-day"><i class="k-tb k-ball" style="--c:var(--k-sky)"></i><span><b>17:00</b> Grup toplantısı</span><i class="k-coil"></i><i class="k-tb k-ball" style="--c:var(--k-butter)"></i><span><b>19:00</b> Coffs</span></div>
  </header>
  <div class="k-flow">
    <div class="k-card k-thing" style="--c:var(--k-sky);--r:${R[0]}">${nub('sky')}
      <div class="k-body"><div class="k-title">Fizik lab raporu</div><div class="k-meta"><span class="k-due">bu gece 23:59</span></div>
      <div class="k-steps"><span class="k-step"><i class="k-ball" style="--c:var(--k-sky)"></i>Grafikleri çiz</span><span class="k-step"><i class="k-ball" style="--c:var(--k-sky)"></i>Sonucu yaz</span></div></div></div>
    <div class="k-card k-thing k-share" style="--c:var(--k-lilac);--r:${R[1]}">${nub('lilac')}
      <div class="k-body"><div class="k-title">Literatür özeti</div><div class="k-meta">Dönem projesi · bugün 3 saat</div>
      <div class="k-share-mini"><i class="k-past"></i><i class="k-past"></i><i class="k-today"></i><i></i><i></i><i></i></div></div></div>
    <div class="k-stack" style="--c:var(--k-sage)">
      <div class="k-card k-peek k-p2" style="--c:var(--k-sage)"></div>
      <div class="k-card k-peek" style="--c:var(--k-sage)"></div>
      <div class="k-card k-stack-head" style="--c:var(--k-sage);--r:${R[2]}" role="button" aria-label="Ev, üç şey">
        <span class="k-pile"><i class="k-ball" style="--c:var(--k-sage)"></i><i class="k-ball" style="--c:#c4dbb6"></i><i class="k-ball" style="--c:#9fc28d"></i></span>
        <div class="k-stack-txt"><div class="k-title">Ev <span class="k-count">· 3</span></div><div class="k-meta">Duş, Masayı topla, Çamaşır</div></div>
        <span class="k-chev"></span></div>
      <div class="k-kids"><div class="k-kids-in">
        ${['Duş', 'Masayı topla', 'Çamaşır'].map((t, i) => `<div class="k-card k-thing" style="--c:var(--k-sage)">${nub('sage')}<div class="k-body"><div class="k-title">${t}</div></div></div>`).join('')}
      </div></div>
    </div>
    <div class="k-card k-thing k-chip" style="--c:var(--k-butter)">${nub('butter')}<div class="k-body"><div class="k-title">Market</div></div></div>
  </div></div>`;
  const tableHTML = () => `<div class="k-table"><div class="k-relief"></div><div class="k-light"></div><div class="k-light2"></div>
    <i class="k-dimple" style="left:58px;top:118px;width:46px;height:62px"></i>
    <i class="k-dimple" style="left:250px;top:164px;width:40px;height:54px;--a:24deg;animation-delay:-3s"></i>
    <i class="k-dimple" style="left:168px;top:62px;width:34px;height:46px;--a:-6deg;animation-delay:-6s"></i></div>`;

  const SCRIPT = [
    ['Ya', 'şimdi,', { c: 'sky', w: ['algoritma', 'ödevi', 'pazara', 'kadar,'] }, 'unutmayayım.'],
    ['Akşam', { c: 'butter', w: ["Coffs'ta", 'çalışırım'] }, 'herhalde.'],
    ['Ha', 'bir', 'de', { c: 'rose', w: ['sticker', 'alacaktım'] }, 'kaç', 'haftadır.']
  ];

  OLD.list.push({
    id: 'kil', name: 'Kil',
    idea: 'Karanlık, el ile düzlenmiş bir masanın üstünde yumuşak, mat pastel kilden şeyler; dokunursun, bastırırsın, yerine oturur.',
    words: {
      color: 'alacakaranlık moru bir masa, üstünde kayısı, tereyağı, adaçayı, gök mavisi ve leylak kil',
      type: 'yuvarlak, tok, biraz tombul (SF Pro Rounded); büyük cümle kalın, metin orta',
      motion: 'bas ve kabar: başparmak hızlı girer (110 ms), kil yavaşça, bir kez hafifçe taşarak geri kabarır',
      sound: 'mat, yumuşak “tup” sesleri; tahta masaya konan hamur; tiz yok, çınlama yok',
      haptic: 'basışta kısa yumuşak tık, kabarışta daha da hafif ikinci dokunuş; hiçbir zaman sert değil',
      bot: 'küçük kayısı rengi bir kil hamuru; nefes alır, başını eğer, dinlerken öne eğilir, düşünürken kendini yoğurur'
    },
    plus: [
      'Tamamlamak gerçekten fiziksel: düğmeye basınca kil içeri göçüyor ve kart masaya gömülüyor.',
      'Bot küçük boyda bile karakterli; sözcükler ona boncuk olarak gidiyor, “bende” sözü görünür oluyor.',
      'Pastel sıcaklık karanlık zeminde parlamadan, mat duruyor.'
    ],
    minus: [
      'Kil gölgeleri her yerde olursa ağırlaşabilir; kartlar çok yan yana gelince kalabalık hissi riski var.',
      'Yuvarlak tip ve pastel birlikte fazla tatlıya kayabilir; ölçü çok ince.',
      'Masanın kabartması büyük ekranda iyi, küçük ekranda pek seçilmiyor.'
    ],
    css,
    mount(root) {
      const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
      let paused = false, dead = false, gen = 0, scene = 'ev';
      const timers = new Set();
      root.innerHTML = tableHTML() + `
        <section class="k-scene k-ev">${homeHTML()}${botHTML()}</section>
        <section class="k-scene k-sahne"><div class="k-table-dim"></div><div class="k-lyrics"></div><div class="k-reply"></div>${botHTML()}<div class="k-hint">dokun, baştan dinle</div></section>
        <section class="k-scene k-soru"><div class="k-behind">${homeHTML()}</div><div class="k-veil"></div><div class="k-col"></div></section>
        <div class="k-grain"></div>`;
      const $ = (s, el) => (el || root).querySelector(s), $$ = (s, el) => [...(el || root).querySelectorAll(s)];
      const S = { ev: $('.k-ev'), sahne: $('.k-sahne'), soru: $('.k-soru') };

      /* time that stops when the root is off screen */
      const sleep = ms => new Promise(res => {
        let left = reduce ? 0 : ms, last = performance.now();
        const tick = () => { if (dead) return; const now = performance.now(); if (!paused) left -= now - last; last = now;
          if (left <= 0) res(); else { const t = setTimeout(() => { timers.delete(t); tick(); }, Math.min(left, 120)); timers.add(t); } };
        tick();
      });
      const anim = (el, kf, ms, ease, extra) => {
        if (!el) return { finished: Promise.resolve() };
        return el.animate(kf, Object.assign({ duration: reduce ? 1 : ms, easing: ease || 'ease', fill: 'none' }, extra || {}));
      };
      const scale = () => { const r = root.getBoundingClientRect(); return r.width / root.offsetWidth || 1; };
      const rel = el => { const R0 = root.getBoundingClientRect(), r = el.getBoundingClientRect(), s = scale();
        return { x: (r.left - R0.left) / s, y: (r.top - R0.top) / s, w: r.width / s, h: r.height / s }; };

      /* ---------- bot ---------- */
      function Bot(el) {
        const sq = $('.k-bot-sq', el), eyes = $('.k-bot-eyes', el), face = $('.k-bot-face', el);
        return {
          el,
          set(s) { el.dataset.s = s; },
          look(x, y) { face.style.setProperty('--lx', x + 'px'); face.style.setProperty('--ly', y + 'px'); },
          blink() { anim(eyes, [{ transform: 'scaleY(1)' }, { transform: 'scaleY(.12)' }, { transform: 'scaleY(1)' }], 190, 'ease-in-out'); },
          nod(k) { k = k || 1; anim(sq, [{ transform: `scale(${1 + 0.05 * k},${1 - 0.07 * k}) translateY(${1.5 * k}px)` }, { transform: 'none' }], M.puff.ms * .8, M.puff.ease); },
          catch_() { anim(sq, [{ transform: 'none' }, { transform: 'scale(1.14,.84)', offset: .25 }, { transform: 'none' }], M.puff.ms + 120, 'ease-out');
                     anim(sq, [{ transform: 'scale(1.14,.84)' }, { transform: 'none' }], M.puff.ms, M.puff.ease, { delay: 90 }); },
          hop() { anim(sq, [{ transform: 'none' }, { transform: 'translateY(-5px) scale(.97,1.04)', offset: .35 }, { transform: 'translateY(0) scale(1.06,.94)', offset: .7 }, { transform: 'none' }], 340, 'ease-in-out'); },
          land() { // settle: falls the last few pixels, squashes, recovers
            anim(sq, [{ transform: 'translateY(-26px) scale(.94,1.08)', opacity: 0 }, { transform: 'translateY(-26px) scale(.94,1.08)', opacity: 1, offset: .05 }, { transform: 'translateY(0) scale(.96,1.05)', offset: .45 }, { transform: 'scale(1.16,.82)', offset: .6 }, { transform: 'none' }], 720, 'ease-in');
          },
          squishTap() { anim(sq, [{ transform: 'scale(1.12,.84)' }, { transform: 'none' }], M.puff.ms, M.puff.ease); this.blink(); }
        };
      }
      const bots = { ev: Bot($('.k-bot', S.ev)), sahne: Bot($('.k-bot', S.sahne)) };

      // ambient life: blinks and the occasional head tilt, only for the visible scene
      (async function ambient() {
        while (!dead) {
          await sleep(2600 + Math.random() * 3200);
          const b = scene === 'ev' ? bots.ev : scene === 'soru' ? bots.soru : bots.sahne;
          if (!b) continue;
          b.blink();
          if (scene !== 'sahne' && Math.random() < .45) {
            const cls = Math.random() < .5 ? 'k-tiltl' : 'k-tiltr';
            b.el.classList.add(cls); if (Math.random() < .5) b.look(cls === 'k-tiltl' ? -2 : 2, -1);
            await sleep(1500); b.el.classList.remove(cls); b.look(0, 0);
          }
        }
      })();

      /* ---------- ev interactions ---------- */
      function complete(card, bot) {
        const n = $('.k-nub', card), done = !card.classList.contains('k-done');
        if (done) {
          // the thumb goes in, the slab gives, the button stays down, the card sinks to the table
          anim(n, [{ transform: 'none' }, { transform: 'scale(.78,.66) translateY(1px)' }], M.press.ms, M.press.ease, { fill: 'forwards' })
            .finished.then(() => { card.classList.add('k-done'); anim(n, [{ transform: 'scale(.78,.66) translateY(1px)' }, { transform: 'scale(.9)' }], M.settle.ms, M.settle.ease, { fill: 'forwards' }); });
          anim(card, [{ transform: 'none' }, { transform: 'scale(1.008,.972)', offset: .18 }, { transform: 'scale(.998,1.004)', offset: .5 }, { transform: 'none' }], 640, 'ease-out');
          if (bot) setTimeout(() => { bot.nod(.6); }, 160);
        } else {
          // it puffs back up out of the table
          card.classList.remove('k-done');
          anim(n, [{ transform: 'scale(.9)' }, { transform: 'scale(1.06,.9)', offset: .2 }, { transform: 'none' }], M.puff.ms, M.puff.ease, { fill: 'forwards' });
          anim(card, [{ transform: 'scale(.99,1.0)' }, { transform: 'scale(1.004,1.012)', offset: .35 }, { transform: 'none' }], 520, 'ease-out');
        }
      }
      let stackBusy = false;
      async function toggleStack(st) {
        if (stackBusy) return; stackBusy = true;
        const kids = $('.k-kids', st), inner = $('.k-kids-in', st), head = $('.k-stack-head', st), items = $$('.k-thing', inner);
        const H = inner.offsetHeight, open = !st.classList.contains('k-open');
        const under = i => `translateY(${-(items[i].offsetTop + items[i].offsetHeight) + 12 + i * 4}px) scale(${.9 - i * .03},.7)`;
        if (open) {
          st.classList.add('k-open');
          anim(head, [{ transform: 'scale(1.02,.95)' }, { transform: 'none' }], M.puff.ms, M.puff.ease);
          anim(kids, [{ height: '0px' }, { height: H + 'px' }], M.settle.ms, M.settle.ease, { fill: 'forwards' });
          items.forEach((it, i) => anim(it, [{ transform: under(i), opacity: 0 }, { transform: under(i), opacity: 1, offset: .12 }, { transform: 'none', opacity: 1 }], M.puff.ms + i * 40, M.puff.ease, { delay: 30 + i * 55, fill: 'backwards' }));
          await sleep(M.settle.ms); kids.getAnimations().forEach(a => a.cancel()); kids.style.height = 'auto';
          const sc = $('.k-scroll', S.ev), r = rel(st), lim = root.offsetHeight - 96;
          if (r.y + r.h + 60 > lim) sc.scrollTo({ top: sc.scrollTop + (r.y + r.h + 60 - lim), behavior: reduce ? 'auto' : 'smooth' });
        } else {
          kids.style.height = H + 'px';
          items.forEach((it, i) => anim(it, [{ transform: 'none', opacity: 1 }, { transform: under(i), opacity: 0 }], M.tuck.ms, M.tuck.ease, { delay: (items.length - 1 - i) * 30, fill: 'forwards' }));
          anim(kids, [{ height: H + 'px' }, { height: '0px' }], M.tuck.ms + 80, M.tuck.ease, { fill: 'forwards' });
          await sleep(M.tuck.ms + 80);
          st.classList.remove('k-open'); kids.style.height = '0px'; kids.getAnimations().forEach(a => a.cancel()); items.forEach(it => it.getAnimations().forEach(a => a.cancel()));
          // the pile receives them: the top slab squashes and puffs back
          anim(head, [{ transform: 'scale(1.025,.94)' }, { transform: 'none' }], M.puff.ms, M.puff.ease);
          $$('.k-peek', st).forEach((p, i) => anim(p, [{ transform: 'scaleY(.4)' }, { transform: 'none' }], M.puff.ms, M.puff.ease, { delay: 40 + i * 40 }));
        }
        stackBusy = false;
      }
      S.ev.addEventListener('click', e => {
        const mark = e.target.closest('.k-mark');
        if (mark) { e.stopPropagation(); complete(mark.closest('.k-card'), bots.ev); return; }
        const head = e.target.closest('.k-stack-head'); if (head) { toggleStack(head.closest('.k-stack')); return; }
        if (e.target.closest('.k-bot')) bots.ev.squishTap();
      });

      /* ---------- sahne ---------- */
      const ly = $('.k-lyrics', S.sahne), reply = $('.k-reply', S.sahne);
      function buildLyrics() {
        ly.innerHTML = '<div class="k-lspace"></div>' + SCRIPT.map(line => '<p class="k-line">' + line.map(p => typeof p === 'string'
          ? `<span class="k-w">${p}</span>` : `<span class="k-ph" style="--c:var(--k-${p.c})">${p.w.map(w => `<span class="k-w">${w}</span>`).join(' ')}</span>`).join(' ') + '</p>').join('');
        reply.innerHTML = 'Tamam, üçü de bende.'.split(' ').map(w => `<span class="k-w">${w}</span>`).join(' ');
        reply.style.opacity = 1;
        $$('.k-bead', S.sahne).forEach(b => b.remove());
      }
      const wordIn = (w, k) => { w.classList.add('k-in');
        anim(w, [{ opacity: 0, transform: `translateY(${10 * k}px) scale(${1 - .3 * k},${1 - .5 * k})` }, { opacity: 1, transform: 'none', offset: .3 }, { opacity: 1, transform: 'none' }], M.arrive.ms, M.arrive.ease); };
      async function hopTo(from, bot, color, my) {
        const b = document.createElement('i'); b.className = 'k-bead k-ball'; b.style.setProperty('--c', `var(--k-${color})`);
        S[scene === 'soru' ? 'soru' : 'sahne'].appendChild(b);
        const t = rel($('.k-bot-clay', bot.el)), tx = t.x + t.w / 2, ty = t.y + 8;
        const dx = tx - from.x, dy = ty - from.y, lift = Math.min(-40, dy * .5 - 50);
        b.style.transform = `translate(${from.x}px,${from.y}px)`;
        const tf = (x, y, sx, sy) => `translate(${from.x + x}px,${from.y + y}px) scale(${sx},${sy})`;
        await anim(b, [
          { transform: tf(0, 0, .2, .2), opacity: 0 },
          { transform: tf(0, -4, 1.2, .8), opacity: 1, offset: .14 },
          { transform: tf(dx * .5, lift, .95, 1.08), offset: .55 },
          { transform: tf(dx, dy, 1.1, .85), offset: .9 },
          { transform: tf(dx, dy + 6, .4, .3), opacity: 0 }
        ], 720, 'ease-in-out', { fill: 'forwards' }).finished;
        b.remove(); if (my === gen) bot.catch_();
      }
      async function playSahne() {
        const my = ++gen, bot = bots.sahne, alive = () => my === gen && !dead;
        buildLyrics(); bot.set('listen'); bot.look(2, 1);
        if (reduce) { // a still, complete picture
          $$('.k-w', ly).forEach(w => w.classList.add('k-in')); $$('.k-ph', ly).forEach(p => p.classList.add('k-caught'));
          $$('.k-line', ly).forEach((l, i, a) => l.className = 'k-line' + (i < a.length - 1 ? ' k-back' + Math.min(2, a.length - 1 - i) : ''));
          placeReply(); $$('.k-w', reply).forEach(w => w.classList.add('k-in')); bot.set('speak'); return;
        }
        reply.querySelectorAll('.k-w').forEach(w => w.classList.remove('k-in'));
        await sleep(700); if (!alive()) return;
        const lines = $$('.k-line', ly);
        for (let li = 0; li < lines.length; li++) {
          lines.forEach((l, i) => { l.classList.toggle('k-back1', li - i === 1); l.classList.toggle('k-back2', li - i >= 2); });
          for (const node of lines[li].children) {
            const ws = node.classList.contains('k-ph') ? $$('.k-w', node) : [node];
            for (const w of ws) {
              wordIn(w, 1); if (Math.random() < .55) bot.nod(.45);
              await sleep(/[,.]$/.test(w.textContent) ? 520 : 230 + Math.random() * 90); if (!alive()) return;
            }
            if (node.classList.contains('k-ph')) { node.classList.add('k-caught'); setTimeout(() => alive() && bot.nod(1), 380); }
          }
          await sleep(700); if (!alive()) return;
        }
        // the caught things roll off their strips and go to the bot
        await sleep(300); if (!alive()) return;
        bot.set('idle'); bot.look(0, -1);
        const phs = $$('.k-ph', ly);
        phs.forEach((p, i) => setTimeout(() => {
          if (!alive()) return; const rs = p.getClientRects(), last = rs[rs.length - 1], R0 = root.getBoundingClientRect(), s = scale();
          hopTo({ x: (last.right - R0.left) / s - 18, y: (last.top - R0.top) / s + 6 }, bot, p.style.getPropertyValue('--c').match(/k-(\w+)/)[1], my);
        }, i * 260));
        await sleep(phs.length * 260 + 760); if (!alive()) return;
        lines.forEach(l => { l.classList.remove('k-back1'); l.classList.add('k-back2'); });
        // beautiful waiting: it kneads what it took
        bot.set('think'); await sleep(1500); if (!alive()) return;
        placeReply(); bot.set('speak'); bot.look(1, 0);
        for (const w of $$('.k-w', reply)) { wordIn(w, .7); bot.hop(); await sleep(300); if (!alive()) return; }
        await sleep(700); if (!alive()) return;
        bot.set('idle'); bot.look(0, 0); bot.nod(.8);
        await sleep(4200); if (!alive()) return;
        anim(ly, [{ opacity: 1 }, { opacity: 0 }], 600, 'ease', { fill: 'forwards' }); anim(reply, [{ opacity: 1 }, { opacity: 0 }], 600, 'ease', { fill: 'forwards' });
        await sleep(650); if (!alive()) return;
        ly.getAnimations().forEach(a => a.cancel()); reply.getAnimations().forEach(a => a.cancel());
        playSahne();
      }
      function placeReply() { const last = $$('.k-line', ly).pop(); reply.style.top = (120 + last.offsetTop + last.offsetHeight + 26) + 'px'; }
      S.sahne.addEventListener('click', () => { ly.getAnimations().forEach(a => a.cancel()); playSahne(); });

      /* ---------- soru ---------- */
      const col = $('.k-col', S.soru);
      col.innerHTML = `
        <div class="k-card k-pop" style="--c:var(--k-lilac)">
          <div class="k-pop-top"><i class="k-ball" style="--c:var(--k-lilac)"></i><h2>Dönem projesi</h2></div>
          <div class="k-meta">Cuma teslim · 6/20 saat</div>
          <div class="k-bar">${[['3 sa', 'bugün'], ['3 sa', 'paz'], ['3 sa', 'pzt'], ['3 sa', 'sal'], ['2 sa', 'çar']].map((d, i) => `<div class="k-pel${i ? '' : ' k-now'}"><i>${d[0]}</i><span>${d[1]}</span></div>`).join('')}</div>
          <div class="k-psteps">
            <div class="k-ps k-psdone"><i class="k-ball" style="--c:var(--k-lilac)"></i>Kaynakları topla</div>
            <div class="k-ps k-psnow"><i class="k-ball" style="--c:var(--k-lilac)"></i>Literatür özeti <small>· bugün</small></div>
            <div class="k-ps"><i class="k-ball" style="--c:#8d7fa8"></i>Taslağı yaz</div>
          </div>
        </div>
        <div class="k-ask">${botHTML()}<div class="k-q"></div></div>
        <div class="k-menu"></div>
        <div class="k-or">ya da söyle</div>`;
      bots.soru = Bot($('.k-bot', col));
      const pop = $('.k-pop', col), q = $('.k-q', col), menu = $('.k-menu', col);
      $('.k-behind .k-share', S.soru).style.visibility = 'hidden';
      const MENUS = {
        first: { q: 'Bugünkü payı ne yapalım?', o: [['Bitti', 'bitti'], ['1 saat yaptım', 'bir'], ['Bugün değil', 'next']] },
        next: { q: 'Ne zamana koyayım?', o: [['Yarına', 'yarin', 'paz'], ['Bir gün seç', 'gun'], ['Sonra', 'sonra']] }
      };
      const SAY = { bitti: 'Tamam, bugünkü pay bitti.', bir: 'Tamam, bir saatini yazdım.', yarin: 'Tamam, yarına koydum.', gun: 'Tamam, salıya koydum.', sonra: 'Tamam, bende dursun.' };
      let menuBusy = false;
      const fillMenu = m => { q.textContent = m.q; menu.innerHTML = m.o.map(o => `<button class="k-opt" data-k="${o[1]}">${o[0]}${o[2] ? `<span class="k-sub">${o[2]}</span>` : ''}</button>`).join(''); };
      const puffIn = (els, d) => els.forEach((el, i) => anim(el, [{ transform: 'scale(.94,.2)', opacity: 0 }, { transform: 'scale(.98,.6)', opacity: 1, offset: .12 }, { transform: 'none', opacity: 1 }], M.puff.ms, M.puff.ease, { delay: (d || 0) + i * 60, fill: 'backwards' }));
      const flatten = els => Promise.all(els.map((el, i) => anim(el, [{ transform: 'none', opacity: 1 }, { transform: 'scale(.96,.15)', opacity: 0 }], 200, M.tuck.ease, { delay: i * 40, fill: 'forwards' }).finished));
      async function enterSoru() {
        const my = ++gen; menuBusy = false; fillMenu(MENUS.first); resetPop();
        const bot = bots.soru; bot.set('idle');
        if (reduce) return;
        // the thing lifts out of its place in the flow and grows, stretching as it rises, squashing as it lands
        const from = rel($('.k-behind .k-share', S.soru)), to = { x: pop.offsetLeft, y: pop.offsetTop, w: pop.offsetWidth, h: pop.offsetHeight };
        const sx = from.w / to.w, sy = from.h / to.h, dx = from.x - to.x, dy = from.y - to.y;
        anim(pop, [{ transform: `translate(${dx}px,${dy}px) scale(${sx},${sy})` }, { transform: `translate(${dx * .35}px,${dy * .35}px) scale(${.96},${1.03})`, offset: .4 }, { transform: 'none' }], M.settle.ms + 160, M.settle.ease);
        $$('.k-pop > *', col).forEach((c, i) => anim(c, [{ opacity: 0 }, { opacity: 0, offset: .3 }, { opacity: 1 }], 560 + i * 40, 'ease-out'));
        anim($('.k-behind', S.soru), [{ filter: 'blur(0px) brightness(1) saturate(1)', transform: 'scale(1)' }, { filter: 'blur(7px) brightness(.48) saturate(.75)', transform: 'scale(.97)' }], 620, 'ease-out');
        const ask = $('.k-ask', col); ask.style.opacity = 0; menu.style.opacity = 0;
        await sleep(380); if (my !== gen) return;
        ask.style.opacity = 1; bot.land(); anim(q, [{ opacity: 0, transform: 'translateY(4px)' }, { opacity: 1, transform: 'none' }], 420, 'ease-out', { delay: 360, fill: 'backwards' });
        await sleep(520); if (my !== gen) return;
        menu.style.opacity = 1; puffIn($$('.k-opt', menu));
      }
      function resetPop() { $$('.k-pel', pop).forEach((p, i) => { p.className = 'k-pel' + (i ? '' : ' k-now'); $('i', p).textContent = ['3 sa', '3 sa', '3 sa', '3 sa', '2 sa'][i]; }); $$('.k-ps', pop)[1].className = 'k-ps k-psnow'; }
      menu.addEventListener('click', async e => {
        const opt = e.target.closest('.k-opt'); if (!opt || menuBusy) return; menuBusy = true;
        const my = gen, k = opt.dataset.k, opts = $$('.k-opt', menu), bot = bots.soru;
        await anim(opt, [{ transform: 'none' }, { transform: 'scale(.97,.9)' }], M.press.ms, M.press.ease, { fill: 'forwards' }).finished;
        if (k === 'next') {
          anim(opt, [{ transform: 'scale(.97,.9)' }, { transform: 'none' }], M.puff.ms * .6, M.puff.ease);
          await flatten(opts); if (my !== gen) return;
          fillMenu(MENUS.next); anim(q, [{ opacity: 0 }, { opacity: 1 }], 300); bot.nod(.6); puffIn($$('.k-opt', menu)); menuBusy = false; return;
        }
        // confirmation: the bar is pressed into one bead, it goes to the bot, and the thing changes in place
        const r = rel(opt);
        const ci = opts.indexOf(opt);
        opts.forEach((o, i) => anim(o, [{ transform: i === ci ? 'scale(.97,.9)' : 'none', opacity: 1 }, { transform: `translateY(${(ci - i) * 59}px) scale(.12,.3)`, opacity: 0 }], 320, 'cubic-bezier(.5,0,.6,1)', { fill: 'forwards' }));
        await sleep(240); if (my !== gen) return;
        $('.k-or', col).style.opacity = .0;
        await hopTo({ x: r.x + r.w / 2, y: r.y + r.h / 2 }, bot, 'cream', my); if (my !== gen) return;
        q.textContent = SAY[k]; anim(q, [{ opacity: 0 }, { opacity: 1 }], 300);
        const pels = $$('.k-pel', pop);
        if (k === 'bitti') { pels[0].className = 'k-pel k-pressed'; anim($('i', pels[0]), [{ transform: 'scale(1.04,.7)' }, { transform: 'none' }], M.puff.ms, M.puff.ease); $$('.k-ps', pop)[1].className = 'k-ps k-psdone'; }
        else if (k === 'bir') { $('i', pels[0]).textContent = '2 sa'; anim($('i', pels[0]), [{ transform: 'scale(1,.78)' }, { transform: 'none' }], M.puff.ms, M.puff.ease); }
        else { const to = k === 'yarin' ? 1 : k === 'gun' ? 3 : -1; pels[0].className = 'k-pel k-pressed'; $('i', pels[0]).textContent = '–';
          if (to > 0) { $('i', pels[to]).textContent = (to === 1 ? 6 : 6) + ' sa'; anim($('i', pels[to]), [{ transform: 'scale(.9,1.25)' }, { transform: 'none' }], M.puff.ms, M.puff.ease); } }
        await sleep(1900); if (my !== gen) return;
        anim(q, [{ opacity: 1 }, { opacity: 0 }], 220, 'ease', { fill: 'forwards' }).finished.then(() => q.getAnimations().forEach(a => a.cancel()));
        await sleep(230); if (my !== gen) return;
        resetPop(); fillMenu(MENUS.first); $('.k-or', col).style.opacity = 1; bot.nod(.5); puffIn($$('.k-opt', menu)); menuBusy = false;
      });
      S.soru.addEventListener('click', e => { if (e.target.closest('.k-bot')) bots.soru.squishTap(); });

      /* ---------- scene switching, visibility ---------- */
      function setScene(name) {
        if (!S[name]) return; scene = name; gen++;
        Object.keys(S).forEach(k => S[k].classList.toggle('k-on', k === name));
        if (name === 'sahne') playSahne();
        else if (name === 'soru') enterSoru();
        else { bots.ev.set('idle'); if (!reduce) setTimeout(() => scene === 'ev' && bots.ev.land(), 60); }
      }
      let held = [];
      const io = new IntersectionObserver(es => es.forEach(en => {
        const vis = en.isIntersecting;
        if (!vis && !paused) { paused = true; root.classList.add('k-off'); held = root.getAnimations({ subtree: true }).filter(a => a.playState === 'running' && !(a instanceof CSSAnimation)); held.forEach(a => a.pause()); }
        else if (vis && paused) { paused = false; root.classList.remove('k-off'); held.forEach(a => { try { a.play(); } catch (_) {} }); held = []; }
      }));
      io.observe(root);
      setScene('ev');
      return {
        setScene,
        destroy() { dead = true; gen++; io.disconnect(); timers.forEach(clearTimeout); root.getAnimations({ subtree: true }).forEach(a => a.cancel()); root.innerHTML = ''; }
      };
    }
  });
})();
