const R = require('./runner');
(async () => {
  const {browser, page, errs} = await R.launch({w: 390});
  await R.reset(page,'packed'); await page.evaluate(()=>window.__Q.state());
  await R.prep(page,'[data-k="pin:donem#b"]');
  const r = await page.evaluate(async()=>{
    const ids=['pin:donem','pin:donem#b','pin:donem#days','pin:donem#prior','pin:donem#d1','pin:donem#lb','share:donem','burs'];
    const out=[];const t0=performance.now();
    const snap=()=>out.push([Math.round(performance.now()-t0),...ids.map(i=>{const e=document.querySelector(`.oli [data-k="${i}"]`);if(!e)return'-';const b=e.getBoundingClientRect();return Math.round(b.top)+'/'+Math.round(b.height)})].join(' '));
    snap();
    window.__Q.tap(['[data-k="pin:donem#b"]']);
    for(let i=0;i<40;i++){await new Promise(r=>requestAnimationFrame(r));snap();}
    return out;});
  console.log('t  '+['pin','b','days','prior','d1','lb','share','burs'].join(' ')+'\n'+r.join('\n'));
  await page.screenshot({path:'shots/work-open.png'});
  await browser.close();
})();
