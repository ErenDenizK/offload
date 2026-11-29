const {chromium} = require('playwright');
(async () => { const b = await chromium.launch(); const errs = [];
 let p = await b.newPage({viewport: {width: 1440, height: 900}}); p.on('pageerror', e => errs.push(e.message));
 await p.goto('file://' + __dirname + '/../index.html'); await p.waitForTimeout(2000);
 const r = await p.evaluate(() => new Promise(res => { const B = STUDY.bot, xs = []; let n = 0;
   STUDY.LOCO.hop(); setTimeout(() => STUDY.SIT.speakStart(), 900); setTimeout(() => STUDY.SIT.dropped(), 1500);
   const f = () => { xs.push([B.x, B.y, B.ch.lift.v]); if (++n < 200) requestAnimationFrame(f); else res(xs); }; requestAnimationFrame(f); }));
 let maxStep = 0, maxJerk = 0; for (let i = 2; i < r.length; i++) { const d1 = Math.hypot(r[i][0]-r[i-1][0], r[i][1]-r[i-1][1]), d0 = Math.hypot(r[i-1][0]-r[i-2][0], r[i-1][1]-r[i-2][1]); maxStep = Math.max(maxStep, d1); maxJerk = Math.max(maxJerk, Math.abs(d1-d0)); }
 console.log('interrupted travel: max px/frame', maxStep.toFixed(1), 'max change of step', maxJerk.toFixed(2));
 // run every item card and preset button quickly
 const n = await p.evaluate(async () => { const its = [...document.querySelectorAll('.it')]; for (const it of its) { it.click(); await new Promise(r => setTimeout(r, 120)); } document.querySelectorAll('#runall .tb').forEach(b => b.click()); document.querySelector('#t-mix').click(); return its.length; });
 await p.waitForTimeout(1500); console.log('cards clicked', n);
 await p.close();
 p = await b.newPage({viewport: {width: 1440, height: 900}, reducedMotion: 'reduce'}); p.on('pageerror', e => errs.push('RM ' + e.message));
 await p.goto('file://' + __dirname + '/../index.html'); await p.waitForTimeout(1200);
 await p.evaluate(() => STUDY.SIT.placing()); await p.waitForTimeout(600); await p.evaluate(() => { STUDY.bot.react('confused'); });
 await p.waitForTimeout(300); await p.locator('.live').screenshot({path: __dirname + '/rm.png'});
 console.log('errors', errs);
 await b.close(); })();
