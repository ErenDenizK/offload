const R = require('./runner'); const fs = require('fs');
(async () => {
  for (const w of [360, 390, 430]) for (const reduced of [false, true]) {
    const {browser, page, errs} = await R.launch({w, h: w === 360 ? 720 : w === 430 ? 900 : 820, reduced});
    for (const [load, delay, gsel] of [['packed', 70, '[data-k="stack:g:Ev"] .o-stack-title'], ['packed', 200, '[data-k="stack:g:Ev"] .o-stack-title'], ['light', 70, '[data-k="stack:g:Ev"] .o-stack-title']]) {
      await R.reset(page, load); await page.evaluate(() => { document.querySelector('.o-home').scrollTop = 0; }); await R.sleep(200);
      const geo = await page.evaluate(() => { const s = document.querySelector('.o-dl-view').getBoundingClientRect(), g = document.querySelector('[data-k="stack:g:Ev"] .o-stack-title').getBoundingClientRect(); return {sy: s.top + s.height / 2, sx: s.left + s.width / 2, gy: g.top + g.height / 2, ph: innerHeight}; });
      if (geo.gy > geo.ph - 10) { console.log(w, reduced, load, 'group title below fold at y', Math.round(geo.gy), '- scrolling so both fit'); }
      await page.evaluate(() => { window.__Q.start(); const g = document.querySelector('[data-k="stack:g:Ev"] .o-stack-title'), b = g.getBoundingClientRect(); window.__Q.tapAt(b.left + b.width / 2, Math.min(b.top + b.height / 2, innerHeight - 30)); });
      await R.sleep(delay);
      await page.mouse.move(geo.sx + 70, geo.sy); await page.mouse.down(); const trs = [];
      for (let i = 1; i <= 8; i++) { await page.mouse.move(geo.sx + 70 - i * 24, geo.sy); await R.sleep(28); trs.push(await page.evaluate(() => (document.querySelector('.o-dl-track').style.transform.match(/-?[\d.]+/) || [0])[0])); }
      await page.mouse.up(); await R.sleep(1600);
      const out = await page.evaluate(() => window.__Q.stop());
      const fin = await page.evaluate(() => { const t = document.querySelector('.o-dl-track'), v = document.querySelector('.o-dl-view').getBoundingClientRect(), cards = [...document.querySelectorAll('.o-dl-card')].map(c => Math.round(c.getBoundingClientRect().left - v.left)); return {tr: t.style.transform, cards: cards.slice(0, 4), grp: document.querySelector('[data-k="stack:g:Ev"]').classList.contains('is-open'), scene: window.oli.state.scene}; });
      const sp = out.spikes.filter(s => Math.abs(s.d * 16.7 / Math.max(s.rawDt, 1)) > 40 && s.rawDt <= 21);
      console.log(w, reduced ? 'reduced' : 'motion', load, 'delay', delay, 'track', trs.join(','), 'final', JSON.stringify(fin), 'spikes', sp.length, sp.slice(0, 2).map(s => s.id + '.' + s.axis + s.d + '@' + s.at).join(';'), 'ovl', out.overlaps.length, out.overlaps.slice(0, 2).map(o => o.pair).join(';'), 'errs', errs.length);
    }
    await browser.close();
  }
})();
