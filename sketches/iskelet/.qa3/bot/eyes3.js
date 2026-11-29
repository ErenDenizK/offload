const L=require('./lib'),A=require('./an');const fs=require('fs');
(async()=>{const o=await L.launch(390);const p=o.p;await L.sampler(p);await L.start(p);await A.tapBot(p);await L.sleep(60000);await p.evaluate(()=>oli.aid());
 for(let i=0;i<30;i++){await L.sleep(1000);const k=await p.evaluate(()=>oli.aidKind);if(k==='answer'){await p.evaluate(()=>oli.aid())}if(await p.evaluate(()=>oli.state.scene)==='home'&&!await p.evaluate(()=>oli.state.busy))break}
 await L.sleep(9000);const F=await L.stop(p);
 const t0=F[0].t;const sl=F.find(f=>f.mood==='sleep');const first=F.find((f,i)=>i&&f.scene==='home'&&F[i-1].scene!=='home');
 console.log('home reached t',first&&Math.round(first.t-t0),'sleep first t',sl&&Math.round(sl.t-t0),'scene at sleep',sl&&sl.scene,'moods',JSON.stringify(F.reduce((a,f)=>(a[f.mood]=(a[f.mood]||0)+1,a),{})));
 fs.writeFileSync(L.RES+'/eyes3-voice.json',JSON.stringify(F.map(f=>({t:f.t,bo:f.bo,mood:f.mood,scene:f.scene,x:f.x,y:f.y}))));await o.b.close()})()
