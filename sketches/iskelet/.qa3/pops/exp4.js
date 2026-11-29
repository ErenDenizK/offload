const {launch}=require('./lib');
(async()=>{const L=await launch({w:390});
await L.load('light'); await L.place('[data-k="pin:donem"]',150);
const pr=await L.rect('[data-k="pin:donem"]'), br=await L.rect('[data-k="pin:donem#b"]'), sr=await L.rect('[data-k="share:donem"]'), tr=await L.rect('[data-k="pin:donem#ti"]');
console.log(JSON.stringify({pr,br,sr,tr}));
const pts={title:[tr.x+20,tr.y+8],leaf:[pr.x+pr.w-30,pr.y+30],edgeL:[pr.x+2,pr.y+30],gapBetween:[pr.x+pr.w/2,br.y+br.h+ (sr.y-(br.y+br.h))/2],sharebody:[sr.x+100,sr.y+30],rightOfShare:[pr.x+pr.w-4,sr.y+30],topEdge:[pr.x+100,pr.y+1]};
for(const [n,[x,y]] of Object.entries(pts)){
 const r=await L.tapAt(x,y);await L.settle(1200);
 const st=await L.ev(()=>({scene:window.oli.state.scene,pop:document.querySelector('.oli').dataset.pop,key:document.querySelector('.o-pop-card')&&document.querySelector('.o-pop-card').getAttribute('aria-label'), open:document.querySelector('[data-k="pin:donem#b"]').getAttribute('aria-expanded')}));
 console.log(n,JSON.stringify(r),JSON.stringify(st));
 if(st.scene==='pop'){await L.tapAt(10,50);await L.settle(1200);}
 else if(st.open==='true'){await L.tapAt(x,y);await L.settle(1000);}
}
await L.browser.close()})();
