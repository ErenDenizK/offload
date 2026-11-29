const L=require('./lib');
(async()=>{const {b,p,errs}=await L.launch(390);await L.sampler(p);
await L.start(p);await L.sleep(2000);let F=await L.stop(p);console.log('frames in 2s',F.length,'dt max',L.analyze(F).maxDt);
console.log(await p.evaluate(()=>[...document.querySelectorAll('.oli [data-act]')].slice(0,30).map(e=>e.dataset.act+' '+e.className).join('\n')));
console.log(await p.evaluate(()=>[...document.querySelectorAll('.oli .o-thing, .oli .o-stack-title, .oli .o-deadline, .oli [data-k]')].slice(0,40).map(e=>(e.dataset.k||'')+' '+e.className.slice(0,50)).join('\n')));
console.log(F[0].cv,F[0].cvVis,F[0].raf);
await b.close()})()
