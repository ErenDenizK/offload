#!/usr/bin/env node
/* Contact sheet: one JPEG from several frames, so a reviewer reads one image per piece.
     node sheet.js out.jpg frame1.png frame2.png ...      (env SHEET_COLS=4, SHEET_W=300 px per cell)
   If require('playwright') fails: NODE_PATH=$(npm root -g) node sheet.js ... */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const [out, ...files] = process.argv.slice(2);
  if (!out || !files.length) { console.error('usage: node sheet.js out.jpg frames...'); process.exit(1); }
  const cols = +process.env.SHEET_COLS || 4, w = +process.env.SHEET_W || 300;
  const cells = files.map(f => `<figure><img src="data:image/png;base64,${fs.readFileSync(f).toString('base64')}"><figcaption>${path.basename(f, '.png')}</figcaption></figure>`).join('');
  const html = `<!doctype html><meta charset="utf-8"><style>body{margin:0;background:#111;font:11px system-ui;color:#bbb}
    main{display:grid;grid-template-columns:repeat(${cols},${w}px);gap:8px;padding:8px;width:max-content}
    figure{margin:0}img{width:${w}px;display:block}figcaption{padding:3px 0 0}</style><main>${cells}</main>`;
  const b = await chromium.launch(), p = await b.newPage({viewport: {width: cols * (w + 8) + 8, height: 800}});
  await p.setContent(html, {waitUntil: 'load'});
  await p.locator('main').screenshot({path: out, type: 'jpeg', quality: 82});
  await b.close(); console.log('sheet → ' + out);
})();
