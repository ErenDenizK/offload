const {launch}=require('./lib');const {S,K}=require('./scenarios');
(async()=>{const L=await launch({w:390});
for(const [id,load] of [['pin-edge-open','light'],['row-quiet','packed'],['waiting-stack','packed'],['later-day','packed'],['strip-card','light'],['overview','light'],['past','light'],['done-reopen','packed']]){
 const sc=S[id];await L.load(load);if(sc.setup)await sc.setup(L);const sel=sc.srcSel||K(sc.key);
 if(sc.top!=null)await L.place(sel,sc.top);
 const r=await L.rect(sel);let pt=sc.tapPt?await sc.tapPt(L):null;
 const res=pt?await L.tapAt(...pt):await L.tap(sc.tapSel);await L.settle(1200);
 console.log(id,load,JSON.stringify(r),JSON.stringify(pt),JSON.stringify(res),await L.ev(()=>window.oli.state.scene));
 if(await L.ev(()=>window.oli.state.scene)!=='home'){await L.tapAt(10,62);await L.settle(1200);}
}
await L.browser.close()})();
