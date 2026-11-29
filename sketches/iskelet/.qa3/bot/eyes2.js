const L=require('./lib'),A=require('./an');const fs=require('fs');
const red=process.argv[2]==='red';const which=process.argv[3]||'all';
function closedRuns(F){const t0=F[0].t,r=[];let s=null;for(let i=0;i<F.length;i++){const c=F[i].bo<.45;if(c&&s==null)s=i;if((!c||i===F.length-1)&&s!=null){r.push({t:Math.round(F[s].t-t0),dur:Math.round(F[i].t-F[s].t),mood:F[s].mood,scene:F[s].scene});s=null}}return r.filter(x=>x.dur>300)}
async function E(name,fn){if(which!=='all'&&!name.startsWith(which))return;const o=await L.launch(390,{reduced:red});await L.sampler(o.p);const F=await fn(o.p);console.log('##',name,red?'[reduced]':'','closed>300ms:',JSON.stringify(closedRuns(F)),'scenes',[...new Set(F.map(f=>f.scene))].join(','),'moods',JSON.stringify(F.reduce((a,f)=>(a[f.mood]=(a[f.mood]||0)+1,a),{})));fs.writeFileSync(L.RES+`/eyes2-${red?'red-':''}${name.replace(/\W+/g,'_')}.json`,JSON.stringify(F.map(f=>({t:f.t,bo:f.bo,mood:f.mood,scene:f.scene,x:f.x,y:f.y}))));if(o.errs.length)console.log('  console',o.errs);await o.b.close()}
(async()=>{
 // long dictation by voice: no touch for > 60 s between opening tap and stage close; placing then runs
 await E('E8-voice-only-long-then-place',async p=>{await L.start(p);await A.tapBot(p);await L.sleep(2600);await L.sleep(58000);await p.evaluate(()=>oli.aid());await L.sleep(26000);return L.stop(p)});
 // closing a pop by keyboard after > 60 s
 await E('E9-pop-60s-then-escape',async p=>{await p.evaluate(()=>{const e=document.querySelector('.oli [data-k="burs"] [data-act=open]');e.scrollIntoView({block:'center'});});await L.sleep(500);const c=await p.evaluate(()=>{const r=document.querySelector('.oli [data-k="burs"] [data-act=open]').getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}});await L.start(p);await p.mouse.click(c.x,c.y);await L.sleep(61000);await p.keyboard.press('Escape');await L.sleep(9000);return L.stop(p)});
 // sleep then touch on a thing
 await E('E10-sleep-then-tap-thing',async p=>{await L.start(p);await L.sleep(66000);const c=await p.evaluate(()=>{const e=document.querySelector('.oli [data-k="burs"] [data-act=open]');e.scrollIntoView({block:'center'});const r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}});await L.sleep(300);await p.mouse.click(c.x,c.y);await L.sleep(4000);return L.stop(p)});
 await E('E11-reduced-home-35s',async p=>{await L.start(p);await L.sleep(35000);return L.stop(p)});
})()
