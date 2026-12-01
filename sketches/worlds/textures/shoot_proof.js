const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 2 });
  await p.goto('file:///home/user/offload/sketches/worlds/round6.html');
  await p.waitForTimeout(2500);
  const T = '/home/user/offload/sketches/worlds/textures/';
  const names = ['sparse', 'medium', 'full'];
  const idx = [1, 3, 5];
  for (let i = 0; i < 3; i++) {
    const src = 'data:image/jpeg;base64,' + fs.readFileSync(T + 'bg_' + names[i] + '.jpg').toString('base64');
    await p.evaluate(([k, s]) => {
      const o = document.querySelectorAll('.oli')[k];
      const bg = o.querySelector('.o-bg');
      bg.querySelectorAll('canvas').forEach(c => { c.style.display = 'none'; });
      const d = document.createElement('div');
      d.style.cssText = 'position:absolute;inset:0;background:url(' + s + ') center/cover';
      bg.appendChild(d);
      o.scrollIntoView({ block: 'center' });
    }, [idx[i], src]);
    await p.waitForTimeout(400);
    const el = (await p.$$('.oli'))[idx[i]];
    await el.screenshot({ path: T + 'proof_' + names[i] + '.png' });
  }
  await b.close();
})();
