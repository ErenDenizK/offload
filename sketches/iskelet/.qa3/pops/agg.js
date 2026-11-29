const fs=require('fs'),path=require('path');const {analyze}=require('./analyze');
const dir=path.join(__dirname,'..','results','pops');const pat=new RegExp(process.argv[2]||'base');
const by={};
for(const f of fs.readdirSync(dir).filter(f=>pat.test(f)&&f.endsWith('.json')&&!/-int|-sub|-out|rt\.json/.test(f))){const R=JSON.parse(fs.readFileSync(path.join(dir,f)));if(R.crash)continue;const F=analyze(R);
 for(const x of F.flags){const key=R.sc+'|'+x.k;(by[key]=by[key]||[]).push({id:F.id+(R.mode==='pixel'?'/px':''),sev:x.sev,msg:x.msg});}}
for(const [k,v] of Object.entries(by).sort()){console.log('##',k,'n='+v.length,'sev',[...new Set(v.map(x=>x.sev))].join(','));for(const x of v.slice(0,3))console.log('    ',x.id,'|',x.msg.slice(0,260))}
