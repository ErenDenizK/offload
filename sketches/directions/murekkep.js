/* Mürekkep — ink on dark paper. One direction of the Offload visual language study.
   Feeling: the head is full; you speak; it is written down for you in a calm hand,
   the ink spreads, then dries and stays. Writing itself is the interface.
   Intended iOS faces: New York (display + text, optical sizes), SF Pro Text for small meta. */
(function(){
  const enc = s => `url("data:image/svg+xml,${encodeURIComponent(s)}")`;
  // Paper tooth: sparse warm specks and short fibres. Static, rasterised once.
  const GRAIN = enc(`<svg xmlns='http://www.w3.org/2000/svg' width='200' height='200'><filter id='n' x='0' y='0' width='100%' height='100%'><feTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='2' seed='7' stitchTiles='stitch'/><feColorMatrix values='0 0 0 0 .97 0 0 0 0 .92 0 0 0 0 .83 0 0 0 .9 -.38'/></filter><rect width='200' height='200' filter='url(#n)'/></svg>`);

  const css = `
.d-murekkep{
  /* — palette: dark paper, bone ink, one indigo ink (the bot's hand: what it caught, holds, plans) — */
  --mk-paper:#17140f; --mk-paper-hi:#1d1a14; --mk-paper-lo:#100e0b; --mk-sheet:#211d17;
  --mk-ink:#efe7d7; --mk-ink-2:#b4ab9b; --mk-ink-3:#8d8679; --mk-ink-dry:#857e72;
  --mk-indigo:#97a2ff; --mk-indigo-deep:#4c56c4; --mk-indigo-wash:rgba(112,124,245,.22);
  --mk-sepia:#cca37b; --mk-moss:#a3b68f; --mk-saffron:#d7b363; --mk-plum:#bf9fc3; --mk-slate:#96adc0;
  /* — type: one serif voice, a small sans for numbers — */
  --mk-serif:"New York",ui-serif,"Iowan Old Style","Charter",Georgia,"Liberation Serif","DejaVu Serif",serif;
  --mk-sans:"SF Pro Text",ui-sans-serif,-apple-system,system-ui,"Helvetica Neue","Liberation Sans",sans-serif;
  /* — motion: written, spread, dried. Nothing bounces; drying is always slower than writing — */
  --mk-write:cubic-bezier(.55,.05,.25,1);   /* a pen: gathers, moves, lifts */
  --mk-spread:cubic-bezier(.15,.75,.2,1);   /* capillary: fast first, then crawls */
  --mk-dry:cubic-bezier(.3,0,.2,1);
  --mk-t-write:460ms; --mk-t-spread:640ms; --mk-t-dry:1600ms; --mk-t-lift:240ms;
  position:relative; overflow:hidden; background:var(--mk-paper); color:var(--mk-ink);
  font-family:var(--mk-serif); -webkit-font-smoothing:antialiased; user-select:none;
  -webkit-tap-highlight-color:transparent; isolation:isolate;
}
.d-murekkep *{box-sizing:border-box}
.d-murekkep button{font:inherit;color:inherit;background:none;border:0;padding:0;margin:0;cursor:pointer}
/* ---------- the place: paper under daylight, a living ink cloud in the empty top ---------- */
.d-murekkep .mk-paper{position:absolute;inset:0;z-index:0;
  background:
    radial-gradient(120% 70% at 18% -8%, rgba(255,236,205,.075), transparent 60%),
    radial-gradient(90% 60% at 100% 100%, rgba(0,0,0,.35), transparent 70%),
    linear-gradient(180deg,var(--mk-paper-hi),var(--mk-paper) 45%,var(--mk-paper-lo));}
.d-murekkep .mk-cloud{position:absolute;left:0;top:0;width:100%;height:62%;z-index:1;pointer-events:none;
  transition:opacity 1.4s var(--mk-dry), filter 1.4s var(--mk-dry);}
.d-murekkep .mk-tooth{position:absolute;inset:0;z-index:2;pointer-events:none;
  background-image:${GRAIN};background-size:200px 200px;opacity:.9;
  -webkit-mask-image:radial-gradient(140% 90% at 15% 0%,#000 0%,rgba(0,0,0,.55) 55%,rgba(0,0,0,.35));
          mask-image:radial-gradient(140% 90% at 15% 0%,#000 0%,rgba(0,0,0,.55) 55%,rgba(0,0,0,.35));}
.d-murekkep .mk-trail{position:absolute;inset:0;z-index:6;pointer-events:none}
/* ---------- writing primitives ---------- */
.d-murekkep .w{-webkit-mask-image:linear-gradient(90deg,#000 47%,transparent 53%);mask-image:linear-gradient(90deg,#000 47%,transparent 53%);
  -webkit-mask-size:240% 100%;mask-size:240% 100%;-webkit-mask-position:0 0;mask-position:0 0;-webkit-mask-repeat:no-repeat;mask-repeat:no-repeat}
.d-murekkep .mk-writing .w{animation:murekkep-write var(--mk-t-write) var(--mk-write) both, murekkep-wet var(--mk-t-dry) var(--mk-dry) both;
  animation-delay:calc(var(--i,0) * 70ms + 120ms), calc(var(--i,0) * 70ms + 120ms)}
@keyframes murekkep-write{from{-webkit-mask-position:100% 0;mask-position:100% 0}to{-webkit-mask-position:0 0;mask-position:0 0}}
@keyframes murekkep-wet{from{text-shadow:0 0 7px rgba(239,231,215,.45),0 0 1px rgba(239,231,215,.6)}to{text-shadow:0 0 0 rgba(239,231,215,0)}}
@keyframes murekkep-unwrite{from{-webkit-mask-position:0 0;mask-position:0 0;opacity:1}to{-webkit-mask-position:100% 0;mask-position:100% 0;opacity:.6}}
/* ---------- home ---------- */
.d-murekkep .mk-home{position:absolute;inset:0;z-index:3;padding:0 28px;transition:filter .7s var(--mk-dry),opacity .6s var(--mk-dry),transform .9s var(--mk-spread)}
.d-murekkep .mk-head{padding-top:268px}
.d-murekkep .mk-date{font:500 12px/16px var(--mk-sans);letter-spacing:.12em;text-transform:uppercase;color:var(--mk-ink-3)}
.d-murekkep .mk-h1{margin-top:8px;font-size:32px;line-height:40px;letter-spacing:-.01em;color:var(--mk-ink);font-weight:400}
.d-murekkep .mk-h2{font-size:18px;line-height:24px;color:var(--mk-ink-2);font-style:italic}
.d-murekkep .mk-held{color:var(--mk-indigo);font-style:italic;position:relative}
.d-murekkep .mk-day{margin-top:16px;display:flex;align-items:baseline;gap:8px;font-size:15px;line-height:20px;color:var(--mk-ink-2)}
.d-murekkep .mk-day b{font:500 12px/16px var(--mk-sans);letter-spacing:.04em;color:var(--mk-ink-3);font-variant-numeric:tabular-nums}
.d-murekkep .mk-day i{font-style:normal;color:var(--mk-ink-3);opacity:.7}
.d-murekkep .mk-rule{display:block;height:8px;margin:20px 0 4px -2px;width:64px;color:var(--mk-ink-3)}
.d-murekkep .mk-rule path{stroke:currentColor;stroke-width:1.1;fill:none;stroke-linecap:round;stroke-dasharray:1;stroke-dashoffset:0;opacity:.7}
.d-murekkep .mk-writing .mk-rule path{animation:murekkep-stroke 700ms var(--mk-write) both;animation-delay:420ms}
@keyframes murekkep-stroke{from{stroke-dashoffset:1}to{stroke-dashoffset:0}}
.d-murekkep .mk-flow{position:relative}
.d-murekkep .mk-row{position:relative;display:grid;grid-template-columns:32px 1fr;column-gap:8px;padding:12px 0}
.d-murekkep .mk-mark{position:relative;width:44px;height:44px;margin:-10px 0 0 -12px;display:block}
.d-murekkep .mk-mark svg{position:absolute;left:10px;top:10px;width:24px;height:24px;overflow:visible}
.d-murekkep .mk-ring{fill:none;stroke:var(--tag);stroke-width:1.5;stroke-linecap:round;stroke-dasharray:1;stroke-dashoffset:0;transition:opacity .9s var(--mk-dry)}
.d-murekkep .mk-writing .mk-ring{animation:murekkep-stroke 620ms var(--mk-write) both;animation-delay:calc(var(--i,0) * 70ms + 60ms)}
.d-murekkep .mk-fill{fill:var(--tag);transform-origin:12px 12px;transform:scale(0);opacity:.95}
.d-murekkep .mk-bloom{fill:none;stroke:var(--tag);stroke-width:1;transform-origin:12px 12px;opacity:0}
.d-murekkep .mk-done .mk-fill{animation:murekkep-drop var(--mk-t-spread) var(--mk-spread) both}
.d-murekkep .mk-done .mk-bloom{animation:murekkep-bloom 1800ms var(--mk-spread) both}
.d-murekkep .mk-done .mk-ring{opacity:.0}
@keyframes murekkep-drop{0%{transform:scale(0);opacity:1}55%{transform:scale(1.12);opacity:1}100%{transform:scale(1);opacity:.72}}
@keyframes murekkep-bloom{0%{transform:scale(.6);opacity:.0;stroke-width:3}20%{opacity:.55}100%{transform:scale(1.55);opacity:0;stroke-width:.6}}
.d-murekkep .mk-undo .mk-fill{animation:murekkep-lift var(--mk-t-lift) ease-in both}
@keyframes murekkep-lift{from{transform:scale(1);opacity:.72}to{transform:scale(.2);opacity:0}}
.d-murekkep .mk-title{position:relative;display:inline-block;font-size:20px;line-height:24px;color:var(--mk-ink);transition:color var(--mk-t-dry) var(--mk-dry)}
.d-murekkep .mk-strike{position:absolute;left:-3px;top:50%;width:calc(100% + 6px);height:8px;margin-top:-3px;overflow:visible;pointer-events:none}
.d-murekkep .mk-strike path{fill:none;stroke:var(--mk-ink-2);stroke-width:1.6;stroke-linecap:round;stroke-dasharray:1;stroke-dashoffset:1;transition:stroke-dashoffset var(--mk-t-lift) ease-in}
.d-murekkep .mk-done .mk-strike path{stroke-dashoffset:0;transition:stroke-dashoffset 520ms var(--mk-write) 180ms}
.d-murekkep .mk-done .mk-title{color:var(--mk-ink-dry)}
.d-murekkep .mk-done .mk-meta,.d-murekkep .mk-done .mk-steps{opacity:.55}
.d-murekkep .mk-meta{margin-top:4px;font:500 12px/16px var(--mk-sans);letter-spacing:.03em;color:var(--mk-ink-3);font-variant-numeric:tabular-nums;transition:opacity 1.2s var(--mk-dry)}
.d-murekkep .mk-meta em{font-style:normal;color:var(--mk-ink-2)}
.d-murekkep .mk-steps{margin-top:8px;transition:opacity 1.2s var(--mk-dry)}
.d-murekkep .mk-step{display:flex;align-items:center;gap:8px;font-size:15px;line-height:24px;color:var(--mk-ink-2);font-style:italic}
.d-murekkep .mk-step::before{content:"";width:10px;height:1px;background:var(--mk-ink-3);opacity:.8}
.d-murekkep .mk-work .mk-title{font-size:22px;line-height:28px}
.d-murekkep .mk-work .mk-mark svg{top:12px}
.d-murekkep .mk-share{margin-top:8px;display:flex;align-items:center;gap:8px}
.d-murekkep .mk-share svg{width:96px;height:6px;overflow:visible}
.d-murekkep .mk-share path{fill:none;stroke-linecap:round;stroke-width:2}
.d-murekkep .mk-share .a{stroke:rgba(239,231,215,.18)}
.d-murekkep .mk-share .b{stroke:var(--mk-indigo);stroke-dasharray:1;stroke-dashoffset:0}
.d-murekkep .mk-writing .mk-share .b{animation:murekkep-stroke 900ms var(--mk-write) both;animation-delay:640ms}
/* stack: three things written over each other; tap and they separate into lines */
.d-murekkep .mk-stackhead{display:flex;align-items:baseline;gap:8px;cursor:pointer;text-align:left}
.d-murekkep .mk-stackhead .mk-count{font:500 12px/16px var(--mk-sans);color:var(--mk-ink-3);letter-spacing:.04em}
.d-murekkep .mk-chev{width:10px;height:8px;align-self:center;transition:transform .5s var(--mk-spread)}
.d-murekkep .mk-chev path{fill:none;stroke:var(--mk-ink-3);stroke-width:1.3;stroke-linecap:round;stroke-linejoin:round}
.d-murekkep .mk-open .mk-chev{transform:rotate(180deg)}
.d-murekkep .mk-glyph{position:relative;width:24px;height:24px;margin:0 0 0 -2px}
.d-murekkep .mk-glyph i{position:absolute;left:0;top:0;width:24px;height:24px;border-radius:50%;border:1.5px solid var(--tag);opacity:.9;transition:transform .55s var(--mk-spread),opacity .55s}
.d-murekkep .mk-glyph i:nth-child(2){transform:translate(3px,-2px);opacity:.42}
.d-murekkep .mk-glyph i:nth-child(3){transform:translate(6px,-4px);opacity:.2}
.d-murekkep .mk-open .mk-glyph i:nth-child(2),.d-murekkep .mk-open .mk-glyph i:nth-child(3){transform:translate(0,0);opacity:0}
.d-murekkep .mk-subs{position:relative;height:22px;margin-top:2px;transition:height .62s var(--mk-spread)}
.d-murekkep .mk-open .mk-subs{height:108px}
.d-murekkep .mk-sub{position:absolute;left:-40px;right:0;top:0;display:grid;grid-template-columns:32px 1fr;column-gap:8px;padding-top:6px;
  transition:transform .62s var(--mk-spread),opacity .5s var(--mk-dry),filter .5s;transition-delay:calc(var(--k) * 60ms)}
.d-murekkep .mk-sub .mk-title{font-size:17px;line-height:24px;color:var(--mk-ink-2)}
.d-murekkep .mk-sub .mk-mark{opacity:0;transition:opacity .4s}
.d-murekkep .mk-sub .mk-mark svg{width:20px;height:20px;left:12px;top:12px}
.d-murekkep .mk-stack:not(.mk-open) .mk-sub{opacity:0;transform:translate(0,-8px);pointer-events:none;transition-delay:0ms}
.d-murekkep .mk-stack:not(.mk-open) .mk-sub .mk-title{-webkit-mask-position:100% 0;mask-position:100% 0}
.d-murekkep .mk-sub .mk-title{-webkit-mask-image:linear-gradient(90deg,#000 47%,transparent 53%);mask-image:linear-gradient(90deg,#000 47%,transparent 53%);-webkit-mask-size:240% 100%;mask-size:240% 100%;-webkit-mask-position:0 0;mask-position:0 0;
  transition:-webkit-mask-position .5s var(--mk-write),mask-position .5s var(--mk-write),color var(--mk-t-dry) var(--mk-dry);transition-delay:calc(var(--k) * 90ms + 120ms)}
.d-murekkep .mk-ghosts{position:absolute;left:0;top:6px;display:flex;flex-direction:column;gap:4px;transition:opacity .35s var(--mk-dry),transform .5s var(--mk-spread)}
.d-murekkep .mk-ghosts i{display:block;height:1.5px;border-radius:2px;background:var(--mk-ink-2)}
.d-murekkep .mk-open .mk-ghosts{opacity:0;transform:translateY(12px)}
.d-murekkep .mk-open .mk-sub{transform:translate(0,calc(var(--k) * 34px))}
.d-murekkep .mk-open .mk-sub .mk-mark{opacity:1;transition-delay:calc(var(--k) * 60ms + 200ms)}
.d-murekkep .mk-small .mk-title{font-size:18px;line-height:24px}
.d-murekkep .mk-small .mk-mark svg{width:20px;height:20px;left:12px;top:12px}
.d-murekkep .mk-row.mk-lifted{opacity:0;transition:opacity .2s}
/* ---------- bot ---------- */
.d-murekkep .mk-bot{position:absolute;left:0;top:0;width:112px;height:112px;z-index:9;cursor:pointer;will-change:transform}
.d-murekkep .mk-bot canvas{width:112px;height:112px;display:block}
.d-murekkep .mk-drop{position:absolute;width:var(--s);height:var(--s);margin:calc(var(--s) / -2) 0 0 calc(var(--s) / -2);border-radius:50%;
  border:1px solid rgba(98,110,228,.55);animation:murekkep-dropdry var(--life,2800ms) var(--mk-dry) forwards}
.d-murekkep .mk-drop::before{content:"";position:absolute;inset:0;border-radius:50%;background:radial-gradient(circle at 40% 35%,#8f9bff,#5560d0);animation:murekkep-dropfill calc(var(--life,2800ms) * .55) var(--mk-dry) forwards}
@keyframes murekkep-dropdry{0%{transform:scale(.3);opacity:1}10%{transform:scale(1)}100%{transform:scale(1.12);opacity:0}}
@keyframes murekkep-dropfill{0%{opacity:.95}100%{opacity:.04}}
.d-murekkep .mk-contact{position:absolute;width:64px;height:16px;margin:-8px 0 0 -32px;border-radius:50%;border:1px solid rgba(120,132,245,.5);
  background:radial-gradient(closest-side,rgba(90,100,220,.22),transparent);animation:murekkep-contact 1900ms var(--mk-spread) forwards}
@keyframes murekkep-contact{0%{transform:scale(.4);opacity:0}15%{opacity:1}100%{transform:scale(1.5);opacity:0}}
/* ---------- stage ---------- */
.d-murekkep .mk-stage{position:absolute;inset:0;z-index:4;padding:0 28px 0 96px;opacity:0;pointer-events:none;transition:opacity .6s var(--mk-dry)}
.d-murekkep.mk-s-sahne .mk-stage{opacity:1;pointer-events:auto}
.d-murekkep .mk-lyric{padding-top:152px}
.d-murekkep .mk-line{margin:0 0 20px;font-size:30px;line-height:38px;letter-spacing:-.005em;color:var(--mk-ink);
  transition:font-size .9s var(--mk-spread),line-height .9s var(--mk-spread),color 1.4s var(--mk-dry),margin .9s var(--mk-spread),opacity 1.4s var(--mk-dry)}
.d-murekkep .mk-line.old{font-size:22px;line-height:28px;color:rgba(239,231,215,.42);margin-bottom:16px}
.d-murekkep .mk-line.older{color:rgba(239,231,215,.26)}
.d-murekkep .mk-line.gone{opacity:0}
.d-murekkep .mk-word{display:inline-block;margin-right:.24em}
.d-murekkep .mk-word.in{animation:murekkep-write 300ms var(--mk-write) both, murekkep-wet 1400ms var(--mk-dry) both}
.d-murekkep .mk-word:not(.in){visibility:hidden}
.d-murekkep .mk-catch{background-image:linear-gradient(var(--mk-indigo),var(--mk-indigo)),linear-gradient(var(--mk-indigo-wash),var(--mk-indigo-wash));
  background-repeat:no-repeat;background-position:0 calc(100% - 2px),0 calc(100% - 0px);background-size:0% 2px,0% 9px;
  -webkit-box-decoration-break:slice;box-decoration-break:slice;padding-bottom:2px;transition:background-size 760ms var(--mk-write),color 1s}
.d-murekkep .mk-catch.on{background-size:100% 2px,100% 9px}
.d-murekkep .mk-catch .mk-word{margin-right:0}
.d-murekkep .mk-catch .mk-sp{display:inline-block;width:.24em}
.d-murekkep .mk-line.old .mk-catch{color:rgba(196,203,255,.62)}
.d-murekkep .mk-reply{margin-top:28px;font-size:24px;line-height:32px;color:var(--mk-indigo);font-style:italic;min-height:32px}
.d-murekkep .mk-stagecap{position:absolute;left:96px;bottom:40px;font:500 12px/16px var(--mk-sans);letter-spacing:.12em;text-transform:uppercase;color:var(--mk-ink-3);transition:opacity .6s}
/* ---------- question / pop ---------- */
.d-murekkep.mk-s-soru .mk-home{filter:blur(7px) brightness(.42) saturate(.6);transform:scale(.985)}
.d-murekkep.mk-s-soru .mk-cloud{opacity:.55}
.d-murekkep.mk-s-sahne .mk-home{opacity:0;filter:blur(3px)}
.d-murekkep .mk-veil{position:absolute;inset:0;z-index:4;background:radial-gradient(80% 60% at 50% 45%,rgba(16,14,11,.1),rgba(16,14,11,.55));opacity:0;pointer-events:none;transition:opacity .7s var(--mk-dry)}
.d-murekkep.mk-s-soru .mk-veil{opacity:1;pointer-events:auto}
.d-murekkep .mk-sheet{position:absolute;left:16px;right:16px;top:152px;z-index:5;padding:28px 24px 24px;border-radius:4px;
  background:linear-gradient(180deg,#25211a,#1e1b15);transform-origin:0 0;opacity:0;pointer-events:none;
  box-shadow:0 1px 0 rgba(255,240,215,.06) inset,0 30px 60px -20px rgba(0,0,0,.7),0 0 0 1px rgba(0,0,0,.35)}
.d-murekkep .mk-sheet::before{content:"";position:absolute;inset:0;border-radius:4px;background-image:${GRAIN};background-size:200px;opacity:.7;pointer-events:none}
.d-murekkep .mk-sheet.on{opacity:1;pointer-events:auto}
.d-murekkep .mk-sheet .mk-ttl{font-size:28px;line-height:36px;letter-spacing:-.01em}
.d-murekkep .mk-sheet .mk-meta{margin-top:4px}
.d-murekkep .mk-days{margin-top:24px;display:flex;gap:4px;align-items:flex-end}
.d-murekkep .mk-dayc{display:flex;flex-direction:column;gap:8px}
.d-murekkep .mk-dayc svg{height:8px;overflow:visible;display:block}
.d-murekkep .mk-dayc path{fill:none;stroke:rgba(239,231,215,.22);stroke-width:3;stroke-linecap:round;stroke-dasharray:1;stroke-dashoffset:0;transition:stroke 1s var(--mk-dry),opacity .8s}
.d-murekkep .mk-dayc.today path{stroke:var(--mk-indigo)}
.d-murekkep .mk-dayc .p2{stroke:var(--mk-indigo-deep);stroke-width:3;stroke-dashoffset:1;transition:stroke-dashoffset 700ms var(--mk-write)}
.d-murekkep .mk-dayc span{font:500 11px/16px var(--mk-sans);letter-spacing:.06em;color:var(--mk-ink-3);font-variant-numeric:tabular-nums}
.d-murekkep .mk-dayc.today span{color:var(--mk-indigo)}
.d-murekkep .mk-writing .mk-dayc path.p1{animation:murekkep-stroke 520ms var(--mk-write) both;animation-delay:calc(var(--i) * 70ms + 160ms)}
.d-murekkep .mk-sheet .mk-steps{margin-top:24px}
.d-murekkep .mk-sheet .mk-step{font-size:17px;line-height:28px;font-style:normal;color:var(--mk-ink-2);position:relative}
.d-murekkep .mk-sheet .mk-step.done{color:var(--mk-ink-dry)}
.d-murekkep .mk-sheet .mk-step.now{color:var(--mk-ink)}
.d-murekkep .mk-sheet .mk-step.now::before{background:var(--mk-indigo);height:2px;opacity:1}
.d-murekkep .mk-sheet .mk-step .mk-strike{left:15px;width:auto;right:auto}
.d-murekkep .mk-sheet .mk-step.done .mk-strike path,.d-murekkep .mk-sheet .mk-step.struck .mk-strike path{stroke-dashoffset:0;transition:stroke-dashoffset 520ms var(--mk-write) 100ms}
.d-murekkep .mk-sheet .mk-step em{font:500 11px/16px var(--mk-sans);font-style:normal;letter-spacing:.08em;text-transform:uppercase;color:var(--mk-indigo);margin-left:8px}
.d-murekkep .mk-ask{position:absolute;left:96px;right:24px;top:500px;z-index:7;font-size:22px;line-height:28px;color:var(--mk-indigo);font-style:italic;opacity:0;pointer-events:none;transition:opacity .4s}
.d-murekkep.mk-s-soru .mk-ask{opacity:1}
.d-murekkep .mk-menu{position:absolute;left:16px;right:16px;top:556px;z-index:7;display:flex;gap:3px;opacity:0;pointer-events:none;transition:opacity .4s}
.d-murekkep.mk-s-soru .mk-menu{opacity:1;pointer-events:auto}
.d-murekkep .mk-opt{position:relative;flex:1 1 auto;height:56px;padding:0 12px;border-radius:5px;overflow:hidden;
  background:rgba(239,231,215,.075);box-shadow:inset 0 0 0 1px rgba(239,231,215,.07);font-size:17px;line-height:24px;color:var(--mk-ink);white-space:nowrap;
  transition:background .5s var(--mk-dry)}
.d-murekkep .mk-opt:first-child{border-radius:28px 5px 5px 28px;padding-left:20px}
.d-murekkep .mk-opt:last-child{border-radius:5px 28px 28px 5px;padding-right:20px}
.d-murekkep .mk-opt>span{position:relative;z-index:1;display:inline-block}
.d-murekkep .mk-opt.w{animation:none}
.d-murekkep .mk-menu.mk-writing .mk-opt>span{animation:murekkep-write 380ms var(--mk-write) both;animation-delay:calc(var(--i) * 90ms + 80ms)}
.d-murekkep .mk-menu.mk-leaving .mk-opt>span{animation:murekkep-unwrite 220ms ease-in both}
.d-murekkep .mk-soak{position:absolute;width:20px;height:20px;margin:-10px 0 0 -10px;border-radius:50%;
  background:radial-gradient(circle,rgba(130,142,255,.62) 0 52%,rgba(92,104,222,.55) 66%,rgba(92,104,222,0) 71%);transform:scale(0);animation:murekkep-soak 900ms var(--mk-spread) forwards}
@keyframes murekkep-soak{to{transform:scale(18)}}
.d-murekkep .mk-opt.chosen{color:#f6f2ff}
.d-murekkep .mk-orsay{position:absolute;left:0;right:0;top:632px;z-index:7;text-align:center;font-size:15px;line-height:20px;font-style:italic;color:var(--mk-ink-3);opacity:0;pointer-events:none;transition:opacity .6s .3s}
.d-murekkep.mk-s-soru .mk-orsay{opacity:1}
/* ---------- reduced motion & pause ---------- */
.d-murekkep.mk-paused *,.d-murekkep.mk-paused *::before{animation-play-state:paused!important}
.d-murekkep.mk-rm *,.d-murekkep.mk-rm *::before{animation-duration:1ms!important;animation-delay:0ms!important;transition-duration:1ms!important;transition-delay:0ms!important}
`;

  /* ---------------- small helpers ---------------- */
  const h = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; };
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const ease = t => t < .5 ? 4*t*t*t : 1 - Math.pow(-2*t + 2, 3)/2;
  // a hand-drawn ring that does not quite close
  const RING = 'M12.4 1.6C18.6 1.7 22.6 6.4 22.4 12.3C22.2 18.3 17.6 22.5 11.8 22.4C5.9 22.3 1.6 17.8 1.7 11.9C1.8 6.6 5.2 2.4 10.6 1.7';
  const FILL = 'M12 4.2C16.6 4 19.9 7.4 19.8 12.2C19.7 16.6 16.4 19.9 11.8 19.8C7.3 19.7 4.1 16.5 4.2 11.8C4.3 7.6 7.6 4.4 12 4.2Z';
  const ringSvg = () => `<svg viewBox="0 0 24 24"><path class="mk-bloom" d="${FILL}"/><path class="mk-fill" d="${FILL}"/><path class="mk-ring" pathLength="1" d="${RING}"/></svg>`;
  const strikeSvg = () => `<svg class="mk-strike" viewBox="0 0 100 8" preserveAspectRatio="none"><path pathLength="1" d="M1 4.6C20 3.6 45 4.8 62 4.1S88 3.4 99 3.9"/></svg>`;

  /* ---------------- value noise for the living ink cloud ---------------- */
  function makeNoise(seed){
    const p = new Uint8Array(512); const a = []; for (let i = 0; i < 256; i++) a[i] = i;
    let s = seed; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
    for (let i = 255; i > 0; i--){ const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
    for (let i = 0; i < 512; i++) p[i] = a[i & 255];
    const g = new Float32Array(256); for (let i = 0; i < 256; i++) g[i] = rnd();
    return (x, y) => {
      const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
      const X = xi & 255, Y = yi & 255;
      const u = xf*xf*(3-2*xf), v = yf*yf*(3-2*yf);
      const aa = g[p[p[X]+Y]], ba = g[p[p[X+1]+Y]], ab = g[p[p[X]+Y+1]], bb = g[p[p[X+1]+Y+1]];
      return aa + (ba-aa)*u + (ab-aa)*v + (aa-ba-ab+bb)*u*v;
    };
  }

  /* ---------------- the bot: an ink blot with two eyes ---------------- */
  const MODES = {
    idle:   {amp:.075, spd:.55, open:1,   gx:0,    gy:.1,  happy:0, swirl:0,  lean:0},
    listen: {amp:.09,  spd:.9,  open:1.18,gx:.75,  gy:.15, happy:0, swirl:0,  lean:.06},
    think:  {amp:.1,   spd:.35, open:.42, gx:.55,  gy:-.8, happy:0, swirl:1,  lean:0},
    speak:  {amp:.08,  spd:.8,  open:1,   gx:.6,   gy:.2,  happy:1, swirl:0,  lean:.03},
    settle: {amp:.03,  spd:.3,  open:1,   gx:0,    gy:.15, happy:.6,swirl:0,  lean:0},
  };
  function Bot(root, trail, ctl){
    const el = h('div', 'mk-bot'); const cv = h('canvas'); el.appendChild(cv); root.appendChild(el);
    const dpr = Math.min(2, window.devicePixelRatio || 1); cv.width = 112*dpr; cv.height = 112*dpr;
    const ctx = cv.getContext('2d');
    const st = {x:0, y:0, vx:0, vy:0, mode:'idle', t:Math.random()*10, sq:0, sqv:0, blink:0, nextBlink:2.5, glanceT:0, glance:[0,0], ...MODES.idle, ph:0};
    let move = null, lastDrop = null, dirty = true;
    const place = () => { el.style.transform = `translate3d(${st.x - 56}px,${st.y - 56}px,0)`; };
    function setMode(m){ st.mode = m; dirty = true; if (m === 'settle'){ squeeze(.16); contact(); } }
    function squeeze(a){ st.sqv += a * 9; }
    function contact(){ if (ctl.rm) return; const c = h('div', 'mk-contact'); c.style.left = st.x + 'px'; c.style.top = (st.y + 26) + 'px'; trail.appendChild(c); c.addEventListener('animationend', () => c.remove()); }
    function drop(x, y, s, life){ if (ctl.rm) return; const d = h('div', 'mk-drop'); d.style.left = x + 'px'; d.style.top = y + 'px'; d.style.setProperty('--s', s + 'px'); if (life) d.style.setProperty('--life', life + 'ms'); trail.appendChild(d); d.addEventListener('animationend', e => { if (e.target === d) d.remove(); }); return d; }
    function moveTo(x, y, dur = 760){
      if (ctl.rm || !st.x && !st.y){ st.x = x; st.y = y; place(); dirty = true; return; }
      move = {x0:st.x, y0:st.y, x1:x, y1:y, t0:performance.now(), dur}; lastDrop = {x:st.x, y:st.y};
    }
    function path(cx, cy, R, out){
      const N = 26, pts = [];
      const vl = Math.hypot(st.vx, st.vy), dir = Math.atan2(st.vy, st.vx), str = clamp(vl / 900, 0, .45);
      const sx = 1 + st.sq * .9 + st.lean, sy = 1 - st.sq;
      for (let i = 0; i < N; i++){
        const th = i / N * Math.PI * 2, T = st.t * st.spd;
        let r = 1 + st.amp * (Math.sin(3*th + T*1.3 + st.ph*st.swirl) * .55 + Math.sin(5*th - T*.9 + 1.3) * .3 + Math.sin(2*th + T*.6 + 2 + st.ph*st.swirl*.6) * .4);
        // tail: the blot stretches against its motion, like a drop dragged across paper
        const back = Math.cos(th - dir - Math.PI); if (back > 0) r += str * Math.pow(back, 4) * 1.1;
        pts.push([cx + Math.cos(th) * R * r * sx, cy + Math.sin(th) * R * r * sy + (sy < 1 ? R*(1-sy)*.8 : 0)]);
      }
      out.beginPath();
      for (let i = 0; i < N; i++){
        const p0 = pts[(i-1+N)%N], p1 = pts[i], p2 = pts[(i+1)%N], p3 = pts[(i+2)%N];
        if (i === 0) out.moveTo(p1[0], p1[1]);
        out.bezierCurveTo(p1[0] + (p2[0]-p0[0])/6, p1[1] + (p2[1]-p0[1])/6, p2[0] - (p3[0]-p1[0])/6, p2[1] - (p3[1]-p1[1])/6, p2[0], p2[1]);
      }
      out.closePath();
    }
    function draw(){
      const c = 56, R = 25;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0); ctx.clearRect(0, 0, 112, 112);
      // satellites: two small drops that drift around the blot and lag when it moves
      if (st.swirl < .5){
        for (let k = 0; k < 2; k++){
          const a = st.t * (k ? -.21 : .17) + (k ? 2.3 : 4.1), rr = R + 9 + Math.sin(st.t*.7 + k)*2;
          const x = c + Math.cos(a) * rr - st.vx * .012, y = c + Math.sin(a) * rr * .8 - st.vy * .012 + 4;
          ctx.fillStyle = k ? 'rgba(96,108,226,.75)' : 'rgba(120,132,248,.8)';
          ctx.beginPath(); ctx.arc(x, y, k ? 1.6 : 2.3, 0, 7); ctx.fill();
        }
      }
      // body with a soft float shadow
      path(c, c, R, ctx);
      // float shadow, then a faint bleed of ink into the paper fibres around the edge
      ctx.save(); ctx.shadowColor = 'rgba(0,0,0,.6)'; ctx.shadowBlur = 18; ctx.shadowOffsetY = 10; ctx.fillStyle = '#3a42a8'; ctx.fill(); ctx.restore();
      ctx.save(); ctx.shadowColor = 'rgba(110,122,255,.55)'; ctx.shadowBlur = 7; ctx.fillStyle = '#3a42a8'; ctx.fill(); ctx.restore();
      // thin ink in the middle, pooled and darker at the rim: a drying blot
      const g = ctx.createRadialGradient(c - 4, c - 6, 2, c, c, R * 1.18);
      g.addColorStop(0, '#828df6'); g.addColorStop(.55, '#6570e6'); g.addColorStop(.86, '#4851c6'); g.addColorStop(1, '#2c3396');
      ctx.fillStyle = g; ctx.fill();
      const pool = ctx.createLinearGradient(0, c - R, 0, c + R);
      pool.addColorStop(0, 'rgba(24,28,110,0)'); pool.addColorStop(.6, 'rgba(24,28,110,0)'); pool.addColorStop(1, 'rgba(22,24,100,.45)');
      ctx.fillStyle = pool; ctx.fill();
      ctx.lineWidth = 1.3; ctx.strokeStyle = 'rgba(28,30,112,.9)'; ctx.stroke();
      // a thin wet sheen along the upper left, not a gloss ball
      ctx.save(); ctx.clip();
      ctx.strokeStyle = 'rgba(225,230,255,.24)'; ctx.lineWidth = 2; ctx.lineCap = 'round';
      ctx.beginPath(); ctx.arc(c + 4, c + 6, R * .98, Math.PI * 1.1, Math.PI * 1.38); ctx.stroke();
      ctx.restore();
      // eyes: two openings of paper-white in the ink
      const open = st.open * (1 - st.blink), gx = (st.gx + st.glance[0]) * 3.2, gy = (st.gy + st.glance[1]) * 2.6;
      const sx = 1 + st.sq * .9, ey = c + 1 + gy - st.sq * 4;
      ctx.fillStyle = '#f5efe2'; ctx.strokeStyle = '#f5efe2'; ctx.lineCap = 'round';
      for (const side of [-1, 1]){
        const ex = c + side * 7.6 * sx + gx;
        if (st.happy > .5 && st.blink < .5){
          ctx.lineWidth = 2.5; ctx.beginPath(); ctx.arc(ex, ey + 2.2, 3.4, Math.PI * 1.12, Math.PI * 1.88); ctx.stroke();
        } else {
          ctx.beginPath(); ctx.ellipse(ex, ey, 2.9, Math.max(.45, 4.2 * open), side * -.08, 0, 7); ctx.fill();
        }
      }
    }
    function tick(now, dt){
      st.t += dt; st.ph += dt * st.swirl * .8;
      const m = MODES[st.mode], k = 1 - Math.exp(-dt * 5);
      for (const key of ['amp','spd','open','gx','gy','happy','swirl','lean']) st[key] += (m[key] - st[key]) * k;
      // squash spring
      st.sqv += (-st.sq * 140 - st.sqv * 13) * dt; st.sq += st.sqv * dt;
      // blink
      st.nextBlink -= dt;
      if (st.nextBlink < 0){ st.blink = 1; st.nextBlink = 2.8 + Math.random() * 4; }
      st.blink = Math.max(0, st.blink - dt * 7);
      // idle glances
      st.glanceT -= dt;
      if (st.mode === 'idle' && st.glanceT < 0){ st.glance = Math.random() < .5 ? [0,0] : [(Math.random()-.5)*1.2, (Math.random()-.5)*.6]; st.glanceT = 2 + Math.random()*3; }
      if (st.mode !== 'idle') st.glance = [st.glance[0]*.9, st.glance[1]*.9];
      if (move){
        const u = clamp((now - move.t0) / move.dur, 0, 1), e = ease(u);
        const dx = move.x1 - move.x0, dy = move.y1 - move.y0, L = Math.hypot(dx, dy) || 1;
        const arc = Math.sin(Math.PI * e) * Math.min(60, L * .18);
        const nx = move.x0 + dx * e - dy / L * arc, ny = move.y0 + dy * e + dx / L * arc;
        st.vx = (nx - st.x) / Math.max(dt, .001); st.vy = (ny - st.y) / Math.max(dt, .001);
        st.x = nx; st.y = ny;
        if (Math.hypot(st.x - lastDrop.x, st.y - lastDrop.y) > 22){ drop(st.x + (Math.random()-.5)*8, st.y + 8 + (Math.random()-.5)*8, 3 + Math.random()*4); lastDrop = {x:st.x, y:st.y}; }
        if (u >= 1){ move = null; st.vx = st.vy = 0; squeeze(.14); contact(); }
        place();
      } else { st.vx *= .8; st.vy *= .8; }
      draw();
    }
    place();
    return {el, st, tick, setMode, moveTo, squeeze, drop, draw, place,
      jump(x, y){ move = null; st.x = x; st.y = y; place(); draw(); }};
  }

  /* ---------------- content ---------------- */
  const SCRIPT = [
    'Ya şimdi, [algoritma ödevi pazara kadar,] unutmayayım.',
    'Akşam [Coffs\'ta çalışırım] herhalde.',
    'Ha bir de [sticker alacaktım] kaç haftadır.',
  ];
  const REPLY = 'Tamam, üçü de bende.';
  const MENUS = {
    q1: {ask:'Bugünkü payı ne yapalım?', opts:[['Bitti','end:bitti'], ['1 saat yaptım','end:saat'], ['Bugün değil','go:q2']]},
    q2: {ask:'Ne zamana bırakalım?', opts:[['Yarına','end:yarin'], ['Bir gün seç','end:gun'], ['Sonra','end:sonra']]},
  };
  const SAYS = {bitti:'Tamam, bugünkü pay bitti.', saat:'Bir saatini yazdım, kalanı bende.', yarin:'Yarına koydum.', gun:'Tamam, günü birlikte seçeriz.', sonra:'Tamam, bende dursun.'};

  function homeHTML(){
    const row = (cls, tag, i, body) => `<div class="mk-row ${cls}" style="--tag:var(--mk-${tag})"><button class="mk-mark" data-mark aria-label="Tamamla">${ringSvg()}</button><div class="mk-body">${body}</div></div>`.replace('mk-ring"', `mk-ring" style="--i:${i}"`);
    const title = (t, i) => `<span class="mk-title w" style="--i:${i}">${t}${strikeSvg()}</span>`;
    const subs = ['Duş', 'Masayı topla', 'Çamaşır'].map((t, k) => `<div class="mk-sub" style="--k:${k};--ghost:${[.3,.16,.09][k]};--gx:${[0,10,20][k]}px;--gy:${[0,1,2][k]}px"><button class="mk-mark" data-mark tabindex="-1">${ringSvg()}</button><div><span class="mk-title">${t}${strikeSvg()}</span></div></div>`).join('');
    return `
    <div class="mk-head">
      <div class="mk-date w" lang="tr" style="--i:0">Cumartesi, 28 Kasım</div>
      <div class="mk-h1 w" style="--i:1">Bugün beş şey sende.</div>
      <div class="mk-h2 w" style="--i:3">Yedi şey daha <span class="mk-held">bende</span>.</div>
      <div class="mk-day w" style="--i:5"><b>17:00</b>Grup toplantısı<i>·</i><b>19:00</b>Coffs</div>
      <svg class="mk-rule" viewBox="0 0 64 8" preserveAspectRatio="none"><path pathLength="1" d="M1 5C14 3.6 30 5.4 44 4.2S58 3.6 63 4"/></svg>
    </div>
    <div class="mk-flow">
      ${row('mk-work', 'sepia', 6, `${title('Fizik lab raporu', 6)}<div class="mk-meta w" style="--i:7"><em>bu gece</em> 23:59 · 2 adım</div><div class="mk-steps w" style="--i:8"><div class="mk-step">Verileri tabloya geçir</div><div class="mk-step">Sonuç kısmını yaz</div></div>`)}
      ${row('mk-spread', 'slate', 9, `${title('Literatür özeti', 9)}<div class="mk-share"><svg viewBox="0 0 96 6" preserveAspectRatio="none"><path class="a" d="M1 3.2C30 2.6 60 3.6 95 3"/><path class="b" pathLength="1" d="M1 3.2C8 2.9 14 3.3 20 3.1"/></svg><span class="mk-meta w" style="--i:10;margin:0">Dönem projesi · bugün 3 saat</span></div>`)}
      <div class="mk-row mk-stack" style="--tag:var(--mk-moss)"><div class="mk-glyph" data-stack><i></i><i></i><i></i></div><div class="mk-body"><button class="mk-stackhead w" data-stack style="--i:11"><span class="mk-title">Ev</span><span class="mk-count">3</span><svg class="mk-chev" viewBox="0 0 10 8"><path d="M1.5 2.5L5 6 8.5 2.5"/></svg></button><div class="mk-subs"><div class="mk-ghosts"><i style="width:22px;opacity:.5"></i><i style="width:76px;opacity:.32"></i><i style="width:48px;opacity:.18"></i></div>${subs}</div></div></div>
      ${row('mk-small', 'saffron', 12, title('Market', 12))}
    </div>`;
  }
  function sheetHTML(){
    const days = [['Bugün', 3, 1], ['Paz', 3], ['Pzt', 3], ['Sal', 3], ['Çar', 2]];
    const W = 302 - 16; // width shared by 14 hours
    const dayCols = days.map(([d, hrs, today], i) => {
      const w = Math.round(W * hrs / 14);
      return `<div class="mk-dayc ${today ? 'today' : ''}" style="width:${w}px;--i:${i}"><svg viewBox="0 0 ${w} 8" width="${w}"><path class="p1" pathLength="1" d="M2 4.4C${w*.3} 3.6 ${w*.65} 4.6 ${w-2} 3.8"/>${today ? `<path class="p2" pathLength="1" d="M2 4.4C${w*.3} 3.6 ${w*.65} 4.6 ${w-2} 3.8"/>` : ''}</svg><span>${d} ${hrs}s</span></div>`;
    }).join('');
    return `<div class="mk-ttl w" style="--i:0">Dönem projesi</div>
      <div class="mk-meta w" style="--i:1"><em>Cuma teslim</em> · 6/20 saat</div>
      <div class="mk-days">${dayCols}</div>
      <div class="mk-steps">
        <div class="mk-step done w" style="--i:5"><span>Kaynakları topla</span>${strikeSvg()}</div>
        <div class="mk-step now w" style="--i:6"><span>Literatür özeti</span><em>bugün</em>${strikeSvg()}</div>
        <div class="mk-step w" style="--i:7"><span>Taslağı yaz</span></div>
      </div>`;
  }

  window.OLD = window.OLD || { list: [] };
  OLD.list.push({
    id: 'murekkep', name: 'Mürekkep',
    idea: 'Koyu, sıcak bir kâğıda açık renk mürekkeple yazılmış bir sayfa: söylediğin yazılır, mürekkep yayılır, kurur ve orada kalır.',
    words: {
      color: 'kemik beyazı mürekkep, sıcak koyu kâğıt, tek mürekkep rengi çivit: botun eli',
      type: 'tek serif ses (New York), küçük sayılar için SF Pro; boyut ve italikle hiyerarşi',
      motion: 'yazılır, yayılır, kurur: kalem hızlı başlar, mürekkep yavaşça durulur, hiçbir şey zıplamaz',
      sound: 'kâğıtta yumuşak uç hışırtısı, bitişte boğuk bir kurutma kâğıdı "pat"ı, gittikçe seyrelen',
      haptic: 'yazılan her satırda tek ince tık, bitişte yayılıp sönen yumuşak bir dalga',
      bot: 'iki gözlü bir mürekkep lekesi: dinlerken satıra eğilir, düşünürken kuruyan üç damla bırakır, konuşurken kendi mürekkebiyle yazar'
    },
    plus: [
      'Yazının kendisi arayüz: kart yok, çerçeve yok; hiyerarşi boyut, italik ve mürekkep yoğunluğuyla kuruluyor.',
      'Çivit tek anlam taşıyor: botun yakaladığı, tuttuğu ve planladığı her şey o renkte; gerisi kemik beyazı.',
      'Üst boşluk boş değil: yavaşça dağılan canlı bir mürekkep bulutu; konuşurken yayılır, cevaptan sonra durulur.'
    ],
    minus: [
      'Serif ağırlıklı dil küçük ekranda ve tarayıcı yedek fontlarında (Times benzeri) sertleşebilir; gerçek New York ile denenmeli.',
      'Kartsız akışta öğeler arası ayrım yalnız boşlukla taşınıyor; yük artınca gruplama zayıflayabilir.',
      'Çivit hem bot hem vurgu; çok kullanılırsa anlamı aşınır, disiplin ister.'
    ],
    css,
    mount(root){
      if (!document.querySelector('style[data-old="murekkep"]')){ const s = document.createElement('style'); s.dataset.old = 'murekkep'; s.textContent = css; document.head.appendChild(s); }
      root.classList.add('d-murekkep');
      const ctl = {rm: window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches, visible: true, alive: true, scene: null, token: 0};
      if (ctl.rm) root.classList.add('mk-rm');
      const W = () => root.clientWidth || 390, H = () => root.clientHeight || 780;

      root.appendChild(h('div', 'mk-paper'));
      const cloud = h('canvas', 'mk-cloud'); root.appendChild(cloud);
      root.appendChild(h('div', 'mk-tooth'));
      const home = h('div', 'mk-home', homeHTML()); root.appendChild(home);
      const stage = h('div', 'mk-stage', `<div class="mk-lyric"></div><div class="mk-stagecap" lang="tr">dinliyorum</div>`); root.appendChild(stage);
      const veil = h('div', 'mk-veil'); root.appendChild(veil);
      const sheet = h('div', 'mk-sheet', sheetHTML()); root.appendChild(sheet);
      const ask = h('div', 'mk-ask'); root.appendChild(ask);
      const menu = h('div', 'mk-menu'); root.appendChild(menu);
      root.appendChild(h('div', 'mk-orsay', 'ya da söyle'));
      const trail = h('div', 'mk-trail'); root.appendChild(trail);
      const bot = Bot(root, trail, ctl);
      const lyric = stage.querySelector('.mk-lyric'), cap = stage.querySelector('.mk-stagecap');

      /* ----- the living ink cloud (low-res field, upscaled; the paper's light lives here) ----- */
      const CW = Math.round(W() / 3), CH = Math.round(H() * .62 / 3); cloud.width = CW; cloud.height = CH;
      const cctx = cloud.getContext('2d'); const img = cctx.createImageData(CW, CH); const N = makeNoise(9), N2 = makeNoise(23);
      let inkGoal = .85, ink = .85, ct = 40;
      const fbm = (n, x, y) => n(x, y) * .55 + n(x*2.03 + 7.1, y*2.03 + 3.3) * .3 + n(x*4.1 + 1.7, y*4.1 + 9.2) * .15;
      const sm = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
      // Ink let fall into still water on paper: a domain-warped field; its contour lines are the
      // floating rings of ink, lit from the upper left. It drifts, never repeats, never hurries.
      function drawCloud(){
        const d = img.data, t = ct, asp = CH / CW;
        for (let j = 0; j < CH; j++){
          const yn = j / CH;
          const band = sm(0, .16, yn) * (1 - sm(.42, .9, yn));
          for (let i = 0; i < CW; i++){
            const k = (j * CW + i) * 4; if (band < .01){ d[k+3] = 0; continue; }
            const xn = i / CW, x = xn * 1.7, y = yn * 1.7 * asp;
            const qx = fbm(N, x + t * .011, y - t * .007), qy = fbm(N2, x - t * .008 + 5.2, y + 1.3 + t * .004);
            const v = fbm(N, x + 1.9 * qx, y + 1.9 * qy);
            // where the ink sits: weighted to the right, under the light
            const dens = band * ink * (.55 + .45 * sm(.05, .75, xn));
            const lo = .66 - dens * .22;
            const body = sm(lo, lo + .22, v) * dens;
            const c = (v * 15 + t * .03) % 1;
            const ring = Math.exp(-Math.pow((c - .5) / .11, 2)) * sm(lo - .1, lo + .12, v) * dens;
            const light = .6 + .7 * Math.exp(-((xn - .2) * (xn - .2) * 3 + (yn - .1) * (yn - .1) * 6));
            const a = Math.min(1, body * .4 + ring * .26 * light);
            const mixR = ring * light / (body + ring * light + 1e-4);
            d[k] = 58 + mixR * 120; d[k+1] = 64 + mixR * 116; d[k+2] = 176 + mixR * 70; d[k+3] = a * 255;
          }
        }
        cctx.putImageData(img, 0, 0);
      }

      /* ----- home interactions ----- */
      home.addEventListener('click', e => {
        if (ctl.scene !== 'ev') return;
        const mark = e.target.closest('[data-mark]');
        if (mark){
          const row = mark.closest('.mk-sub') || mark.closest('.mk-row');
          const done = row.classList.contains('mk-done');
          row.classList.remove('mk-done', 'mk-undo'); void row.offsetWidth;
          row.classList.add(done ? 'mk-undo' : 'mk-done');
          if (!done){ bot.squeeze(.06); }
          return;
        }
        const st = e.target.closest('[data-stack]');
        if (st){ st.closest('.mk-stack').classList.toggle('mk-open'); bot.squeeze(.05); }
      });
      bot.el.addEventListener('click', () => { if (ctl.scene === 'ev') api.setScene('sahne'); });
      stage.addEventListener('click', () => { if (ctl.scene === 'sahne') runStage(); });
      veil.addEventListener('click', () => { if (ctl.scene === 'soru') api.setScene('ev'); });

      function writeIn(el){ el.classList.remove('mk-writing'); void el.offsetWidth; el.classList.add('mk-writing'); }
      const homeBot = () => [W() - 24 - 34, H() - 24 - 34];

      /* ----- stage script ----- */
      async function whenVisible(tok){ while (!ctl.visible && ctl.alive && tok === ctl.token) await sleep(250); }
      function buildLine(text){
        const p = h('p', 'mk-line'); const words = [];
        const re = /\[([^\]]+)\]|(\S+)/g; let m;
        while ((m = re.exec(text))){
          if (m[1]){
            const c = h('span', 'mk-catch'); const ws = m[1].split(' ');
            ws.forEach((w, i) => { const s = h('span', 'mk-word', w); c.appendChild(s); words.push({el:s}); if (i < ws.length - 1) c.appendChild(h('span', 'mk-sp', ' ')); });
            words[words.length - 1].catchEnd = c; p.appendChild(c); p.appendChild(document.createTextNode(' '));
          } else { const s = h('span', 'mk-word', m[2]); p.appendChild(s); words.push({el:s}); }
        }
        return {p, words};
      }
      async function runStage(){
        const tok = ++ctl.token; const live = () => tok === ctl.token && ctl.alive && ctl.scene === 'sahne';
        lyric.innerHTML = ''; cap.style.opacity = 1; cap.textContent = 'dinliyorum';
        const lines = SCRIPT.map(buildLine); const reply = h('p', 'mk-reply');
        const [bx, by] = [52, 152 + 19];
        if (ctl.rm){
          lines.forEach((l, i) => { lyric.appendChild(l.p); l.words.forEach(w => { w.el.classList.add('in'); if (w.catchEnd) w.catchEnd.classList.add('on'); }); if (i < 2) l.p.classList.add('old'); if (i === 0) l.p.classList.add('older'); });
          reply.textContent = REPLY; lyric.appendChild(reply); bot.setMode('speak'); bot.jump(bx, by); bot.draw(); cap.style.opacity = 0; return;
        }
        bot.moveTo(bx, by, 700); bot.setMode('listen'); inkGoal = 1.05;
        await sleep(600);
        for (let li = 0; li < lines.length; li++){
          if (!live()) return;
          const L = lines[li]; lyric.appendChild(L.p);
          lines.forEach((o, oi) => { if (oi < li){ o.p.classList.add('old'); if (oi < li - 1) o.p.classList.add('older'); } });
          for (const w of L.words){
            await whenVisible(tok); if (!live()) return;
            w.el.classList.add('in'); bot.squeeze(.035 + Math.random() * .03);
            const txt = w.el.textContent;
            if (w.catchEnd){ const c = w.catchEnd; setTimeout(() => { if (live()){ c.classList.add('on'); bot.st.glance = [.4, .6]; } }, 260); }
            await sleep(txt.endsWith(',') ? 440 : txt.endsWith('.') ? 380 : 250 + Math.random() * 90);
          }
          await sleep(560);
        }
        if (!live()) return;
        // beautiful waiting: the bot drops three dots of ink that dry
        bot.setMode('think'); cap.textContent = 'tutuyorum'; inkGoal = .95;
        for (let k = 0; k < 3; k++){ await sleep(380); if (!live()) return; bot.drop(bx + 40 + k * 12, by + 12, 5, 2600 - k * 300); }
        await sleep(560); if (!live()) return;
        cap.style.opacity = 0;
        lines.forEach(l => l.p.classList.add('old')); lines[2].p.classList.remove('older'); lines[0].p.classList.add('older'); lines[1].p.classList.add('older');
        lyric.appendChild(reply); bot.setMode('speak');
        for (const wd of REPLY.split(' ')){
          const s = h('span', 'mk-word', wd); reply.appendChild(s); void s.offsetWidth; s.classList.add('in'); bot.squeeze(.05);
          await sleep(230); if (!live()) return;
        }
        await sleep(900); if (!live()) return;
        bot.setMode('settle'); inkGoal = .7;  // relief: the cloud thins, motion slows
        await sleep(4200); if (!live()) return;
        lyric.querySelectorAll('.mk-line,.mk-reply').forEach(p => { p.style.transition = 'opacity 1.2s'; p.style.opacity = 0; });
        await sleep(1300); if (live()) runStage();
      }

      /* ----- question scene ----- */
      let qState = 'q1';
      function setMenu(key, first){
        qState = key; const M = MENUS[key];
        ask.innerHTML = `<span class="w" style="--i:0;display:inline-block">${M.ask}</span>`; writeIn(ask);
        menu.innerHTML = M.opts.map(([t, a], i) => `<button class="mk-opt" data-a="${a}" style="--i:${i}"><span>${t}</span></button>`).join('');
        menu.classList.remove('mk-leaving'); writeIn(menu);
        if (!first) bot.squeeze(.06);
      }
      menu.addEventListener('click', async e => {
        const b = e.target.closest('.mk-opt'); if (!b || menu.dataset.busy) return;
        menu.dataset.busy = 1; const tok = ctl.token; const r = b.getBoundingClientRect();
        const soak = h('i', 'mk-soak'); soak.style.left = (e.clientX ? e.clientX - r.left : r.width / 2) + 'px'; soak.style.top = (e.clientY ? e.clientY - r.top : r.height / 2) + 'px';
        b.insertBefore(soak, b.firstChild); b.classList.add('chosen'); bot.squeeze(.08);
        const [kind, val] = b.dataset.a.split(':');
        await sleep(ctl.rm ? 10 : 520); if (tok !== ctl.token) return;
        if (kind === 'go'){ menu.classList.add('mk-leaving'); await sleep(ctl.rm ? 10 : 240); if (tok !== ctl.token) return; setMenu(val); delete menu.dataset.busy; return; }
        // confirmation: the bot writes it, the sheet records it in ink
        const today = sheet.querySelector('.mk-dayc.today'), p2 = today.querySelector('.p2'), now = sheet.querySelector('.mk-step.now');
        if (val === 'bitti'){ p2.style.strokeDashoffset = 0; now.classList.add('struck'); }
        else if (val === 'saat'){ p2.style.strokeDashoffset = .67; }
        else { today.querySelector('.p1').style.opacity = .3; }
        menu.classList.add('mk-leaving'); bot.setMode('speak');
        ask.innerHTML = `<span class="w" style="--i:0;display:inline-block">${SAYS[val]}</span>`; writeIn(ask);
        await sleep(ctl.rm ? 1800 : 2000); if (tok !== ctl.token) return;
        bot.setMode('settle');
        await sleep(ctl.rm ? 400 : 1000); if (tok !== ctl.token) return;
        p2.style.strokeDashoffset = ''; now.classList.remove('struck'); today.querySelector('.p1').style.opacity = '';
        bot.setMode('idle'); setMenu('q1'); delete menu.dataset.busy;
      });
      function openSheet(){
        const row = home.querySelector('.mk-spread'); const rr = row.getBoundingClientRect(), R = root.getBoundingClientRect();
        const sx = 16, sy = 152, sw = W() - 32;
        sheet.style.transition = 'none'; sheet.classList.add('on');
        const sh = sheet.offsetHeight;
        const fx = rr.left - R.left - sx, fy = rr.top - R.top - sy, fs = (rr.width) / sw, fsy = rr.height / sh;
        sheet.style.transform = `translate(${fx}px,${fy}px) scale(${fs},${fsy})`; sheet.style.opacity = 0;
        row.classList.add('mk-lifted');
        void sheet.offsetWidth;
        sheet.style.transition = ctl.rm ? 'none' : 'transform 620ms var(--mk-spread), opacity 260ms var(--mk-dry)';
        sheet.style.transform = 'none'; sheet.style.opacity = 1;
        writeIn(sheet);
        return sy + sh;
      }
      function closeSheet(){
        sheet.style.transition = 'opacity .35s var(--mk-dry)'; sheet.style.opacity = 0; sheet.classList.remove('on');
        home.querySelector('.mk-spread').classList.remove('mk-lifted');
      }

      /* ----- loop ----- */
      let raf = 0, last = performance.now(), cloudAcc = 1;
      function frame(now){
        raf = 0; if (!ctl.alive || !ctl.visible) return;
        const dt = Math.min(.05, (now - last) / 1000); last = now;
        bot.tick(now, dt);
        ink += (inkGoal - ink) * (1 - Math.exp(-dt * .8)); ct += dt;
        cloudAcc += dt; if (cloudAcc > 1 / 15){ cloudAcc = 0; drawCloud(); }
        raf = requestAnimationFrame(frame);
      }
      function start(){ if (!raf && ctl.alive && ctl.visible && !ctl.rm){ last = performance.now(); raf = requestAnimationFrame(frame); } }
      const io = new IntersectionObserver(es => { for (const e of es){ ctl.visible = e.isIntersecting; root.classList.toggle('mk-paused', !ctl.visible); if (ctl.visible) start(); } });
      io.observe(root);

      const api = {
        setScene(name){
          if (!['ev','sahne','soru'].includes(name)) return;
          const prev = ctl.scene; ctl.scene = name; ctl.token++;
          root.classList.remove('mk-s-ev', 'mk-s-sahne', 'mk-s-soru'); root.classList.add('mk-s-' + name);
          if (name !== 'soru') closeSheet();
          if (name === 'ev'){
            const [x, y] = homeBot(); bot.setMode(prev ? 'settle' : 'idle'); bot.moveTo(x, y, 820); inkGoal = .85;
            if (prev !== 'soru') writeIn(home);
            setTimeout(() => { if (ctl.scene === 'ev') bot.setMode('idle'); }, 1400);
          } else if (name === 'sahne'){
            runStage();
          } else {
            const bottom = openSheet();
            ask.style.top = (bottom + 28) + 'px'; menu.style.top = (bottom + 80) + 'px'; menu.nextElementSibling.style.top = (bottom + 156) + 'px';
            bot.moveTo(52, bottom + 42, 760); bot.setMode('idle'); inkGoal = .6;
            delete menu.dataset.busy; setMenu('q1', true);
            setTimeout(() => { if (ctl.scene === 'soru') bot.squeeze(.1); }, 800);
          }
          if (ctl.rm){ ink = inkGoal; drawCloud(); bot.draw(); }
        },
        destroy(){ ctl.alive = false; ctl.token++; io.disconnect(); if (raf) cancelAnimationFrame(raf); root.innerHTML = ''; root.classList.remove('d-murekkep', 'mk-rm', 'mk-paused', 'mk-s-ev', 'mk-s-sahne', 'mk-s-soru'); }
      };
      { const [x, y] = homeBot(); bot.jump(x, y); }
      drawCloud();
      api.setScene('ev');
      start();
      return api;
    }
  });
})();
