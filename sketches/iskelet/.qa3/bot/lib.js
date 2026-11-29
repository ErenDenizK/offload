const {chromium}=require('playwright');const fs=require('fs'),path=require('path');
const SNAP='file://'+path.resolve(__dirname,'../snapshot.html');
const SHOTS=path.resolve(__dirname,'../shots'),RES=path.resolve(__dirname,'../results');
const INIT=`(()=>{
 window.__raf={n:0,on:false};
 const oRaf=window.requestAnimationFrame.bind(window);
 window.requestAnimationFrame=cb=>oRaf(t=>{window.__raf.n++;cb(t)});
 window.__lt=[];try{new PerformanceObserver(l=>{for(const e of l.getEntries())window.__lt.push([Math.round(e.startTime),Math.round(e.duration)])}).observe({entryTypes:['longtask']})}catch(e){}
 window.__cv={set:0,clr:0,gl:0};
 for(const k of ['width','height']){const d=Object.getOwnPropertyDescriptor(HTMLCanvasElement.prototype,k);
  Object.defineProperty(HTMLCanvasElement.prototype,k,{get:d.get,set(v){window.__cv.set++;window.__cv.last=performance.now();return d.set.call(this,v)},configurable:true});}
 const cr=CanvasRenderingContext2D.prototype.clearRect;CanvasRenderingContext2D.prototype.clearRect=function(...a){window.__cv.clr++;return cr.apply(this,a)};
 for(const C of [window.WebGLRenderingContext,window.WebGL2RenderingContext]){if(!C)continue;const c=C.prototype.clear;C.prototype.clear=function(...a){window.__cv.gl++;return c.apply(this,a)}}
})()`;
async function launch(w=390,opts={}){
 const b=await chromium.launch();
 const ctx=await b.newContext({viewport:{width:w,height:opts.h||820},deviceScaleFactor:1,reducedMotion:opts.reduced?'reduce':'no-preference'});
 await ctx.addInitScript(INIT);
 const p=await ctx.newPage();const errs=[];
 p.on('console',m=>{const t=m.text();if(/GL Driver Message/.test(t))return;if(m.type()==='error'||m.type()==='warning')errs.push(m.type()+': '+t.slice(0,200))});
 p.on('pageerror',e=>errs.push('pageerror: '+e.message));
 await p.goto(SNAP);await p.waitForTimeout(1600);
 return {b,ctx,p,errs};
}
// sampler injected into page
const SAMPLER=`(()=>{
 if(window.__S)return;const R=document.querySelector('.oli'),bot=R.querySelector('.o-bot'),body=bot.querySelector('.o-bot-body');
 const q=s=>R.querySelector(s);const rc=e=>{if(!e)return null;const r=e.getBoundingClientRect();return [r.left,r.top,r.right,r.bottom].map(v=>+v.toFixed(1))};
 const cs=(e,p,ps)=>e?getComputedStyle(e,ps)[p]:null;
 const OVS=['.o-say','.o-menu-part','.o-menu','.o-pop-card','.o-pop-head','.o-lyric-line','.o-heard-row','.o-ex','.o-ctl','.o-wait-text','.o-listen-hint','.o-stage-hint','.o-wait-hint','.o-pop-bd','.o-thing','.o-ex-said'];
 const home=R.querySelector('.o-home');const S=window.__S={on:false,F:[],mark:[],t0:0};
 const mc=new MessageChannel();let ts0=0;mc.port1.onmessage=e=>sample(e.data);
 function fr(ts){ if(!S.on)return; requestAnimationFrame(fr); mc.port2.postMessage(ts);}
 function sample(t){ if(!S.on)return;
  const rr=R.getBoundingClientRect(),br0=bot.getBoundingClientRect(),br={left:br0.left-rr.left,top:br0.top-rr.top,right:br0.right-rr.left,bottom:br0.bottom-rr.top,width:br0.width,height:br0.height};
  const el=body.querySelector('.el'),er=body.querySelector('.er');
  const says=[...R.querySelectorAll('.o-say')].map(e=>{const o=cs(e,'opacity');return {c:e.className.replace('o-say','').trim()+(e.closest('.o-pop')?' inpop':'')+(e.closest('.o-stage')?' instage':''),r:rc(e),o:+o,vis:cs(e,'visibility'),on:e.classList.contains('is-on')}}).filter(s=>s.r&&(s.r[2]-s.r[0])>0&&s.o>0.02);
  const st=q('.o-stage'),home=q('.o-home'),pop=q('.o-pop'),scrim=q('.o-scrim');
  const cvs=[...R.querySelectorAll('.o-bg canvas')].map(c=>c.width+'x'+c.height+'/'+c.clientWidth);
  const ov={};for(const sel of OVS){for(const e of R.querySelectorAll(sel)){const r=e.getBoundingClientRect();if(r.width<2||r.height<2)continue;const ix=Math.min(r.right,br0.right)-Math.max(r.left,br0.left),iy=Math.min(r.bottom,br0.bottom)-Math.max(r.top,br0.top);if(ix>1&&iy>1){let o=1;for(let n=e;n&&n!==R;n=n.parentElement){const cs_=getComputedStyle(n);o*=+cs_.opacity;if(cs_.visibility==='hidden'){o=0;break}}if(o>.05)ov[sel+(ov[sel]!=null?'+':'')]=+(ix*iy/(br0.width*br0.height)).toFixed(2)}}}
  const cx=br0.left+br0.width/2,cy=br0.top+br0.height/2;const top=document.elementFromPoint(cx,cy);const topc=top?(top.closest('[data-bot]')?'BOT':(top.className&&top.className.baseVal==null?top.className:top.tagName)).toString().slice(0,40):null;
  const sl=R.querySelector('.o-pop-botslot')||R.querySelector('.o-wait-botslot');const slr=sl&&sl.getBoundingClientRect();
  S.F.push({slot:slr&&slr.width?[slr.left+slr.width/2,slr.top+slr.height/2]:null,popK:R.dataset.pop||'',px:br0.left,py:br0.top,ov,top:topc,hs:home.scrollTop,rw:R.clientWidth,rh:R.clientHeight,x:br.left,y:br.top,w:br.width,h:br.height,t,
   mood:R.dataset.botMood,scene:R.dataset.scene,behind:R.hasAttribute('data-bot-behind')?'1':'',
   bo:+body.style.getPropertyValue('--b-open')||0,sx:+body.style.getPropertyValue('--b-sx'),sy:+body.style.getPropertyValue('--b-sy'),
   ely:el?+el.getAttribute('ry'):null,ery:er?+er.getAttribute('ry'):null,
   bz:cs(bot,'zIndex'),bop:+cs(bot,'opacity'),
   says,
   stO:+cs(st,'opacity'),stV:cs(st,'visibility'),stBf:cs(st,'backdropFilter','::before')+'|'+cs(st,'opacity','::before'),stBg:cs(st,'backgroundColor','::before'),
   hO:+cs(home,'opacity'),hF:cs(home,'filter'),hBf:cs(home,'backdropFilter'),hT:cs(home,'transform'),
   scO:+cs(scrim,'opacity'),scBf:cs(scrim,'backdropFilter'),scV:cs(scrim,'visibility'),
   popO:pop?+cs(pop,'opacity'):null,popV:pop?cs(pop,'visibility'):null,popH:pop?pop.hidden:null,
   cv:cvs.join(','),cs:window.__cv.set,cc:window.__cv.clr,cg:window.__cv.gl,raf:window.__raf.n,
   cvVis:[...R.querySelectorAll('.o-bg canvas')].map(c=>cs(c,'opacity')+'/'+cs(c,'visibility')).join(','),
   bgO:cs(q('.o-bg'),'opacity'),
  });
  }
 S.start=()=>{S.F=[];S.on=true;requestAnimationFrame(fr)};S.stop=()=>{S.on=false;const F=S.F;S.F=[];return F};
})()`;
async function sampler(p){await p.evaluate(SAMPLER)}
const start=p=>p.evaluate(()=>window.__S.start());
const stop=p=>p.evaluate(()=>window.__S.stop());
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
// analysis of bot series
function analyze(F){
 const out={n:F.length,maxDt:0,resid:[],stalls:[],maxStep:0,maxV:0,maxDV:0,kicks:[]};
 const v=[];for(let i=1;i<F.length;i++){const dt=Math.max(F[i].t-F[i-1].t,1);const d=Math.hypot(F[i].x-F[i-1].x,F[i].y-F[i-1].y);v.push({v:d/dt,dt,d,i});out.maxDt=Math.max(out.maxDt,dt);out.maxStep=Math.max(out.maxStep,d)}
 out.maxV=Math.max(0,...v.map(x=>x.v));
 for(let k=2;k<v.length;k++){if(v[k].dt>45||v[k-1].dt>45)continue;const dv=v[k].v-v[k-1].v,pred=2*v[k-1].v-v[k-2].v;
  // a kick: speed changes by >0.9 px/ms in one frame and breaks the previous trend
  out.maxDV=Math.max(out.maxDV,Math.abs(dv));
  if(Math.abs(dv)>0.9&&Math.abs(v[k].v-pred)>0.7)out.kicks.push({t:+(F[v[k].i].t-F[0].t).toFixed(0),dv:+dv.toFixed(2),v:+v[k].v.toFixed(2),d:+v[k].d.toFixed(1)});
  // position jump >10px that is more than 2.2x the neighbour step
  if(v[k].d>10&&v[k].d>2.2*Math.max(v[k-1].d*v[k].dt/v[k-1].dt,4)&&v[k-1].d>0.5)out.resid.push({t:+(F[v[k].i].t-F[0].t).toFixed(0),r:+v[k].d.toFixed(1),prev:+v[k-1].d.toFixed(1),dt:+v[k].dt.toFixed(0)});}
 // stall: moving fast (>0.12 px/ms), then still >80ms, then moving again fast
 let k=0;while(k<v.length){if(v[k].v>0.12){let j=k+1;while(j<v.length&&v[j].v<0.012)j++;
   if(j>k+1&&j<v.length&&v[j].v>0.12){const dur=F[v[j].i-1].t-F[v[k].i].t;if(dur>80)out.stalls.push({t:+(F[v[k].i].t-F[0].t).toFixed(0),dur:+dur.toFixed(0),at:[+F[v[k].i].x.toFixed(0),+F[v[k].i].y.toFixed(0)]});}
   k=Math.max(j,k+1)}else k++}
 return out;
}
function eyeStats(F,thr=0.5){ // closed run: bo <thr*max
 const runs=[];let s=null;for(let i=0;i<F.length;i++){const closed=F[i].bo<0.45;if(closed&&s==null)s=i;if(!closed&&s!=null){runs.push({t:+(F[s].t-F[0].t).toFixed(0),dur:+(F[i].t-F[s].t).toFixed(0),mood:F[s].mood,scene:F[s].scene,min:Math.min(...F.slice(s,i).map(f=>f.bo))});s=null}}
 if(s!=null)runs.push({t:+(F[s].t-F[0].t).toFixed(0),dur:+(F[F.length-1].t-F[s].t).toFixed(0),mood:F[s].mood,scene:F[s].scene,open:true,min:Math.min(...F.slice(s).map(f=>f.bo))});
 return runs;
}
module.exports={launch,sampler,start,stop,sleep,analyze,eyeStats,SHOTS,RES,fs,path};
