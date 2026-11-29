const {chromium} = require('playwright');
(async () => { const b = await chromium.launch(); const p = await b.newPage();
 p.on('pageerror', e => console.log('ERR', e.message));
 await p.goto('file://' + __dirname + '/../index.html'); await p.waitForTimeout(800);
 await p.evaluate(() => { STUDY.bot.act('sip', {maxT: 20}); });
 await p.waitForTimeout(2500);
 console.log(await p.evaluate(() => { const b = STUDY.bot; return JSON.stringify({a: b.activity && b.activity.id, prop: b.ch.prop.v, wA: b.ch.wA.v, html: document.querySelector('#botsvg .prop').innerHTML.slice(0, 200), F: b.frame().prop.slice(0, 120)}); }));
 await b.close(); })();
