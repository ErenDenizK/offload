const {launch,FRAME,sleep}=require('./lib');const {S,K}=require('./scenarios');
(async()=>{const id=process.argv[2]||'share-donem-closed',pct=+(process.argv[3]||.5);const sc=S[id];const L=await launch({w:390});L.pace=0;const P=130;await L.rate(FRAME/P);
const pad=async t0=>{const d=P-(Date.now()-t0);if(d>0)await sleep(d)};
const sel=sc.srcSel||K(sc.key);await L.load('light');if(sc.setup)await sc.setup(L);if(sc.top!=null)await L.place(sel,sc.top);
const pt=await L.centerOf(sel);await L.tap(sc.tapSel);await L.settle(1200);
await L.tapAt(10,62);const f=Math.round(pct*28);
for(let i=0;i<f;i++){const t=Date.now();await L.step(1,0);await pad(t)}
await L.tapAt(pt[0],pt[1]);
const marks=[0,3,6,10,16,24];let k=0;
for(let i=0;i<=24;i++){if(marks.includes(i))await L.shot(`int-${id}-c2o${pct*100}-f${i}`);const t=Date.now();await L.step(1,0);await pad(t)}
await L.browser.close()})();
