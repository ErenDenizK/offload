const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:820}});
p.on('console',m=>console.log('C',m.type(),m.text().slice(0,200)));p.on('pageerror',e=>console.log('PE',e.message));
await p.goto('file://'+__dirname+'/../snapshot.html');await p.waitForTimeout(1500);
console.log(await p.evaluate(()=>{const o=document.querySelector('.oli');const bot=document.querySelector('.o-bot');return JSON.stringify({keys:Object.keys(window.oli),state:window.oli.state,bot:bot.outerHTML.slice(0,1500),botStyle:bot.getAttribute('style'),rootAttrs:[...o.attributes].map(a=>a.name+'='+a.value),layers:[...o.children].map(c=>c.className+' '+getComputedStyle(c).zIndex)})}));
await b.close()})()
