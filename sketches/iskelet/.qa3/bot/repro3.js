const L=require('./lib'),A=require('./an');
(async()=>{
 const o=await L.launch(390);const p=o.p;await L.sampler(p);
 await A.tapBot(p);await L.sleep(120);
 const a=await p.evaluate(()=>{document.getAnimations().forEach(x=>x.pause());return getComputedStyle(document.querySelector('.o-stage')).opacity});
 await p.screenshot({path:L.SHOTS+'cut-1-before-close-tap.png'.replace(/^/,'/')});
 await p.evaluate(()=>document.getAnimations().forEach(x=>x.play()));
 const b=await p.evaluate(async()=>{const bot=document.querySelector('.oli [data-bot]');const r=bot.getBoundingClientRect(),oo={bubbles:true,clientX:r.left+r.width/2,clientY:r.top+r.height/2,pointerId:1,isPrimary:true};bot.dispatchEvent(new PointerEvent('pointerdown',oo));bot.dispatchEvent(new PointerEvent('pointerup',oo));bot.dispatchEvent(new MouseEvent('click',oo));
   await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));document.getAnimations().forEach(x=>x.pause());return getComputedStyle(document.querySelector('.o-stage')).opacity});
 await p.screenshot({path:L.SHOTS+'/cut-2-after-close-tap.png'});
 console.log('stage opacity just before close tap',a,'; two frames after the close tap',b);
 await o.b.close();
})()
