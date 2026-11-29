const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1280,height:800}});
await p.route(/^https?:/,r=>r.abort());
for(const [f,o] of [['/home/user/offload/sketches/01_three_homes/index.html','early01.png'],['/home/user/offload/sketches/directions/dist/index.html','early03.png']]){
 await p.goto('file://'+f);await p.waitForTimeout(1500);await p.screenshot({path:process.argv[2]+'/'+o});}
await b.close();})();
