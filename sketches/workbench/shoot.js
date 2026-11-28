#!/usr/bin/env node
/* Render the workbench with Playwright for review.
     node sketches/workbench/shoot.js            frames into .shots/ and an end-to-end check of `flow`
     node sketches/workbench/shoot.js --proto <id>   frames of one prototype: default, notes, every variant (phone)
     node sketches/workbench/shoot.js --thumbs   regenerate log/*.jpg (old versions from git, v4 from dist)
   Prints console and page errors. Exit code 1 if any check fails. */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path'), {execSync} = require('child_process');

const HERE = __dirname, REPO = path.resolve(HERE, '../..');
const SHOTS = path.join(HERE, '.shots'), LOG = path.join(HERE, 'log');
const wrap = body => `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{margin:0;font:14px system-ui}[hidden]{display:none!important}</style></head><body>${body}</body></html>`;
const PHONE = {width: 390, height: 780}, WIDE = {width: 1440, height: 900};
const errors = [], fails = [];
const sleep = ms => new Promise(r => setTimeout(r, ms));

async function open(browser, html, viewport, label){
  const ctx = await browser.newContext({viewport, deviceScaleFactor: 1});
  const page = await ctx.newPage();
  page.on('console', m => { if (m.type() === 'error') errors.push(`[${label}] console: ${m.text()}`); });
  page.on('pageerror', e => errors.push(`[${label}] page: ${e.message}`));
  await page.setContent(wrap(html), {waitUntil: 'load'});
  await sleep(400);
  return {ctx, page};
}
const check = (ok, what) => { console.log((ok ? 'ok   ' : 'FAIL ') + what); if (!ok) fails.push(what); };
// wait until the first device's bot bubble says something containing text
const waitSay = (page, text, ms = 40000) => page.waitForFunction(t => { const b = document.querySelector('.device .bub.on'); return b && b.textContent.includes(t); }, text, {timeout: ms});

// select a prototype by id, at either size
async function pick(page, size, id){
  if (size === 'phone') { await page.click('[data-picker]'); await sleep(250); await page.click(`[data-menu] [data-go="proto:${id}"]`); }
  else await page.click(`.rail [data-go="proto:${id}"]`);
  await sleep(600);
}

async function protoFrames(browser, id){
  fs.mkdirSync(SHOTS, {recursive: true});
  const html = fs.readFileSync(path.join(process.env.OL_DIST || path.join(HERE, 'dist'), 'index.html'), 'utf8');
  for (const [size, vp] of [['phone', PHONE], ['wide', WIDE]]){
    const {ctx, page} = await open(browser, html, vp, size);
    const shot = name => page.screenshot({path: path.join(SHOTS, `${id}-${size}-${name}.png`)});
    await pick(page, size, id);
    check(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `${size}: no horizontal page scroll`);
    const tabs = size === 'phone' ? await page.$$('[data-tabs] [data-vi]') : [];
    for (let i = 0; i < Math.max(1, tabs.length); i++){
      if (tabs.length) { await page.click(`[data-tabs] [data-vi="${i}"]`); await sleep(600); }
      await shot(`${i + 1}-default`);
    }
    await page.click(size === 'phone' ? '[data-act="pins"]' : '.toolbar [data-act="notes"]');
    await sleep(400);
    const b = await page.$('.pin-b');
    if (b) { await b.click(); await sleep(500); }
    await shot('notes');
    await ctx.close();
  }
}

