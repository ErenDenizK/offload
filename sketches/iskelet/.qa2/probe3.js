const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:820}});
await p.goto('file://'+__dirname+'/snapshot_probe.html');await p.waitForTimeout(1500);
await p.click('.sh-ctl [data-load=packed]');await p.waitForTimeout(600);
const st=()=>p.evaluate(()=>({scene:oli.state.scene,busy:oli.state.busy,day:document.querySelector('.o-day').className,dayA:document.querySelector('.o-day').getAttribute('aria-expanded'),work:document.querySelector('.o-work-back').getAttribute('aria-expanded'),grp:document.querySelector('[data-k="stack:g:Ev"]').className,grpH:document.querySelector('[data-k="stack:g:Ev"] .o-stack-body').style.cssText, pinned:document.querySelector('.o-pinned').className,bot:JSON.stringify(document.querySelector('.o-bot').getBoundingClientRect())}));
console.log('init',await st());
for(const [n,s] of [['day','.o-day'],['work','[data-k="pin:donem#b"]'],['grp','[data-k="stack:g:Ev"] .o-stack-title']]){await p.click('.oli '+s);await p.waitForTimeout(1500);console.log(n,await st());await p.click('.oli '+s);await p.waitForTimeout(1500);}
console.log('rest',await st());
console.log(await p.evaluate(()=>[...document.querySelectorAll('.oli [style]')].filter(e=>!e.closest('.o-bot')).map(e=>(e.dataset.k||e.className)+' => '+e.getAttribute('style').slice(0,90)).slice(0,40).join('\n')));
await b.close()})()
