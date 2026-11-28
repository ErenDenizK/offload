/* Keçe — a shelf in lamp light.
   Material: warm near-black felt and paper fibre under one hanging lamp.
   Motion: gravity. Things fall a little, land, give one small damped bounce, stop.
   Bot: a smooth river pebble, the only polished thing in a felt room. It sits on things.
   Intended iOS faces: display "Iowan Old Style" (system font on iOS), text "Avenir Next".
   Browser fallbacks: Charter / Georgia, then Inter / system sans. */
(function () {
  const svg = s => `url("data:image/svg+xml,${encodeURIComponent(s)}")`;
  /* fine felt grain: warm specks, alpha only where noise is high */
  const GRAIN = svg(`<svg xmlns='http://www.w3.org/2000/svg' width='180' height='180'><filter id='g' x='0' y='0'><feTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='2' seed='4' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 1  0 0 0 0 .86  0 0 0 0 .7  .55 0 0 0 -.24'/></filter><rect width='180' height='180' filter='url(#g)'/></svg>`);
  /* matted fibre: short stretched strands in two directions, like pressed wool */
  const fibre = (f, k, a) => svg(`<svg xmlns='http://www.w3.org/2000/svg' width='240' height='240'><filter id='f' x='0' y='0'><feTurbulence type='turbulence' baseFrequency='${f}' numOctaves='2' seed='9' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 1  0 0 0 0 .84  0 0 0 0 .66  ${-k} 0 0 0 ${a}'/></filter><rect width='240' height='240' filter='url(#f)'/></svg>`);
  const FIBRE = fibre(.11, 3, .2);       /* short curled wool hairs, for surfaces */
  const FIBRE_LIT = fibre(.075, 3.2, .42); /* the same, caught by the lamp */
  /* large mottling: felt is never even */
  const MOTTLE = svg(`<svg xmlns='http://www.w3.org/2000/svg' width='400' height='400'><filter id='m' x='0' y='0'><feTurbulence type='fractalNoise' baseFrequency='.006' numOctaves='3' seed='13' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 .05  0 0 0 0 .03  0 0 0 0 .015  0 0 -1.1 0 .62'/></filter><rect width='400' height='400' filter='url(#m)'/></svg>`);

  const css = `
.d-kece{
  /* ---- color: a room at night, one lamp ---- */
  --k-base:#100b08; --k-floor:#1a130e; --k-felt:#2a2019; --k-felt-hi:#33281f; --k-felt-lo:#211912; --k-well:#201810;
  --k-lamp:255,192,122;
  --k-ink:#f4e9da; --k-ink-2:#d2c1aa; --k-ink-3:#ad9a82; --k-ink-4:#7e6c59;
  --k-voice:#f0cf9c;                       /* the bot's words: lamp-coloured */
  /* tags: dyed felt, all soft, none red */
  --k-amber:221,166,94; --k-sage:160,182,138; --k-clay:214,160,128; --k-slate:146,168,192; --k-heather:186,162,196; --k-butter:222,203,140;
  /* ---- type ---- */
  --k-display:"Iowan Old Style","Charter","Bitstream Charter",Georgia,serif;
  --k-text:"Avenir Next","Avenir","Inter","Segoe UI",system-ui,sans-serif;
  /* ---- motion: gravity ---- */
  --k-heavy:cubic-bezier(.32,0,.18,1);      /* weight being moved by a hand */
  --k-fall:cubic-bezier(.55,0,.9,.4);       /* accelerating drop */
  --k-rest:cubic-bezier(.34,1.12,.62,1);    /* lands, one small damped give */
  --k-t-press:120ms; --k-t-land:320ms; --k-t-move:380ms; --k-t-lift:440ms; --k-t-lamp:1400ms;
  position:relative; overflow:hidden; width:390px; height:780px;
  font-family:var(--k-text); color:var(--k-ink); -webkit-font-smoothing:antialiased;
  background-color:var(--k-base);
  background-image:${MOTTLE},${GRAIN},radial-gradient(120% 70% at 50% 0%,#1d150e 0%,#130d09 50%,#0b0805 100%);
  background-size:400px 400px,180px 180px,100% 100%;
  user-select:none; -webkit-user-select:none; -webkit-tap-highlight-color:transparent;
}
.d-kece *{box-sizing:border-box}
.d-kece button{font:inherit;color:inherit;background:none;border:0;padding:0;margin:0;cursor:pointer;-webkit-tap-highlight-color:transparent}

/* ---- the room: lamp, beam, fibres lit by the lamp, dust ---- */
.d-kece .k-room{position:absolute;inset:0;pointer-events:none;z-index:0}
.d-kece .k-lamp{position:absolute;left:0;top:0;width:640px;height:640px;margin:-320px 0 0 -320px;
  transform:translate(195px,-10px);transition:transform var(--k-t-lamp) var(--k-heavy),opacity 900ms var(--k-heavy)}
.d-kece .k-lamp i{position:absolute;inset:0;border-radius:50%}
.d-kece .k-pool{background:radial-gradient(closest-side,rgba(var(--k-lamp),.34),rgba(var(--k-lamp),.16) 32%,rgba(var(--k-lamp),.05) 66%,rgba(var(--k-lamp),0));
  animation:k-breathe 9s ease-in-out infinite}
/* the felt fibres catch the light only inside the pool: texture is lit, not printed */
.d-kece .k-sheen{background-image:${FIBRE_LIT};background-size:240px 240px;opacity:.9;mix-blend-mode:screen;
  -webkit-mask-image:radial-gradient(closest-side,#000 0%,rgba(0,0,0,.5) 45%,transparent 80%);mask-image:radial-gradient(closest-side,#000 0%,rgba(0,0,0,.5) 45%,transparent 80%)}
.d-kece .k-beam{position:absolute;left:50%;top:-40px;width:520px;height:560px;margin-left:-260px;
  background:conic-gradient(from 180deg at 50% 0%,transparent 0deg 156deg,rgba(var(--k-lamp),.05) 170deg,rgba(var(--k-lamp),.075) 180deg,rgba(var(--k-lamp),.05) 190deg,transparent 204deg 360deg);
  -webkit-mask-image:linear-gradient(#000 10%,transparent 92%);mask-image:linear-gradient(#000 10%,transparent 92%);
  transform-origin:50% 0;animation:k-sway 17s ease-in-out infinite;transition:opacity 900ms var(--k-heavy)}
.d-kece .k-src{position:absolute;left:50%;top:-70px;width:300px;height:140px;margin-left:-150px;border-radius:50%;
  background:radial-gradient(closest-side,rgba(255,214,160,.32),rgba(255,200,140,.08) 60%,rgba(255,200,140,0));animation:k-breathe 9s ease-in-out infinite;transition:opacity 900ms}
.d-kece[data-scene=soru] .k-src{opacity:.4}
.d-kece .k-vign{position:absolute;inset:0;background:radial-gradient(120% 90% at 50% 30%,transparent 50%,rgba(6,4,2,.55) 100%)}
.d-kece .k-dust{position:absolute;inset:0;transition:opacity 900ms}
.d-kece .k-dust b{position:absolute;width:var(--s);height:var(--s);border-radius:50%;background:rgba(255,226,186,.9);filter:blur(.4px);opacity:0;
  animation:k-mote var(--d) linear var(--dl) infinite,k-glint calc(var(--d)/3) ease-in-out var(--dl) infinite}
@keyframes k-breathe{0%,100%{opacity:.86}50%{opacity:1}}
@keyframes k-sway{0%,100%{transform:rotate(-1.6deg)}50%{transform:rotate(1.6deg)}}
@keyframes k-mote{0%{transform:translate(0,0)}50%{transform:translate(var(--dx),calc(var(--dy) * .5))}100%{transform:translate(calc(var(--dx) * -.4),var(--dy))}}
@keyframes k-glint{0%,100%{opacity:0}35%,65%{opacity:var(--o)}}

/* ---- scene layers ---- */
.d-kece .k-ev,.d-kece .k-sahne,.d-kece .k-soru{position:absolute;inset:0}
.d-kece .k-ev{z-index:1;transition:opacity 520ms var(--k-heavy),filter 700ms var(--k-heavy),transform 700ms var(--k-heavy)}
.d-kece .k-sahne{z-index:2;opacity:0;visibility:hidden;transition:opacity 600ms var(--k-heavy),visibility 0s 600ms}
.d-kece .k-soru{z-index:3;visibility:hidden;transition:visibility 0s 600ms}
.d-kece[data-scene=sahne] .k-ev{opacity:0;transform:translateY(10px);pointer-events:none}
.d-kece[data-scene=sahne] .k-sahne{opacity:1;visibility:visible;transition:opacity 600ms var(--k-heavy) 160ms,visibility 0s}
.d-kece[data-scene=soru] .k-ev{filter:blur(5px) brightness(.36) saturate(.7);transform:translateY(6px) scale(.985);pointer-events:none}
.d-kece[data-scene=soru] .k-soru{visibility:visible;transition:visibility 0s}
.d-kece[data-scene=sahne] .k-beam{opacity:.5}
.d-kece[data-scene=soru] .k-beam{opacity:.35}
.d-kece[data-scene=soru] .k-dust{opacity:.45}

/* ---- home: header under the lamp ---- */
.d-kece .k-head{position:absolute;left:28px;right:28px;top:232px}
.d-kece .k-date{font-size:13px;line-height:16px;letter-spacing:.06em;color:var(--k-ink-3);font-weight:500}
.d-kece .k-say{margin:10px 0 0;font:500 32px/36px var(--k-display);letter-spacing:-.012em;color:var(--k-ink);text-shadow:0 1px 0 rgba(0,0,0,.4)}
.d-kece .k-held{margin-top:6px;font-size:16px;line-height:20px;color:var(--k-ink-2)}
.d-kece .k-held em{font-style:normal;color:var(--k-voice)}
/* shape of the day: a thread with two knots */
.d-kece .k-shape{margin-top:20px;height:24px;display:flex;align-items:center;gap:8px;font-size:13px;line-height:16px;color:var(--k-ink-2);white-space:nowrap}
.d-kece .k-shape s{flex:1;height:1px;min-width:12px;text-decoration:none;background:repeating-linear-gradient(90deg,rgba(var(--k-lamp),.3) 0 3px,transparent 3px 7px)}
.d-kece .k-shape s.is-now{flex:0 0 12px}
.d-kece .k-shape span{display:inline-flex;align-items:center;gap:8px}
.d-kece .k-shape b{font-weight:600;color:var(--k-ink);font-variant-numeric:tabular-nums}
.d-kece .k-shape i{width:8px;height:8px;border-radius:50%;flex:none;
  background:radial-gradient(circle at 35% 30%,rgba(255,236,210,.9),rgba(var(--c),1) 55%,rgba(var(--c),.6));box-shadow:0 1px 2px rgba(0,0,0,.6)}

/* ---- things ---- */
.d-kece .k-things{position:absolute;left:16px;right:16px;top:388px;display:flex;flex-direction:column;align-items:flex-start;gap:8px}
.d-kece .k-card{position:relative;width:100%;display:flex;align-items:center;gap:12px;min-height:68px;padding:12px 16px 12px 14px;border-radius:18px;
  background-color:var(--k-felt);
  background-image:linear-gradient(180deg,rgba(var(--k-lamp),.075),rgba(var(--k-lamp),0) 55%),${FIBRE},${GRAIN};
  background-size:100% 100%,240px 240px,180px 180px;
  box-shadow:inset 0 1px 0 rgba(255,222,184,.075),inset 0 -1px 0 rgba(0,0,0,.35),0 1px 1px rgba(0,0,0,.5),0 4px 6px -2px rgba(0,0,0,.45),0 14px 24px -10px rgba(0,0,0,.6);
  translate:0 0;transition:translate var(--k-t-move) var(--k-heavy),box-shadow var(--k-t-move) var(--k-heavy),background-color var(--k-t-move)}
.d-kece .k-card.is-short{min-height:60px}
.d-kece .k-card.is-chip{width:auto;min-height:48px;padding:8px 20px 8px 12px;border-radius:16px}
.d-kece .k-body{flex:1;min-width:0}
.d-kece .k-title{font-size:17px;line-height:22px;font-weight:600;letter-spacing:-.005em;color:var(--k-ink);transition:color var(--k-t-move)}
.d-kece .k-meta{margin-top:2px;display:flex;align-items:center;gap:8px;font-size:13px;line-height:18px;color:var(--k-ink-2);transition:color var(--k-t-move)}
.d-kece .k-meta .k-sep{color:var(--k-ink-4)}
.d-kece .k-pips{display:inline-flex;gap:3px}
.d-kece .k-pips u{display:block;width:6px;height:6px;border-radius:2px;background:rgba(var(--c),.45);box-shadow:inset 0 1px 1px rgba(0,0,0,.4)}
.d-kece .k-pips u.on{background:rgba(var(--c),.95);box-shadow:0 1px 1px rgba(0,0,0,.5)}
.d-kece .k-hours{display:inline-flex;align-items:flex-end;gap:2px;height:12px}
.d-kece .k-hours u{display:block;width:5px;border-radius:1.5px;background:rgba(var(--c),.9);box-shadow:0 1px 1px rgba(0,0,0,.5)}
/* ribbon: a felt bookmark hanging over the top edge — the quiet tag */
.d-kece .k-ribbon{position:absolute;top:-2px;right:24px;width:10px;height:20px;background:rgba(var(--c),.82);
  clip-path:polygon(0 0,100% 0,100% 100%,50% 74%,0 100%);transition:height var(--k-t-move) var(--k-heavy),opacity var(--k-t-move)}
.d-kece .k-ribbon:after{content:"";position:absolute;inset:0;background-image:${GRAIN};background-size:90px 90px;opacity:.6;mix-blend-mode:multiply}
.d-kece .k-card.is-chip .k-ribbon{right:12px;height:14px}

/* the mark: a well pressed into the felt; done = a small stone resting in it */
.d-kece .k-mark{position:relative;flex:none;width:28px;height:28px;border-radius:50%;background:var(--k-well);
  box-shadow:inset 0 2px 4px rgba(0,0,0,.6),inset 0 -1px 1px rgba(255,220,180,.08),0 0 0 1.5px rgba(var(--c),.55),0 1px 0 1.5px rgba(255,220,180,.04)}
.d-kece .k-mark:before{content:"";position:absolute;inset:-10px;border-radius:50%}
.d-kece .k-mark.is-sm{width:24px;height:24px}
.d-kece .k-stone{position:absolute;left:50%;top:50%;width:16px;height:14px;margin:-7px 0 0 -8px;border-radius:50% 50% 46% 46%/58% 58% 42% 42%;opacity:0;
  background:radial-gradient(120% 100% at 34% 24%,rgba(255,244,228,.95) 0%,rgba(var(--c),1) 38%,rgba(var(--c),.75) 70%,rgba(40,26,16,.9) 100%);
  box-shadow:0 1.5px 1.5px rgba(0,0,0,.6)}
.d-kece .k-mark.is-sm .k-stone{width:13px;height:11px;margin:-5.5px 0 0 -6.5px}
.d-kece .is-done .k-stone{opacity:1}
/* done form: it rests lower, flatter, out of the lamp */
.d-kece .k-card.is-done{translate:0 2px;background-color:var(--k-felt-lo);
  box-shadow:inset 0 1px 0 rgba(255,222,184,.03),inset 0 -1px 0 rgba(0,0,0,.3),0 1px 1px rgba(0,0,0,.45)}
.d-kece .k-card.is-done .k-title{color:var(--k-ink-3)}
.d-kece .k-card.is-done .k-meta{color:var(--k-ink-4)}
.d-kece .k-card.is-done .k-ribbon{height:10px;opacity:.5}
.d-kece .k-card.is-lifted{background:transparent;box-shadow:inset 0 2px 6px rgba(0,0,0,.55),inset 0 0 0 1px rgba(0,0,0,.25)}
.d-kece .k-card.is-lifted>*{opacity:0}

/* ---- the smart stack: pads lying on top of each other ---- */
.d-kece .k-stack{position:relative;width:100%;height:62px;transition:height 360ms var(--k-heavy)}
.d-kece .k-stack.is-open{height:186px;transition:height 420ms var(--k-rest)}
.d-kece .k-stack>.k-card{position:absolute;left:0;top:0;z-index:4;min-height:52px;padding-top:8px;padding-bottom:8px;cursor:pointer}
.d-kece .k-pile{position:relative;flex:none;width:28px;height:28px}
.d-kece .k-pile u{position:absolute;left:50%;width:18px;height:6px;margin-left:-9px;border-radius:3px;background:rgba(var(--c),.85);box-shadow:0 1px 1px rgba(0,0,0,.6)}
.d-kece .k-pile u:nth-child(1){top:6px;width:14px;margin-left:-7px;opacity:.6}
.d-kece .k-pile u:nth-child(2){top:12px;width:16px;margin-left:-8px;opacity:.8}
.d-kece .k-pile u:nth-child(3){top:18px}
.d-kece .k-count{color:var(--k-ink-3);font-weight:500}
.d-kece .k-row{position:absolute;left:0;right:0;top:0;height:40px;z-index:3;display:flex;align-items:center;gap:12px;padding:0 16px 0 16px;border-radius:14px;
  background-color:var(--k-felt-lo);background-image:linear-gradient(180deg,rgba(var(--k-lamp),.05),transparent 60%),${FIBRE};background-size:100% 100%,240px 240px;
  box-shadow:inset 0 1px 0 rgba(255,222,184,.05),0 1px 1px rgba(0,0,0,.5),0 6px 12px -6px rgba(0,0,0,.6);
  transform:translateY(var(--cy)) scaleX(var(--cs));transition:transform 300ms var(--k-heavy) var(--cd-close)}
.d-kece .k-row>*{opacity:0;transition:opacity 160ms}
.d-kece .k-row .k-title{font-size:15px;font-weight:500}
.d-kece .k-stack.is-open .k-row{transform:translateY(var(--oy)) scaleX(1);transition:transform 420ms var(--k-rest) var(--cd-open)}
.d-kece .k-stack.is-open .k-row>*{opacity:1;transition:opacity 220ms var(--cd-open)}
.d-kece .k-row.is-done .k-title{color:var(--k-ink-3)}

/* ---- bot: a polished pebble ---- */
.d-kece .k-bot{position:absolute;left:0;top:0;width:56px;height:56px;z-index:6;cursor:pointer}
.d-kece .k-bot-shadow{position:absolute;left:5px;right:5px;bottom:2px;height:10px;border-radius:50%;
  background:radial-gradient(closest-side,rgba(0,0,0,.7),rgba(0,0,0,.35) 60%,rgba(0,0,0,0));transition:transform 400ms var(--k-heavy),opacity 400ms}
.d-kece .k-bot-glow{position:absolute;left:-26px;right:-26px;top:-20px;bottom:-14px;border-radius:50%;opacity:0;
  background:radial-gradient(closest-side,rgba(var(--k-lamp),.32),rgba(var(--k-lamp),0));transition:opacity 700ms var(--k-heavy)}
.d-kece .k-bot-lean{position:absolute;left:2px;right:2px;bottom:6px;height:44px;transform-origin:50% 100%;rotate:0deg;transition:rotate 620ms var(--k-heavy)}
.d-kece .k-bot-stone{position:absolute;inset:0;border-radius:50% 50% 47% 47%/62% 62% 38% 38%;
  background:radial-gradient(130% 110% at 32% 20%,#f6ecdf 0%,#dccab2 22%,#b39c80 52%,#7c6853 80%,#4f4033 100%);
  box-shadow:inset 0 -5px 9px rgba(44,28,16,.55),inset 0 2px 1px rgba(255,248,236,.45),inset -3px 0 6px rgba(60,40,24,.25)}
.d-kece .k-bot-stone:before{content:"";position:absolute;left:10px;top:5px;width:16px;height:8px;border-radius:50%;
  background:radial-gradient(closest-side,rgba(255,252,246,.9),rgba(255,252,246,0));transform:rotate(-14deg)}
.d-kece .k-bot-stone:after{content:"";position:absolute;left:-2px;right:-2px;top:58%;height:13px;border-radius:50%;
  border-top:1.6px solid rgba(255,250,240,.38);transform:rotate(-9deg);-webkit-mask-image:linear-gradient(90deg,transparent,#000 20%,#000 75%,transparent);mask-image:linear-gradient(90deg,transparent,#000 20%,#000 75%,transparent)}
.d-kece .k-bot-stone{overflow:hidden}
.d-kece .k-eyes{position:absolute;left:50%;top:19px;width:0;height:0;transition:transform 420ms var(--k-heavy)}
.d-kece .k-eye{position:absolute;top:-5px;width:6px;height:11px}
.d-kece .k-eye.l{left:-11px}.d-kece .k-eye.r{left:5px}
.d-kece .k-eye:before{content:"";position:absolute;inset:0;border-radius:3px;background:#2a1b11;box-shadow:0 1px 0 rgba(255,240,220,.25);
  transform-origin:50% 60%;transition:transform 260ms var(--k-heavy),opacity 200ms}
.d-kece .k-eye.l:before{rotate:-8deg}.d-kece .k-eye.r:before{rotate:8deg}
.d-kece .k-eye:after{content:"";position:absolute;left:-1px;top:3px;width:8px;height:5px;border:2.2px solid #2a1b11;border-top:0;border-radius:0 0 6px 6px;opacity:0;transition:opacity 200ms}
/* idle: once in a while it shifts its weight, then tocks back */
.d-kece .k-bot.is-idle .k-bot-stone{animation:k-rock 11s infinite}
.d-kece .k-bot.is-idle .k-eye:before,.d-kece .k-bot.is-listen .k-eye:before,.d-kece .k-bot.is-speak .k-eye:before{animation:k-blink 6.4s infinite}
.d-kece .k-bot.is-idle .k-eyes{animation:k-glance 11s infinite}
/* listen: leans toward your words */
.d-kece .k-bot.is-listen .k-bot-lean{rotate:7deg}
.d-kece .k-bot.is-listen .k-eyes{transform:translate(3px,-1px)}
/* think: eyes rest, a balanced stone rocking slowly on its contact point */
.d-kece .k-bot.is-think .k-bot-stone{animation:k-ponder 1.5s ease-in-out infinite}
.d-kece .k-bot.is-think .k-eye:before{transform:scaleY(.2) translateY(6px)}
.d-kece .k-bot.is-think .k-bot-glow{opacity:1;animation:k-breathe 1.5s ease-in-out infinite}
/* settle: content, eyes closed in two soft curves */
.d-kece .k-bot.is-settle .k-eye:before{opacity:0}
.d-kece .k-bot.is-settle .k-eye:after{opacity:1}
.d-kece .k-bot.is-lookl .k-eyes{transform:translate(-3px,0)}
.d-kece .k-bot.is-lookl .k-bot-lean{rotate:-5deg}
@keyframes k-rock{0%,58%,100%{transform:rotate(0)}66%{transform:rotate(-4.5deg);animation-timing-function:ease-in-out}74%{transform:rotate(-4.5deg);animation-timing-function:cubic-bezier(.6,0,.9,.5)}
  79%{transform:rotate(1deg);animation-timing-function:ease-out}82%{transform:rotate(-.4deg)}85%{transform:rotate(0)}}
@keyframes k-ponder{0%,100%{transform:rotate(-3.5deg)}50%{transform:rotate(3.5deg)}}
@keyframes k-blink{0%,94%,100%{transform:scaleY(1)}96%{transform:scaleY(.12)}}
@keyframes k-glance{0%,20%,44%,100%{transform:translate(0,0)}24%,40%{transform:translate(-2.5px,-1.5px)}}

/* ---- stage ---- */
.d-kece .k-lyric{position:absolute;left:24px;right:24px;top:100px}
.d-kece .k-line{margin:0 0 20px;font:500 30px/38px var(--k-display);letter-spacing:-.01em;color:var(--k-ink);transition:opacity 900ms var(--k-heavy),color 900ms}
.d-kece .k-line:first-child{text-indent:72px}
.d-kece .k-line.is-old{opacity:.44}
.d-kece .k-line.is-older{opacity:.24}
.d-kece .k-line.is-past{opacity:.17}
.d-kece .k-w{display:inline-block;opacity:0;white-space:pre}
.d-kece .k-w.on{opacity:1}
.d-kece .k-catch{border-radius:8px;padding:0 4px;margin:0 -4px;-webkit-box-decoration-break:clone;box-decoration-break:clone;
  background-image:linear-gradient(180deg,rgba(var(--c),0) var(--kb),rgba(var(--c),var(--ka)) var(--kb),rgba(var(--c),var(--ka)) calc(var(--kb) + 1.06em),rgba(var(--c),0) calc(var(--kb) + 1.06em)),
    repeating-linear-gradient(90deg,rgba(255,240,218,var(--ks)) 0 4px,transparent 4px 8px);
  background-size:100% 100%,calc(100% - 12px) 1.5px;background-position:0 0,6px calc(var(--kb) + .98em);background-repeat:no-repeat;
  --kb:-.5em;--ka:0;--ks:0;transition:--kb 340ms var(--k-rest),--ka 220ms var(--k-heavy),--ks 300ms 160ms}
.d-kece .k-catch.on{--kb:.02em;--ka:.30;--ks:.42}
.d-kece .k-catch.glow{--ka:.5}
.d-kece .k-reply{margin-top:28px;font:500 22px/28px var(--k-text);color:var(--k-voice);letter-spacing:-.005em}
.d-kece .k-reply .k-w{white-space:pre}
.d-kece .k-shelf{position:absolute;left:0;right:0;top:668px;height:14px;
  background:linear-gradient(180deg,#3a2d22 0,#2a2018 3px,#1e1610 100%);box-shadow:0 1px 0 rgba(255,222,184,.12) inset,0 10px 18px rgba(0,0,0,.55)}
.d-kece .k-shelf:before{content:"";position:absolute;inset:0;background-image:${FIBRE};background-size:240px 240px;opacity:.8;mix-blend-mode:screen}
.d-kece .k-held-row{position:absolute;left:20px;right:20px;bottom:112px;display:flex;flex-wrap:wrap-reverse;gap:8px;align-items:flex-end}
.d-kece .k-chip{position:relative;display:inline-flex;align-items:center;gap:8px;height:36px;padding:0 14px 0 12px;border-radius:12px;font-size:14px;font-weight:600;color:var(--k-ink);opacity:0;
  background-color:var(--k-felt-hi);background-image:linear-gradient(180deg,rgba(var(--k-lamp),.08),transparent 60%),${FIBRE};background-size:100% 100%,240px 240px;
  box-shadow:inset 0 1px 0 rgba(255,222,184,.09),0 1px 1px rgba(0,0,0,.6),0 6px 10px -4px rgba(0,0,0,.6)}
.d-kece .k-chip i{width:8px;height:8px;border-radius:50%;background:rgba(var(--c),1);box-shadow:0 1px 1px rgba(0,0,0,.5)}
.d-kece .k-chip small{font-size:12px;font-weight:500;color:var(--k-ink-3)}
.d-kece .k-stage-ctl{position:absolute;left:0;right:0;bottom:36px;display:flex;justify-content:center;gap:24px;font-size:12px;color:var(--k-ink-3);letter-spacing:.04em}
.d-kece .k-stage-ctl span{display:inline-flex;align-items:center;gap:8px}
.d-kece .k-stage-ctl u{display:block;width:6px;height:6px;border-radius:50%;background:var(--k-ink-4)}

/* ---- question ---- */
.d-kece .k-veil{position:absolute;inset:0;background:radial-gradient(90% 60% at 50% 42%,rgba(18,12,8,0),rgba(10,7,4,.5));opacity:0;transition:opacity 600ms}
.d-kece[data-scene=soru] .k-veil{opacity:1}
.d-kece .k-pop{position:absolute;left:16px;top:136px;width:358px;height:300px;border-radius:22px;
  background-color:var(--k-felt-hi);background-image:linear-gradient(180deg,rgba(var(--k-lamp),.12),rgba(var(--k-lamp),0) 50%),${FIBRE},${GRAIN};background-size:100% 100%,240px 240px,180px 180px;
  box-shadow:inset 0 1px 0 rgba(255,226,190,.12),inset 0 -1px 0 rgba(0,0,0,.4),0 2px 2px rgba(0,0,0,.5),0 18px 28px -8px rgba(0,0,0,.7),0 40px 60px -20px rgba(0,0,0,.6)}
.d-kece .k-pop .k-ribbon{right:28px;height:26px}
.d-kece .k-pop-in{position:absolute;inset:0;padding:24px 24px 20px}
.d-kece .k-pop-t{font:500 28px/32px var(--k-display);letter-spacing:-.01em}
.d-kece .k-pop-m{margin-top:6px;font-size:14px;line-height:18px;color:var(--k-ink-2)}
.d-kece .k-pop-m b{color:var(--k-ink);font-weight:600}
.d-kece .k-share{margin-top:20px;display:grid;grid-template-columns:repeat(5,1fr);gap:8px;align-items:end;height:68px;padding-bottom:20px;position:relative}
.d-kece .k-share:after{content:"";position:absolute;left:-4px;right:-4px;bottom:19px;height:1px;background:rgba(0,0,0,.45);box-shadow:0 1px 0 rgba(255,222,184,.07)}
.d-kece .k-day{position:relative;height:var(--h);border-radius:6px 6px 3px 3px;background:rgba(var(--c),.20);box-shadow:inset 0 1px 0 rgba(255,240,220,.08),0 1px 1px rgba(0,0,0,.5)}
.d-kece .k-day.is-today{background:rgba(var(--c),.85);box-shadow:inset 0 1px 0 rgba(255,244,228,.4),0 2px 3px rgba(0,0,0,.5)}
.d-kece .k-day.is-today.is-done{background:rgba(var(--c),.4)}
.d-kece .k-day:after{content:attr(data-d);position:absolute;left:-4px;right:-4px;top:100%;margin-top:6px;text-align:center;font-size:11px;line-height:13px;color:var(--k-ink-3);letter-spacing:.02em}
.d-kece .k-day.is-today:after{color:var(--k-ink);font-weight:600}
.d-kece .k-day span{position:absolute;left:0;right:0;top:-16px;text-align:center;font-size:11px;font-weight:600;color:var(--k-ink);font-variant-numeric:tabular-nums}
.d-kece .k-steps{margin-top:16px;display:flex;flex-direction:column;gap:4px}
.d-kece .k-step{display:flex;align-items:center;gap:12px;height:30px;font-size:15px;color:var(--k-ink)}
.d-kece .k-step.is-done{color:var(--k-ink-3)}
.d-kece .k-step.is-now .k-step-t{font-weight:600}
.d-kece .k-step small{margin-left:auto;font-size:12px;color:var(--k-voice)}
.d-kece .k-ask{position:absolute;left:28px;right:96px;top:470px;font:500 22px/28px var(--k-display);color:var(--k-ink);letter-spacing:-.005em}
.d-kece .k-ask.is-voice{font:500 18px/28px var(--k-text);color:var(--k-voice)}
.d-kece .k-menu{position:absolute;left:16px;right:16px;top:516px;height:170px;border-radius:22px;padding:0;
  background-color:var(--k-felt-hi);background-image:linear-gradient(180deg,rgba(var(--k-lamp),.07),transparent 50%),${FIBRE},${GRAIN};background-size:100% 100%,240px 240px,180px 180px;
  box-shadow:inset 0 1px 0 rgba(255,226,190,.11),inset 0 -1px 0 rgba(0,0,0,.4),0 2px 2px rgba(0,0,0,.5),0 16px 26px -10px rgba(0,0,0,.7)}
.d-kece .k-opt{position:absolute;left:0;right:0;height:56px;display:flex;align-items:center;justify-content:space-between;padding:0 24px;text-align:left;
  font-size:18px;line-height:22px;font-weight:600;color:var(--k-ink);letter-spacing:-.005em;transition:background-color var(--k-t-press),box-shadow var(--k-t-press)}
.d-kece .k-opt:nth-child(1){top:0;border-radius:22px 22px 3px 3px}
.d-kece .k-opt:nth-child(2){top:57px;border-radius:3px}
.d-kece .k-opt:nth-child(3){top:114px;height:56px;border-radius:3px 3px 22px 22px}
/* stitched seams between the parts */
.d-kece .k-seam{position:absolute;left:20px;right:20px;height:1px;background:repeating-linear-gradient(90deg,rgba(255,234,206,.22) 0 4px,transparent 4px 9px);box-shadow:0 1px 0 rgba(0,0,0,.5)}
.d-kece .k-opt-l{display:inline-block}
.d-kece .k-opt .k-mark{width:22px;height:22px;box-shadow:inset 0 2px 3px rgba(0,0,0,.7),0 0 0 1.5px rgba(var(--c),.4);opacity:.9}
.d-kece .k-opt .k-mark .k-stone{width:12px;height:10px;margin:-5px 0 0 -6px}
.d-kece .k-opt.is-press{background-color:rgba(0,0,0,.22);box-shadow:inset 0 3px 6px rgba(0,0,0,.55)}
.d-kece .k-opt.is-quiet .k-opt-l,.d-kece .k-opt.is-quiet .k-mark{opacity:.3;transition:opacity 260ms}
.d-kece .k-alt{position:absolute;left:0;right:0;top:706px;text-align:center;font-size:13px;line-height:16px;color:var(--k-ink-3);letter-spacing:.02em}

/* ---- off-screen and reduced motion ---- */
.d-kece.is-off *,.d-kece.is-off *:before,.d-kece.is-off *:after{animation-play-state:paused!important}
@media (prefers-reduced-motion:reduce){
  .d-kece *,.d-kece *:before,.d-kece *:after{animation:none!important;transition-duration:1ms!important;transition-delay:0s!important}
  .d-kece .k-dust b{opacity:var(--o)}
}
@property --kb{syntax:'<length>';inherits:true;initial-value:0px}
@property --ka{syntax:'<number>';inherits:true;initial-value:0}
@property --ks{syntax:'<number>';inherits:true;initial-value:0}
`;

  const SCRIPT = [
    ['Ya', 'şimdi,', {c: 'slate', w: ['algoritma', 'ödevi', 'pazara', 'kadar,']}, 'unutmayayım.'],
    ['Akşam', {c: 'sage', w: ['Coffs’ta', 'çalışırım']}, 'herhalde.'],
    ['Ha', 'bir', 'de', {c: 'butter', w: ['sticker', 'alacaktım']}, 'kaç', 'haftadır.'],
  ];
  const CHIPS = [['slate', 'Algoritma ödevi', 'pazar'], ['sage', 'Coffs’ta çalış', 'akşam'], ['butter', 'Sticker al', '']];
  const NUM = ['', 'bir', 'iki', 'üç', 'dört', 'beş'];
  const MENU = {
    a: [{t: 'Bitti', end: 'Tamam, bugünkü pay bitti.', done: true}, {t: '1 saat yaptım', end: 'Tamam, bir saatini yazdım.'}, {t: 'Bugün değil', next: 'b'}],
    b: [{t: 'Yarına', end: 'Tamam, yarına koydum.'}, {t: 'Bir gün seç', end: 'Tamam, salıya koydum.'}, {t: 'Sonra', end: 'Tamam, bende dursun.'}],
  };
  const BOT = {ev: [318, 702], sahne: [20, 100], soru: [302, 464]};
  const LAMP = {ev: [195, -10], sahne: [70, 40], soru: [195, 250]};

  OLD_push();
  function OLD_push() {
    window.OLD = window.OLD || {list: []};
    OLD.list.push({
      id: 'kece', name: 'Keçe',
      idea: 'Gece, tek bir lambanın altında keçe kaplı bir raf: her şeyin ağırlığı var, bırakınca yerine oturuyor.',
      words: {
        color: 'lamba ışığında sıcak kahve-siyah; boyalı keçe tonları: kehribar, adaçayı, kil, arduvaz, tereyağı, eflatun',
        type: 'Iowan Old Style başlık (kitap rafı ağırlığı) + Avenir Next metin; ritim 4/8',
        motion: 'yerçekimi: hafif düşer, bir kez yumuşakça seker, durur; kısa ve sönümlü',
        sound: 'keçeye konan taşın boğuk "tok"u; yığın açılırken kâğıt hışırtısı; hiç tiz ses yok',
        haptic: 'sadece iniş anında tek, yumuşak vuruş; yerleşmede ağır bir vuruş ve çok küçük bir yankı',
        bot: 'pürüzsüz bir dere taşı: üstüne oturur, dinlerken sana eğilir, düşünürken dengede sallanır',
      },
      plus: [
        'Işık gerçek bir yer kuruyor: üstteki boşluk lambanın altı, toz zerreleri ve aydınlanan keçe lifleriyle anlamlı.',
        'Tamamlama fiziksel: işaretin içine küçük renkli bir taş düşüyor, kart bir tık aşağı oturuyor.',
        'Söylenenler sonunda rafa iniyor: gerginlik → düzen anı somut.',
      ],
      minus: [
        'Kahverengi gece, uzun kullanımda fazla loş ve “kapalı oda” gibi gelebilir; sabah ışığı versiyonu gerekecek.',
        'Keçe dokusu küçük ekranda ince kalıyor; gerçek cihazda shader ile daha zengin yapılmalı.',
        'Seçim menüsünde “Bir gün seç” şimdilik doğrudan bir güne koyuyor; gerçek gün seçici yok.',
      ],
      css,
      mount,
    });
  }

  function mount(root) {
    const RM = matchMedia('(prefers-reduced-motion: reduce)').matches;
    const h = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; };
    const q = (s, el = root) => el.querySelector(s);
    const qa = (s, el = root) => Array.from(el.querySelectorAll(s));
    const timers = new Set();
    let token = 0;
    const wait = ms => new Promise(r => { const t = setTimeout(() => { timers.delete(t); r(); }, RM ? 0 : ms); timers.add(t); });
    const anim = (el, kf, o) => el.animate(kf, Object.assign({easing: 'linear'}, o, RM ? {duration: 1, delay: 0} : null));
    /* gravity: fall from above, land, one damped give, rest */
    const LAND = (from = -10, extra = {}) => [
      Object.assign({transform: `translateY(${from}px)`, opacity: 0, easing: 'cubic-bezier(.55,0,.9,.45)'}, extra.a),
      {transform: 'translateY(1.6px)', opacity: 1, offset: .56, easing: 'cubic-bezier(.2,.6,.4,1)'},
      {transform: 'translateY(-.5px)', offset: .78, easing: 'ease-in-out'},
      {transform: 'translateY(0)', opacity: 1},
    ];
    const BUMP = d => [{transform: 'translateY(0)', easing: 'cubic-bezier(.3,0,.6,1)'}, {transform: `translateY(${d}px)`, offset: .4, easing: 'cubic-bezier(.3,0,.3,1)'}, {transform: 'translateY(0)'}];

    root.innerHTML = '';
    root.dataset.scene = 'ev';

    /* room */
    const room = h('div', 'k-room');
    const lamp = h('div', 'k-lamp', '<i class="k-pool"></i><i class="k-sheen"></i>');
    const dust = h('div', 'k-dust');
    let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < 18; i++) {
      const b = h('b');
      const s = (1 + rnd() * 1.8).toFixed(1);
      b.style.cssText = `left:${(70 + rnd() * 250).toFixed(0)}px;top:${(10 + rnd() * 230).toFixed(0)}px;--s:${s}px;--d:${(22 + rnd() * 20).toFixed(1)}s;--dl:${(-rnd() * 40).toFixed(1)}s;--dx:${(rnd() * 40 - 20).toFixed(0)}px;--dy:${(30 + rnd() * 50).toFixed(0)}px;--o:${(.25 + rnd() * .45).toFixed(2)}`;
      dust.appendChild(b);
    }
    room.append(h('div', 'k-beam'), h('div', 'k-src'), lamp, dust, h('div', 'k-vign'));
    root.appendChild(room);

    /* home */
    const ev = h('div', 'k-ev');
    ev.innerHTML = `
      <div class="k-head">
        <div class="k-date">Cumartesi, 28 Kasım</div>
        <h2 class="k-say">Bugün beş şey sende.</h2>
        <div class="k-held">Yedi şey daha <em>bende</em>.</div>
        <div class="k-shape"><span><i style="--c:var(--k-heather)"></i><b>17:00</b> Grup toplantısı</span><s></s><span><i style="--c:var(--k-sage)"></i><b>19:00</b> Coffs</span><s></s></div>
      </div>
      <div class="k-things">
        <div class="k-card" data-k="lab" data-today style="--c:var(--k-amber)">
          <button class="k-mark" aria-label="tamamla"><i class="k-stone"></i></button>
          <div class="k-body"><div class="k-title">Fizik lab raporu</div>
            <div class="k-meta">bu gece 23:59 <span class="k-sep">·</span> <span class="k-pips"><u></u><u></u></span> 2 adım</div></div>
          <i class="k-ribbon"></i>
        </div>
        <div class="k-card is-short" data-k="lit" data-today style="--c:var(--k-slate)">
          <button class="k-mark" aria-label="tamamla"><i class="k-stone"></i></button>
          <div class="k-body"><div class="k-title">Literatür özeti</div>
            <div class="k-meta">Dönem projesi <span class="k-sep">·</span> bugün 3 saat <span class="k-hours"><u style="height:12px"></u><u style="height:12px"></u><u style="height:12px"></u></span></div></div>
          <i class="k-ribbon"></i>
        </div>
        <div class="k-stack" style="--c:var(--k-clay)">
          ${['Duş', 'Masayı topla', 'Çamaşır'].map((t, i) => `<div class="k-row" data-today style="--cy:${[7, 13, 13][i]}px;--cs:${[.95, .9, .9][i]};--oy:${58 + i * 44}px;--cd-open:${i * 50}ms;--cd-close:${(2 - i) * 40}ms">
            <button class="k-mark is-sm" aria-label="tamamla"><i class="k-stone"></i></button><div class="k-title">${t}</div></div>`).join('')}
          <div class="k-card k-stack-head" role="button" aria-label="Ev, aç">
            <span class="k-pile"><u></u><u></u><u></u></span>
            <div class="k-body"><div class="k-title">Ev <span class="k-count">· 3</span></div></div>
            <i class="k-ribbon"></i>
          </div>
        </div>
        <div class="k-card is-chip" data-k="market" style="--c:var(--k-butter)">
          <button class="k-mark is-sm" aria-label="tamamla"><i class="k-stone"></i></button>
          <div class="k-title">Market</div>
          <i class="k-ribbon"></i>
        </div>
      </div>`;
    root.appendChild(ev);

    /* stage */
    const sahne = h('div', 'k-sahne');
    sahne.innerHTML = `<div class="k-lyric"></div><div class="k-held-row"></div><div class="k-shelf"></div>
      <div class="k-stage-ctl"><span><u></u>klavye</span><span><u></u>bitir</span></div>`;
    root.appendChild(sahne);
    const lyric = q('.k-lyric', sahne), heldRow = q('.k-held-row', sahne);

    /* question */
    const soru = h('div', 'k-soru');
    soru.innerHTML = `<div class="k-veil"></div>
      <div class="k-pop" style="--c:var(--k-slate)"><i class="k-ribbon"></i>
        <div class="k-pop-in">
          <div class="k-pop-t">Dönem projesi</div>
          <div class="k-pop-m"><b>Cuma</b> teslim · 6/20 saat</div>
          <div class="k-share">
            <div class="k-day is-today" data-d="Bugün" style="--h:36px"><span>3 sa</span></div>
            <div class="k-day" data-d="Paz" style="--h:24px"></div>
            <div class="k-day" data-d="Pzt" style="--h:36px"></div>
            <div class="k-day" data-d="Sal" style="--h:36px"></div>
            <div class="k-day" data-d="Çar" style="--h:36px"></div>
          </div>
          <div class="k-steps">
            <div class="k-step is-done"><span class="k-mark is-sm is-done"><i class="k-stone"></i></span><span class="k-step-t">Kaynakları topla</span></div>
            <div class="k-step is-now"><span class="k-mark is-sm"><i class="k-stone"></i></span><span class="k-step-t">Literatür özeti</span><small>bugün</small></div>
            <div class="k-step"><span class="k-mark is-sm"><i class="k-stone"></i></span><span class="k-step-t">Taslağı yaz</span></div>
          </div>
        </div>
      </div>
      <div class="k-ask">Bugünkü payı ne yapalım?</div>
      <div class="k-menu" style="--c:var(--k-slate)">
        <button class="k-opt"></button><button class="k-opt"></button><button class="k-opt"></button>
        <i class="k-seam" style="top:56px"></i><i class="k-seam" style="top:113px"></i>
      </div>
      <div class="k-alt">ya da söyle</div>`;
    root.appendChild(soru);
    const pop = q('.k-pop', soru), popIn = q('.k-pop-in', soru), ask = q('.k-ask', soru), menu = q('.k-menu', soru);
    const opts = qa('.k-opt', menu);

    /* bot */
    const bot = h('div', 'k-bot is-idle');
    bot.innerHTML = `<i class="k-bot-glow"></i><i class="k-bot-shadow"></i><div class="k-bot-lean"><div class="k-bot-stone"><div class="k-eyes"><i class="k-eye l"></i><i class="k-eye r"></i></div></div></div>`;
    root.appendChild(bot);
    const stone = q('.k-bot-stone', bot), shadow = q('.k-bot-shadow', bot), lean = q('.k-bot-lean', bot);
    let botPos = BOT.ev.slice();
    bot.style.transform = `translate(${botPos[0]}px,${botPos[1]}px)`;
    const botState = s => { bot.className = 'k-bot is-' + s.split(' ').join(' is-'); };
    const thump = (d = 2.4) => { anim(lean, BUMP(d), {duration: 300}); anim(shadow, [{transform: 'scale(1)'}, {transform: 'scale(1.12,.85)', offset: .4}, {transform: 'scale(1)'}], {duration: 300}); };
    function botTo([x, y]) {
      const [x0, y0] = botPos;
      botPos = [x, y];
      bot.style.transform = `translate(${x}px,${y}px)`;
      if (RM || (x0 === x && y0 === y)) return;
      const peak = Math.min(y0, y) - 26;
      const mx = x0 + (x - x0) * .55;
      /* a lifted stone: rises easing out, falls easing in — a real arc */
      anim(bot, [
        {transform: `translate(${x0}px,${y0}px)`, easing: 'cubic-bezier(.2,.6,.35,1)'},
        {transform: `translate(${mx}px,${peak}px)`, offset: .5, easing: 'cubic-bezier(.6,0,.85,.4)'},
        {transform: `translate(${x}px,${y}px)`},
      ], {duration: 640});
      anim(shadow, [{opacity: 1}, {opacity: .15, offset: .5}, {opacity: 1}], {duration: 640});
      const t = setTimeout(() => { timers.delete(t); thump(2.6); }, 620); timers.add(t);
    }
    bot.addEventListener('click', () => {
      if (root.dataset.scene !== 'ev') return;
      /* a small acknowledgement: lifts a hair, looks at you, sits back down */
      anim(lean, [{transform: 'translateY(0)', easing: 'cubic-bezier(.2,.6,.35,1)'}, {transform: 'translateY(-7px)', offset: .4, easing: 'cubic-bezier(.6,0,.9,.4)'}, {transform: 'translateY(1.5px)', offset: .8}, {transform: 'translateY(0)'}], {duration: 420});
    });

    /* lamp */
    const lampTo = ([x, y]) => { lamp.style.transform = `translate(${x}px,${y}px)`; };

    /* ---- home interactions ---- */
    const say = q('.k-say', ev);
    function recount() {
      const left = qa('[data-today]:not(.is-done)', ev).length;
      const txt = left ? `Bugün ${NUM[left]} şey sende.` : 'Bugün sende bir şey kalmadı.';
      if (say.textContent !== txt) { say.textContent = txt; anim(say, LAND(-6), {duration: 340}); }
      const evLeft = qa('.k-row:not(.is-done)', ev).length;
      q('.k-count', ev).textContent = evLeft ? `· ${evLeft}` : '· tamam';
    }
    function toggleDone(item) {
      const st = q('.k-stone', item);
      const done = !item.classList.contains('is-done');
      if (done) {
        item.classList.add('is-done');
        /* the stone drops into the well; the thing takes its weight and sits lower */
        anim(st, LAND(-20, {a: {transform: 'translateY(-20px) scale(.9)'}}), {duration: 340});
        anim(item, [{transform: 'translateY(0)'}, {transform: 'translateY(0)', offset: .5, easing: 'cubic-bezier(.3,0,.5,1)'}, {transform: 'translateY(2.4px)', offset: .7, easing: 'cubic-bezier(.3,0,.3,1)'}, {transform: 'translateY(0)'}], {duration: 480});
      } else {
        /* lifted back out by a hand */
        anim(st, [{transform: 'translateY(0)', opacity: 1}, {transform: 'translateY(-12px)', opacity: 0}], {duration: 220, easing: 'cubic-bezier(.2,.6,.35,1)'})
          .finished.then(() => item.classList.remove('is-done')).catch(() => {});
        item.classList.remove('is-done'); st.style.opacity = '';
      }
      recount();
    }
    qa('.k-mark', ev).forEach(m => m.addEventListener('click', e => { e.stopPropagation(); toggleDone(m.closest('.k-card,.k-row')); }));
    const stack = q('.k-stack', ev), stackHead = q('.k-stack-head', ev);
    stackHead.addEventListener('click', () => {
      const open = stack.classList.toggle('is-open');
      if (open) anim(stackHead, BUMP(1.5), {duration: 260});
    });

    /* ---- stage script ---- */
    function buildLyric() {
      lyric.innerHTML = ''; heldRow.innerHTML = '';
      SCRIPT.forEach(sent => {
        const p = h('p', 'k-line');
        sent.forEach((part, i) => {
          const sp = i < sent.length - 1 ? ' ' : '';
          if (typeof part === 'string') { p.appendChild(h('span', 'k-w', part)); }
          else {
            const c = h('span', 'k-catch'); c.style.setProperty('--c', `var(--k-${part.c})`);
            part.w.forEach((w, j) => { c.appendChild(h('span', 'k-w', w)); if (j < part.w.length - 1) c.appendChild(document.createTextNode(' ')); });
            p.appendChild(c);
          }
          if (sp) p.appendChild(document.createTextNode(sp));
        });
        lyric.appendChild(p);
      });
      const r = h('p', 'k-reply');
      'Tamam, üçü de bende.'.split(' ').forEach((w, i, a) => { r.appendChild(h('span', 'k-w', w)); if (i < a.length - 1) r.appendChild(document.createTextNode(' ')); });
      lyric.appendChild(r);
      CHIPS.forEach(([c, t, s]) => {
        const ch = h('span', 'k-chip', `<i></i>${t}${s ? ` <small>${s}</small>` : ''}`);
        ch.style.setProperty('--c', `var(--k-${c})`); heldRow.appendChild(ch);
      });
    }
    function stageStill() {
      /* reduced motion / still frame: the finished state */
      buildLyric();
      qa('.k-w', lyric).forEach(w => w.classList.add('on'));
      qa('.k-catch', lyric).forEach(c => c.classList.add('on'));
      qa('.k-line', lyric).forEach((l, i) => l.classList.add(['is-past', 'is-past', 'is-old'][i]));
      qa('.k-chip', heldRow).forEach(c => { c.style.opacity = 1; });
      botState('settle');
    }
    async function runStage() {
      const my = ++token;
      const alive = () => my === token && root.dataset.scene === 'sahne' && visible;
      if (RM) { stageStill(); return; }
      buildLyric();
      botState('listen');
      await wait(700); if (!alive()) return;
      const lines = qa('.k-line', lyric);
      for (let li = 0; li < lines.length; li++) {
        lines.forEach((l, k) => { l.classList.toggle('is-old', k === li - 1); l.classList.toggle('is-older', k < li - 1); });
        const words = qa('.k-w', lines[li]);
        for (const w of words) {
          w.classList.add('on');
          anim(w, LAND(-9), {duration: 320});
          if (Math.random() < .5) anim(lean, BUMP(1.6), {duration: 240}); /* small nod */
          const c = w.parentElement.classList.contains('k-catch') ? w.parentElement : null;
          if (c && w === c.lastElementChild) { await wait(120); c.classList.add('on'); }
          await wait(/[,.]$/.test(w.textContent) ? 420 : 210 + Math.random() * 80);
          if (!alive()) return;
        }
        await wait(380); if (!alive()) return;
      }
      /* thinking: calm, the three caught things warm up one by one */
      botState('think');
      lines.forEach((l, k) => { l.classList.toggle('is-old', k === 2); l.classList.toggle('is-older', k < 2); });
      const catches = qa('.k-catch', lyric);
      for (const c of catches) { c.classList.add('glow'); await wait(500); c.classList.remove('glow'); if (!alive()) return; }
      /* speak, and the things come down onto the shelf */
      botState('speak');
      lines.forEach(l => { l.classList.remove('is-old', 'is-older'); l.classList.add('is-past'); });
      const rw = qa('.k-reply .k-w', lyric);
      const chips = qa('.k-chip', heldRow);
      for (let i = 0; i < rw.length; i++) {
        rw[i].classList.add('on'); anim(rw[i], LAND(-7), {duration: 300});
        anim(lean, [{transform: 'translateY(0)', easing: 'cubic-bezier(.2,.6,.35,1)'}, {transform: 'translateY(-4px)', offset: .45, easing: 'cubic-bezier(.6,0,.9,.4)'}, {transform: 'translateY(0)'}], {duration: 260});
        if (chips[i]) { chips[i].style.opacity = 1; anim(chips[i], LAND(-120, {a: {transform: 'translateY(-120px)'}}), {duration: 520}); }
        await wait(240); if (!alive()) return;
      }
      await wait(420); if (!alive()) return;
      botState('settle'); thump(3);
      await wait(4200); if (!alive()) return;
      /* the scene sinks quietly and starts over */
      const out = anim(lyric, [{opacity: 1, transform: 'translateY(0)'}, {opacity: 0, transform: 'translateY(8px)'}], {duration: 700, easing: 'cubic-bezier(.32,0,.18,1)', fill: 'forwards'});
      const out2 = anim(heldRow, [{opacity: 1}, {opacity: 0}], {duration: 700, fill: 'forwards'});
      await wait(800); out.cancel(); out2.cancel(); if (!alive()) return;
      runStage();
    }
    sahne.addEventListener('click', () => { if (root.dataset.scene === 'sahne') runStage(); });

    /* ---- question ---- */
    let step = 'a', busy = false;
    const POP = {left: 16, top: 136, width: 358, height: 300};
    function fillMenu(key, drop) {
      step = key;
      MENU[key].forEach((o, i) => {
        const b = opts[i];
        b.className = 'k-opt';
        b.innerHTML = `<span class="k-opt-l">${o.t}</span><span class="k-mark"><i class="k-stone"></i></span>`;
        if (drop) anim(q('.k-opt-l', b), LAND(-10), {duration: 320, delay: i * 55, fill: 'backwards'});
      });
    }
    async function choose(i) {
      if (busy) return;
      const o = MENU[step][i], b = opts[i];
      busy = true;
      const my = token;
      b.classList.add('is-press');
      anim(b, [{transform: 'translateY(0)'}, {transform: 'translateY(1.5px)'}], {duration: 120, easing: 'cubic-bezier(.3,0,.3,1)', fill: 'forwards'});
      await wait(150);
      if (o.next) {
        /* the labels drop away under their own weight; new ones are set down */
        opts.forEach((x, k) => anim(q('.k-opt-l', x), [{transform: 'translateY(0)', opacity: 1}, {transform: 'translateY(10px)', opacity: 0}], {duration: 170, delay: k * 30, easing: 'cubic-bezier(.55,0,.9,.4)', fill: 'forwards'}));
        b.getAnimations().forEach(a => a.cancel());
        await wait(230);
        fillMenu(o.next, true);
        anim(lean, BUMP(1.5), {duration: 240});
        busy = false; return;
      }
      /* confirmation: a stone is set on the chosen part, the whole bubble settles once */
      opts.forEach((x, k) => { if (k !== i) x.classList.add('is-quiet'); });
      const st = q('.k-stone', b); q('.k-mark', b).classList.add('is-done');
      anim(st, LAND(-18), {duration: 340});
      await wait(190);
      anim(menu, BUMP(3), {duration: 360});
      botState('settle lookl'); thump(3);
      if (o.done) {
        const d = q('.k-day.is-today', soru), s = qa('.k-step', soru)[1];
        d.classList.add('is-done'); anim(d, BUMP(2), {duration: 320});
        s.classList.add('is-done'); q('.k-mark', s).classList.add('is-done'); anim(q('.k-stone', s), LAND(-14), {duration: 320});
      }
      ask.textContent = o.end; ask.classList.add('is-voice');
      anim(ask, LAND(-8), {duration: 340});
      await wait(2200);
      if (my !== token || root.dataset.scene !== 'soru') { busy = false; return; }
      resetQuestion(true);
      busy = false;
    }
    function resetQuestion(drop) {
      ask.textContent = 'Bugünkü payı ne yapalım?'; ask.classList.remove('is-voice');
      if (drop) anim(ask, LAND(-8), {duration: 340});
      opts.forEach(b => b.getAnimations().forEach(a => a.cancel()));
      q('.k-day.is-today', soru).classList.remove('is-done');
      const s = qa('.k-step', soru)[1]; s.classList.remove('is-done'); q('.k-mark', s).classList.remove('is-done');
      fillMenu('a', drop);
      botState('idle lookl');
    }
    opts.forEach((b, i) => b.addEventListener('click', e => { e.stopPropagation(); choose(i); }));

    const litCard = q('[data-k="lit"]', ev);
    function rectIn(el) { let x = 0, y = 0, e = el; while (e && e !== root) { x += e.offsetLeft; y += e.offsetTop; e = e.offsetParent; } return {left: x, top: y, width: el.offsetWidth, height: el.offsetHeight}; }
    const box = r => ({left: r.left + 'px', top: r.top + 'px', width: r.width + 'px', height: r.height + 'px'});
    function openPop() {
      const from = rectIn(litCard);
      litCard.classList.add('is-lifted');
      resetQuestion(false);
      if (RM) return;
      /* picked up off the shelf, carried up into the lamp */
      anim(pop, [Object.assign(box(from), {borderRadius: '18px', boxShadow: '0 1px 1px rgba(0,0,0,.5)'}), Object.assign(box(POP), {borderRadius: '22px'})], {duration: 460, easing: 'cubic-bezier(.32,0,.18,1)'});
      anim(popIn, [{opacity: 0, transform: 'translateY(-6px)'}, {opacity: 0, transform: 'translateY(-6px)', offset: .5}, {opacity: 1, transform: 'translateY(0)'}], {duration: 620, easing: 'cubic-bezier(.32,0,.18,1)'});
      anim(menu, LAND(-14), {duration: 360, delay: 300, fill: 'backwards'});
      anim(ask, LAND(-8), {duration: 340, delay: 380, fill: 'backwards'});
      anim(q('.k-alt', soru), [{opacity: 0}, {opacity: 1}], {duration: 400, delay: 520, fill: 'backwards'});
      opts.forEach((b, i) => anim(q('.k-opt-l', b), LAND(-8), {duration: 300, delay: 420 + i * 55, fill: 'backwards'}));
    }
    function closePop() {
      const to = rectIn(litCard);
      if (!RM && soru.style.visibility !== 'hidden') {
        anim(pop, [box(POP), Object.assign(box(to), {borderRadius: '18px'})], {duration: 380, easing: 'cubic-bezier(.55,0,.9,.4)'});
        anim(popIn, [{opacity: 1}, {opacity: 0, offset: .4}, {opacity: 0}], {duration: 380});
        [menu, ask, q('.k-alt', soru)].forEach(e => anim(e, [{opacity: 1}, {opacity: 0}], {duration: 200, fill: 'forwards'}).finished.then(a => a && a.cancel && a.cancel()).catch(() => {}));
        const t = setTimeout(() => { timers.delete(t); litCard.classList.remove('is-lifted'); anim(litCard, BUMP(2), {duration: 300}); [menu, ask, q('.k-alt', soru)].forEach(e => e.getAnimations().forEach(a => a.cancel())); }, 380);
        timers.add(t);
      } else litCard.classList.remove('is-lifted');
    }

    /* ---- scenes ---- */
    let scene = 'ev';
    function setScene(name) {
      if (!BOT[name]) return;
      const prev = scene; scene = name;
      token++;
      timers.forEach(t => clearTimeout(t)); timers.clear();
      busy = false;
      root.dataset.scene = name;
      lampTo(LAMP[name]);
      if (prev === 'soru' && name !== 'soru') closePop();
      if (name === 'soru' && prev !== 'soru') openPop();
      botTo(BOT[name]);
      if (name === 'ev') { botState('idle'); stack.classList.remove('is-open'); }
      if (name === 'soru') botState('idle lookl');
      if (name === 'sahne') { botState('listen'); lyric.innerHTML = ''; heldRow.innerHTML = ''; if (RM) stageStill(); else { const t = setTimeout(() => { timers.delete(t); runStage(); }, 500); timers.add(t); } }
    }
    lampTo(LAMP.ev);

    /* ---- pause when off-screen ---- */
    let visible = true;
    const io = new IntersectionObserver(es => {
      es.forEach(e => {
        const was = visible; visible = e.isIntersecting;
        root.classList.toggle('is-off', !visible);
        if (!visible) { token++; }
        else if (!was && scene === 'sahne') runStage();
      });
    });
    io.observe(root);

    return {
      setScene,
      destroy() { token++; timers.forEach(t => clearTimeout(t)); timers.clear(); io.disconnect(); root.getAnimations && root.getAnimations({subtree: true}).forEach(a => a.cancel()); root.innerHTML = ''; root.classList.remove('is-off'); delete root.dataset.scene; },
    };
  }
})();
