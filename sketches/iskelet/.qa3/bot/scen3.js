const L=require('./lib'),A=require('./an');const fs=require('fs');
const W=+process.argv[2]||390;const red=process.argv[3]==='red';
const rowKeys=['burs','share:fizik','share:donem','dus','dl:fizik','dl:kira'];
const places=[110,300,520,700];
(async()=>{const out=[];
 for(const load of ['light','packed'])for(const key of rowKeys)for(const ty of places){
  if(key.startsWith('dl:')&&ty!==places[0])continue;
  const o=await L.launch(W,{reduced:red});const p=o.p;
  if(load==='packed'){await p.click('.sh-ctl [data-load=packed]');await L.sleep(700)}
  await L.sampler(p);
  if(key==='dus')await p.evaluate(()=>document.querySelector('.oli [data-k="stack:g:Ev"] .o-stack-title').click()),await L.sleep(1300);
  const ok=await p.evaluate(([key,ty])=>{const R=document.querySelector('.oli'),h=R.querySelector('.o-home');const e=R.querySelector('[data-k="'+key+'"]');if(!e)return null;
    if(!key.startsWith('dl:')){const r=e.getBoundingClientRect(),ro=R.getBoundingClientRect();h.scrollTop+=r.top-ro.top-ty;}
    return true},[key,ty]);
  if(!ok){await o.b.close();continue}
  await L.sleep(500);
  const sel=key.startsWith('dl:')?`[data-k="${key}"]`:`[data-k="${key}"] [data-act=open]`;
  const c=await p.evaluate(sel=>{const e=document.querySelector('.oli '+sel);const r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2}},sel);
  const pre=await p.evaluate(()=>{const R=document.querySelector('.oli').getBoundingClientRect();return {w:R.width,h:R.height}});
  await p.mouse.click(c.x,c.y);await L.sleep(2800);
  const m=await p.evaluate(()=>{const R=document.querySelector('.oli'),ro=R.getBoundingClientRect();const g=s=>{const e=R.querySelector(s);if(!e)return null;const r=e.getBoundingClientRect();return {x:+(r.left-ro.left).toFixed(0),y:+(r.top-ro.top).toFixed(0),w:+r.width.toFixed(0),h:+r.height.toFixed(0),r:+(r.right-ro.left).toFixed(0),b:+(r.bottom-ro.top).toFixed(0)}};
    const say=R.querySelector('.o-pop-talk .o-say');const sc=say&&say.scrollWidth>say.clientWidth+1;
    return {root:{w:ro.width,h:ro.height},bot:g('[data-bot]'),card:g('.o-pop-card'),say:g('.o-pop-talk .o-say'),menu:g('.o-pop-talk .o-menu'),slot:g('.o-pop-botslot'),or:g('.o-menu-or'),scroll:R.querySelector('.o-pop').scrollTop,popScrollable:R.querySelector('.o-pop').scrollHeight-R.querySelector('.o-pop').clientHeight,behind:R.dataset.botBehind,sayClip:!!sc,scene:R.dataset.scene}});
  const fl=[];const ov=(a,b)=>a&&b&&Math.min(a.r,b.r)-Math.max(a.x,b.x)>1&&Math.min(a.b,b.b)-Math.max(a.y,b.y)>1;
  const inter=(a,b)=>{const ix=Math.min(a.r,b.r)-Math.max(a.x,b.x),iy=Math.min(a.b,b.b)-Math.max(a.y,b.y);return ix>0&&iy>0?+(ix*iy/(a.w*a.h)).toFixed(2):0};
  if(m.scene!=='pop')fl.push('pop did not open (scene '+m.scene+')');
  else{
   if(m.say&&m.bot&&ov(m.bot,m.say))fl.push('bot overlaps say text '+inter(m.bot,m.say));
   if(m.menu&&m.bot&&ov(m.bot,m.menu))fl.push('bot overlaps menu '+inter(m.bot,m.menu));
   if(m.card&&m.bot&&ov(m.bot,m.card))fl.push('bot overlaps card '+inter(m.bot,m.card));
   if(m.bot&&m.slot){const d=Math.hypot(m.bot.x+m.bot.w/2-(m.slot.x+m.slot.w/2),m.bot.y+m.bot.h/2-(m.slot.y+m.slot.h/2));if(d>6)fl.push('bot off slot by '+d.toFixed(0));}
   if(m.say&&(m.say.r>m.root.w+1||m.say.x<-1))fl.push(`say outside root x${m.say.x}..${m.say.r} (root ${m.root.w})`);
   if(m.menu&&(m.menu.b>m.root.h+1))fl.push('menu below root '+m.menu.b+'/'+m.root.h);
   if(m.bot&&(m.bot.r>m.root.w+1||m.bot.b>m.root.h+1||m.bot.x<0||m.bot.y<0))fl.push('bot outside root '+JSON.stringify(m.bot));
   if(m.sayClip)fl.push('say text clipped horizontally');
   if(m.popScrollable>1)fl.push('pop scrollable by '+m.popScrollable+'px (scroll '+m.scroll+')');
   if(m.behind!==undefined&&m.behind!==null)fl.push('data-bot-behind still set: '+JSON.stringify(m.behind));
  }
  const kk=`${W}|${load}|${key}|y${ty}`;out.push({kk,m,fl});console.log(kk,fl.length?fl.join(' ; '):'ok',m.bot?`bot ${m.bot.x},${m.bot.y} say ${m.say&&m.say.x+','+m.say.y+' '+m.say.w+'x'+m.say.h} card ${m.card&&m.card.y+'-'+m.card.b}`:'');
  if(fl.length&&!fs.existsSync(L.SHOTS+`/b-${kk.replace(/\W+/g,'_')}.png`))await p.screenshot({path:L.SHOTS+`/b-${kk.replace(/\W+/g,'_')}.png`});
  await o.b.close();
 }
 fs.writeFileSync(L.RES+`/s3-${W}${red?'-red':''}.json`,JSON.stringify(out,null,1));
})()
