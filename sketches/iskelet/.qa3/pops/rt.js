// real-time cross-check (no fake clock): in-page rAF sampler of scrim opacity vs card geometry for open and close
const {launch,sleep}=require('./lib');const {S,K}=require('./scenarios');const fs=require('fs'),path=require('path');
(async()=>{const L=await launch({w:390,virtual:false});const out={};
for(const id of (process.argv[2]||'share-donem-open,pin-edge-closed,strip-card,row-quiet').split(',')){const sc=S[id];await L.ev(()=>window.oli.setLoad('light'));await sleep(1800);
 if(sc.setup)await sc.setup(L);await L.ev(()=>{document.querySelector('.o-home').scrollTop=0});await sleep(300);
 const sel=sc.srcSel||K(sc.key);if(sc.top!=null)await L.ev(([s,t])=>{const e=document.querySelector('.oli '+s),h=document.querySelector('.o-home');h.scrollTop=h.scrollTop+e.getBoundingClientRect().top-h.getBoundingClientRect().top-t},[sel,sc.top]);await sleep(500);
 const pt=sc.tapPt?await sc.tapPt(L):null;
 const r=await L.ev(async([tapSel,pt,sel])=>{const P=window.__P;const rec=[];let t0=performance.now();let run=true;
  const smp=()=>{const c=document.querySelector('.o-pop .o-pop-card'),s=document.querySelector('.o-scrim'),b=c&&c.getBoundingClientRect();const m=c&&/inset\(0px 0px ([\d.]+)px/.exec(getComputedStyle(c).clipPath||'');rec.push({t:+(performance.now()-t0).toFixed(1),scrim:+getComputedStyle(s).opacity,y:b?+b.top.toFixed(1):null,vh:b?+(b.height-(m?parseFloat(m[1]):0)).toFixed(1):null,botBehind:document.querySelector('.oli').dataset.botBehind!=null});if(run)requestAnimationFrame(smp)};
  requestAnimationFrame(smp);const wait=ms=>new Promise(r=>setTimeout(r,ms));
  await wait(100);const o0=rec.length;t0=performance.now();if(pt)P.tapAt(pt[0],pt[1]);else P.tap(tapSel);await wait(1500);const o1=rec.length;
  P.tapAt(10,62);await wait(1500);run=false;return {open:rec.slice(o0,o1),close:rec.slice(o1)}},[sc.tapSel,pt,sel]);
 out[id]=r;await sleep(500);await L.ev(()=>window.oli.setLoad('light'));
}
fs.writeFileSync(path.join(__dirname,'..','results','pops','rt.json'),JSON.stringify(out));
for(const [id,r] of Object.entries(out)){const cl=r.close;const base=cl.find(f=>f.scrim<1)||cl[0];
 const t0=cl.findIndex(f=>f.scrim<.99);const T0=cl[t0>0?t0-1:0].t;
 const fin=cl.filter(f=>f.vh!=null);const vh0=fin[0].vh,vhE=fin[fin.length-1].vh;
 console.log(id,'close: ms after tap when scrim<0.2:',(cl.find(f=>f.scrim<.2&&f.t>T0)||{}).t-T0,' card travelled fraction at that time:',(()=>{const f=cl.find(f=>f.scrim<.2&&f.t>T0);return f&&f.vh!=null?((vh0-f.vh)/(vh0-vhE)).toFixed(2):'n/a'})(),' card gone at ms:',(()=>{const f=cl.find(f=>f.vh==null&&f.t>T0+50);return f?f.t-T0:'n/a'})());
 const op=r.open;const tt=op.findIndex(f=>f.scrim>.01);console.log(' open: scrim reaches .9 at',(op.find(f=>f.scrim>.9)||{}).t-op[tt].t,'ms; frames',op.length);}
await L.browser.close()})();