async function frames(browser){
  fs.mkdirSync(SHOTS, {recursive: true});
  const html = fs.readFileSync(path.join(process.env.OL_DIST || path.join(HERE, 'dist'), 'index.html'), 'utf8');
  for (const [size, vp] of [['phone', PHONE], ['wide', WIDE]]){
    const {ctx, page} = await open(browser, html, vp, size);
    const shot = name => page.screenshot({path: path.join(SHOTS, `${size}-${name}.png`)});
    await pick(page, size, 'flow');
    const noHScroll = await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth);
    check(noHScroll, `${size}: no horizontal page scroll`);
    await shot('1-default');

    // notes mode with one pin selected
    await page.click(size === 'phone' ? '[data-act="pins"]' : '.toolbar [data-act="notes"]');
    await sleep(400);
    const badges = await page.$$eval('.pin-b', bs => bs.map(b => b.textContent));
    check(badges.length >= 4, `${size}: notes badges drawn (${badges.join(',')})`);
    const pin = badges.includes('5') ? '5' : badges[0];
    await page.click(`.pin-b:text-is("${pin}")`);
    await sleep(500);
    if (size === 'phone') check(await page.$eval('[data-pop]', p => !p.classList.contains('off')), 'phone: popover opens beside the object');
    else check(await page.$eval('.pl li.hl', li => li.dataset.n).catch(() => null) === pin, 'wide: note highlighted in the side panel');
    await shot('2-notes');
    if (size === 'phone') { await page.click('[data-pop] [data-act="panel"]'); await sleep(450); await shot('2b-panel'); await page.click('[data-act="panel-close"]'); await sleep(350); }
    await page.click(size === 'phone' ? '[data-act="pins"]' : '.toolbar [data-act="notes"]');
    await sleep(300);

    // the scripted flow: tap bot → transcript → understood rows → tour
    await page.click('.device .bot');
    await sleep(5200); await shot('3-stage');
    await page.waitForFunction(() => document.querySelector('.device .hrow'), null, {timeout: 20000});
    await sleep(900); await shot('3b-heard');
    await waitSay(page, 'Hepsi yerinde');
    await sleep(300); await shot('4-after-tour');
    const landed = await page.$$eval('.device:first-of-type [data-id^="n"]', e => e.length);
    check(landed >= 5, `${size}: five dumped things landed (${landed})`);

    // second sentence: two things settle into done lines
    await page.click('.device .bot');
    await waitSay(page, 'kaldı');
    await sleep(400);
    const doneLines = await page.$$eval('.device .done-line', e => e.length);
    check(doneLines >= 2, `${size}: spoken done → done lines (${doneLines})`);
    await shot('5-done');

    // P4: tap opens, mark completes
    await page.click('.device .pill .body');
    await sleep(450);
    check(await page.$('.device .sheet.on') !== null, `${size}: tap on a thing opens it`);
    await shot('6-open');
    await page.click('.device .sheet-scrim'); await sleep(400);
    const before = await page.$$eval('.device .done-line', e => e.length);
    await page.click('.device .pill .mark'); await sleep(700);
    check(await page.$$eval('.device .done-line', e => e.length) === before + 1, `${size}: mark completes into a done line`);

    // reset, then switch load, then run the dump again
    await page.click(size === 'phone' ? '.topbar [data-act="reset"]' : '.toolbar [data-act="reset"]');
    await sleep(500);
    check(await page.$$eval('.device .done-line', e => e.length) === 0, `${size}: reset clears state`);
    await page.click(size === 'phone' ? '.topbar [data-load="light"]' : '.toolbar [data-load="light"]');
    await sleep(500);
    await page.click('.device .bot');
    await waitSay(page, 'Hepsi yerinde');
    check(true, `${size}: flow works after reset and load switch`);
    await sleep(300); await shot('7-light-after');

    // views
    if (size === 'phone') { await page.click('[data-picker]'); await sleep(300); await shot('8-picker'); await page.click('[data-menu] [data-go="log"]'); }
    else await page.click('.rail [data-go="log"]');
    await sleep(500); await shot('9-versions');
    await page.evaluate(() => { const v = document.querySelector('[data-view="log"]'); v.scrollTop = 700; });
    await sleep(200); await shot('9b-versions-scrolled');
    if (size === 'phone') { await page.click('[data-picker]'); await sleep(250); await page.click('[data-menu] [data-go="logic"]'); }
    else await page.click('.rail [data-go="logic"]');
    await sleep(500); await shot('10-logic');
    await page.evaluate(() => { const v = document.querySelector('[data-view="logic"]'); v.scrollTop = 1600; });
    await sleep(200); await shot('10b-logic-scrolled');
    await page.evaluate(() => { const v = document.querySelector('[data-view="logic"]'); v.scrollTop = v.scrollHeight; });
    await sleep(200); await shot('10c-logic-end');
    check(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth), `${size}: still no horizontal page scroll`);
    await ctx.close();
  }
}

async function thumbs(browser){
  fs.mkdirSync(LOG, {recursive: true});
  const git = (rev, file) => execSync(`git show ${rev}:${file}`, {cwd: REPO, encoding: 'utf8', maxBuffer: 1 << 24});
  const jobs = [
    ['v1', git('5ae7d8c', 'sketches/01_three_homes/index.html'), [
      async p => { await p.click('#dP'); await sleep(500); },
      async p => { await p.click('#bot'); await sleep(5200); }]],
    ['v2', git('4c0cb00', 'sketches/02_structure/index.html'), [
      async p => { await p.click('#dP'); await sleep(500); },
      async p => { await p.click('#wB'); await sleep(600); }]],
    ['v3', git('a3cc258', 'sketches/02_structure/index.html'), [
      async p => { await p.click('#dP'); await sleep(500); },
      async p => { await p.click('#dev0 .bot'); await sleep(5600); }]],
    ['v4', fs.readFileSync(path.join(process.env.OL_DIST || path.join(HERE, 'dist'), 'index.html'), 'utf8'), [
      async p => { await sleep(200); },
      async p => { await p.click('[data-act="pins"]'); await sleep(400); await p.click('.pin-b:text-is("5")'); await sleep(500); }]]
  ];
  for (const [v, html, steps] of jobs){
    for (const [n, step] of steps.entries()){
      const {ctx, page} = await open(browser, html, PHONE, v);
      await step(page);
      const file = path.join(LOG, `${v}-${'ab'[n]}.jpg`);
      for (const q of [60, 50, 40, 32]){
        await page.screenshot({path: file, type: 'jpeg', quality: q});
        if (fs.statSync(file).size <= 40 * 1024) break;
      }
      console.log(`thumb ${path.basename(file)} ${Math.round(fs.statSync(file).size / 1024)} KB`);
      await ctx.close();
    }
  }
}

(async () => {
  const browser = await chromium.launch();
  try {
    const pi = process.argv.indexOf('--proto');
    if (process.argv.includes('--thumbs')) await thumbs(browser);
    else if (pi > 0) await protoFrames(browser, process.argv[pi + 1]);
    else await frames(browser);
  } finally { await browser.close(); }
  if (errors.length) { console.log('\nerrors:'); errors.forEach(e => console.log('  ' + e)); }
  else console.log('\nno console or page errors');
  if (fails.length || errors.length) process.exitCode = 1;
})();
