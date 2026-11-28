/* Offload — visual language direction: Su (still water).
   Feeling: you arrive tense; you are put under still, deep water, looking up at
   slow light. Things float like leaves on the surface and come to rest.
   Intended iOS faces: Avenir Next (Ultra Light / Regular / Medium / Demi Bold).
   Fallbacks here: Inter. Background is a WebGL caustic shader with real
   lens refraction under every floating thing. */
window.OLD = window.OLD || { list: [] };
(function () {

var CSS = [
'.d-su{',
'  /* palette: green-black depth, light that enters from above */',
'  --su-abyss:#030806; --su-deep:#061410; --su-shoal:#0d2620;',
'  --su-light:#d6eedb; --su-sun:#efe2ae; --su-jade:#bfe5d2;',
'  --su-ink-1:#e8f1ec; --su-ink-2:#a9c1b7; --su-ink-3:#7f988e; --su-ink-4:#4d665d;',
'  /* quiet tags: things you find at a pond, never red */',
'  --su-reed:#9ccfa9; --su-pollen:#e3d08f; --su-lotus:#e9ad92; --su-mist:#a6c8d3; --su-iris:#bcaee0;',
'  --su-leaf:rgba(200,235,215,.04); --su-rim:rgba(225,248,234,.12);',
'  /* type */',
'  --su-display:"Avenir Next","Avenir","Inter Display","Inter","Segoe UI",system-ui,sans-serif;',
'  --su-text:"Avenir Next","Avenir","Inter","Segoe UI",system-ui,sans-serif;',
'  /* motion: long tails, nothing snaps; water takes its time to be still */',
'  --su-drift:cubic-bezier(.22,.61,.24,1);',
'  --su-float:cubic-bezier(.45,0,.12,1);',
'  --su-sink:cubic-bezier(.5,0,.25,1);',
'  --su-t-ripple:1400ms; --su-t-settle:1100ms; --su-t-drift:800ms; --su-t-glide:560ms;',
'  /* edges: leaves have no corners; joins are a meniscus, barely round */',
'  --su-r-leaf:22px; --su-r-join:5px; --su-r-pop:28px;',
'  position:relative; overflow:hidden; background:var(--su-abyss); color:var(--su-ink-1);',
'  font-family:var(--su-text); -webkit-font-smoothing:antialiased; -webkit-user-select:none; user-select:none;',
'  -webkit-tap-highlight-color:transparent;',
'}',
'.d-su .su-wrap{position:absolute; inset:0;}',
'.d-su .su-water{position:absolute; inset:0; width:100%; height:100%; display:block;}',
'.d-su .su-fallback{position:absolute; inset:0; display:none; background:radial-gradient(130% 55% at 30% -8%, #1a3d31 0%, #0b1f19 42%, #040a08 100%);}',
'.d-su .su-nogl .su-fallback{display:block;}',
'.d-su button{font:inherit; color:inherit; border:0; background:none; padding:0; margin:0; cursor:pointer; -webkit-appearance:none; appearance:none;}',
'.d-su button:focus-visible{outline:1.5px solid rgba(214,238,219,.5); outline-offset:2px;}',

/* scenes */
'.d-su .su-scene{position:absolute; inset:0; opacity:0; pointer-events:none;',
'  transition:opacity 700ms var(--su-drift), transform 1000ms var(--su-drift), filter 1000ms var(--su-drift);}',
'.d-su .su-scene.is-on{opacity:1; pointer-events:auto;}',
'.d-su .su-home{transform:translateY(20px); filter:blur(6px) brightness(1);}',
'.d-su .su-home.is-on{transform:none; filter:blur(0) brightness(1);}',
'.d-su .su-home.is-under{opacity:1; transform:scale(.972); filter:blur(9px) brightness(.5); pointer-events:none;}',
'.d-su .su-scroll{position:absolute; inset:0; overflow-y:auto; overflow-x:hidden; scrollbar-width:none; padding:0 24px 152px;}',
'.d-su .su-scroll::-webkit-scrollbar{display:none;}',

/* overview */
'.d-su .su-head{margin-top:272px;}',
'.d-su .su-date{font:500 13px/20px var(--su-text); letter-spacing:.03em; color:var(--su-ink-2);}',
'.d-su .su-hello{margin:8px 0 0; font:300 34px/40px var(--su-display); letter-spacing:-.018em; color:var(--su-ink-1);}',
'.d-su .su-sub{margin-top:4px; font:400 17px/24px var(--su-text); color:var(--su-ink-2);}',
'.d-su .su-held{color:var(--su-jade);}',
'.d-su .su-day{margin-top:24px;}',
'.d-su .su-dayline{position:relative; height:12px;}',
'.d-su .su-dayline::before{content:""; position:absolute; left:0; right:0; top:6px; height:1px;',
'  background:linear-gradient(90deg, rgba(214,238,219,.0), rgba(214,238,219,.28) 18%, rgba(214,238,219,.18) 70%, rgba(214,238,219,0));}',
'.d-su .su-dayline::after{content:""; position:absolute; left:0; width:37.5%; top:6px; height:1px;',
'  background:linear-gradient(90deg, rgba(214,238,219,0), rgba(239,226,174,.55));}',
'.d-su .su-now{position:absolute; left:37.5%; top:2px; width:9px; height:9px; margin-left:-4.5px; border-radius:50%;',
'  background:radial-gradient(circle at 38% 34%, #fffbe8 0 18%, var(--su-sun) 55%, rgba(239,226,174,.2) 100%);',
'  box-shadow:0 0 12px 2px rgba(239,226,174,.28);}',
'.d-su .su-tick{position:absolute; top:3px; width:1px; height:7px; background:var(--su-mist); opacity:.8;}',
'.d-su .su-tick::after{content:""; position:absolute; left:-3px; top:-3px; width:7px; height:7px; border-radius:50%;',
'  box-shadow:inset 0 0 0 1px rgba(166,200,211,.55);}',
'.d-su .su-daytext{position:relative; height:20px; margin-top:6px; font:500 13px/20px var(--su-text); color:var(--su-ink-2); letter-spacing:.01em;}',
'.d-su .su-daytext span{position:absolute; top:0; white-space:nowrap;}',
'.d-su .su-daytext b{font-weight:500; color:var(--su-ink-1); margin-right:6px; font-variant-numeric:tabular-nums;}',

/* flow + leaves */
'.d-su .su-flow{margin-top:32px; display:flex; flex-direction:column; gap:8px;}',
'.d-su .su-leaf{position:relative; display:flex; align-items:center; gap:12px; min-height:56px; padding:12px 16px 12px 8px;',
'  border-radius:var(--su-r-leaf);',
'  background:linear-gradient(100deg, color-mix(in srgb, var(--tag) 10%, transparent) 0%, transparent 42%), var(--su-leaf);',
'  box-shadow:inset 0 1px 0 rgba(230,250,240,.07);',
'  transition:transform var(--su-t-settle) var(--su-drift), opacity 900ms var(--su-drift);}',
'.d-su .su-body{flex:1; min-width:0;}',
'.d-su .su-title{font:500 17px/24px var(--su-text); color:var(--su-ink-1); letter-spacing:-.005em; transition:color 900ms var(--su-drift);}',
'.d-su .su-meta{font:400 13px/20px var(--su-text); color:var(--su-ink-2); margin-top:2px; transition:color 900ms var(--su-drift), opacity 900ms;}',
'.d-su .su-meta i{font-style:normal; color:var(--su-ink-3);}',
'.d-su .su-work{min-height:76px;}',
'.d-su .su-beads{display:inline-flex; gap:4px; margin:0 6px 0 8px; vertical-align:1px;}',
'.d-su .su-beads em{width:6px; height:6px; border-radius:50%; box-shadow:inset 0 0 0 1px var(--su-ink-3);}',
'.d-su .su-mini{flex:none; display:flex; gap:2px; width:48px; align-self:center;}',
'.d-su .su-mini em{height:4px; border-radius:2px; background:rgba(166,200,211,.22);}',
'.d-su .su-mini em:first-child{background:linear-gradient(90deg,#d9efc4,var(--su-sun)); box-shadow:0 0 8px rgba(239,226,174,.35);}',
'.d-su .su-small{min-height:48px; padding-top:4px; padding-bottom:4px;}',
'.d-su .su-small .su-title{font-size:15px; line-height:20px;}',
'.d-su .su-leaf.is-done .su-title{color:var(--su-ink-3);}',
'.d-su .su-leaf.is-done .su-meta{opacity:.55;}',
'.d-su .su-leaf.is-done .su-mini{opacity:.4;}',
'.d-su .su-leaf.is-settle{animation:su-bob var(--su-t-settle) var(--su-drift);}',
'@keyframes su-bob{0%{transform:translateY(0)}28%{transform:translateY(4px) scale(.992)}64%{transform:translateY(.5px)}100%{transform:translateY(1px)}}',
'.d-su .su-leaf.is-done{transform:translateY(1px);}',
'.d-su .su-leaf.is-lift{opacity:0; transition:opacity 300ms;}',

/* mark: a ring of tag colour that fills like a drop landing */
'.d-su .su-mark{position:relative; flex:none; width:40px; height:40px; border-radius:50%;}',
'.d-su .su-mark::before{content:""; position:absolute; inset:9px; border-radius:50%;',
'  box-shadow:inset 0 0 0 1.5px color-mix(in srgb, var(--tag) 78%, transparent), 0 0 10px -2px color-mix(in srgb, var(--tag) 30%, transparent);}',
'.d-su .su-mark::after{content:""; position:absolute; inset:9px; border-radius:50%;',
'  background:radial-gradient(circle at 34% 30%, rgba(255,255,248,.95) 0 9%, var(--tag) 48%, color-mix(in srgb, var(--tag) 45%, #061410) 100%);',
'  transform:scale(0); opacity:0; transition:transform 900ms var(--su-drift), opacity 500ms var(--su-drift);}',
'.d-su .is-done > .su-mark::after{transform:scale(1); opacity:1;}',
'.d-su .is-done > .su-mark::before{box-shadow:inset 0 0 0 1.5px color-mix(in srgb, var(--tag) 40%, transparent);}',
'.d-su .su-ring{position:absolute; left:50%; top:50%; width:22px; height:22px; margin:-11px 0 0 -11px; border-radius:50%; pointer-events:none;',
'  box-shadow:0 0 0 1px color-mix(in srgb, var(--tag) 70%, transparent); animation:su-ring var(--su-t-ripple) var(--su-drift) forwards;}',
'.d-su .su-ring.two{animation-delay:180ms; opacity:0;}',
'@keyframes su-ring{0%{transform:scale(.7); opacity:.8}100%{transform:scale(2.8); opacity:0}}',

/* stack: leaves lying on each other */
'.d-su .su-stackwrap{position:relative; margin-bottom:10px; transition:margin 800ms var(--su-drift);}',
'.d-su .su-stackwrap.is-open{margin-bottom:0;}',
'.d-su .su-sliver{position:absolute; height:16px; bottom:-5px; left:10px; right:10px; border-radius:0 0 18px 18px;',
'  background:rgba(200,235,215,.035); box-shadow:inset 0 -1px 0 rgba(225,248,234,.07);',
'  transition:transform 800ms var(--su-drift), opacity 600ms var(--su-drift);}',
'.d-su .su-sliver.s2{left:22px; right:22px; bottom:-10px; background:rgba(200,235,215,.022);}',
'.d-su .is-open .su-sliver{transform:translateY(-12px); opacity:0;}',
'.d-su .su-stack{flex-direction:column; align-items:stretch; padding:0; gap:0; cursor:pointer;}',
'.d-su .su-stackhead{display:flex; align-items:center; gap:12px; min-height:64px; padding:12px 16px 12px 8px;}',
'.d-su .su-drops{position:relative; flex:none; width:40px; height:40px;}',
'.d-su .su-drops em{position:absolute; width:10px; height:10px; border-radius:50%;',
'  background:radial-gradient(circle at 35% 30%, rgba(255,255,248,.8) 0 12%, var(--su-reed) 55%, rgba(156,207,169,.25) 100%); opacity:.85;',
'  transition:transform 900ms var(--su-drift);}',
'.d-su .su-drops em:nth-child(1){left:11px; top:12px;} .d-su .su-drops em:nth-child(2){left:19px; top:15px; transform:scale(.8);} .d-su .su-drops em:nth-child(3){left:13px; top:20px; transform:scale(.65);}',
'.d-su .is-open .su-drops em:nth-child(1){transform:translate(-2px,-3px);} .d-su .is-open .su-drops em:nth-child(2){transform:translate(3px,0) scale(.8);} .d-su .is-open .su-drops em:nth-child(3){transform:translate(-1px,4px) scale(.65);}',
'.d-su .su-cnt{color:var(--su-ink-3); font-weight:400;}',
'.d-su .su-preview{transition:opacity 500ms var(--su-drift), max-height 800ms var(--su-drift); max-height:20px; overflow:hidden; white-space:nowrap; text-overflow:ellipsis;}',
'.d-su .is-open .su-preview{opacity:0; max-height:0;}',
'.d-su .su-stackbody{height:0; overflow:hidden; transition:height 850ms var(--su-drift);}',
'.d-su .su-rows{padding:0 0 8px;}',
'.d-su .su-row{display:flex; align-items:center; gap:12px; height:44px; padding:0 16px 0 8px; opacity:0; transform:translateY(-8px) rotate(-.8deg);',
'  transform-origin:20% 50%; transition:opacity 600ms var(--su-drift), transform 1000ms var(--su-drift); transition-delay:0ms;}',
'.d-su .is-open .su-row{opacity:1; transform:none; transition-delay:calc(var(--i) * 80ms + 140ms);}',
'.d-su .su-row span{font:400 15px/20px var(--su-text); color:var(--su-ink-1); transition:color 900ms var(--su-drift);}',
'.d-su .su-row.is-done span{color:var(--su-ink-3);}',

/* stage */
'.d-su .su-stage{transform:translateY(-10px);}',
'.d-su .su-stage.is-on{transform:none;}',
'.d-su .su-lyrics{position:absolute; left:96px; right:24px; top:200px; transition:opacity 900ms var(--su-sink), transform 1100ms var(--su-sink), filter 900ms var(--su-sink);}',
'.d-su .su-lyrics.is-leaving{opacity:0; transform:translateY(24px); filter:blur(6px);}',
'.d-su .su-line{margin:0 0 20px; font:300 28px/36px var(--su-display); letter-spacing:-.012em; color:var(--su-ink-1);',
'  transition:opacity 1000ms var(--su-drift), color 1000ms var(--su-drift);}',
'.d-su .su-line.past{opacity:.44;} .d-su .su-line.past2{opacity:.24;}',
'.d-su .su-w{display:inline-block; opacity:0; transform:translateY(.34em); filter:blur(5px);',
'  transition:opacity 650ms var(--su-drift), transform 850ms var(--su-drift), filter 700ms var(--su-drift);}',
'.d-su .su-w.in{opacity:1; transform:none; filter:none;}',
'.d-su .su-catch{background-image:linear-gradient(90deg, rgba(196,232,190,0), rgba(196,232,190,.17) 6%, rgba(239,226,174,.21) 94%, rgba(239,226,174,0));',
'  background-repeat:no-repeat; background-size:0% 52%; background-position:0 82%; border-radius:6px;',
'  transition:background-size 1200ms var(--su-drift), color 900ms var(--su-drift), text-shadow 700ms var(--su-drift);}',
'.d-su .su-catch.on{background-size:100% 52%; color:#f3ecd0;}',
'.d-su .su-catch.glint{text-shadow:0 0 18px rgba(239,226,174,.55);}',
'.d-su .su-lyrics.is-sorted .su-line{opacity:1;}',
'.d-su .su-lyrics.is-sorted .su-w.in{opacity:.2; transition-duration:1400ms;}',
'.d-su .su-lyrics.is-sorted .su-catch .su-w.in{opacity:1;}',
'.d-su .su-say{margin-top:32px; font:400 20px/28px var(--su-display); color:var(--su-jade); opacity:0; transform:translateY(10px); filter:blur(4px);',
'  transition:opacity 800ms var(--su-drift), transform 1000ms var(--su-drift), filter 800ms var(--su-drift);}',
'.d-su .su-say.in{opacity:1; transform:none; filter:none;}',
'.d-su .su-tools{position:absolute; left:0; right:0; bottom:40px; display:flex; justify-content:center; gap:24px; font:500 13px/20px var(--su-text); color:var(--su-ink-3);}',
'.d-su .su-tools span{padding:8px 4px;}',

/* question scene */
'.d-su .su-shell{position:absolute; border-radius:var(--su-r-pop); pointer-events:none; opacity:0;',
'  background:linear-gradient(170deg, rgba(20,52,42,.62), rgba(8,24,20,.66));',
'  -webkit-backdrop-filter:blur(16px) saturate(1.15); backdrop-filter:blur(16px) saturate(1.15);',
'  box-shadow:inset 0 1px 0 rgba(235,255,245,.16), inset 0 0 0 1px rgba(214,238,219,.05), 0 36px 60px -28px rgba(0,0,0,.7);}',
'.d-su .su-pop{position:absolute; left:24px; right:24px; top:176px; padding:24px 24px 16px; opacity:0; transform:translateY(8px);',
'  transition:opacity 600ms var(--su-drift), transform 900ms var(--su-drift);}',
'.d-su .su-pop.in{opacity:1; transform:none; transition-delay:260ms;}',
'.d-su .su-poptitle{font:400 26px/32px var(--su-display); letter-spacing:-.015em; color:var(--su-ink-1);}',
'.d-su .su-popmeta{margin-top:4px; font:400 15px/20px var(--su-text); color:var(--su-ink-2);}',
'.d-su .su-popmeta b{font-weight:500; color:var(--su-ink-1); font-variant-numeric:tabular-nums;}',
'.d-su .su-share{margin-top:24px; display:flex; gap:4px;}',
'.d-su .su-seg{position:relative;}',
'.d-su .su-seg em{display:block; height:8px; border-radius:4px; background:rgba(166,200,211,.16); box-shadow:inset 0 0 0 1px rgba(166,200,211,.12); overflow:hidden; position:relative;}',
'.d-su .su-seg.today em{background:rgba(239,226,174,.16);}',
'.d-su .su-seg.today em::after{content:""; position:absolute; inset:0; width:var(--fill,100%); border-radius:4px;',
'  background:linear-gradient(90deg,#d6efc6,var(--su-sun)); box-shadow:0 0 10px rgba(239,226,174,.45); transition:width 1200ms var(--su-drift);}',
'.d-su .su-seg span{display:block; margin-top:4px; font:500 11px/16px var(--su-text); color:var(--su-ink-3); letter-spacing:.02em;}',
'.d-su .su-seg.today span{color:var(--su-ink-1);}',
'.d-su .su-psteps{margin-top:16px;}',
'.d-su .su-pstep{display:flex; align-items:center; gap:8px; height:36px; font:400 15px/20px var(--su-text); color:var(--su-ink-1);}',
'.d-su .su-pstep i{flex:none; width:18px; height:18px; margin:0 4px 0 1px; border-radius:50%; box-shadow:inset 0 0 0 1.5px color-mix(in srgb, var(--su-mist) 70%, transparent);}',
'.d-su .su-pstep.done{color:var(--su-ink-3);}',
'.d-su .su-pstep.done i{box-shadow:none; background:radial-gradient(circle at 34% 30%, rgba(255,255,248,.9) 0 9%, var(--su-mist) 50%, #33525a 100%); opacity:.7;}',
'.d-su .su-pstep small{margin-left:auto; font:500 12px/16px var(--su-text); color:var(--su-sun); opacity:.85;}',
'.d-su .su-q{position:absolute; right:88px; left:40px; top:486px; text-align:right; font:400 22px/28px var(--su-display); letter-spacing:-.01em; color:var(--su-ink-1);',
'  opacity:0; transform:translateY(8px); filter:blur(4px); transition:opacity 600ms var(--su-drift), transform 900ms var(--su-drift), filter 700ms var(--su-drift);}',
'.d-su .su-q.in{opacity:1; transform:none; filter:none;}',
'.d-su .su-q.reply{color:var(--su-jade);}',
'.d-su .su-menu{position:absolute; left:56px; right:88px; top:532px; display:flex; flex-direction:column; gap:3px;}',
'.d-su .su-opt{position:relative; display:block; width:100%; height:52px; padding:0 20px; text-align:left; overflow:hidden;',
'  font:500 17px/24px var(--su-text); color:var(--su-ink-1); border-radius:var(--su-r-join);',
'  background:linear-gradient(180deg, rgba(205,238,220,.085), rgba(205,238,220,.05));',
'  -webkit-backdrop-filter:blur(10px); backdrop-filter:blur(10px);',
'  box-shadow:inset 0 1px 0 rgba(235,255,245,.09);',
'  opacity:0; transform:translateY(10px); transition:opacity 600ms var(--su-drift), transform 900ms var(--su-drift), filter 600ms var(--su-drift);}',
'.d-su .su-opt:first-child{border-top-left-radius:var(--su-r-leaf); border-top-right-radius:var(--su-r-leaf);}',
'.d-su .su-opt:last-child{border-bottom-left-radius:var(--su-r-leaf); border-bottom-right-radius:var(--su-r-leaf);}',
'.d-su .su-menu.in .su-opt{opacity:1; transform:none; transition-delay:calc(var(--i) * 90ms + 380ms);}',
'.d-su .su-opt b{position:relative; font-weight:inherit; display:inline-block; transition:opacity 420ms var(--su-drift), transform 700ms var(--su-drift), filter 420ms;}',
'.d-su .su-menu.is-swap .su-opt b{opacity:0; transform:translateY(8px); filter:blur(4px); transition-duration:300ms;}',
'.d-su .su-menu.in:not(.is-swap) .su-opt b{transition-delay:calc(var(--i) * 70ms);}',
'.d-su .su-menu.is-chosen .su-opt:not(.chosen){opacity:.28; transition-delay:0ms;}',
'.d-su .su-fill{position:absolute; width:40px; height:40px; margin:-20px 0 0 -20px; border-radius:50%; pointer-events:none;',
'  background:radial-gradient(circle, rgba(239,232,180,.34), rgba(200,236,196,.16) 55%, rgba(200,236,196,0) 72%);',
'  transform:scale(0); animation:su-fill 1000ms var(--su-drift) forwards;}',
'@keyframes su-fill{to{transform:scale(14);}}',
'.d-su .su-or{position:absolute; right:88px; top:706px; font:500 13px/20px var(--su-text); color:var(--su-ink-3); opacity:0; transition:opacity 800ms var(--su-drift) 900ms;}',
'.d-su .su-ask.is-on .su-or{opacity:1;}',

/* bot */
'.d-su .su-bot{position:absolute; left:0; top:0; width:128px; height:128px; pointer-events:none; will-change:transform; z-index:5;}',
'.d-su .su-bot canvas{width:128px; height:128px; display:block;}',
'.d-su .su-bothit{position:absolute; left:36px; top:36px; width:56px; height:56px; border-radius:50%; pointer-events:auto; cursor:pointer;}',

/* reduced motion: a still, lit pool */
'.d-su .su-still *, .d-su .su-still *::before, .d-su .su-still *::after{transition-duration:1ms !important; animation-duration:1ms !important; transition-delay:0ms !important;}'
].join('\n');

var HTML = [
'<div class="su-wrap" lang="tr">',
' <canvas class="su-water" aria-hidden="true"></canvas><div class="su-fallback"></div>',
' <div class="su-scene su-home" data-scene="ev"><div class="su-scroll">',
'  <header class="su-head">',
'   <div class="su-date">Cumartesi, 28 Kasım</div>',
'   <h1 class="su-hello">Bugün beş şey sende.</h1>',
'   <div class="su-sub">Yedi şey daha <span class="su-held">bende</span>.</div>',
'   <div class="su-day">',
'    <div class="su-dayline"><i class="su-now"></i><i class="su-tick" style="left:56.25%"></i><i class="su-tick" style="left:68.75%"></i></div>',
'    <div class="su-daytext"><span style="left:0"><b>17:00</b>Grup toplantısı</span><span style="right:0"><b>19:00</b>Coffs</span></div>',
'   </div>',
'  </header>',
'  <div class="su-flow">',
'   <div class="su-leaf su-work" data-lens="22" data-mark style="--tag:var(--su-lotus)"><button class="su-mark" aria-label="Bitti"></button>',
'    <div class="su-body"><div class="su-title">Fizik lab raporu</div><div class="su-meta">bu gece 23:59<span class="su-beads"><em></em><em></em></span><i>2 adım</i></div></div></div>',
'   <div class="su-leaf su-share-leaf" data-lens="22" data-mark style="--tag:var(--su-mist)"><button class="su-mark" aria-label="Bitti"></button>',
'    <div class="su-body"><div class="su-title">Literatür özeti</div><div class="su-meta">Dönem projesi <i>·</i> bugün 3 saat</div></div>',
'    <div class="su-mini"><em style="flex:3"></em><em style="flex:3"></em><em style="flex:3"></em><em style="flex:3"></em><em style="flex:2"></em></div></div>',
'   <div class="su-stackwrap"><i class="su-sliver s2"></i><i class="su-sliver"></i>',
'    <div class="su-leaf su-stack" data-lens="22" style="--tag:var(--su-reed)">',
'     <div class="su-stackhead"><div class="su-drops"><em></em><em></em><em></em></div>',
'      <div class="su-body"><div class="su-title">Ev <span class="su-cnt">· 3</span></div><div class="su-meta su-preview">Duş, Masayı topla, Çamaşır</div></div></div>',
'     <div class="su-stackbody"><div class="su-rows">',
'      <div class="su-row" style="--i:0" data-mark><button class="su-mark" aria-label="Bitti"></button><span>Duş</span></div>',
'      <div class="su-row" style="--i:1" data-mark><button class="su-mark" aria-label="Bitti"></button><span>Masayı topla</span></div>',
'      <div class="su-row" style="--i:2" data-mark><button class="su-mark" aria-label="Bitti"></button><span>Çamaşır</span></div>',
'     </div></div>',
'    </div></div>',
'   <div class="su-leaf su-small" data-lens="22" data-mark style="--tag:var(--su-pollen)"><button class="su-mark" aria-label="Bitti"></button>',
'    <div class="su-body"><div class="su-title">Market</div></div></div>',
'  </div>',
' </div></div>',
' <div class="su-scene su-stage" data-scene="sahne"><div class="su-lyrics"></div>',
'  <div class="su-tools"><span>klavye</span><span>bitir</span></div></div>',
' <div class="su-scene su-ask" data-scene="soru">',
'  <div class="su-shell" data-lens="28"></div>',
'  <div class="su-pop">',
'   <div class="su-poptitle">Dönem projesi</div>',
'   <div class="su-popmeta">Cuma teslim · <b class="su-hours">6</b>/20 saat</div>',
'   <div class="su-share">',
'    <div class="su-seg today" style="flex:3"><em></em><span>bugün</span></div>',
'    <div class="su-seg" style="flex:3"><em></em><span>paz</span></div>',
'    <div class="su-seg" style="flex:3"><em></em><span>pzt</span></div>',
'    <div class="su-seg" style="flex:3"><em></em><span>sal</span></div>',
'    <div class="su-seg" style="flex:2"><em></em><span>çar</span></div>',
'   </div>',
'   <div class="su-psteps">',
'    <div class="su-pstep done"><i></i>Kaynak listesi</div>',
'    <div class="su-pstep"><i></i>Literatür özeti<small>bugün</small></div>',
'    <div class="su-pstep"><i></i>Yöntem taslağı</div>',
'   </div>',
'  </div>',
'  <div class="su-q"></div>',
'  <div class="su-menu">',
'   <button class="su-opt" data-lens="22" style="--i:0"><b></b></button>',
'   <button class="su-opt" data-lens="5" style="--i:1"><b></b></button>',
'   <button class="su-opt" data-lens="22" style="--i:2"><b></b></button>',
'  </div>',
'  <div class="su-or">ya da söyle</div>',
' </div>',
' <div class="su-bot"><canvas></canvas><div class="su-bothit"></div></div>',
'</div>'
].join('');

/* ---------- water shader ---------- */
var VS = 'attribute vec2 a; void main(){ gl_Position = vec4(a,0.,1.); }';
var FS = [
'precision highp float;',
'uniform vec2 uRes; uniform float uScale; uniform float uT;',
'uniform vec4 uRect[10]; uniform vec4 uPar[10]; uniform vec4 uRip[6];',
'uniform float uDim; uniform float uGlow; uniform vec2 uBot; uniform float uFocus;',
'float sdRB(vec2 p, vec2 b, float r){ vec2 q = abs(p) - b + r; return length(max(q,0.)) + min(max(q.x,q.y),0.) - r; }',
'float caustic(vec2 p, float t){',
'  vec2 i = p; float c = 1.0; float inten = .005;',
'  for (int n = 0; n < 4; n++) {',
'    float tt = t * (1.0 - (3.5 / float(n + 1)));',
'    i = p + vec2(cos(tt - i.x) + sin(tt + i.y), sin(tt - i.y) + cos(tt + i.x));',
'    c += 1.0 / length(vec2(p.x / (sin(i.x + tt) / inten), p.y / (cos(i.y + tt) / inten)));',
'  }',
'  c /= 4.0; c = 1.17 - pow(c, 1.4);',
'  return clamp(pow(abs(c), 8.0), 0., 1.6);',
'}',
'void main(){',
'  vec2 fc = gl_FragCoord.xy / uScale;',
'  vec2 p = vec2(fc.x, uRes.y - fc.y);',
'  float depth = clamp(p.y / uRes.y, 0., 1.);',
'  vec2 q = p; float ring = 0.;',
'  for (int k = 0; k < 6; k++) {',
'    vec4 r = uRip[k]; if (r.w <= 0.0) continue;',
'    float age = uT - r.z; if (age < 0.0 || age > 4.5) continue;',
'    vec2 d = p - r.xy; float dist = length(d) + .001;',
'    float x = dist - age * 105.0;',
'    float env = exp(-x * x / 1400.0) * exp(-age * 0.85) * r.w * smoothstep(0., .25, age);',
'    float w = sin(x * 0.085);',
'    q += d / dist * w * env * 10.0; ring += w * env;',
'  }',
'  float inside = 0.; float rim = 0.; float shadow = 0.;',
'  for (int k = 0; k < 10; k++) {',
'    vec4 R = uRect[k]; vec4 P = uPar[k]; if (P.y <= 0.001) continue;',
'    vec2 hb = R.zw * .5; vec2 c = R.xy + hb;',
'    float sd = sdRB(p - c, hb, P.x);',
'    float sdS = sdRB(p - c - vec2(0., 12.), hb + vec2(2., 0.), P.x);',
'    if (sd > 0.) shadow = max(shadow, (1. - smoothstep(-10., 30., sdS)) * P.y);',
'    if (sd < 0.) {',
'      float e = smoothstep(-18., 0., sd);',
'      vec2 dir = (p - c) / max(hb, vec2(1.));',
'      q = mix(q, c + (q - c) * 0.78, P.y) - dir * e * e * 14.0 * P.y;',
'      inside = max(inside, P.y);',
'    }',
'    float rw = exp(-pow((sd + 1.0) / 1.3, 2.));',
'    float topw = 0.35 + 0.65 * clamp(0.5 - (p.y - c.y) / (hb.y * 2.0), 0., 1.);',
'    rim = max(rim, rw * topw * P.y);',
'  }',
'  float t = uT * 0.16;',
'  float sc = mix(150.0, 230.0, depth);',
'  vec2 cp = q / sc * 6.2831 + vec2(t * 0.35, -t * 0.2) - 250.0;',
'  float ca = caustic(cp, t);',
'  float ca2 = caustic(cp * 0.55 + 31.0, t * 0.7 + 4.0);',
'  vec3 top = vec3(0.078, 0.176, 0.145); vec3 mid = vec3(0.027, 0.078, 0.064); vec3 bot = vec3(0.010, 0.027, 0.024);',
'  vec3 col = mix(top, mid, smoothstep(0.0, 0.48, depth)); col = mix(col, bot, smoothstep(0.42, 1.0, depth));',
'  vec2 sp = (p - vec2(uRes.x * 0.30, -60.0)) / vec2(300.0, 360.0);',
'  float sun = exp(-dot(sp, sp));',
'  float breath = 0.5 + 0.5 * sin(uT * 0.45);',
'  col += vec3(0.16, 0.22, 0.15) * sun * (0.55 + uGlow * (0.25 + 0.25 * breath));',
'  float ang = p.x * 0.93 + p.y * 0.36;',
'  float rays = pow(0.5 + 0.5 * sin(ang * 0.017 + sin(p.y * 0.004 + t * 0.8) * 1.4 + t * 0.7), 6.) * 0.65',
'             + pow(0.5 + 0.5 * sin(ang * 0.043 - t * 1.1 + 1.3), 10.) * 0.45;',
'  rays *= (1.0 - smoothstep(0.0, 0.72, depth)) * (0.6 + 0.4 * sun);',
'  float camt = mix(0.62, 0.09, smoothstep(0.0, 0.9, depth)) * (1.0 - inside * 0.6) * (1.0 + uGlow * 0.25 * breath);',
'  vec3 cc = mix(vec3(0.58, 0.86, 0.70), vec3(0.95, 0.88, 0.62), 0.5 + 0.5 * sin(p.x * 0.007 - p.y * 0.003 + t * 1.3));',
'  col += cc * (ca * 0.42 + ca2 * 0.18) * camt;',
'  float surf = exp(-p.y / 70.0);',
'  col += vec3(0.30, 0.42, 0.33) * surf * (0.18 + 0.22 * ca2);',
'  col += vec3(0.42, 0.62, 0.50) * rays * 0.055;',
'  col += vec3(0.55, 0.78, 0.66) * ring * 0.03;',
'  col *= 1.0 - shadow * 0.42;',
'  col = mix(col, col * 0.84 + vec3(0.010, 0.022, 0.018), inside);',
'  col += vec3(0.76, 0.93, 0.84) * rim * 0.24;',
'  vec2 bp = (p - uBot) / vec2(30.0, 9.0);',
'  col += vec3(0.95, 0.88, 0.58) * exp(-dot(bp, bp)) * uFocus * (0.10 + 0.05 * ca2);',
'  col *= uDim;',
'  vec2 vg = (p / uRes - 0.5) * vec2(1.1, 0.9);',
'  col *= 1.0 - dot(vg, vg) * 0.55;',
'  float g = fract(sin(dot(gl_FragCoord.xy + fract(uT * 0.37) * 97.0, vec2(12.9898, 78.233))) * 43758.5453);',
'  col += (g - 0.5) * 0.02;',
'  gl_FragColor = vec4(max(col, 0.0), 1.0);',
'}'
].join('\n');

/* ---------- helpers ---------- */
function bez(x1, y1, x2, y2) {
  var cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx;
  var cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by;
  return function (x) {
    if (x <= 0) return 0; if (x >= 1) return 1;
    var t = x;
    for (var i = 0; i < 7; i++) {
      var xt = ((ax * t + bx) * t + cx) * t - x, d = (3 * ax * t + 2 * bx) * t + cx;
      if (Math.abs(d) < 1e-6) break; t = Math.min(1, Math.max(0, t - xt / d));
    }
    return ((ay * t + by) * t + cy) * t;
  };
}
var DRIFT = bez(.22, .61, .24, 1), FLOAT = bez(.45, 0, .12, 1);

var SCRIPT = [
  [['Ya şimdi,'], ['algoritma ödevi pazara kadar,', 1], ['unutmayayım.']],
  [['Akşam'], ["Coffs'ta çalışırım", 1], ['herhalde.']],
  [['Ha bir de'], ['sticker alacaktım', 1], ['kaç haftadır.']]
];
var STEP1 = { q: 'Bugünkü payı ne yapalım?', opts: [
  { t: 'Bitti', say: 'Tamam, bugünkü pay kapandı.', fill: 100, hours: 9 },
  { t: '1 saat yaptım', say: 'Tamam, bir saati yazdım.', fill: 33, hours: 7 },
  { t: 'Bugün değil', next: true }] };
var STEP2 = { q: 'Ne zamana bırakalım?', opts: [
  { t: 'Yarına', say: 'Tamam, yarına bıraktım.' },
  { t: 'Bir gün seç', say: 'Tamam, günü birlikte seçeriz.' },
  { t: 'Sonra', say: 'Tamam, ben tutuyorum.' }] };

OLD.list.push({
  id: 'su', name: 'Su',
  idea: 'Ferahlık durgun su gibi: derin yeşil-siyah bir havuzun altından yukarıdaki yavaş ışığa bakıyorsun, şeyler yaprak gibi yüzeyde yüzüp duruluyor.',
  words: {
    color: 'yeşil-siyah derinlik, yukarıdan süzülen soluk altın-yeşim ışık, gölet renkleri: saz, polen, nilüfer, sis, süsen',
    type: 'Avenir Next: büyük ve ince başlık (su yüzeyi gibi hafif), sakin orta ağırlıkta metin',
    motion: 'akışkan: uzun kuyruklu yavaşlama, sürüklenme, dokunduğun yerden yayılan halka',
    sound: 'derin suya düşen tek damla: alçak, yumuşak, kısa yankı; sesler giderek seyrekleşir',
    haptic: 'yumuşak tek dokunuş ve ardından daha hafif bir yankı (damla ve halkası)',
    bot: 'bir su damlası: hareket ederken uzayıp kuyruk bırakır, dururken yuvarlanır; içinde ışık toplar'
  },
  plus: [
    'Arka plan gerçek bir yer: yukarıdan giren ışık boş üst üçte biri anlamlı kılıyor.',
    'Kartlar altlarındaki ışığı kırıyor; dokununca su halka halka yayılıyor, ödül fiziksel.',
    'Damla bot hareket ederken uzuyor, dururken titreyip yuvarlanıyor; durum sözsüz okunuyor.'
  ],
  minus: [
    'Shader en pahalı yön; eski cihazlarda pil ve ısı için ayar ister.',
    'Işık metnin altından geçerken okunurluk kartın içindeki karartmaya bağlı.',
    'Su fikri çok sakin; hafif oyunculuk anları daha az görünür.'
  ],
  ask: 'Arka plandaki ışık hep hafifçe hareket etsin mi, yoksa sen dokunana kadar neredeyse dursun mu?',
  css: CSS,

  mount: function (root) {
    var reduce = false;
    try { reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) {}
    root.innerHTML = HTML;
    var $ = function (s) { return root.querySelector(s); };
    var $$ = function (s) { return Array.prototype.slice.call(root.querySelectorAll(s)); };
    var wrap = $('.su-wrap');
    if (reduce) wrap.classList.add('su-still');
    var scenes = { ev: $('.su-home'), sahne: $('.su-stage'), soru: $('.su-ask') };
    var home = scenes.ev, stage = scenes.sahne, ask = scenes.soru;
    var lyr = $('.su-lyrics'), shell = $('.su-shell'), pop = $('.su-pop');
    var qEl = $('.su-q'), menu = $('.su-menu'), opts = $$('.su-opt');
    var shareLeaf = $('.su-share-leaf'), scroller = $('.su-scroll');
    var dead = false, scene = 'ev', clock = 0, last = 0, raf = 0, running = false, visible = true;
    var W = 390, H = 780;

    /* ---- scheduler on our own clock (stops when off-screen) ---- */
    var tasks = [], gen = 0;
    function later(ms, fn) { tasks.push({ at: clock + ms / 1000, fn: fn, g: gen }); }
    function runTasks() {
      for (var i = 0; i < tasks.length; i++) {
        var k = tasks[i];
        if (k.g !== gen) { tasks.splice(i--, 1); continue; }
        if (clock >= k.at) { tasks.splice(i--, 1); k.fn(); }
      }
    }
    var tweens = [];
    function tween(dur, ease, fn, done) {
      var tw = { s: clock, d: dur / 1000, e: ease, fn: fn, done: done };
      if (reduce) { fn(1); if (done) done(); return tw; }
      tweens.push(tw); return tw;
    }
    function runTweens() {
      for (var i = 0; i < tweens.length; i++) {
        var tw = tweens[i], u = Math.min(1, (clock - tw.s) / tw.d);
        tw.fn(tw.e(u));
        if (u >= 1) { tweens.splice(i--, 1); if (tw.done) tw.done(); }
      }
    }

    /* ---- geometry relative to root (works if the host scales us) ---- */
    var RR = null, kx = 1;
    function measureRoot() { RR = root.getBoundingClientRect(); kx = RR.width ? root.offsetWidth / RR.width : 1; }
    function rel(el) {
      var r = el.getBoundingClientRect();
      return { x: (r.left - RR.left) * kx, y: (r.top - RR.top) * kx, w: r.width * kx, h: r.height * kx };
    }

    /* ---- water ---- */
    var cv = $('.su-water'), gl = null, prog, U = {}, scale = 1;
    try { gl = cv.getContext('webgl', { antialias: false, alpha: false, depth: false, stencil: false, powerPreference: 'low-power' }); } catch (e) {}
    function sh(type, src) { var s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; }
    if (gl) {
      try {
        prog = gl.createProgram();
        gl.attachShader(prog, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, FS));
        gl.linkProgram(prog); gl.useProgram(prog);
        var buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
        gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
        var al = gl.getAttribLocation(prog, 'a'); gl.enableVertexAttribArray(al); gl.vertexAttribPointer(al, 2, gl.FLOAT, false, 0, 0);
        ['uRes', 'uScale', 'uT', 'uRect', 'uPar', 'uRip', 'uDim', 'uGlow', 'uBot', 'uFocus'].forEach(function (n) {
          U[n] = gl.getUniformLocation(prog, n) || gl.getUniformLocation(prog, n + '[0]'); });
      } catch (e) { gl = null; }
    }
    if (!gl) wrap.classList.add('su-nogl');
    function resize() {
      measureRoot();
      W = root.offsetWidth || 390; H = root.offsetHeight || 780;
      var dpr = Math.min(window.devicePixelRatio || 1, 2);
      scale = Math.max(0.6, dpr * 0.5);
      cv.width = Math.round(W * scale); cv.height = Math.round(H * scale);
      if (gl) gl.viewport(0, 0, cv.width, cv.height);
      dirty = true;
    }
    var rects = new Float32Array(40), pars = new Float32Array(40), rips = new Float32Array(24), ripI = 0;
    function ripple(x, y, amp) {
      rips[ripI * 4] = x; rips[ripI * 4 + 1] = y; rips[ripI * 4 + 2] = clock; rips[ripI * 4 + 3] = amp;
      ripI = (ripI + 1) % 6; dirty = true;
    }
    var lensEls = $$('[data-lens]').map(function (el) {
      return { el: el, r: +el.getAttribute('data-lens'), s: 0, sc: el.closest('.su-scene').getAttribute('data-scene') };
    });
    var askOn = false, shellBox = null;
    var water = { dim: 1, glow: 0, dimT: 1, glowT: 0, focus: 1 };
    var dirty = true;
    function lensTarget(L) {
      if (L.sc === 'ev') {
        if (scene !== 'ev') return 0;
        if (L.el.classList.contains('is-done')) return 0.4;
        return 1;
      }
      if (L.sc === 'soru') {
        if (!askOn) return 0;
        if (L.el === shell) return shellBox ? 1 : 0;
        if (menu.classList.contains('is-chosen') && !L.el.classList.contains('chosen')) return 0.3;
        return menu.classList.contains('in') ? 1 : 0;
      }
      return 0;
    }
    function drawWater(dt) {
      if (!gl) return;
      measureRoot();
      var n = 0, a = 1 - Math.exp(-dt * 4.5);
      for (var i = 0; i < lensEls.length && n < 10; i++) {
        var L = lensEls[i], tg = lensTarget(L);
        L.s += (tg - L.s) * (reduce ? 1 : a);
        if (L.s < 0.01) continue;
        var r = L.el === shell && shellBox ? shellBox : rel(L.el);
        if (r.w < 2 || r.h < 2) continue;
        rects[n * 4] = r.x; rects[n * 4 + 1] = r.y; rects[n * 4 + 2] = r.w; rects[n * 4 + 3] = r.h;
        pars[n * 4] = Math.min(L.r, r.h / 2, r.w / 2); pars[n * 4 + 1] = L.s; n++;
      }
      for (var j = n; j < 10; j++) pars[j * 4 + 1] = 0;
      water.dim += (water.dimT - water.dim) * (reduce ? 1 : 1 - Math.exp(-dt * 2.2));
      water.glow += (water.glowT - water.glow) * (reduce ? 1 : 1 - Math.exp(-dt * 1.5));
      gl.uniform2f(U.uRes, W, H); gl.uniform1f(U.uScale, scale); gl.uniform1f(U.uT, reduce ? 40.0 : clock + 40.0);
      gl.uniform4fv(U.uRect, rects); gl.uniform4fv(U.uPar, pars); gl.uniform4fv(U.uRip, rips);
      gl.uniform1f(U.uDim, water.dim); gl.uniform1f(U.uGlow, water.glow);
      gl.uniform2f(U.uBot, B.x, B.y + 40); gl.uniform1f(U.uFocus, water.focus);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
    }

    /* ---- bot: a droplet ---- */
    var botEl = $('.su-bot'), bcv = botEl.querySelector('canvas'), bctx = bcv.getContext('2d');
    var BS = 128, bdpr = Math.min(window.devicePixelRatio || 1, 2);
    bcv.width = BS * bdpr; bcv.height = BS * bdpr;
    var HOMEPOS = { x: 334, y: 718 }, STAGEPOS = { x: 52, y: 218 }, ASKPOS = { x: 342, y: 500 };
    var B = { x: HOMEPOS.x, y: HOMEPOS.y, px: HOMEPOS.x, py: HOMEPOS.y, s: 0, sv: 0, dx: 0, dy: -1,
      bob: 0, bv: 0, wob: 0.012, rest: 1, hang: 0, lx: -1.5, ly: 0, open: 1, eyeS: 1, happy: 0,
      st: 'idle', blinkAt: 3, blink: 0, travel: null };
    var EYES = {
      idle:   { lx: -1.6, ly: 0.4, open: 1, eyeS: 1, happy: 0, wob: 0.012, hang: 0 },
      listen: { lx: 2.6, ly: -0.6, open: 1.08, eyeS: 1.12, happy: 0, wob: 0.022, hang: 0 },
      think:  { lx: -2.4, ly: -3.2, open: 0.5, eyeS: 1, happy: 0, wob: 0.016, hang: 1 },
      speak:  { lx: 1.2, ly: 0, open: 1, eyeS: 1.05, happy: 1, wob: 0.02, hang: 0 },
      settle: { lx: 0, ly: 0.6, open: 0.2, eyeS: 1, happy: 0.6, wob: 0.01, hang: 0 },
      ask:    { lx: -2.4, ly: 1.4, open: 1, eyeS: 1.04, happy: 0, wob: 0.014, hang: 0 }
    };
    var thinkRip = 0;
    function setState(s) { B.st = s; dirty = true; }
    function nod(amt) { B.bv += amt; }
    function botTo(p, dur) {
      var ax = B.x, ay = B.y, bx = p.x, by = p.y;
      var dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy);
      if (len < 2) return;
      var nx = -dy / len, ny = dx / len, arc = Math.min(70, len * 0.12);
      if (reduce) { B.x = bx; B.y = by; return; }
      B.travel = tween(dur || 900, FLOAT, function (e) {
        var bow = Math.sin(Math.PI * e) * arc;
        B.x = ax + dx * e + nx * bow; B.y = ay + dy * e + ny * bow;
      }, function () { B.travel = null; });
    }
    function updateBot(dt) {
      if (reduce) { var T0 = EYES[B.st] || EYES.idle; for (var k0 in T0) B[k0] = T0[k0]; B.s = 0; return; }
      var vx = (B.x - B.px) / Math.max(dt, 1e-3), vy = (B.y - B.py) / Math.max(dt, 1e-3);
      B.px = B.x; B.py = B.y;
      var sp = Math.hypot(vx, vy);
      if (sp > 30) { var a = 1 - Math.exp(-dt * 10); B.dx += (vx / sp - B.dx) * a; B.dy += (vy / sp - B.dy) * a;
        var dl = Math.hypot(B.dx, B.dy) || 1; B.dx /= dl; B.dy /= dl; }
      var tg = Math.min(0.46, sp / 1300);
      B.sv += (-(B.s - tg) * 150 - B.sv * 10.5) * dt; B.s += B.sv * dt;
      B.bv += (-B.bob * 140 - B.bv * 11) * dt; B.bob += B.bv * dt;
      var T = EYES[B.st] || EYES.idle, f = 1 - Math.exp(-dt * 6);
      for (var k in T) B[k] += (T[k] - B[k]) * f;
      B.rest += ((sp > 40 ? 0 : 1) - B.rest) * (1 - Math.exp(-dt * 3));
      if (clock > B.blinkAt) { B.blink = 1; B.blinkAt = clock + 3 + Math.random() * 4; }
      if (B.blink > 0) B.blink = Math.max(0, B.blink - dt / 0.18);
      if (B.st === 'think' && clock > thinkRip) { thinkRip = clock + 0.85; ripple(B.x, B.y + 6, 0.3); }
    }
    function drawBot() {
      var c = bctx, R = 27, t = reduce ? 0 : clock;
      c.setTransform(bdpr, 0, 0, bdpr, 0, 0); c.clearRect(0, 0, BS, BS);
      var floatY = reduce ? 0 : Math.sin(t * 0.9) * 2.2 * B.rest + B.bob, floatX = reduce ? 0 : Math.sin(t * 0.47) * 1.0 * B.rest;
      botEl.style.transform = 'translate(' + (B.x - BS / 2 + floatX).toFixed(2) + 'px,' + (B.y - BS / 2 + floatY).toFixed(2) + 'px)';
      c.translate(BS / 2, BS / 2);
      var s = B.s, dx = B.dx, dy = B.dy, hangW = B.hang * (0.6 + 0.4 * Math.sin(t * 1.6));
      // light the drop casts below itself (it is a lens)
      var gy = R + 14 - floatY * 0.4;
      var fg = c.createRadialGradient(0, gy, 0, 0, gy, R);
      fg.addColorStop(0, 'rgba(242,228,170,' + (0.2 * B.rest + 0.04) + ')'); fg.addColorStop(1, 'rgba(242,228,170,0)');
      c.fillStyle = fg; c.save(); c.translate(0, gy); c.scale(1, 0.24); c.beginPath(); c.arc(0, 0, R * 0.95, 0, 6.2832); c.fill(); c.restore();
      // shape
      var N = 44, P = [];
      for (var i = 0; i < N; i++) {
        var th = i / N * 6.28318;
        var r = R * (1 + B.wob * (0.6 * Math.sin(3 * th + t * 2.1) + 0.4 * Math.sin(5 * th - t * 1.7)) + 0.012 * Math.sin(2 * th + t * 0.8));
        var x = Math.cos(th) * r, y = Math.sin(th) * r;
        if (y > 0) { y *= 1 - 0.07 * B.rest; x *= 1 + 0.05 * B.rest * (y / R); }
        if (y < 0) { x *= 1 - 0.1 * hangW * (-y / R); y *= 1 + 0.08 * hangW; }
        else y *= 1 + 0.1 * hangW;
        var A = x * dx + y * dy, Bb = -x * dy + y * dx, k2 = 1 + s;
        A *= k2; Bb /= Math.sqrt(Math.max(0.55, k2));
        if (A < 0 && s > 0) { var u = -A / (R * k2); A -= s * R * 1.25 * Math.pow(u, 3); Bb *= 1 - s * 0.7 * u * u; }
        P.push([A * dx - Bb * dy, A * dy + Bb * dx]);
      }
      c.beginPath(); c.moveTo(P[0][0], P[0][1]);
      for (i = 0; i < N; i++) {
        var p0 = P[(i + N - 1) % N], p1 = P[i], p2 = P[(i + 1) % N], p3 = P[(i + 2) % N];
        c.bezierCurveTo(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6, p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1]);
      }
      c.closePath();
      var g = c.createRadialGradient(-R * 0.35, -R * 0.45, 1, 0, 0, R * 1.3);
      g.addColorStop(0, 'rgba(234,249,238,0.97)'); g.addColorStop(0.38, 'rgba(176,221,199,0.95)');
      g.addColorStop(0.78, 'rgba(92,152,130,0.93)'); g.addColorStop(1, 'rgba(44,92,78,0.92)');
      c.fillStyle = g; c.fill();
      c.save(); c.clip();
      // light gathers at the bottom of a drop lit from above
      var ly = R * 0.62 + Math.sin(t * 0.7) * 1.5;
      var g2 = c.createRadialGradient(R * 0.08, ly, 0, R * 0.08, ly, R * 0.8);
      g2.addColorStop(0, 'rgba(252,238,182,0.85)'); g2.addColorStop(0.5, 'rgba(240,226,166,0.32)'); g2.addColorStop(1, 'rgba(240,226,166,0)');
      c.fillStyle = g2; c.fillRect(-R * 2, -R * 2, R * 4, R * 4);
      // refracted caustic threads inside
      c.strokeStyle = 'rgba(250,255,240,0.22)'; c.lineWidth = 1.1;
      for (var q = 0; q < 2; q++) {
        var o = t * (0.35 + q * 0.2) + q * 2;
        c.beginPath();
        c.moveTo(-R, R * (0.15 + 0.25 * Math.sin(o)));
        c.quadraticCurveTo(0, R * (0.45 * Math.cos(o * 1.3) + 0.1), R, R * (0.2 + 0.2 * Math.sin(o * 0.8 + 1)));
        c.stroke();
      }
      c.restore();
      // rim: surface tension, lit from above
      var lg = c.createLinearGradient(0, -R, 0, R);
      lg.addColorStop(0, 'rgba(246,255,249,0.75)'); lg.addColorStop(0.5, 'rgba(246,255,249,0.12)'); lg.addColorStop(1, 'rgba(250,238,190,0.35)');
      c.strokeStyle = lg; c.lineWidth = 1.1; c.stroke();
      // specular
      c.save(); c.translate(-R * 0.42 + dx * s * R * 0.3, -R * 0.44 + dy * s * R * 0.3); c.rotate(-0.75);
      c.fillStyle = 'rgba(255,255,255,0.88)'; c.beginPath(); c.ellipse(0, 0, R * 0.2, R * 0.1, 0, 0, 6.2832); c.fill(); c.restore();
      c.fillStyle = 'rgba(255,255,255,0.55)'; c.beginPath(); c.arc(-R * 0.13, -R * 0.66, 1.5, 0, 6.2832); c.fill();
      // eyes
      var ex = B.lx + dx * s * R * 0.35, ey = -R * 0.02 + B.ly + dy * s * R * 0.35 + hangW * 1.5;
      var bl = B.blink > 0 ? Math.max(0.08, Math.abs(1 - 2 * B.blink)) : 1;
      var open = Math.max(0.08, B.open * bl), sep = R * 0.33;
      c.fillStyle = '#0c2a22'; c.strokeStyle = '#0c2a22'; c.lineCap = 'round';
      for (var sd = -1; sd <= 1; sd += 2) {
        var cx = ex + sd * sep;
        if (B.happy < 0.98) {
          c.save(); c.globalAlpha = 1 - B.happy; c.translate(cx, ey); c.rotate(sd * 0.12);
          var w = 4.4 * B.eyeS, h = Math.max(w * 0.5, 10 * B.eyeS * open);
          if (open < 0.3) h = 2.2;
          c.beginPath(); c.roundRect ? c.roundRect(-w / 2, -h / 2, w, h, w / 2) : c.rect(-w / 2, -h / 2, w, h); c.fill();
          c.restore();
        }
        if (B.happy > 0.02) {
          c.save(); c.globalAlpha = B.happy; c.lineWidth = 2.5;
          c.beginPath(); c.arc(cx, ey + 2.6, 3.6, Math.PI * 1.15, Math.PI * 1.85); c.stroke(); c.restore();
        }
      }
    }

    /* ---- home: marks, stack ---- */
    function settle(item, mark) {
      var done = !item.classList.contains('is-done');
      var m = rel(mark), cx = m.x + m.w / 2, cy = m.y + m.h / 2;
      if (done) {
        item.classList.add('is-done');
        ripple(cx, cy, 1.0);
        ['', ' two'].forEach(function (cl) {
          var rg = document.createElement('i'); rg.className = 'su-ring' + cl; mark.appendChild(rg);
          setTimeout(function () { rg.remove(); }, 1800);
        });
        if (item.classList.contains('su-leaf')) {
          item.classList.remove('is-settle'); void item.offsetWidth; item.classList.add('is-settle');
        }
        // the calm hand notices: a slow blink toward it, no praise
        if (scene === 'ev') {
          var keep = B.st; B.lx = (cx - B.x) / 60; B.ly = (cy - B.y) / 90; setState('settle'); nod(18);
          later(700, function () { if (B.st === 'settle') setState(keep === 'settle' ? 'idle' : keep); });
        }
      } else {
        item.classList.remove('is-done', 'is-settle');
        ripple(cx, cy, 0.4);
      }
    }
    $$('[data-mark] > .su-mark').forEach(function (mk) {
      mk.addEventListener('click', function (e) { e.stopPropagation(); settle(mk.parentNode, mk); });
    });
    var stackWrap = $('.su-stackwrap'), stack = $('.su-stack'), sbody = $('.su-stackbody'), srows = $('.su-rows');
    stack.addEventListener('click', function () {
      var open = !stackWrap.classList.contains('is-open');
      var r = rel(stack); ripple(r.x + 28, r.y + 32, 0.5);
      if (open) {
        stackWrap.classList.add('is-open'); stack.classList.add('is-open');
        sbody.style.height = srows.offsetHeight + 'px';
        later(500, function () {
          var sr = rel(stack), lim = H - 140;
          if (sr.y + sr.h > lim) smoothScroll(scroller.scrollTop + (sr.y + sr.h - lim));
        });
      } else {
        stackWrap.classList.remove('is-open'); stack.classList.remove('is-open');
        sbody.style.height = '0px';
        if (scroller.scrollTop > 0) later(200, function () { smoothScroll(0); });
      }
    });
    function smoothScroll(to) {
      var from = scroller.scrollTop;
      tween(1000, DRIFT, function (e) { scroller.scrollTop = from + (to - from) * e; });
    }

    /* ---- stage ---- */
    var lines = [], stageGen = 0;
    function buildLyrics() {
      lyr.innerHTML = ''; lines = [];
      SCRIPT.forEach(function (sent) {
        var p = document.createElement('p'); p.className = 'su-line';
        var words = [];
        sent.forEach(function (seg, si) {
          var host = p;
          if (seg[1]) { host = document.createElement('span'); host.className = 'su-catch'; p.appendChild(host); }
          seg[0].split(' ').forEach(function (w, wi, arr) {
            var sp = document.createElement('span'); sp.className = 'su-w'; sp.textContent = w;
            host.appendChild(sp); words.push({ el: sp, w: w, catchEl: seg[1] ? host : null, lastOfCatch: seg[1] && wi === arr.length - 1 });
            if (wi < arr.length - 1) host.appendChild(document.createTextNode(' '));
          });
          if (si < sent.length - 1) p.appendChild(document.createTextNode(' '));
        });
        lyr.appendChild(p); lines.push({ p: p, words: words });
      });
      var say = document.createElement('div'); say.className = 'su-say'; say.textContent = 'Tamam, üçü de bende.';
      lyr.appendChild(say);
    }
    function runStage() {
      gen++; var g = ++stageGen;
      lyr.classList.remove('is-leaving', 'is-sorted');
      buildLyrics();
      water.glowT = 1;
      setState('idle'); botTo(STAGEPOS, 950);
      if (reduce) {
        lines.forEach(function (L) { L.words.forEach(function (w) { w.el.classList.add('in'); if (w.catchEl) w.catchEl.classList.add('on'); }); });
        lyr.classList.add('is-sorted'); lyr.querySelector('.su-say').classList.add('in'); setState('speak'); return;
      }
      var t = 850;
      later(600, function () { setState('listen'); });
      lines.forEach(function (L, li) {
        later(t, function () {
          for (var j = 0; j < li; j++) { lines[j].p.classList.toggle('past', j === li - 1); lines[j].p.classList.toggle('past2', j < li - 1); }
        });
        L.words.forEach(function (w) {
          later(t, function () { w.el.classList.add('in'); nod(10 + Math.random() * 8); B.wob = 0.03; });
          if (w.lastOfCatch) later(t + 160, function () { w.catchEl.classList.add('on'); });
          t += 210 + w.w.length * 22 + (/[,.]$/.test(w.w) ? 260 : 0);
        });
        t += 520;
      });
      later(t, function () { setState('think'); thinkRip = clock; lyr.classList.add('is-sorted');
        lines.forEach(function (L) { L.p.classList.remove('past', 'past2'); }); });
      t += 1500;
      later(t, function () { setState('speak'); lyr.querySelector('.su-say').classList.add('in'); nod(-14); });
      $$('.su-catch').forEach(function (c, i) {
        later(t + 250 + i * 260, function () { c.classList.add('glint'); later(700, function () { c.classList.remove('glint'); }); });
      });
      later(t + 1500, function () { setState('settle'); ripple(B.x, B.y, 0.45); });
      later(t + 2300, function () { setState('idle'); water.glowT = 0.6; });
      later(t + 6200, function () { lyr.classList.add('is-leaving'); });
      later(t + 7300, function () { if (scene === 'sahne' && g === stageGen) runStage(); });
    }
    stage.addEventListener('click', function (e) {
      measureRoot(); ripple((e.clientX - RR.left) * kx, (e.clientY - RR.top) * kx, 0.6);
      runStage();
    });

    /* ---- question ---- */
    var step = STEP1, srcBox = null;
    function lerpBox(a, b, e) { return { x: a.x + (b.x - a.x) * e, y: a.y + (b.y - a.y) * e, w: a.w + (b.w - a.w) * e, h: a.h + (b.h - a.h) * e }; }
    function applyShell(bx) {
      shellBox = bx;
      shell.style.left = bx.x + 'px'; shell.style.top = bx.y + 'px'; shell.style.width = bx.w + 'px'; shell.style.height = bx.h + 'px';
    }
    function setMenu(st, first) {
      step = st;
      var fill = function () {
        opts.forEach(function (o, i) { o.querySelector('b').textContent = st.opts[i].t; o.classList.remove('chosen');
          var f = o.querySelector('.su-fill'); if (f) f.remove(); });
        menu.classList.remove('is-swap', 'is-chosen');
      };
      if (first) { fill(); return; }
      menu.classList.add('is-swap');
      qEl.classList.remove('in');
      later(reduce ? 0 : 340, function () { fill(); qEl.textContent = st.q; qEl.classList.remove('reply'); qEl.classList.add('in'); });
    }
    function enterAsk() {
      gen++;
      measureRoot();
      var target = rel(pop);
      target = { x: target.x, y: 176, w: target.w, h: pop.offsetHeight };
      srcBox = rel(shareLeaf);
      shareLeaf.classList.add('is-lift');
      askOn = true;
      shell.style.opacity = '1';
      ripple(srcBox.x + srcBox.w / 2, srcBox.y + srcBox.h / 2, 0.7);
      var a = srcBox;
      tween(850, DRIFT, function (e) { applyShell(lerpBox(a, target, e)); });
      pop.classList.add('in');
      setMenu(STEP1, true);
      qEl.textContent = STEP1.q; qEl.classList.remove('reply', 'in');
      resetShare();
      botTo(ASKPOS, 900); setState('idle');
      later(reduce ? 0 : 520, function () { qEl.classList.add('in'); setState('speak'); });
      later(reduce ? 0 : 700, function () { menu.classList.add('in'); });
      later(reduce ? 0 : 1500, function () { setState('ask'); });
    }
    function leaveAsk() {
      askOn = false;
      pop.classList.remove('in'); qEl.classList.remove('in'); menu.classList.remove('in', 'is-chosen', 'is-swap');
      if (shellBox) {
        measureRoot();
        var a = shellBox, b = rel(shareLeaf);
        tween(700, DRIFT, function (e) { applyShell(lerpBox(a, b, e)); shell.style.opacity = String(1 - Math.max(0, (e - 0.55) / 0.45)); },
          function () { shellBox = null; shareLeaf.classList.remove('is-lift'); });
        if (reduce) { shellBox = null; shareLeaf.classList.remove('is-lift'); }
      } else shareLeaf.classList.remove('is-lift');
    }
    function resetShare() {
      $('.su-seg.today').style.setProperty('--fill', '0%');
      $('.su-hours').textContent = '6';
    }
    opts.forEach(function (o, i) {
      o.addEventListener('click', function (e) {
        if (menu.classList.contains('is-swap') || menu.classList.contains('is-chosen')) return;
        var ch = step.opts[i];
        var r = o.getBoundingClientRect(), lx = (e.clientX - r.left) * kx, ly = (e.clientY - r.top) * kx;
        if (!e.clientX && !e.clientY) { lx = r.width * kx / 2; ly = r.height * kx / 2; }
        var ro = rel(o); ripple(ro.x + lx, ro.y + ly, 0.8);
        if (ch.next) { nod(10); setState('listen'); setMenu(STEP2); later(700, function () { setState('ask'); }); return; }
        var f = document.createElement('i'); f.className = 'su-fill'; f.style.left = lx + 'px'; f.style.top = ly + 'px'; o.appendChild(f);
        o.classList.add('chosen'); menu.classList.add('is-chosen');
        qEl.classList.remove('in');
        later(300, function () { qEl.textContent = ch.say; qEl.classList.add('reply', 'in'); setState('speak'); nod(-12); });
        if (ch.fill) later(400, function () { $('.su-seg.today').style.setProperty('--fill', ch.fill + '%'); $('.su-hours').textContent = ch.hours; });
        later(1400, function () { setState('settle'); });
        later(2600, function () { resetShare(); setState('ask'); setMenu(STEP1); });
      });
    });

    /* ---- scenes ---- */
    function setScene(name) {
      if (!scenes[name]) return;
      var prev = scene; scene = name; gen++;
      home.classList.toggle('is-on', name === 'ev');
      home.classList.toggle('is-under', name === 'soru');
      stage.classList.toggle('is-on', name === 'sahne');
      ask.classList.toggle('is-on', name === 'soru');
      water.dimT = name === 'soru' ? 0.72 : 1; water.glowT = name === 'sahne' ? 1 : 0;
      water.focus = name === 'sahne' ? 0.6 : 1;
      if (prev === 'soru' && name !== 'soru') leaveAsk();
      if (name === 'ev') { botTo(HOMEPOS, 950); setState('idle'); }
      if (name === 'sahne') runStage(); else { stageGen++; lyr.classList.add('is-leaving'); }
      if (name === 'soru') enterAsk();
      dirty = true;
    }
    $('.su-bothit').addEventListener('click', function (e) { e.stopPropagation(); if (scene === 'ev') setScene('sahne'); });
    root.addEventListener('pointerdown', function (e) {
      if (e.target.closest && e.target.closest('button, .su-stack')) return;
      measureRoot(); ripple((e.clientX - RR.left) * kx, (e.clientY - RR.top) * kx, 0.45);
    });

    /* ---- loop ---- */
    function frame(ts) {
      if (!running || dead) return;
      var dt = last ? Math.min(0.05, (ts - last) / 1000) : 0.016; last = ts;
      clock += dt;
      runTasks(); runTweens(); updateBot(dt);
      if (!reduce || dirty || tweens.length) { drawWater(dt); drawBot(); dirty = false; }
      raf = requestAnimationFrame(frame);
    }
    function start() { if (running || dead) return; running = true; last = 0; raf = requestAnimationFrame(frame); }
    function stop() { running = false; cancelAnimationFrame(raf); }
    function sync() { if (visible && !document.hidden) start(); else stop(); }
    var io = null;
    if ('IntersectionObserver' in window) {
      io = new IntersectionObserver(function (en) { visible = en[en.length - 1].isIntersecting; sync(); });
      io.observe(root);
    }
    var ro = null;
    if ('ResizeObserver' in window) { ro = new ResizeObserver(function () { resize(); }); ro.observe(root); }
    document.addEventListener('visibilitychange', sync);
    resize();
    home.classList.add('is-on');
    // first arrival: things float up and come to rest
    if (!reduce) {
      var arrive = $$('.su-head > *, .su-flow > *');
      arrive.forEach(function (el, i) {
        el.style.opacity = '0'; el.style.transform = 'translateY(16px) rotate(' + (i % 2 ? .5 : -.5) + 'deg)';
        el.style.transition = 'opacity 900ms var(--su-drift), transform 1400ms var(--su-drift)';
        el.style.transitionDelay = (200 + i * 90) + 'ms';
      });
      requestAnimationFrame(function () { requestAnimationFrame(function () {
        arrive.forEach(function (el) { el.style.opacity = ''; el.style.transform = ''; });
        setTimeout(function () { arrive.forEach(function (el) { el.style.transition = ''; el.style.transitionDelay = ''; }); }, 2600);
      }); });
    }
    sync();
    if (!running) { drawWater(0.016); drawBot(); }

    return {
      setScene: setScene,
      destroy: function () {
        dead = true; stop();
        if (io) io.disconnect(); if (ro) ro.disconnect();
        document.removeEventListener('visibilitychange', sync);
        if (gl) { var lc = gl.getExtension('WEBGL_lose_context'); if (lc) lc.loseContext(); }
        root.innerHTML = '';
      }
    };
  }
});
})();
