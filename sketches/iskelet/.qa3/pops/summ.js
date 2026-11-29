const fs=require('fs'),path=require('path');const {analyze}=require('./analyze');
const dir=path.join(__dirname,'..','results','pops');const pat=new RegExp(process.argv[2]||'pixel-base');
const kinds=process.argv[3]?new RegExp(process.argv[3]):null;
for(const f of fs.readdirSync(dir).filter(f=>pat.test(f)&&f.endsWith('.json')).sort()){const R=JSON.parse(fs.readFileSync(path.join(dir,f)));const F=analyze(R);
 console.log('==',F.id,'Topen',F.nums.Topen,'Tclose',F.nums.Tclose);
 for(const x of F.flags) if(!kinds||kinds.test(x.k)) console.log('  ',x.sev,x.k,'|',x.msg.slice(0,330));}
