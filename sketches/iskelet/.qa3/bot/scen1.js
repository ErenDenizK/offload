const L=require('./lib'),A=require('./an');const fs=require('fs');
const W=+process.argv[2]||390;const only=process.argv[3];
const CFG=[['light',0],['light',400],['packed',0],['packed',500]];
async function setup(load,scroll,reduced){const o=await L.launch(W,{reduced});const p=o.p;
 if(load==='packed'){await p.click('.sh-ctl [data-load=packed]');await L.sleep(700)}
 if(scroll)await p.evaluate(y=>document.querySelector('.o-home').scrollTo(0,y),scroll);await L.sleep(500);
 await L.sampler(p);return o}
const SEQ={
 'open>listen>wait>close':async p=>{await A.tapBot(p);await L.sleep(3600);await A.tapBot(p);await L.sleep(2200)},
 'open>close@listen':async p=>{await A.tapBot(p);await L.sleep(900);await A.tapBot(p);await L.sleep(2000)},
 'open>key>close':async p=>{await A.tapBot(p);await L.sleep(3200);await p.click('.oli .o-ctl-key');await L.sleep(1200);await A.tapBot(p);await L.sleep(2200)},
 'open>key>talk>close':async p=>{await A.tapBot(p);await L.sleep(3200);await p.click('.oli .o-ctl-key');await L.sleep(1000);await p.click('.oli .o-ctl-talk');await L.sleep(1500);await p.click('.oli .o-ctl-talk');await L.sleep(1200);await A.tapBot(p);await L.sleep(2200)},
 'open>aid>finish tour':async p=>{await A.tapBot(p);await L.sleep(1200);await p.evaluate(()=>oli.aid());await L.sleep(14000)},
};
for(const pct of [25,50,75]){
 SEQ['open>close@'+pct+'%open']=async p=>{await A.tapBot(p);await L.sleep(450*pct/100);await A.tapBot(p);await L.sleep(2500)};
 SEQ['open>wait>close>open@'+pct+'%close']=async p=>{await A.tapBot(p);await L.sleep(3300);await A.tapBot(p);await L.sleep(650*pct/100);await A.tapBot(p);await L.sleep(3000);await A.tapBot(p);await L.sleep(2500)};
}
SEQ['rapid6@110']=async p=>{for(let i=0;i<6;i++){await A.tapBot(p);await L.sleep(110)}await L.sleep(3000)};
SEQ['rapid8@50']=async p=>{for(let i=0;i<8;i++){await A.tapBot(p);await L.sleep(50)}await L.sleep(3000)};
(async()=>{const res={};
 for(const [load,scroll] of CFG)for(const [name,fn] of Object.entries(SEQ)){
  if(only&&!name.includes(only))continue;
  const {b,p,errs}=await setup(load,scroll);await L.start(p);await fn(p);const F=await L.stop(p);await L.sleep(300);const st=await A.state(p);
  const fl=A.flags(F);const key=`${W}|${load}|${scroll}|${name}`;res[key]={flags:fl,end:st,errs};
  fs.writeFileSync(L.RES+'/s1-'+key.replace(/[^\w]+/g,'_')+'.json',JSON.stringify({F:F.filter((f,i)=>i%2==0),st}));
  console.log('##',key);fl.forEach(x=>console.log('  ',x));console.log('   END',JSON.stringify(st).slice(0,400));if(errs.length)console.log('   ERR',errs.slice(0,3));
  await b.close();}
 fs.writeFileSync(L.RES+`/s1-${W}-summary.json`,JSON.stringify(res,null,1));
})()
