const L=require('./lib'),A=require('./an');const fs=require('fs');
const W=+process.argv[2]||390;const red=process.argv[3]==='red';
async function toTour(p){await A.tapBot(p);await L.sleep(1300);await p.evaluate(()=>oli.aid());
 for(let i=0;i<60;i++){await L.sleep(500);const s=await p.evaluate(()=>({k:oli.aidKind,sc:oli.state.scene,b:oli.state.busy}));if(s.k==='answer'){await p.evaluate(()=>oli.aid())}if(s.sc==='home'&&s.b)return true}return false}
const MODES={natural:async p=>{await L.sleep(9000)},tap:async p=>{await L.sleep(1500);await p.mouse.click(200,420);await L.sleep(3500)},scroll:async p=>{await L.sleep(1500);await p.mouse.move(200,300);await p.mouse.wheel(0,250);await L.sleep(3500)},bot:async p=>{await L.sleep(1500);await A.tapBot(p);await L.sleep(3500)},'tap@3s':async p=>{await L.sleep(3000);await p.mouse.click(200,420);await L.sleep(3500)}};
(async()=>{for(const load of ['light','packed'])for(const [mode,fn] of Object.entries(MODES)){
 const o=await L.launch(W,{reduced:red});const p=o.p;if(load==='packed'){await p.click('.sh-ctl [data-load=packed]');await L.sleep(700)}await L.sampler(p);await p.evaluate(()=>{window.__lt.length=0});
 await L.start(p);const ok=await toTour(p);const iStart=await p.evaluate(()=>0);const nStage=(await p.evaluate(()=>window.__S.F.length));
 const mark=nStage;await fn(p);const Fall=await L.stop(p);const F=Fall.slice(mark);
 const st=await A.state(p);const fl=A.flags(F);
 const last=F[F.length-1];const rest=[W-16-56,700];const dr=Math.hypot(last.x-rest[0],last.y-rest[1]);if(dr>3)fl.push(`BOT not at rest at end ${last.x.toFixed(0)},${last.y.toFixed(0)}`);
 // float bubble vs bot at the end
 const fb=await p.evaluate(()=>{const R=document.querySelector('.oli'),ro=R.getBoundingClientRect(),s=R.querySelector('.o-say.is-float'),b=R.querySelector('[data-bot]');const rs=s.getBoundingClientRect(),rb=b.getBoundingClientRect();return {on:s.classList.contains('is-on'),text:s.textContent.slice(0,60),say:[rs.left-ro.left,rs.top-ro.top,rs.right-ro.left,rs.bottom-ro.top].map(Math.round),bot:[rb.left-ro.left,rb.top-ro.top,rb.right-ro.left,rb.bottom-ro.top].map(Math.round),root:[ro.width,ro.height]}});
 const left=fb.say[0]<0||fb.say[2]>fb.root[0];
 console.log(`## ${W}|${red?'red|':''}${load}|tour ${mode} started=${ok}`);fl.forEach(x=>console.log('   ',x));console.log('    float bubble',JSON.stringify(fb),left?'CLIPPED':'', 'gap to bot',fb.bot[1]-fb.say[3]);console.log('    END',JSON.stringify({scene:st.scene,busy:st.busy,placed:st.placed,holding:st.holding,ghosts:st.ghosts,behind:st.behind}));
 const lt=await p.evaluate(()=>window.__lt.filter(x=>x[1]>=80).length);console.log('    longtasks>=80ms:',lt,'errs',o.errs.slice(0,2));
 fs.writeFileSync(L.RES+`/s4-${W}${red?'-red':''}-${load}-${mode.replace(/\W/g,'_')}.json`,JSON.stringify(F.filter((f,i)=>i%2==0)));
 if(mode==='natural'&&load==='light')await p.screenshot({path:L.SHOTS+`/tour-end-${W}.png`});
 await o.b.close();}})()
