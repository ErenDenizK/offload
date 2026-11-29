const fs=require('fs');
for(const w of [390,360,430]){const out=JSON.parse(fs.readFileSync(`results/s3-${w}.json`));console.log('== width',w,'cases',out.length);
 const ov=(a,b)=>a&&b&&Math.min(a.r,b.r)-Math.max(a.x,b.x)>1&&Math.min(a.b,b.b)-Math.max(a.y,b.y)>1;
 const inter=(a,b)=>{const ix=Math.min(a.r,b.r)-Math.max(a.x,b.x),iy=Math.min(a.b,b.b)-Math.max(a.y,b.y);return ix>0&&iy>0?+(ix*iy/(a.w*a.h)).toFixed(2):0};
 const issues={};
 for(const {kk,m} of out){if(!m.say){(issues['no say']=issues['no say']||[]).push(kk);continue}
  const f=[];
  if(ov(m.bot,m.say))f.push('bot~say '+inter(m.bot,m.say));
  if(ov(m.bot,m.menu))f.push('bot~menu '+inter(m.bot,m.menu));
  if(ov(m.bot,m.card))f.push('bot~card '+inter(m.bot,m.card));
  const d=Math.hypot(m.bot.x+m.bot.w/2-(m.slot.x+m.slot.w/2),m.bot.y+m.bot.h/2-(m.slot.y+m.slot.h/2));if(d>6)f.push('off-slot '+d.toFixed(0));
  if(m.say.r>m.root.w+1)f.push('say right edge '+m.say.r+'>'+m.root.w);
  if(m.menu&&m.menu.b>m.root.h)f.push('menu bottom '+m.menu.b+'>'+m.root.h);
  if(m.bot.b>m.root.h||m.bot.r>m.root.w)f.push('bot outside');
  if(m.sayClip)f.push('say clipped');
  if(m.popScrollable>1)f.push('pop scrolls '+m.popScrollable);
  if(m.behind)f.push('behind set '+m.behind);
  if(m.menu&&m.card&&m.card.b>m.menu.y+2)f.push('card overlaps menu');
  if(m.say&&m.card&&m.say.y<m.card.b-1&&m.say.y>m.card.y)f.push('say overlaps card');
  if(m.menu&&m.say&&m.say.b>m.menu.y+2)f.push('say overlaps menu');
  for(const x of f){(issues[x.replace(/[\d.]+/g,'#')]=issues[x.replace(/[\d.]+/g,'#')]||[]).push(kk+' ('+x+')')}}
 for(const [k,v] of Object.entries(issues))console.log(' ',k,v.length,v.slice(0,3).join(' | '));
 const s=out.filter(o=>o.m.say).map(o=>o.m);console.log('  sample: bot-say gap x', s.map(m=>m.say.x-(m.bot.x+m.bot.w)).filter((v,i,a)=>a.indexOf(v)===i).slice(0,6),'say width',[...new Set(s.map(m=>m.say.w))],'bottom of menu max',Math.max(...s.map(m=>m.menu?m.menu.b:0)),'root h',s[0].root.h)}
