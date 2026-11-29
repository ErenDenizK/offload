const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:390,height:820}});
await p.goto('file://'+__dirname+'/snapshot_probe.html');await p.waitForTimeout(1500);
console.log(await p.evaluate(()=>{const S=oli._S();return S.things.map(t=>t.id+':'+(t.group||'')+':'+(t.due?t.due.d:'-')+':'+t.state).join(' ')}));
// frame dt
const dts=await p.evaluate(()=>new Promise(r=>{const a=[];let l=performance.now();const f=t=>{a.push(t-l);l=t;a.length<60?requestAnimationFrame(f):r(a)};requestAnimationFrame(f)}));
console.log('dt',dts.slice(5).map(x=>Math.round(x)).join(','));
console.log(await p.evaluate(()=>{const R=document.querySelector('.oli');return R.className+' '+R.getBoundingClientRect().width+' '+JSON.stringify(R.dataset)}));
await b.close()})()
