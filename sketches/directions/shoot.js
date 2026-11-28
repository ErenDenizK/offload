// Screenshots dist/index.html (run build.py first). Output: .shots/board-*.png
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const dir = __dirname;
const body = fs.readFileSync(path.join(dir, 'dist/index.html'), 'utf8');
const html = '<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{margin:0;font:14px system-ui}[hidden]{display:none!important}</style></head><body>' + body + '</body></html>';
const out = path.join(dir, '.shots'); fs.mkdirSync(out, { recursive: true });
(async () => {
  const browser = await chromium.launch();
  for (const [w, h] of [[1440, 900], [390, 780]]) {
    const page = await browser.newPage({ viewport: { width: w, height: h } });
    page.on('console', m => { if (['error', 'warning'].includes(m.type())) console.log(`[${w}] console.${m.type()}:`, m.text()); });
    page.on('pageerror', e => console.log(`[${w}] pageerror:`, e.message));
    await page.setContent(html);
    await page.waitForTimeout(1000);
    for (const s of ['ev', 'sahne', 'soru']) {
      await page.click(`#od-scenes [data-scene=${s}]`);
      await page.waitForTimeout(2500);
      await page.screenshot({ path: path.join(out, `board-${w}-${s}.png`) });
      if (s === 'ev') await page.screenshot({ path: path.join(out, `board-${w}-full.png`), fullPage: true });
    }
    await page.click('#od-scenes [data-scene=ev]');
    if (w >= 900 && await page.locator('.od-stage').count()) {
      await page.click('.od-stage >> nth=' + Math.min(1, (await page.locator('.od-stage').count()) - 1), { position: { x: 195, y: 390 } });
      await page.waitForTimeout(700);
      await page.screenshot({ path: path.join(out, `board-${w}-focus.png`) });
      await page.keyboard.press('Escape');
      await page.waitForTimeout(500);
      await page.screenshot({ path: path.join(out, `board-${w}-afterfocus.png`) });
    } else if (await page.locator('#od-tabs button').count() > 1) {
      await page.click('#od-tabs button >> nth=1');
      await page.waitForTimeout(800);
      await page.screenshot({ path: path.join(out, `board-${w}-tab2.png`) });
    }
    await page.close();
  }
  await browser.close();
})();
