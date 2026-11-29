const {launch}=require('./lib');
(async()=>{const L=await launch({w:390});await L.load('light');
console.log(JSON.stringify(await L.ev(()=>[...document.querySelectorAll('.o-dl-bar [data-act]')].map(b=>b.textContent.trim()+':'+b.dataset.d+':'+b.dataset.act))));
const r=await L.ev(()=>{const b=[...document.querySelectorAll('.o-dl-bar [data-act="dl-day"]')].find(b=>b.textContent.trim().startsWith('Cum'));if(!b)return null;const r=b.getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]});
console.log(r);if(r){await L.tapAt(r[0],r[1]);await L.settle(1500);console.log(JSON.stringify(await L.rect('[data-k="dl:donem"]')))}
await L.browser.close()})();
