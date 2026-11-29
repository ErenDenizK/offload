const L=require('./lib');
(async()=>{const {b,p,errs}=await L.launch(390);await L.sampler(p);
await L.start(p);await p.click('.oli [data-bot]');await L.sleep(3500);await p.click('.oli [data-bot]');await L.sleep(2500);let F=await L.stop(p);
const t0=F[0].t;let prev=null;
for(const f of F){const key=[f.scene,f.mood,f.stO.toFixed(2),f.stBf,f.hO,f.hF,f.hBf,f.scO.toFixed(2),f.scBf,f.cv,f.cs,f.bgO,f.behind,f.bz].join('|');
 if(prev==null||key!==prev){console.log((f.t-t0).toFixed(0),'bot',f.x.toFixed(0),f.y.toFixed(0),f.w.toFixed(0),key);} prev=key;}
console.log(errs);
await b.close()})()
