const L=require('./lib');
(async()=>{const o=await L.launch(390);const p=o.p;await L.sampler(p);await L.start(p);await p.mouse.move(200,300);
 for(let i=0;i<13;i++){await p.mouse.wheel(0,i%2?-120:120);await L.sleep(5000)}
 const F=await L.stop(p);const s=F.find(f=>f.mood==='sleep');console.log('wheel-scrolling every 5s for 65s: first sleep at t',s&&Math.round(s.t-F[0].t),'scroll positions seen',[...new Set(F.map(f=>Math.round(f.hs)))].length);await o.b.close()})()
