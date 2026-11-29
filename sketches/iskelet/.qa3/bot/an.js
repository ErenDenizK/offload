const L=require('./lib');
// summarize flags for a frame series
function flags(F,o={}){
 const out=[];if(F.length<3)return ['too few frames '+F.length];
 const t0=F[0].t;const T=f=>Math.round(f.t-t0);
 const maxDt=Math.max(...F.slice(1).map((f,i)=>f.t-F[i].t));
 // bot
 const a=L.analyze(F);
 if(a.kicks.length)out.push(`BOT velocity kick x${a.kicks.length}: `+a.kicks.slice(0,4).map(r=>`t${r.t} dv${r.dv} v${r.v} d${r.d}`).join('; '));
 if(a.resid.length)out.push(`BOT position jump>10px & >2.2x neighbours x${a.resid.length}: `+a.resid.slice(0,4).map(r=>`t${r.t} ${r.r}px prev ${r.prev} dt${r.dt}`).join('; '));
 if(a.stalls.length)out.push(`BOT stall>80ms x${a.stalls.length}: `+a.stalls.slice(0,4).map(r=>`t${r.t} ${r.dur}ms@${r.at}`).join('; '));
 // numeric continuity
 const step=(k,th,label)=>{const bad=[];for(let i=1;i<F.length;i++){const dt=F[i].t-F[i-1].t;if(dt>45)continue;const d=Math.abs(F[i][k]-F[i-1][k]);if(d>th)bad.push(`t${T(F[i])} ${F[i-1][k]}->${F[i][k]}`)}if(bad.length)out.push(`${label} step>${th} x${bad.length}: `+bad.slice(0,4).join('; '))};
 step('stO',.35,'STAGE opacity');step('hO',.05,'HOME opacity');step('scO',.4,'SCRIM opacity');step('bgO',.05,'BG opacity');
 // string props change list
 const chg=(k,label,ign)=>{const l=[];for(let i=1;i<F.length;i++)if(F[i][k]!==F[i-1][k]&&!(ign&&ign(F[i],F[i-1])))l.push(`t${T(F[i])} ${String(F[i-1][k]).slice(0,60)} -> ${String(F[i][k]).slice(0,60)}`);if(l.length)out.push(`${label} changed x${l.length}: `+l.slice(0,4).join('; '))};
 chg('hF','HOME filter');chg('hBf','HOME backdrop');chg('stBf','STAGE veil blur');chg('stBg','STAGE veil bg');chg('cv','CANVAS size');chg('cvVis','CANVAS vis/opacity');
 const cs=F[F.length-1].cs-F[0].cs;if(cs)out.push('CANVAS width/height assignments (clears): '+cs);
 // stage visibility flip while opacity>0
 const vf=F.filter((f,i)=>i&&f.stV!==F[i-1].stV);if(vf.length)out.push('STAGE visibility flips '+vf.length+': '+vf.slice(0,3).map(f=>`t${T(f)} ${f.stV}`).join(','));
 // behind flag stuck at end
 const L_=F[F.length-1];if(L_.behind!==''&&L_.behind!=null)out.push('data-bot-behind present at end: '+JSON.stringify(L_.behind));
 // off-screen
 const off=F.filter(f=>f.x<-1||f.y<-1||f.x+f.w>f.rw+1||f.y+f.h>f.rh+1);if(off.length)out.push(`BOT outside root x${off.length} (first t${T(off[0])} ${off[0].x.toFixed(0)},${off[0].y.toFixed(0)} root ${off[0].rw}x${off[0].rh})`);
 // overlaps with text-ish elements (excl things) when bot above (z 40) 
 const ovk={};F.forEach(f=>{for(const [k,v] of Object.entries(f.ov)){if(v>=.25){const e=ovk[k]||(ovk[k]={n:0,max:0,first:T(f),last:T(f)});e.n++;e.max=Math.max(e.max,v);e.last=T(f)}}});
 for(const [k,e] of Object.entries(ovk)){if(k==='.o-thing')continue;out.push(`OVERLAP bot~${k} frames ${e.n} max ${e.max} t${e.first}-${e.last}`)}
 // occluded bot: top element at bot centre is not the bot while bot opacity>.5
 const occ=F.filter(f=>f.top&&f.top!=='BOT'&&f.bop>.5);if(occ.length){const kinds={};occ.forEach(f=>kinds[f.top]=(kinds[f.top]||0)+1);out.push(`BOT occluded (hit test) frames ${occ.length}/${F.length} by ${JSON.stringify(kinds)} first t${T(occ[0])} last t${T(occ[occ.length-1])}`)}
 // eyes
 const ey=L.eyeStats(F);const bad=ey.filter(r=>r.dur>300&&!/sleep/.test(r.mood));if(bad.length)out.push('EYES closed>300ms: '+bad.map(r=>`t${r.t} ${r.dur}ms mood=${r.mood} scene=${r.scene} min=${r.min}`).join('; '));
 out.push(`(frames ${F.length}, ${Math.round(F[F.length-1].t-t0)}ms, maxDt ${Math.round(maxDt)}, maxStep ${a.maxStep.toFixed(1)}px maxV ${a.maxV.toFixed(2)}px/ms maxdV ${a.maxDV.toFixed(2)}, end bot ${F[F.length-1].x.toFixed(0)},${F[F.length-1].y.toFixed(0)} mood ${F[F.length-1].mood} scene ${F[F.length-1].scene})`);
 return out;
}
async function state(p){return p.evaluate(()=>{const R=document.querySelector('.oli');const inl=[...R.querySelectorAll('[style]')].filter(e=>!e.closest('.o-bot')&&!e.closest('.o-bg')).map(e=>e);
 return {scene:R.dataset.scene,pop:R.dataset.pop||'',behind:R.dataset.botBehind==null?null:R.dataset.botBehind,mood:R.dataset.botMood,busy:oli.state.busy,phase:oli.state.phase,
  stage:getComputedStyle(R.querySelector('.o-stage')).opacity+'/'+getComputedStyle(R.querySelector('.o-stage')).visibility,popHidden:R.querySelector('.o-pop').hidden,scrim:getComputedStyle(R.querySelector('.o-scrim')).opacity,
  homeScroll:R.querySelector('.o-home').scrollTop,botT:R.querySelector('.o-bot').getAttribute('style'),ghosts:R.querySelector('.o-ghosts').children.length,
  lifted:R.querySelectorAll('.is-lifted').length,placed:R.querySelectorAll('.is-placed').length,holding:R.querySelectorAll('.is-holding').length,rootCls:R.className,rootAttrs:[...R.attributes].filter(a=>/^data-(pop|bot-behind|scene|mic|load)/.test(a.name)).map(a=>a.name+'='+a.value).join(' ')}})}
async function tapBot(p){await p.evaluate(()=>{const b=document.querySelector('.oli [data-bot]');const r=b.getBoundingClientRect(),o={bubbles:true,cancelable:true,clientX:r.left+r.width/2,clientY:r.top+r.height/2,pointerId:1,pointerType:'touch',isPrimary:true,button:0};b.dispatchEvent(new PointerEvent('pointerdown',o));b.dispatchEvent(new PointerEvent('pointerup',o));b.dispatchEvent(new MouseEvent('click',o))})}
module.exports={flags,state,tapBot};
