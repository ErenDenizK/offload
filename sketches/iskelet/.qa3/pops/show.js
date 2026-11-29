const fs=require('fs');const f=process.argv[2],ph=process.argv[3]||'open',step=+process.argv[4]||2;
const R=JSON.parse(fs.readFileSync(f));const fr=R.phases[ph];
console.log('src0',JSON.stringify(R.src0),R.srcCls0,'| src1',JSON.stringify(R.src1),R.srcCls1);
for(const x of fr){ if(x.i%step&&x.i>3&&x.i<fr.length-3)continue; const c=x.els.card,h=x.els.head,s=x.els.scrim;
 console.log(String(x.i).padStart(3),'card',c?[c[0],c[1],c[2],c[3],c[4]].map(v=>v.toFixed(1)).join(' '):'-', 'r',c?[c[5],c[6],c[7],c[8]].map(v=>v.toFixed(1)).join('/'):'-','op',c?c[9]:'-',c?c[10]:'-','src',x.srcRect?[x.srcRect.y-x.ro[1],x.srcRect.h].map(v=>v.toFixed(1)).join(' '):'', 'scrim',s?s[10]:'-', x.pxOn||'', x.px?x.px.map(p=>p.join(',')).join(' | '):'');}
