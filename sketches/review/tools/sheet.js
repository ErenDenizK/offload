const {chromium}=require('playwright');
const S=process.argv[2];
(async()=>{const b=await chromium.launch();const shots=[];
 const p=await b.newPage({viewport:{width:390,height:844},deviceScaleFactor:2});
 const errs=[];p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});p.on('pageerror',e=>errs.push(String(e)));
 await p.goto('file://'+S+'/wrapped.html');await p.waitForTimeout(400);
 const ids=['top','calismalar','sorular','eksikler'];
 for(const id of ids){
   if(id==='top') await p.evaluate(()=>scrollTo(0,0)); else await p.evaluate(i=>{const e=document.getElementById(i);scrollTo(0,e.offsetTop-8)},id);
   if(id==='calismalar'){const w=await p.$('#studies .why');await w.click();await p.waitForTimeout(400);}
   await p.waitForTimeout(200);await p.screenshot({path:S+'/sh_p_'+id+'.png'});
 }
 await p.evaluate(()=>{const e=document.getElementById('yolculuk');scrollTo(0,e.offsetTop-300)});
 await p.evaluate(()=>{document.getElementById('strip').scrollLeft=600});await p.waitForTimeout(200);
 await p.screenshot({path:S+'/sh_p_yol.png'});
 const d=await b.newPage({viewport:{width:1280,height:900}});
 d.on('pageerror',e=>errs.push(String(e)));
 await d.goto('file://'+S+'/wrapped.html');await d.waitForTimeout(400);
 await d.screenshot({path:S+'/sh_d_top.png'});
 await d.evaluate(()=>{const e=document.getElementById('sorular');scrollTo(0,e.offsetTop-8)});await d.waitForTimeout(200);
 await d.screenshot({path:S+'/sh_d_q.png'});
 console.log('errs',errs);
 await b.close();})();
