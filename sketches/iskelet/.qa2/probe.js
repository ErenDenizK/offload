const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:820}});
p.on('console',m=>console.log('C',m.type(),m.text().slice(0,150)));p.on('pageerror',e=>console.log('PE',e.message));
await p.goto('file://'+__dirname+'/snapshot.html');await p.waitForTimeout(1500);
for(const load of ['light','packed']){await p.click(`.sh-ctl [data-load=${load}]`);await p.waitForTimeout(600);
console.log(load,await p.evaluate(()=>({keys:[...document.querySelectorAll('.oli [data-k]')].map(e=>e.dataset.k).slice(0,60),due:document.querySelectorAll('.oli .o-due [data-k], .oli .o-dl-card').length,phone:JSON.stringify(document.querySelector('.sh-phone').getBoundingClientRect())})));
console.log(await p.evaluate(()=>[...document.querySelectorAll('.oli .o-due *')].slice(0,15).map(e=>e.className).join('|')));}
await b.close()})()
