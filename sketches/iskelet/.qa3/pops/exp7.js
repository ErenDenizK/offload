const {launch}=require('./lib');const {S,K}=require('./scenarios');
(async()=>{for(const red of [false,true]){const L=await launch({w:390,reduced:red});await L.load('light');await L.place(K('share:donem'),200);
await L.tap(K('share:donem')+' .o-thing-body');await L.settle(1500);await L.tapAt(10,62);await L.settle(2500);
console.log('reduced',red,JSON.stringify(await L.ev(()=>{const b=document.querySelector('.o-bot'),r=b.getBoundingClientRect(),e=document.elementFromPoint(r.left+r.width/2,r.top+r.height/2);return {behind:document.querySelector('.oli').dataset.botBehind,z:getComputedStyle(b).zIndex,hit:e&&e.className.toString().slice(0,30),botRect:[r.left,r.top,r.width,r.height].map(Math.round),scene:window.oli.state.scene}})));
await L.browser.close()}})();
