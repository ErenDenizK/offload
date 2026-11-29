const L=require('./lib'),A=require('./an');
(async()=>{
 for(const pct of [0,25,50,75]){
 const o=await L.launch(390);const p=o.p;await L.sampler(p);
 await p.evaluate(()=>document.querySelector('.oli [data-k="stack:g:Ev"] .o-stack-title').click());await L.sleep(1500);
 const pt=async()=>p.evaluate(()=>{const e=document.querySelector('.oli [data-k="dus"] [data-act=open]');e.scrollIntoView({block:'center'});const r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}});
 let c=await pt();await L.sleep(500);c=await pt();
 await L.start(p);await p.mouse.click(c.x,c.y);await L.sleep(2600);await p.mouse.click(25,120);await L.sleep(650*pct/100);
 c=await pt();await p.mouse.click(c.x,c.y);await L.sleep(3000);
 const st=await A.state(p);await p.screenshot({path:L.SHOTS+`/piece-reopen-${pct}.png`});
 await p.mouse.click(25,120);await L.sleep(2500);const st2=await A.state(p);
 const F=await L.stop(p);console.log('pct',pct,'after reopen:',JSON.stringify({scene:st.scene,popHidden:st.popHidden,scrim:st.scrim,lifted:st.lifted,bot:st.botT,pop:st.pop}),'| after tap-outside:',JSON.stringify({scene:st2.scene,popHidden:st2.popHidden,scrim:st2.scrim,lifted:st2.lifted,bot:st2.botT}));
 await o.b.close();}
})()
