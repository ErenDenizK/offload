const {launch}=require('./lib');
(async()=>{const L=await launch({w:390});
await L.load('packed');
for(const n of [3,6,10]){
 await L.ev(n=>{window.oli._add('Ev',Array.from({length:n},(_,i)=>'Ek '+i))},n-3<=0?0:n-3);
 await L.settle(800);
 await L.ev(()=>window.oli._open('stack:g:Ev',true));await L.settle(1200);
 await L.place('[data-k="stack:g:Ev"]',120);
 console.log(n,JSON.stringify(await L.ev(()=>[...document.querySelectorAll('[data-k="stack:g:Ev"] [data-k]:not([data-k*="#"])')].map(e=>e.dataset.k+'|'+e.className.toString().replace(/o-thing /,'')+'|'+Math.round(e.getBoundingClientRect().width)+'x'+Math.round(e.getBoundingClientRect().height)))));
 await L.shot('exp3-ev-'+n);
}
// what does tapping the work open
await L.load('light');
console.log(JSON.stringify(await L.ev(()=>{const p=document.querySelector('[data-k="pin:donem"]');return p.outerHTML.replace(/<svg.*?<\/svg>/g,'').slice(0,1800)})));
await L.browser.close()})();
