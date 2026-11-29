/* Offload İskelet — theme "Minimal".
   Feeling: a quiet dark room at dusk with one light that listens. Near-monochrome (one blue-violet hue,
   a whisper of warm pearl in the brightest light), exquisitely clean surfaces separated by light and
   space, never by texture. The light is the one expressive element: it rests in the empty top of the
   home, gathers toward the bot and breathes with your words, stills and narrows while it thinks,
   releases outward when things settle, dims and concentrates behind an opened thing, and opens up on
   the stage. The bot is made of the same light.
   Background: WebGL on its own canvas in layer.dom (core keeps a 2D context on layer.canvas), with a
   2D fallback. Grain is fine and static and doubles as dither, so the gradient never bands. */
(function () {
  'use strict';
  if (!window.OLI || !OLI.theme) return;

  // instances by root, so the motion hooks (word, highlight) can reach this instance's light and bot
  const BG = new WeakMap(), BOTS = new WeakMap();

  const tokens = {
    // colour: one hue (blue-violet dusk), pearl text; the tags are the only other colour, kept quiet
    ink: '#0b0c12', fg: '#eeecf3', 'fg-2': 'rgba(234,233,246,.72)', 'fg-3': 'rgba(228,228,244,.52)', 'fg-4': 'rgba(224,224,242,.32)',
    surface: 'rgba(196,202,255,.052)', 'surface-2': '#15161f', 'surface-3': '#21232f',
    line: 'rgba(196,202,255,.08)', 'line-2': 'rgba(196,202,255,.16)', scrim: 'rgba(7,8,13,.36)', accent: '#c3c9f6',
    'tag-sand': '#cfc2a8', 'tag-peach': '#d8ae9f', 'tag-sage': '#a7c0ad', 'tag-butter': '#d6cda1', 'tag-sky': '#a2b6e0', 'tag-lilac': '#bcb0e0',
    // type: one family, a precise scale, display a touch lighter and tighter than the base
    'font-ui': '-apple-system, "SF Pro Text", Inter, system-ui, sans-serif',
    'font-display': '-apple-system, "SF Pro Display", "Inter Display", Inter, system-ui, sans-serif',
    'font-lyric': '-apple-system, "SF Pro Display", "Inter Display", Inter, system-ui, sans-serif',
    'fs-micro': '11px', 'fs-small': '13px', 'fs-body': '15px', 'fs-title': '17px', 'fs-lead': '20px', 'fs-display': '32px', 'fs-lyric': '29px', 'fs-lyric-old': '20px',
    'fw-body': '450', 'fw-strong': '590', 'fw-display': '640', 'lh-body': '1.42', 'lh-tight': '1.12', 'track-display': '-.028em',
    // space, edges, depth: depth is light on an edge, not a box
    u: '4px', gutter: '20px', 'r-thing': '16px', 'r-work': '20px', 'r-pop': '28px', 'r-menu': '22px', 'r-join': '5px', 'r-ctl': '999px',
    blur: '20px', 'hl-h': '.12em',
    'depth-1': 'inset 0 1px 0 rgba(214,218,255,.075)',
    'depth-2': 'inset 0 1px 0 rgba(220,224,255,.09), 0 0 0 1px rgba(196,202,255,.05), 0 36px 80px -24px rgba(0,0,0,.75)',
    'depth-3': 'inset 0 1px 0 rgba(220,224,255,.08), 0 14px 34px -12px rgba(0,0,0,.6)',
    // motion: unhurried and soft; only the bot springs, a little
    'd-quick': '260ms', 'd-pop': '360ms', 'd-stack': '400ms', 'd-travel': '660ms', 'd-word': '260ms', 'd-think': '1600ms',
    'e-move': 'cubic-bezier(.3,.72,.16,1)', 'e-enter': 'cubic-bezier(.18,.8,.24,1)', 'e-exit': 'cubic-bezier(.5,0,.75,.3)', 'e-spring': 'cubic-bezier(.32,1.28,.52,1)',
    'bot-size': '56px'
  };

  const css = `
&{background:var(--o-ink)}
.o-bg-dom canvas{position:absolute;inset:0;width:100%;height:100%;display:block}

/* overview: lit text, nothing else */
.o-date{font-weight:520;letter-spacing:.015em;color:var(--o-fg-3)}
.o-sentence{color:#f3f1f7}
.o-sub{color:var(--o-fg-2)}
.o-label{letter-spacing:.12em;font-weight:600;color:var(--o-fg-3)}
.o-section{gap:10px}
.o-coming{margin-top:32px}
.o-past-line{color:var(--o-fg-3)}

/* the shape of the day and its rail */
.o-shape-line{color:var(--o-fg-2)}
.o-shape-time{font-weight:600}
.o-shape-sep{color:var(--o-fg-4)}
.o-rail-row::before{width:1px;left:4.5px;background:var(--o-line-2)}
.o-rail-row::after{background:var(--o-ink);box-shadow:inset 0 0 0 1px var(--o-fg-4)}
.o-rail-row.is-fixed::after{background:var(--o-fg-2);box-shadow:none}
.o-rail-row.is-now::after{background:var(--o-accent);box-shadow:0 0 0 4px rgba(195,201,246,.1),0 0 12px 1px rgba(195,201,246,.5)}
.o-rail-row.is-now .o-rail-text{color:var(--o-accent)}

/* a thing: a faint lit plane; the top edge catches the light */
:not(.o-pinned)>.o-thing:not(.is-quiet),.o-stack-title{background:linear-gradient(180deg,rgba(200,206,255,.066),rgba(200,206,255,.036))}
.o-thing-title{font-weight:570}
.o-share .o-thing-title{font-weight:600;letter-spacing:-.006em}
.o-thing-meta{color:var(--o-fg-3)}
.o-thing.is-soon .o-thing-meta,.o-thing.is-due .o-thing-meta{color:var(--o-fg-2)}
.o-mark .o-mark-dot{width:15px;height:15px;box-shadow:inset 0 0 0 1.6px var(--o-c,var(--o-fg-3))}
/* no date, kept in today: an outline instead of a plane, a dashed ring = "no time yet" */
.o-thing.is-quiet{box-shadow:inset 0 0 0 1px rgba(196,202,255,.085)}
.o-thing.is-quiet .o-mark-dot{box-shadow:none;border:1.5px dashed var(--o-fg-3)}
.o-thing.is-quiet .o-thing-title{color:var(--o-fg-2)}
@media (hover:hover){
  .o-mark:hover .o-mark-dot{box-shadow:inset 0 0 0 1.6px var(--o-c),0 0 0 6px rgba(196,202,255,.06),0 0 14px rgba(196,202,255,.18)}
  .o-thing-body:hover .o-thing-title,.o-stack-title:hover .o-stack-name,.o-pinned-head:hover .o-pinned-title{color:#fff}
  .o-menu-part:hover:not(:disabled):not(.is-chosen){background:#2a2c3a}
  .o-ctl:hover{color:var(--o-fg)}
}

/* the endings: done = a filled dot with a check; dropped = a dash and a hairline through the words;
   a closed share = a half-filled dot (today's part of a larger whole) */
.o-done,.o-dropped{min-height:42px;color:var(--o-fg-3)}
.o-done>.o-mark-dot{position:relative;width:15px;height:15px;margin:0 15px 0 14.5px;opacity:.85;background:var(--o-c)}
.o-done>.o-mark-dot::after{content:"";position:absolute;left:5px;top:3.2px;width:3.6px;height:6.4px;border-right:1.6px solid var(--o-ink);border-bottom:1.6px solid var(--o-ink);transform:rotate(42deg)}
.o-done.is-share>.o-mark-dot{opacity:1;background:linear-gradient(90deg,var(--o-c) 50%,transparent 50%);box-shadow:inset 0 0 0 1.6px var(--o-c)}
.o-done.is-share>.o-mark-dot::after{display:none}
.o-done.is-share .o-done-title{color:var(--o-fg-2)}
.o-done.is-share .o-done-note{color:var(--o-fg-2)}
.o-dropped>.o-mark-dot{width:12px;height:1.6px;margin:0 16.5px 0 16px;background:var(--o-fg-3)}
.o-dropped .o-done-title{color:var(--o-fg-3);text-decoration:line-through;text-decoration-thickness:1px;text-decoration-color:rgba(228,228,244,.4)}
.o-done-note{color:var(--o-fg-3)}

/* the pinned work: the brightest plane, a thin band of days */
.o-pinned{background:linear-gradient(180deg,rgba(200,206,255,.082),rgba(200,206,255,.04))}
.o-pinned-title{font-weight:600;color:var(--o-fg-2)}
.o-pinned-meta{color:var(--o-fg-3)}
.o-band{height:3px;gap:3px}
.o-band-cell{border-radius:2px;background:rgba(196,202,255,.13)}
.o-band-cell.is-done{background:var(--o-c)}
.o-band-cell.is-today{background:rgba(195,201,246,.3);box-shadow:0 0 0 1px rgba(195,201,246,.55),0 0 8px rgba(195,201,246,.35)}
.o-pinned.is-quiet .o-pinned-title{color:var(--o-fg-2)}

/* the stack: two slivers of light under the title say "more inside" */
.o-stack-title::before,.o-stack-title::after{content:"";position:absolute;left:12px;right:12px;bottom:-4px;height:8px;border-radius:0 0 13px 13px;z-index:-1;
  background:rgba(200,206,255,.04);box-shadow:inset 0 -1px 0 rgba(214,218,255,.045);transition:opacity var(--o-d-stack) var(--o-e-move),transform var(--o-d-stack) var(--o-e-move)}
.o-stack-title::after{left:24px;right:24px;bottom:-8px;background:rgba(200,206,255,.024)}
.o-stack[data-n="0"] .o-stack-title::before,.o-stack[data-n="0"] .o-stack-title::after,.o-stack[data-n="1"] .o-stack-title::before,.o-stack[data-n="1"] .o-stack-title::after,.o-stack[data-n="2"] .o-stack-title::after{display:none}
.o-stack:not(.is-open){margin-bottom:6px}
.o-stack.is-open:not(.is-gathering) .o-stack-title::before,.o-stack.is-open:not(.is-gathering) .o-stack-title::after{opacity:0;transform:translateY(-6px)}
.o-stack-name{font-weight:600}
.o-stack-count{color:var(--o-fg-3)}
.o-stack-hint{color:var(--o-fg-3)}
.o-stack-inner{position:relative;padding-left:12px}
.o-stack-inner::before{content:"";position:absolute;left:3px;top:12px;bottom:6px;width:1px;border-radius:1px;background:linear-gradient(rgba(196,202,255,.16),rgba(196,202,255,0))}
/* Teslimler: a lit top edge, the count in the accent */
.o-stack-due>.o-stack-title{box-shadow:inset 0 1px 0 rgba(195,201,246,.34),inset 0 0 0 1px rgba(195,201,246,.05)}
.o-stack-due .o-stack-count{color:var(--o-accent)}
/* Bekleyenler: no plane, only an outline, like the dated-less things inside it */
.o-stack-wait>.o-stack-title{background:transparent;box-shadow:inset 0 0 0 1px rgba(196,202,255,.1)}
.o-stack-wait>.o-stack-title::before,.o-stack-wait>.o-stack-title::after{background:transparent;box-shadow:inset 0 -1px 0 rgba(196,202,255,.1),inset 1px 0 0 rgba(196,202,255,.05),inset -1px 0 0 rgba(196,202,255,.05)}
.o-stack-wait .o-stack-name{font-weight:560;color:var(--o-fg-2)}
.o-stack-shape b{color:var(--o-fg-2)}

/* the opened thing: a solid plane, lit from behind by the background light */
.o-pop-card{background:linear-gradient(180deg,#191a25,#14151e)}
.o-pop-kind{font-weight:600;letter-spacing:.02em;color:var(--o-fg-3)}
.o-pop-title{color:#f3f1f7}
.o-pop-close{color:var(--o-fg-3)}
.o-explain-label{color:var(--o-fg-3)}
.o-explain-text{color:var(--o-fg-2)}
.o-sharebar-cell>i{background:rgba(196,202,255,.08);border-radius:8px}
.o-sharebar-cell.is-done>i{background:var(--o-c)}
.o-sharebar-cell.is-today>i{box-shadow:inset 0 0 0 1.5px rgba(195,201,246,.6),0 0 12px -2px rgba(195,201,246,.3)}
.o-sharebar-cell.is-today>u{color:var(--o-accent)}
.o-steps-label{color:var(--o-fg-3)}
.o-step .o-mark-dot{width:15px;height:15px}
.o-step.is-done .o-mark-dot{position:relative;background:var(--o-c)}
.o-step.is-done .o-mark-dot::after{content:"";position:absolute;left:5px;top:3.2px;width:3.6px;height:6.4px;border-right:1.6px solid var(--o-ink);border-bottom:1.6px solid var(--o-ink);transform:rotate(42deg)}
.o-step.is-done .o-step-title{color:var(--o-fg-3)}

/* the choice menu: one bubble, parts full width of the bubble, flat inner joins lit on their top edge */
.o-menu{gap:2px;filter:drop-shadow(0 14px 26px rgba(0,0,0,.4))}
.o-menu-part{font-size:15px;font-weight:580;background:var(--o-surface-3);box-shadow:inset 0 1px 0 rgba(220,224,255,.06)}
.o-menu-part.is-chosen{background:var(--o-accent);color:#13141c;box-shadow:0 0 20px -4px rgba(195,201,246,.45)}
.o-menu-head{background:rgba(21,22,31,.9);box-shadow:inset 0 0 0 1px rgba(196,202,255,.1);color:var(--o-fg-2)}
.o-menu-or{color:var(--o-fg-3)}
.o-say{color:var(--o-fg)}
.o-say.is-float{text-shadow:0 0 6px rgba(8,9,14,.95),0 1px 16px rgba(8,9,14,.9)}

/* the past pop */
.o-past-range{color:var(--o-fg-3)}
.o-past-more{color:var(--o-fg-2)}
.o-past-card .o-stack-title{background:rgba(200,206,255,.05)}

/* the stage */
.o-listen-hint{color:var(--o-fg-4)}
.o-lyric-line{color:var(--o-fg-3);letter-spacing:-.012em}
.o-lyric-line.is-current{color:var(--o-fg-2);letter-spacing:-.02em}
/* the meaning line: three layers so every wrapped line closes with round ends */
.o-block{padding-bottom:.08em;
  background-image:linear-gradient(var(--o-c),var(--o-c)),radial-gradient(circle closest-side,var(--o-c) 92%,transparent 100%),radial-gradient(circle closest-side,var(--o-c) 92%,transparent 100%);
  background-repeat:no-repeat;background-position:calc(var(--o-hl-h) / 2) 100%,0 100%,100% 100%;
  background-size:0% var(--o-hl-h),0 var(--o-hl-h),0 var(--o-hl-h);
  -webkit-box-decoration-break:clone;box-decoration-break:clone;transition:background-size var(--o-d-stack) var(--o-e-move)}
.o-block.is-caught,.o-ex-said .o-block{background-size:calc(100% - var(--o-hl-h)) var(--o-hl-h),var(--o-hl-h) var(--o-hl-h),var(--o-hl-h) var(--o-hl-h)}
.o-caret{background:var(--o-accent);box-shadow:0 0 8px rgba(195,201,246,.6)}
.o-stage-say{color:var(--o-fg)}
.o-stage-hint{color:var(--o-fg-3)}
.o-heard-row{background:linear-gradient(180deg,rgba(200,206,255,.07),rgba(200,206,255,.04));box-shadow:var(--o-depth-1)}
.o-heard-row>.o-mark-dot{box-shadow:inset 0 0 0 1.6px var(--o-c)}
.o-heard-where{color:var(--o-fg-2)}
.o-ex-day{letter-spacing:.12em;color:var(--o-fg-3)}
.o-ex-said{color:var(--o-fg-2)}
.o-ex-line{color:var(--o-fg-2)}
.o-ex-line b{color:var(--o-fg-3)}
.o-ex .o-heard-row{background:none;box-shadow:none}
.o-ctl{background:rgba(200,206,255,.06);box-shadow:inset 0 1px 0 rgba(220,224,255,.07),inset 0 0 0 1px rgba(196,202,255,.06);color:var(--o-fg-2)}
.o-ctl.is-on{background:rgba(195,201,246,.14);color:var(--o-fg);box-shadow:inset 0 0 0 1px rgba(195,201,246,.5),0 0 16px -2px rgba(195,201,246,.35)}

/* the bot: a small sphere of the same light, two dark eyes; the halo is what changes */
.mn-bot{position:absolute;inset:0;display:block;pointer-events:none}
.mn-bot i{position:absolute;display:block;font-style:normal}
.mn-hw{inset:0}
.mn-halo{inset:-34%;border-radius:50%;opacity:.8;
  background:radial-gradient(closest-side,rgba(200,206,255,.42),rgba(178,186,255,.17) 46%,rgba(160,170,255,.05) 74%,rgba(160,170,255,0));
  animation:minimal-breathe 5.2s ease-in-out infinite;transition:inset .7s var(--o-e-move),opacity .7s var(--o-e-move)}
.mn-fl{inset:0;animation:minimal-bob 6.4s ease-in-out infinite}
.mn-body{left:15%;top:15%;width:70%;height:70%;border-radius:50%;
  background:radial-gradient(circle at 37% 30%,#fdfbfc 0%,#ecebf7 30%,#c4caf2 66%,#9aa3df 100%);
  box-shadow:inset 0 -2px 5px rgba(90,100,170,.28),inset 0 1px 1px rgba(255,255,255,.6),0 0 16px rgba(180,190,255,.42);transition:transform .5s var(--o-e-spring)}
.mn-eye{top:36%;width:10.5%;height:25%;border-radius:99px;background:#1a1b29;transform-origin:50% 60%;transition:transform .34s var(--o-e-spring);animation:minimal-blink 6.8s infinite}
.mn-eye.l{left:31%}.mn-eye.r{right:31%}
.mn-orbit{inset:2%;opacity:0;transition:opacity .5s}
.mn-orbit>i{left:50%;top:0;width:4px;height:4px;margin-left:-2px;border-radius:50%;background:#f6f3f7;box-shadow:0 0 6px 1px rgba(210,216,255,.9)}
.mn-bot.is-listen .mn-halo{inset:-52%;opacity:1}
.mn-bot.is-listen .mn-eye{transform:scaleY(1.14)}
.mn-bot.is-listen .mn-body{transform:translateY(-1px)}
.mn-bot.is-think .mn-halo{inset:-20%;opacity:1;animation:minimal-hold 3.2s ease-in-out infinite}
.mn-bot.is-think .mn-fl{animation:none}
.mn-bot.is-think .mn-eye{transform:translate(-1.5px,-2.5px) scaleY(.62);animation:none}
.mn-bot.is-think .mn-orbit{opacity:1;animation:minimal-spin 2.6s linear infinite}
.mn-bot.is-speak .mn-eye{animation:minimal-talk .9s ease-in-out infinite}
.mn-bot.is-travel .mn-fl{animation:none;transform:rotate(var(--mn-tilt,0deg)) scale(1.05,.95);transition:transform .25s var(--o-e-move)}
.mn-bot.is-travel .mn-halo{inset:-26%}
.mn-bot.is-nod .mn-fl{animation:minimal-nod .4s var(--o-e-move)}
.mn-bot.is-settle .mn-fl{animation:minimal-settle .46s var(--o-e-spring)}
@media (prefers-reduced-motion:reduce){.mn-bot i{animation:none!important;transition:none!important}}
@keyframes minimal-breathe{50%{transform:scale(1.07);opacity:.62}}
@keyframes minimal-hold{50%{transform:scale(.94)}}
@keyframes minimal-bob{50%{transform:translateY(-1.5px)}}
@keyframes minimal-blink{0%,94%,100%{scale:1 1}96.5%{scale:1 .12}}
@keyframes minimal-spin{to{transform:rotate(360deg)}}
@keyframes minimal-talk{50%{scale:1 .82}}
@keyframes minimal-nod{45%{transform:translateY(2.5px)}}
@keyframes minimal-settle{0%{transform:scale(1.06,.94)}60%{transform:scale(.98,1.02)}}
`;

  /* ---------------- the light ---------------- */
  const VS = 'attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}';
  const FS = `precision highp float;
uniform vec2 R;uniform float D;uniform vec4 A;uniform vec4 B;uniform vec4 C;uniform vec3 S;uniform vec4 P[6];uniform vec4 W;uniform vec3 G;uniform vec4 GP;uniform vec2 GQ;uniform float N;
float h21(vec2 p){p=fract(p*vec2(443.897,441.423));p+=dot(p,p.yx+19.19);return fract((p.x+p.y)*p.x);}
float lf(vec2 p,vec4 L,float w){vec2 d=p-L.xy;float dd=dot(d,d);vec2 u=d*inversesqrt(dd+1.);
  float c2=u.x*u.x-u.y*u.y,s2=2.*u.x*u.y,c3=u.x*(4.*u.x*u.x-3.),s3=u.y*(3.-4.*u.y*u.y);
  float r=L.z*(1.+w*(.07*(s2*W.x+c2*W.y)+.045*(s3*W.z+c3*W.w)));float q=dd/(r*r);
  return L.w*(.68*exp(-q*2.2)+.32/(1.+q*2.6));}
float gl1(vec2 p,vec2 c,float tw){vec2 d=p-c;return (exp(-dot(d,d)/3.)+.35*exp(-(d.x*d.x*.012+d.y*d.y*1.4)))*tw;}
void main(){
  vec2 p=vec2(gl_FragCoord.x,R.y*D-gl_FragCoord.y)/D;
  float h=p.y/R.y;
  vec3 col=mix(vec3(.058,.06,.098),vec3(.03,.031,.046),smoothstep(0.,.95,h));
  float I=lf(p,A,1.)+lf(p,B,.35)+lf(p,C,.5);
  for(int i=0;i<6;i++){vec4 r=P[i];if(r.w>0.){float d=length(p-r.xy);float w=16.+r.z*.32;float x=(d-r.z)/w;I+=r.w*exp(-x*x);}}
  float g=0.;
  if(G.x>.001)g+=gl1(p,GP.xy,G.x);if(G.y>.001)g+=gl1(p,GP.zw,G.y);if(G.z>.001)g+=gl1(p,GQ,G.z);
  g*=S.z*A.w*2.6;
  vec3 hue=vec3(.34,.38,.92),pearl=vec3(1.,.93,.9);
  col+=hue*I*.72+pearl*I*I*.62+pearl*g*.5;
  col*=S.x;
  vec2 v=(p/R-vec2(.5,.42))*vec2(1.,.85);col*=1.-S.y*.3*smoothstep(.35,.9,length(v));
  float n=h21(floor(gl_FragCoord.xy/N));float n2=h21(gl_FragCoord.xy+N*91.7);
  col+=(n-.5)*.017+(n2-.5)/255.;
  gl_FragColor=vec4(col,1.);}`;

  const background = {
    create(layer, ctx) {
      const root = layer.root;
      let W = 390, H = 780, DPR = 1;
      const botEl = root.querySelector('.o-bot');
      // live values and their targets
      const A = {x: 260, y: 100, r: 330, k: .3}, B = {x: 340, y: 720, r: 80, k: .1};
      const v = {dim: 1, vig: 1, glint: 1, still: 0};
      let tau = 0, voice = 0, voiceS = 0, scene = 'home', listen = false, think = false, popOpen = false, popAt = null, snap = true;
      const rip = [];
      const ripple = (x, y, o) => { if (ctx.reduced || x == null) return; if (rip.length >= 6) rip.shift(); rip.push(Object.assign({x, y, t: 0, life: 1.6, k: .08, spd: 90, r0: 10, dir: 1}, o)); };
      const botC = () => { const r = ctx.rel(botEl); return {x: r.x + r.w / 2, y: r.y + r.h / 2, s: r.w}; };

      // WebGL on our own canvas; 2D on core's canvas as a fallback
      let gl = null, prog = null, U = {}, cv = null, g2 = null, grain = null;
      try {
        cv = document.createElement('canvas');
        cv.setAttribute('aria-hidden', 'true');
        gl = cv.getContext('webgl', {antialias: false, alpha: false, depth: false, stencil: false, premultipliedAlpha: false, powerPreference: 'low-power'});
        if (gl) {
          const sh = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s)); return s; };
          prog = gl.createProgram();
          gl.attachShader(prog, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(prog, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(prog);
          if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(prog));
          gl.useProgram(prog);
          const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
          gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
          const loc = gl.getAttribLocation(prog, 'a'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
          ['R', 'D', 'A', 'B', 'C', 'S', 'P', 'W', 'G', 'GP', 'GQ', 'N'].forEach(n => { U[n] = gl.getUniformLocation(prog, n); });
          layer.dom.appendChild(cv);
        }
      } catch (e) { gl = null; if (cv) cv.remove(); }
      if (!gl) {
        cv = null; g2 = layer.canvas.getContext('2d');
        const n = document.createElement('canvas'); n.width = n.height = 128;
        const c = n.getContext('2d'), img = c.createImageData(128, 128);
        for (let i = 0; i < img.data.length; i += 4) { const w = Math.random() < .5; img.data[i] = img.data[i + 1] = img.data[i + 2] = w ? 255 : 0; img.data[i + 3] = w ? 5 : 9; }
        c.putImageData(img, 0, 0); grain = g2.createPattern(n, 'repeat');
      }
      const P = new Float32Array(24);
      let q = 1, slow = 0, skip = 1, fn = 0, snap0 = false;
      function size() { if (!cv) return; const d = Math.min(3, DPR) * q; cv.width = Math.max(1, Math.round(W * d)); cv.height = Math.max(1, Math.round(H * d)); }

      function targets(t, pointer) {
        const hyp = Math.hypot(W, H), b = botC();
        const drift = ctx.reduced ? 0 : 1;
        let a, bb = {x: b.x, y: b.y, r: b.s * 1.5, k: .1}, dim = 1, vig = 1, gl0 = 1, still = 0;
        if (scene === 'stage') {
          if (think) { a = {x: b.x + W * .14, y: b.y + H * .03, r: hyp * .2, k: .3}; bb.k = .16; bb.r = b.s * 1.2; still = 1; gl0 = .15; }
          else if (listen) { a = {x: b.x + W * .24, y: b.y + H * .07, r: hyp * .3 * (1 + voiceS * .09), k: .34 + voiceS * .13}; bb.k = .15 + voiceS * .16; bb.r = b.s * (1.5 + voiceS * .4); gl0 = .55; }
          else { a = {x: W * .42, y: H * .26, r: hyp * .5, k: .27}; vig = .55; bb.k = .12; }
        } else if (popOpen) {
          let c = popAt;
          const card = root.querySelector('.o-pop .o-pop-card');
          if (card) { const r = ctx.rel(card); if (r.h > 0) c = {x: r.x + r.w / 2, y: r.y + Math.min(r.h, H * .6) * .45, s: Math.max(r.w, Math.min(r.h, H * .6))}; }
          c = c || {x: W / 2, y: H * .3, s: W * .8};
          a = {x: c.x, y: c.y, r: (c.s || W * .8) * .56, k: .74}; dim = .86; gl0 = .4; bb.k = .07;
        } else {
          a = {x: W * .67 + Math.sin(tau * .071) * W * .05 * drift, y: H * .11 + Math.cos(tau * .053) * H * .022 * drift, r: hyp * .32, k: .38 * (1 + Math.sin(tau * .42) * .05 * drift)};
          a.x += ((pointer && pointer.x ? pointer.x / W : .5) - .5) * W * .03;
        }
        return {a, bb, dim, vig, gl0, still};
      }

      function step(t, dt, pointer) {
        const tg = targets(t, pointer);
        const k = snap || ctx.reduced ? 1 : Math.min(1, dt * (think ? 1.25 : 1.7));
        const kb = snap || ctx.reduced ? 1 : Math.min(1, dt * 3.2);
        for (const n of ['x', 'y', 'r', 'k']) { A[n] += (tg.a[n] - A[n]) * k; B[n] += (tg.bb[n] - B[n]) * kb; }
        v.dim += (tg.dim - v.dim) * k; v.vig += (tg.vig - v.vig) * k; v.glint += (tg.gl0 - v.glint) * k; v.still += (tg.still - v.still) * k;
        snap = false;
        tau += ctx.reduced ? 0 : dt * (1 - v.still * .92);
        voice *= Math.exp(-dt * 2.6); voiceS += (voice - voiceS) * Math.min(1, dt * 9);
        for (let i = rip.length - 1; i >= 0; i--) { const r = rip[i]; r.t += dt; if (r.t >= r.life) rip.splice(i, 1); }
      }

      function draw() {
        P.fill(0);
        rip.forEach((r, i) => { const q = r.t / r.life, rad = r.dir > 0 ? r.r0 + r.t * r.spd : r.r0 * (1 - q) + 6; P.set([r.x, r.y, rad, r.k * Math.sin(Math.PI * Math.min(1, q * 4)) * (1 - q) * (1 - q)], i * 4); });
        if (gl) {
          gl.viewport(0, 0, cv.width, cv.height);
          gl.uniform2f(U.R, W, H); gl.uniform1f(U.D, cv.width / W); gl.uniform1f(U.N, 1);
          gl.uniform4f(U.W, Math.cos(tau * .13), Math.sin(tau * .13), Math.cos(1.3 - tau * .09), Math.sin(1.3 - tau * .09));
          gl.uniform4f(U.C, W * (.08 + .04 * Math.sin(tau * .031)), H * (.62 + .03 * Math.cos(tau * .027)), Math.hypot(W, H) * .42, .06 * v.dim);
          const gp = [], gt = [];
          for (let j = 0; j < 3; j++) { const an = tau * (.045 + .017 * j) + j * 2.3, rr = A.r * (.3 + .14 * j);
            gp.push(A.x + Math.cos(an) * rr, A.y + Math.sin(an) * .62 * rr); gt.push(Math.pow(Math.max(0, Math.sin(tau * (.19 + .05 * j) + j * 1.9)), 10)); }
          gl.uniform3f(U.G, gt[0], gt[1], gt[2]); gl.uniform4f(U.GP, gp[0], gp[1], gp[2], gp[3]); gl.uniform2f(U.GQ, gp[4], gp[5]);
          gl.uniform4f(U.A, A.x, A.y, A.r, A.k); gl.uniform4f(U.B, B.x, B.y, B.r, B.k);
          gl.uniform3f(U.S, v.dim, v.vig, v.glint); gl.uniform4fv(U.P, P);
          gl.drawArrays(gl.TRIANGLES, 0, 3);
          return;
        }
        const g = g2; g.setTransform(DPR, 0, 0, DPR, 0, 0);
        const bg = g.createLinearGradient(0, 0, 0, H); bg.addColorStop(0, '#141522'); bg.addColorStop(.9, '#090a0f'); g.fillStyle = bg; g.fillRect(0, 0, W, H);
        const lamp = (L, s) => { const rg = g.createRadialGradient(L.x, L.y, 0, L.x, L.y, L.r * 1.6); const a = L.k * v.dim * s;
          rg.addColorStop(0, `rgba(170,178,240,${a * .9})`); rg.addColorStop(.35, `rgba(150,160,235,${a * .4})`); rg.addColorStop(1, 'rgba(150,160,235,0)'); g.fillStyle = rg; g.fillRect(0, 0, W, H); };
        lamp(A, 1); lamp(B, .8);
        rip.forEach((r, i) => { const a = P[i * 4 + 3]; if (a <= 0) return; g.beginPath(); g.arc(r.x, r.y, P[i * 4 + 2], 0, 6.283); g.strokeStyle = `rgba(190,198,255,${a * 1.2})`; g.lineWidth = 14; g.stroke(); });
        g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = grain; g.fillRect(0, 0, layer.canvas.width, layer.canvas.height);
      }

      const api = {
        resize(w, h, dpr) {
          W = w; H = h; DPR = dpr || 1; snap = true;
          // full device resolution: the grain is one sample per device pixel, so it reads as material
          size();
        },
        frame(t, dt, pointer) {
          snap0 = snap || !dt;
          step(t, dt || 0, pointer);
          // only when the GPU clearly cannot keep up (software GL): fewer pixels, so the page stays responsive
          if (cv && dt) {
            slow = slow * .95 + (dt > .024 ? .05 : 0);
            if (slow > .55) { slow = 0; if (q > .25) { q = Math.max(.25, q * .6); size(); } else if (skip < 4) skip++; }
          }
          if (++fn % skip === 0 || snap0) draw();
        },
        event(type, d) {
          if (type === 'scene') { scene = d.to; if (d.to === 'home') { listen = false; think = false; } if (d.from === d.to) snap = true; }
          else if (type === 'stage') { if (d.open) { const b = botC(); ripple(b.x, b.y, {k: .05, spd: 240, life: 2.4}); } }
          else if (type === 'listening') listen = !!d.on;
          else if (type === 'thinking') { const was = think; think = !!d.on; if (was && !think) { const b = botC(); ripple(b.x, b.y, {k: .09, spd: 150, life: 2.3, r0: 20}); } }
          else if (type === 'pop') { popOpen = !!d.open; popAt = d.open && d.x != null ? {x: d.x, y: d.y} : null; }
          else if (type === 'settle') ripple(d.x, d.y, {k: .09, spd: 85, life: 1.7});
          else if (type === 'spread') ripple(d.x, d.y, {k: .05, spd: 120, life: 1.3});
          else if (type === 'gather') ripple(d.x, d.y, {k: .05, dir: -1, r0: 150, life: 1.1});
          else if (type === 'resize') { W = d.w; H = d.h; snap = true; }
        },
        // from the motion hooks: a word arrived (you = the person's words, else the bot's own line)
        word(you) { voice = Math.min(1, voice + (you ? .34 : .12)); },
        caught() { const b = botC(); ripple(b.x, b.y, {k: .06, spd: 130, life: 1.8, r0: 14}); },
        destroy() {
          BG.delete(root);
          if (gl) { const x = gl.getExtension('WEBGL_lose_context'); if (x) x.loseContext(); }
          if (cv) cv.remove();
          if (g2) { g2.setTransform(1, 0, 0, 1, 0, 0); g2.clearRect(0, 0, layer.canvas.width, layer.canvas.height); }
        }
      };
      BG.set(root, api);
      return api;
    }
  };

  /* ---------------- the bot: a sphere of the same light ---------------- */
  const bot = {
    create(host, ctx) {
      const el = document.createElement('span');
      el.className = 'mn-bot is-idle';
      el.innerHTML = '<i class="mn-hw"><i class="mn-halo"></i></i><i class="mn-fl"><i class="mn-body"><i class="mn-eye l"></i><i class="mn-eye r"></i></i><i class="mn-orbit"><i></i></i></i>';
      host.appendChild(el);
      const hw = el.querySelector('.mn-hw');
      let st = 'idle', once = 0;
      const cls = extra => { el.className = 'mn-bot is-' + st + (extra ? ' is-' + extra : ''); };
      const api = {
        set(state, info) {
          if (state === 'nod' || state === 'settle') { clearTimeout(once); cls(state); once = setTimeout(() => cls(), 470); return; }
          if (state === 'travel') { const dx = info && info.to ? info.to.x - info.from.x : 0; el.style.setProperty('--mn-tilt', Math.max(-9, Math.min(9, dx / 22)) + 'deg'); cls('travel'); return; }
          st = state; cls();
        },
        // a word arrived: the halo swells a little and lets go
        word(you) {
          if (ctx.reduced) return;
          const s = you ? 1.12 : 1.06;
          hw.animate([{transform: 'scale(1)'}, {transform: `scale(${s})`, offset: .3}, {transform: 'scale(1)'}], {duration: 520, easing: 'cubic-bezier(.3,.7,.3,1)'});
        },
        destroy() { clearTimeout(once); BOTS.delete(ctx.root); el.remove(); }
      };
      BOTS.set(ctx.root, api);
      return api;
    }
  };

  /* ---------------- motion: where Minimal differs, it is light ---------------- */
  const glow = (el, c) => {
    if (c.reduced || !el || !el.isConnected) return;
    el.animate([{boxShadow: '0 0 0 1px rgba(195,201,246,.26), 0 0 26px -4px rgba(180,190,255,.34)'}, {boxShadow: '0 0 0 1px rgba(195,201,246,0), 0 0 26px -4px rgba(180,190,255,0)'}],
      {duration: c.dur('quick') * 2.6, easing: c.ease('move')});
  };
  const motion = {
    // each word arrives lit, then cools into the text; it also feeds the light and the bot
    word(el, c) {
      const you = !!el.closest('.o-lyric-line'), bg = BG.get(c.root), b = BOTS.get(c.root);
      if (bg) bg.word(you);
      if (b) b.word(you);
      if (c.reduced) return c.defaults.word.call(c, el);
      return el.animate([
        {opacity: 0, transform: 'translateY(.26em)', filter: 'blur(3px)', textShadow: '0 0 16px rgba(205,211,255,.7)'},
        {opacity: 1, transform: 'none', filter: 'blur(0px)', textShadow: '0 0 16px rgba(205,211,255,0)'}],
        {duration: c.dur('word') * 1.25, easing: c.ease('enter')}).finished.catch(() => {});
    },
    // a whole block of meaning caught: one line under it, and a soft ring leaves the bot
    highlight(block, c) {
      block.classList.add('is-caught');
      const bg = BG.get(c.root);
      if (bg) bg.caught();
      return new Promise(r => setTimeout(r, c.dur('stack')));
    },
    // a thing settles into its quiet form: the light touches it once
    settle(el, from, c) {
      const p = c.defaults.settle.call(c, el, from);
      glow(el, c);
      return p;
    },
    // a new thing lands from the bot: it arrives lit
    land(el, from, c) {
      const p = c.defaults.land.call(c, el, from);
      p.then(() => glow(el, c));
      return p;
    }
  };

  OLI.theme({id: 'minimal', name: 'Minimal', tokens, css, background, bot, motion, words: {}});
})();
