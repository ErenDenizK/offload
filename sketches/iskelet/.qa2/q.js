const fs=require('fs');const rows=[];for(const f of fs.readdirSync('results2')){if(!f.endsWith('.jsonl'))continue;for(const l of fs.readFileSync('results2/'+f,'utf8').split('\n')){if(l.trim()){const r=JSON.parse(l);if(!r.crash&&!r.error)rows.push(r)}}}
module.exports=rows;
const [motion,idre,red]=process.argv.slice(2);
if(motion){for(const r of rows){if(r.spec.motion!==motion)continue;if((r.name==='reduced')!==(red==='red'))continue;if(r.spec.motion==='stage'&&r.name==='base')continue;
 const sp=r.spikes.filter(s=>Math.abs(s.d*16.7/Math.max(s.rawDt,1))>40&&s.rawDt<=21&&new RegExp(idre).test(s.id));
 if(sp.length)console.log(r.name,r.w,r.spec.tag||'',r.spec.dir,r.spec.pct,'T',r.T,'taps',r.taps.map(t=>t.real+':'+t.hit).join(','),'|',sp.slice(0,4).map(x=>x.id+'.'+x.axis+' '+x.d+'@'+x.at+' dt'+x.rawDt).join(' '))}}
