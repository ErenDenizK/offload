const L=require('./lib'),A=require('./an');const fs=require('fs');
const W=+process.argv[2]||390;const which=process.argv[3]||'all';const red=process.argv[4]==='red';
const KEEP=f=>({t:f.t,bo:f.bo,ely:f.ely,mood:f.mood,scene:f.scene});
function eyeReport(F,label,o={}){
 const t0=F[0].t;const runs=(thr)=>{const r=[];let s=null;for(let i=0;i<F.length;i++){const c=F[i].bo<thr;if(c&&s==null)s=i;if((!c||i===F.length-1)&&s!=null){const e=c?i:i-1;r.push({t:Math.round(F[s].t-t0),dur:Math.round(F[e].t-F[s].t),mood:F[s].mood,mood2:F[e].mood,scene:F[s].scene,min:+Math.min(...F.slice(s,e+1).map(f=>f.bo)).toFixed(2)});s=null}}return r};
 const closed=runs(.45),half=runs(.8);
 const blinks=closed.filter(r=>r.dur<=300).length;
 const long=closed.filter(r=>r.dur>300),longHalf=half.filter(r=>r.dur>300);
 const sleepRuns=long.filter(r=>r.mood==='sleep'),bad=long.filter(r=>r.mood!=='sleep'),badHalf=longHalf.filter(r=>r.mood!=='sleep'&&!/^(think)$/.test(r.mood));
 const moods={};F.forEach(f=>moods[f.mood]=(moods[f.mood]||0)+1);
 const bos=F.map(f=>f.bo);
 console.log(`## EYES ${label}: ${Math.round(F[F.length-1].t-t0)}ms frames ${F.length} blinks(<=300ms closed) ${blinks} maxClosed ${Math.max(0,...closed.map(r=>r.dur))}ms; sleep-runs ${sleepRuns.length}${sleepRuns.length?' first t'+sleepRuns[0].t:''}; NON-SLEEP closed>300: ${bad.length}; non-sleep half-closed(<.8)>300: ${badHalf.length}; bo range ${Math.min(...bos).toFixed(2)}..${Math.max(...bos).toFixed(2)}; moods ${JSON.stringify(moods)}`);
 bad.concat(badHalf).slice(0,5).forEach(r=>console.log('   BAD',JSON.stringify(r)));
 return {label,blinks,bad,badHalf,sleep:sleepRuns,closed:closed.slice(0,40)};
}
async function mk(opts={}){const o=await L.launch(W,{reduced:red});await L.sampler(o.p);return o}
const R={};
async function E(name,fn){if(which!=='all'&&!name.startsWith(which))return;const o=await mk();try{const F=await fn(o.p);R[name]=eyeReport(F,name+(red?' [reduced]':''));fs.writeFileSync(L.RES+`/eyes-${W}-${red?'red-':''}${name.replace(/\W+/g,'_')}.json`,JSON.stringify(F.map(KEEP)))}catch(e){console.log('ERR',name,e.message)}if(o.errs.length)console.log('   console',o.errs.slice(0,3));await o.b.close()}
const collect=async(p,ms,during)=>{await L.start(p);if(during)await during(p);else await L.sleep(ms);return L.stop(p)};
const popOpen=p=>p.evaluate(()=>{const e=document.querySelector('.oli [data-k="burs"] [data-act=open]');e.scrollIntoView({block:'center'});return new Promise(r=>setTimeout(()=>{const b=e.getBoundingClientRect();r({x:b.left+b.width/2,y:b.top+b.height/2})},400))}).then(c=>p.mouse.click(c.x,c.y));
(async()=>{
 await E('E1-home-rest-75s',p=>collect(p,75000));
 await E('E2-pop-open-60s',async p=>{await popOpen(p);return collect(p,60000)});
 await E('E3-stage-wait-60s',async p=>{await A.tapBot(p);await L.sleep(2600);return collect(p,60000)});
 await E('E4-after-close-30s',async p=>{await popOpen(p);await L.sleep(2000);await p.mouse.click(25,120);await L.sleep(300);return collect(p,30000)});
 await E('E5-after-stage-close-30s',async p=>{await A.tapBot(p);await L.sleep(3000);await A.tapBot(p);await L.sleep(300);return collect(p,30000)});
 await E('E6-visibility',async p=>{
   const hide=(h)=>p.evaluate(h=>{Object.defineProperty(document,'hidden',{get:()=>h,configurable:true});document.dispatchEvent(new Event('visibilitychange'))},h);
   await L.start(p);for(let i=0;i<24;i++){await L.sleep(300+Math.random()*1500);await hide(true);await L.sleep(100+Math.random()*3000);await hide(false);}await L.sleep(3000);return L.stop(p)});
 await E('E7-rapid-moods',async p=>{
   const mv=['idle','attend','listen','wait','think','speak','sleep','nod','settle','settled','wake','caught','travel'];
   await L.start(p);const log=[];
   for(let r=0;r<60;r++){const n=2+Math.floor(Math.random()*5);const seq=[];for(let i=0;i<n;i++){const m=mv[Math.floor(Math.random()*mv.length)];seq.push(m);await p.evaluate(m=>oli._bot(m),m);await L.sleep(Math.random()<.5?Math.random()*60:100+Math.random()*500)}
     await p.evaluate(()=>oli._bot('idle'));await L.sleep(900);log.push({t:Math.round(performance.now?0:0),seq,final:await p.evaluate(()=>document.querySelector('.oli [data-bot] .o-bot-body').style.getPropertyValue('--b-open'))});}
   const F=await L.stop(p);R.E7log=log.filter(x=>+x.final<.9);console.log('   E7 sequences ending (900ms after idle) with open<.9:',JSON.stringify(R.E7log).slice(0,800));return F});
})().then(()=>fs.writeFileSync(L.RES+`/eyes-${W}-${red?'red-':''}${which}-summary.json`,JSON.stringify(R,null,1)))
