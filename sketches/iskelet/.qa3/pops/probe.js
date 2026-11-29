const {chromium}=require('playwright');const path=require('path');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:820}});
p.on('console',m=>console.log('C',m.type(),m.text().slice(0,150)));p.on('pageerror',e=>console.log('PE',e.message));
await p.goto('file://'+path.join(__dirname,'snapshot.html'));await p.waitForTimeout(1500);
for(const l of ['light','packed']){await p.evaluate(l=>window.oli.setLoad(l),l);await p.waitForTimeout(1500);
console.log(l,JSON.stringify(await p.evaluate(()=>[...document.querySelectorAll('.oli [data-k]')].map(e=>{const r=e.getBoundingClientRect();return e.dataset.k+'|'+e.className.toString().split(' ').slice(0,3).join('.')+'|'+Math.round(r.top)+','+Math.round(r.height)}))));
await p.screenshot({path:path.join(__dirname,'shots/probe-'+l+'.png')});}
console.log(await p.evaluate(()=>document.querySelector('.oli').outerHTML.length), await p.evaluate(()=>Object.keys(window.oli)));
await b.close()})();
