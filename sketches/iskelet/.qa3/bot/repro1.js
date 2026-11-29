const L=require('./lib'),A=require('./an');
(async()=>{
 for(const delay of [100,180,300,500,900,2500]){
 const o=await L.launch(390);const p=o.p;await L.sampler(p);
 const c=await p.evaluate(()=>{const e=document.querySelector('.oli [data-k="burs"] [data-act=open]');e.scrollIntoView({block:'center'});return null});await L.sleep(500);
 const pt=await p.evaluate(()=>{const r=document.querySelector('.oli [data-k="burs"] [data-act=open]').getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}});
 await L.start(p);await p.mouse.click(pt.x,pt.y);await L.sleep(delay);await A.tapBot(p);await L.sleep(3500);
 const mid=await p.evaluate(()=>({behind:document.querySelector('.oli').hasAttribute('data-bot-behind'),bz:getComputedStyle(document.querySelector('.o-bot')).zIndex,scene:oli.state.scene,phase:oli.state.phase}));
 await p.screenshot({path:L.SHOTS+`/behind-stuck-${delay}.png`});
 await A.tapBot(p);await L.sleep(3000);
 const mid2=await p.evaluate(()=>({behind:document.querySelector('.oli').hasAttribute('data-bot-behind'),bz:getComputedStyle(document.querySelector('.o-bot')).zIndex,scene:document.querySelector('.oli').dataset.scene,pop:document.querySelector('.oli').dataset.pop}));
 const F=await L.stop(p);
 const stg=F.filter(f=>f.scene==='stage');const beh=stg.filter(f=>f.behind==='1');
 console.log('delay',delay,'in-stage after 3.5s:',JSON.stringify(mid),'| frames in stage',stg.length,'with behind flag',beh.length,'| after stage close:',JSON.stringify(mid2));
 await o.b.close();}
})()
