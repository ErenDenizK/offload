const L=require('./lib'),A=require('./an');const fs=require('fs');
const W=+process.argv[2]||390;const only=process.argv[3];const reduced=process.argv[4]==='red';
async function setup(load,scroll){const o=await L.launch(W,{reduced});const p=o.p;
 if(load==='packed'){await p.click('.sh-ctl [data-load=packed]');await L.sleep(700)}
 if(scroll)await p.evaluate(y=>document.querySelector('.o-home').scrollTo(0,y),scroll);await L.sleep(500);
 await L.sampler(p);return o}
const centerOf=(p,sel,center=true)=>p.evaluate(([sel,center])=>{const e=document.querySelector('.oli '+sel);if(!e)return null;if(center)e.scrollIntoView({block:'center',behavior:'instant'});const r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}},[sel,center]);
async function clickSel(p,sel,center=false){const c=await centerOf(p,sel,center);if(!c)throw new Error('no '+sel);if(center)await L.sleep(450);const c2=await centerOf(p,sel,false);await p.mouse.click(c2.x,c2.y)}
const closeTap=p=>p.mouse.click(25,120);
const openSteps={
 row:async p=>clickSel(p,'[data-k="burs"] [data-act=open]',true),
 share:async p=>clickSel(p,'[data-k="share:fizik"] [data-act=open]',true),
 work:async p=>clickSel(p,'[data-k="share:donem"] [data-act=open]',true),
 strip:async p=>clickSel(p,'[data-k="dl:fizik"]',false),
 piece:async p=>{await p.evaluate(()=>{const t=document.querySelector('.oli [data-k="stack:g:Ev"] .o-stack-title');t.click()});await L.sleep(1300);await clickSel(p,'[data-k="dus"] [data-act=open]',true)},
};
const SEQ={};
for(const [k,f] of Object.entries(openSteps)){
 SEQ['pop '+k+' open>close']=async p=>{await f(p);await L.sleep(2600);await closeTap(p);await L.sleep(2200)};
 SEQ['pop '+k+' open>talk(stage)>close stage>close pop']=async p=>{await f(p);await L.sleep(2600);await A.tapBot(p);await L.sleep(3500);await A.tapBot(p);await L.sleep(2500);await closeTap(p);await L.sleep(2200)};
 for(const pct of [25,50,75]){
  SEQ['pop '+k+' open>close@'+pct+'%']=async p=>{await f(p);await L.sleep(650*pct/100);await closeTap(p);await L.sleep(2600)};
  SEQ['pop '+k+' open>close>reopen@'+pct+'%']=async p=>{await f(p);await L.sleep(2400);await closeTap(p);await L.sleep(650*pct/100);await f(p);await L.sleep(2600);await closeTap(p);await L.sleep(2000)};
 }
}
SEQ['pop row>close>tapBot immediately']=async p=>{await openSteps.row(p);await L.sleep(2400);await closeTap(p);await L.sleep(150);await A.tapBot(p);await L.sleep(3600);await A.tapBot(p);await L.sleep(2500)};
SEQ['pop row>tapBot during open travel']=async p=>{await openSteps.row(p);await L.sleep(180);await A.tapBot(p);await L.sleep(3600);await A.tapBot(p);await L.sleep(2800);await closeTap(p);await L.sleep(2200)};
SEQ['pop row>other row while open (strip) x3 rapid']=async p=>{await openSteps.row(p);await L.sleep(500);await closeTap(p);await L.sleep(120);await openSteps.share(p);await L.sleep(200);await closeTap(p);await L.sleep(100);await openSteps.strip(p);await L.sleep(2200);await closeTap(p);await L.sleep(2500)};
SEQ['tour: talk>aid>finish>place']=async p=>{await A.tapBot(p);await L.sleep(1300);await p.evaluate(()=>oli.aid());await L.sleep(16000)};
SEQ['tour: interrupted by tap']=async p=>{await A.tapBot(p);await L.sleep(1300);await p.evaluate(()=>oli.aid());await L.sleep(11500);await p.mouse.click(200,300);await L.sleep(3000)};
SEQ['tour: interrupted by scroll']=async p=>{await A.tapBot(p);await L.sleep(1300);await p.evaluate(()=>oli.aid());await L.sleep(11500);await p.mouse.move(200,300);await p.mouse.wheel(0,200);await L.sleep(3500)};
SEQ['tour: interrupted by bot tap']=async p=>{await A.tapBot(p);await L.sleep(1300);await p.evaluate(()=>oli.aid());await L.sleep(11500);await A.tapBot(p);await L.sleep(3500)};
SEQ['tour: typed (key)']=async p=>{await A.tapBot(p);await L.sleep(3200);await p.click('.oli .o-ctl-key');await L.sleep(600);await p.evaluate(()=>oli.aid());await L.sleep(4500);await A.tapBot(p);await L.sleep(16000)};
(async()=>{const res={};
 for(const [load,scroll] of (process.env.CFGS?JSON.parse(process.env.CFGS):[['light',0]]))for(const [name,fn] of Object.entries(SEQ)){
  if(only&&!name.includes(only))continue;
  const {b,p,errs}=await setup(load,scroll);await p.evaluate(()=>{window.__lt.length=0});
  const rest=await p.evaluate(()=>{const r=document.querySelector('.oli [data-bot]').getBoundingClientRect(),o=document.querySelector('.oli').getBoundingClientRect();return [r.left-o.left,r.top-o.top]});
  await L.start(p);let ex='';try{await fn(p)}catch(e){ex=String(e).slice(0,120)}const F=await L.stop(p);await L.sleep(400);const st=await A.state(p);
  const lt=await p.evaluate(()=>window.__lt);const fl=A.flags(F);if(lt.filter(x=>x[1]>=80).length)fl.push('LONGTASKS>=80ms (start,dur): '+JSON.stringify(lt.filter(x=>x[1]>=80).slice(0,8)));const last=F[F.length-1];const dr=Math.hypot(last.x-rest[0],last.y-rest[1]);if(dr>3)fl.push(`BOT not at rest at end: ${last.x.toFixed(0)},${last.y.toFixed(0)} vs rest ${rest.map(Math.round)}`);
  // pop settle: bot vs slot
  const ps=F.filter(f=>f.slot&&f.popK);if(ps.length){const f=ps[ps.length-1];const d=Math.hypot(f.px+f.w/2-f.slot[0],f.py+f.h/2-f.slot[1]);if(d>6)fl.push(`bot not on slot at last pop frame (dist ${d.toFixed(1)}px)`)}
  if(st.scene!=='home'&&!/open>talk/.test(name)||st.lifted||st.ghosts||!st.popHidden)fl.push('LEFTOVER '+JSON.stringify({scene:st.scene,lifted:st.lifted,ghosts:st.ghosts,popHidden:st.popHidden,behind:st.behind,scrim:st.scrim}));
  const key=`${W}|${reduced?'red|':''}${load}|${name}`;res[key]={flags:fl,end:st,errs,ex};
  fs.writeFileSync(L.RES+'/s2-'+key.replace(/[^\w]+/g,'_')+'.json',JSON.stringify({F:F.filter((f,i)=>i%2==0),st}));
  console.log('##',key,ex);fl.forEach(x=>console.log('  ',x));console.log('   END',JSON.stringify(st).slice(0,300));if(errs.length)console.log('   ERR',errs.slice(0,3));
  await b.close();}
})()
