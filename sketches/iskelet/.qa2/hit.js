const R = require('./runner');
(async () => {
  const {browser, page} = await R.launch({w: 390});
  for (const [m, sel] of [['pop', '[data-k="burs"] .o-thing-body'], ['overview', '.o-dl-label']]) {
    await R.reset(page, 'packed'); await R.prep(page, sel);
    const r = await page.evaluate(async sel => {
      const out = []; const Q = window.__Q; const t0 = performance.now(); Q.tap([sel]);
      while (performance.now() - t0 < 900) {
        const c = document.querySelector('.oli .o-pop-close'); let row = Math.round(performance.now() - t0) + ' ';
        if (!c) row += 'noX'; else { const b = c.getBoundingClientRect(); const x = b.left + b.width / 2, y = b.top + b.height / 2, h = document.elementFromPoint(x, y); let o = 1; for (let e = c; e && e.nodeType === 1; e = e.parentElement) o *= +getComputedStyle(e).opacity;
          row += `X@(${Math.round(x)},${Math.round(y)}) op${o.toFixed(2)} hit=${h ? h.className.toString().split(' ')[0] : null} ok=${h && c.contains(h)} card=${Math.round(document.querySelector('.oli .o-pop-card').getBoundingClientRect().height)}`; }
        out.push(row); await new Promise(r => requestAnimationFrame(r));
      } return out; }, sel);
    console.log('== ' + m); let last = ''; for (const l of r) { const k = l.replace(/^\d+ /, ''); if (k !== last || /ok=true/.test(l) && !/ok=true/.test(last)) console.log(l); last = k; }
    await page.screenshot({path: `shots/hit-${m}.png`});
  }
  await browser.close();
})();
