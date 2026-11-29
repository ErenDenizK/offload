const {chromium} = require('playwright');
const path = require('path');
const url = 'file://' + path.resolve(__dirname, '../index.html');
(async () => {
  const b = await chromium.launch();
  const errs = [];
  const run = async (name, vw, vh, fn) => {
    const p = await b.newPage({viewport: {width: vw, height: vh}, deviceScaleFactor: 2});
    p.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') errs.push(name + ': ' + m.text()); });
    p.on('pageerror', e => errs.push(name + ' PAGEERR: ' + e.message));
    await p.goto(url + (name === 'sheet' ? '?sheet' : ''));
    await p.waitForTimeout(1500);
    if (fn) await fn(p); else await p.screenshot({path: __dirname + '/' + name + '.png'});
    const sw = await p.evaluate(() => document.documentElement.scrollWidth);
    console.log(name, 'scrollWidth', sw, 'vw', vw);
    await p.close();
  };
  await run('laptop', 1440, 900);
  await run('phone390', 390, 844, async p => { await p.screenshot({path: __dirname + '/phone390.png', fullPage: false}); await p.evaluate(() => window.scrollTo(0, 1400)); await p.waitForTimeout(300); await p.screenshot({path: __dirname + '/phone390b.png'}); });
  const sit = async (p, call, ms, out) => { await p.evaluate('void ' + call); await p.waitForTimeout(ms); await p.locator('.live').screenshot({path: __dirname + '/' + out + '.png'}); };
  await run('sits', 1440, 900, async p => {
    await sit(p, 'STUDY.SIT.speakStart()', 2600, 's_speak');
    await sit(p, 'STUDY.SIT.thinking()', 3200, 's_think');
    await sit(p, 'STUDY.SIT.placing()', 2200, 's_place');
    await sit(p, 'STUDY.SIT.closed()', 2000, 's_closed');
    await sit(p, 'STUDY.SIT.emptyDay()', 3500, 's_empty');
    await sit(p, 'STUDY.SIT.away()', 1500, 's_away');
    await sit(p, 'STUDY.SIT.notUnderstood()', 4200, 's_confused');
    await sit(p, 'STUDY.LOCO.peek()', 3300, 's_peek');
    await p.locator('#secC').screenshot({path: __dirname + '/secC.png'});
  });
  await run('sheet', 1600, 900, async p => {
    const rows = await p.locator('.srow').all(); let i = 0;
    for (const r of rows) await r.screenshot({path: __dirname + '/row' + (i++) + '.png'});
  });
  b.q = 0;
  console.log('ERRORS', errs.length); errs.forEach(e => console.log(e));
  await b.close();
})();
