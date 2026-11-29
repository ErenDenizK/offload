const {launch}=require('./lib');
(async()=>{const L=await launch({w:390});
await L.load('light');
await L.place('[data-k="share:donem"]',200);
const src=await L.rect('[data-k="share:donem"]');console.log('src',JSON.stringify(src));
const t0=Date.now();
await L.tap('[data-k="share:donem"] .o-thing-body');
const fr=await L.run(60,{});
console.log('ms',Date.now()-t0, 'errs',L.errs);
const tab=await L.table();
for(const f of fr.filter((f,i)=>i%4==0||i<4)){const c=f.els.card;console.log(f.i,c?c.slice(0,11).map(v=>+v.toFixed?+v.toFixed(1):v).join(','):null,'scrim',f.els.scrim&&f.els.scrim[10], f.hits&&f.hits.join('/'))}
console.log(JSON.stringify(tab[fr[30].els.card[11]]).slice(0,600));
await L.browser.close()})();
