const L=require('./lib'),A=require('./an');
(async()=>{
 for(const rate of [1,4,8]){for(const state of ['home','stage-wait']){
  const o=await L.launch(390);const p=o.p;await L.sampler(p);
  if(state==='stage-wait'){await A.tapBot(p);await L.sleep(3000)}
  const cdp=await o.ctx.newCDPSession(p);await cdp.send('Emulation.setCPUThrottlingRate',{rate});await L.sleep(500);
  await L.start(p);await L.sleep(40000);const F=await L.stop(p);
  const t0=F[0].t,runs=[];let s=null;for(let i=0;i<F.length;i++){const c=F[i].bo<.45;if(c&&s==null)s=i;if((!c||i==F.length-1)&&s!=null){runs.push(Math.round(F[i].t-F[s].t));s=null}}
  const dts=F.slice(1).map((f,i)=>f.t-F[i].t).sort((a,b)=>a-b);
  console.log(`throttle x${rate} ${state}: frames ${F.length}/40s (median dt ${dts[dts.length>>1].toFixed(0)}ms, p95 ${dts[Math.floor(dts.length*.95)].toFixed(0)}ms) closed(<.45) runs ms: ${JSON.stringify(runs)} max ${Math.max(0,...runs)}`);
  await o.b.close();}}
})()
