#!/usr/bin/env node
/* Capture the whiteboard frames from the committed workbench build.
     node capture.js          all rows
     node capture.js G K      only these rows (G grouping, D touch, K talk, Y share, A flow)
   Source: env OL_SRC (default .src/index.html), a body fragment of the workbench.
   Row Y (component board) takes its source from OL_SRC_Y (default .src/share/index.html),
   a workbench build that includes the share proto; its tiles are shot at phone width,
   scaled to the frame width and padded to the standard frame on the board background.
   Writes frames/<CODE>.jpg (device element only, 2x, long side <= 1100, JPEG ~72)
   and texts.json (titles, questions, bets, plus/minus read from OL.protos).
   A step that fails is logged and its frame is skipped (build.py leaves it out). */
const {chromium} = require('playwright');
const fs = require('fs'), path = require('path');

const HERE = __dirname;
const SRC = path.resolve(HERE, process.env.OL_SRC || '.src/index.html');
const SRC_Y = path.resolve(HERE, process.env.OL_SRC_Y || '.src/share/index.html');
const OUT = path.join(HERE, 'frames');
const MAX = 1100, Q = 0.72;
const VIEW = {width: 390, height: 880};   // phone layout; the device fills ~390x781 below the top bar
const wrap = b => `<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{margin:0;font:14px system-ui}[hidden]{display:none!important}</style></head><body>${b}</body></html>`;
const sleep = ms => new Promise(r => setTimeout(r, ms));
const D = '.device';
const FW = 549, FH = 1100, BG = '#151515';   // board frame size (px) and board background

/* ---- helpers handed to every step ---- */
function helpers(page){
  const h = {
    page,
    sleep,
    click: async (sel, ms = 500) => { await page.locator(`${D} ${sel}`).first().click(); await sleep(ms); },
    load: async kind => { await page.click(`.topbar [data-load="${kind}"]`); await sleep(700); },
    tile: async (k, ms = 2200) => {   // a share-board scenario chip; wait for the finger, the pop and the bot to finish
      const t = h.target;
      await t.locator(`[data-scn="${k}"]`).click(); await sleep(1200);
      await page.waitForFunction(el => !el.querySelector('.ghost, .sp'), await t.elementHandle(), {timeout: 30000});
      await sleep(ms);
    },
    reset: async () => { await page.click('.topbar [data-act="reset"]'); await sleep(700); },
    scroll: async y => { await page.evaluate(([d, y]) => { const s = document.querySelector(`${d} .vw:not(.leaving) [data-sc]`) || document.querySelector(`${d} [data-sc]`); if (s) s.scrollTop = y; }, [D, y]); await sleep(250); },
    say: (text, ms = 45000) => page.waitForFunction(t => { const b = document.querySelector('.device .bub.on'); return b && b.textContent.includes(t); }, text, {timeout: ms}),
    waitFor: (sel, ms = 25000) => page.waitForSelector(`${D} ${sel}`, {timeout: ms}),
    box: async sel => page.locator(`${D} ${sel}`).first().boundingBox(),
    hold: async (sel, ms, dx = 0.5) => { const b = await h.box(sel); const x = b.x + b.width * dx, y = b.y + b.height / 2; await page.mouse.move(x, y); await page.mouse.down(); await sleep(ms); return {x, y}; },
  };
  return h;
}

/* ---- the steps: per variant, frames in story order. Each step acts, then the frame is shot. ---- */
const open = id => `[data-k="${id}"] [data-open]`;   // touch
const touchDoneDrop = async h => {
  await h.reset();
  await h.click(open('p1'), 450);
  await h.click('[data-step="0"]', 300); await h.click('[data-step="1"]', 900);
  await h.click('[data-done="l1"]', 700);
  await h.click(open('l2'), 450); await h.click('[data-act="drop"]', 900);
};
const touchLog = async h => { await h.click('[data-log]', 900); };

const groupingDump = async h => {
  await h.reset();
  await h.click('.bot', 200);
  await h.say('Hepsi yerinde.', 60000); await sleep(1200);
};

const shareRow = {proto: 'share', tile: true, src: 'Y', variants: Object.fromEntries('ABCDE'.split('').map((L, vi) => [L, {vi, steps: {
  [`Y${L}1`]: async h => { await h.tile('reset', 800); },
  [`Y${L}2`]: async h => { await h.tile('share'); },
  [`Y${L}3`]: async h => { await h.tile('one', 3000); },
  [`Y${L}4`]: async h => { await h.tile('drop'); },
}}]))};

const ROWS = {
  G: {proto: 'grouping', variants: {
    A: {vi: 0, steps: {
      GA1: async h => {},
      GA2: async h => { await h.load('light'); },
      GA3: async h => { await h.load('packed'); await h.click('[data-tab="days"]', 700); },
      GA4: async h => { await h.click('[data-tab="today"]', 700); await h.click('[data-open="p17"]', 700); },
      GA5: groupingDump,
    }},
    B: {vi: 1, steps: {
      GB1: async h => {},
      GB2: async h => { await h.load('light'); },
      GB3: async h => { await h.load('packed'); await h.click('[data-step="1"]', 700); await h.click('[data-step="1"]', 800); },
      GB4: async h => { await h.click('[data-today]', 800); await h.click('[data-tray]', 800); },
      GB5: groupingDump,
    }},
    C: {vi: 2, steps: {
      GC1: async h => {},
      GC2: async h => { await h.load('light'); },
      GC3: async h => { await h.load('packed'); await h.click('[data-area="Okul"]', 800); },
      GC4: async h => { await h.click('[data-back]', 700); await h.click('[data-rail]', 800); },
      GC5: groupingDump,
    }},
  }},
  D: {proto: 'touch', variants: {
    A: {vi: 0, steps: {
      DA1: async h => {},
      DA2: async h => { await h.click(open('p17'), 600); },
      DA3: async h => { await h.click('[data-chip="pick:plan"]', 600); },
      DA4: touchDoneDrop,
      DA5: touchLog,
    }},
    B: {vi: 1, steps: {
      DB1: async h => { await h.click(open('p17'), 600); },
      DB2: async h => { await h.click('[data-say]', 2600); },
      DB3: async h => {
        await h.page.waitForFunction(() => { const t = document.querySelector('.device .tr'); return t && t.textContent.includes('Yarına'); }, null, {timeout: 25000});
        await sleep(300);
      },
      DB4: async h => { await sleep(2800); await h.click('.open .x', 1000); },
      DB5: async h => { await h.click(open('l1'), 700); },
    }},
    C: {vi: 2, steps: {
      DC1: async h => { await h.hold(open('x1'), 170); },
      DC2: async h => { await sleep(300); await h.page.mouse.up(); await sleep(1500); },
      DC3: async h => { await h.waitFor('.ch'); await sleep(600); },
      DC4: async h => { await h.click('[data-ch="keep"]', 1200); },
      DC5: async h => {
        await sleep(3200);
        await h.hold(open('p17'), 500, 0.3); await h.page.mouse.up();
        await h.page.waitForFunction(() => { const t = document.querySelector('.device .tr'); return t && t.textContent.includes('Yarına'); }, null, {timeout: 25000});
        await sleep(300);
      },
      DC6: async h => { await sleep(3500); await h.reset(); await h.click(open('l1'), 700); },
    }},
  }},
  K: {proto: 'talk', variants: {
    A: {vi: 0, steps: {
      KA1: async h => { await h.click('.bot', 900); await h.click('.talk', 4500); },
      KA2: async h => { await h.waitFor('.ent.live .r', 30000); await sleep(900); },
      KA3: async h => { await h.say('Hepsi', 45000); await sleep(400); await h.click('.bot', 900); await h.click('.kb-b', 500); await h.click('.sf-bar .demo', 2200); },
      KA4: async h => { await h.click('.kb .send', 100); await h.waitFor('.opt'); await sleep(700); },
      KA5: async h => { await h.click('.opt', 200); await h.say('koydum', 45000); await sleep(1800); await h.click('.bot', 1000); },
    }},
    B: {vi: 1, steps: {
      KB1: async h => { await h.click('.bot', 700); await sleep(4500); await h.page.evaluate(() => { const s = document.querySelector('.device .st-scroll'); s.scrollTop = s.scrollHeight; }); await sleep(9000); },
      KB2: async h => { await h.click('.bot', 100); await h.waitFor('.now .r'); await sleep(900); },
      KB3: async h => { await h.say('Hepsi', 45000); await sleep(400); await h.click('.bot', 400); await h.click('.key', 500); await h.click('.dy', 1500); },
      KB4: async h => { await h.click('.st-foot .send', 100); await h.waitFor('.opt'); await sleep(700); },
      KB5: async h => {
        await h.click('.opt[data-opt="sen"]', 100); await h.say('koydum', 45000); await sleep(1800);
        await h.click('.bot', 700);
        await h.page.evaluate(() => { const s = document.querySelector('.device .st-scroll'); s.scrollTop = s.scrollHeight - s.clientHeight - 380; }); await sleep(600);
      },
    }},
    C: {vi: 2, steps: {
      KC1: async h => { const p = await h.hold('.bot', 3200); h.at = p; },
      KC2: async h => { await h.page.mouse.up(); await h.waitFor('.cp .r', 30000); await sleep(900); },
      KC3: async h => {
        await h.say('Hepsi', 45000); await sleep(1800);
        await h.page.mouse.click(h.at.x, h.at.y); await sleep(700); await h.click('.cp .demo', 1000);
      },
      KC4: async h => { await h.click('.cp .send', 100); await h.waitFor('.opt'); await sleep(700); },
      KC5: async h => {
        await h.page.mouse.move(h.at.x, h.at.y); await h.page.mouse.down(); await sleep(1500); await h.page.mouse.up();
        await h.say('koydum', 45000); await sleep(2000);
        await h.page.mouse.click(h.at.x, h.at.y); await sleep(800);
      },
    }},
  }},
  Y: shareRow,
  A: {proto: 'flow', variants: {
    K: {vi: null, steps: {
      AK1: async h => {},
      AK2: async h => { await h.load('light'); },
      AK3: async h => { await h.load('packed'); await h.click('[data-id="p17"] .body', 600); },
      AK4: async h => { await h.click('.sheet-scrim', 500); await h.click('.bot', 5200); },
    }},
  }},
};

/* ---- shoot the device element at 2x and shrink to a small JPEG in the browser ---- */
async function toJpeg(shrinker, png, pad){
  const b64 = await shrinker.evaluate(async ([src, MAX, Q, pad, FW, FH, BG]) => {
    const img = new Image(); img.src = 'data:image/png;base64,' + src; await img.decode();
    const c = document.createElement('canvas'), g = c.getContext('2d'); g.imageSmoothingQuality = 'high';
    if (pad) {   // tile: fit the frame width (or height), centred on the board background
      const k = Math.min(FW / img.width, FH / img.height);
      c.width = FW; c.height = FH; g.fillStyle = BG; g.fillRect(0, 0, FW, FH);
      const w = Math.round(img.width * k), h = Math.round(img.height * k);
      g.drawImage(img, Math.round((FW - w) / 2), Math.round((FH - h) / 2), w, h);
    } else {
      const k = Math.min(1, MAX / Math.max(img.width, img.height));
      c.width = Math.round(img.width * k); c.height = Math.round(img.height * k);
      g.drawImage(img, 0, 0, c.width, c.height);
    }
    return c.toDataURL('image/jpeg', Q).split(',')[1];
  }, [png.toString('base64'), MAX, Q, !!pad, FW, FH, BG]);
  return Buffer.from(b64, 'base64');
}

async function texts(browser, html, only){
  const page = await browser.newPage({viewport: VIEW});
  await page.setContent(wrap(html), {waitUntil: 'load'}); await sleep(400);
  const t = await page.evaluate(() => Object.fromEntries(OL.protos.map(p => [p.id, {title: p.title, question: p.question,
    variants: Object.fromEntries(p.variants.map(v => [v.id, {name: v.name, bet: v.bet, plus: v.plus, minus: v.minus}]))}])));
  await page.close();
  if (only) for (const k of Object.keys(t)) if (!only.includes(k)) delete t[k];
  return t;
}

(async () => {
  const want = process.argv.slice(2).map(s => s.toUpperCase());
  const html = fs.readFileSync(SRC, 'utf8');
  const sel = Object.entries(ROWS).filter(([k]) => !want.length || want.includes(k));
  const htmlY = sel.some(([, R]) => R.src === 'Y') ? fs.readFileSync(SRC_Y, 'utf8') : null;
  fs.mkdirSync(OUT, {recursive: true});
  const browser = await chromium.launch();
  const shrinker = await browser.newPage();
  // texts.json is merged: the main source feeds its protos, the Y source only the share proto
  const tfile = path.join(HERE, 'texts.json');
  const prev = fs.existsSync(tfile) ? JSON.parse(fs.readFileSync(tfile, 'utf8')) : {};
  const mainTexts = await texts(browser, html);
  if (htmlY) Object.assign(mainTexts, await texts(browser, htmlY, ['share']));
  else if (prev.share) mainTexts.share = prev.share;
  fs.writeFileSync(tfile, JSON.stringify(Object.assign(prev, mainTexts), null, 1));
  const errors = [], skipped = [];
  for (const [row, R] of Object.entries(ROWS)){
    if (want.length && !want.includes(row)) continue;
    const rowHtml = R.src === 'Y' ? htmlY : html;
    for (const [vk, V] of Object.entries(R.variants)){
      const ctx = await browser.newContext({viewport: VIEW, deviceScaleFactor: R.tile ? 3 : 2});
      const page = await ctx.newPage();
      page.on('console', m => { if (m.type() === 'error') errors.push(`[${row}${vk}] ${m.text()}`); });
      page.on('pageerror', e => errors.push(`[${row}${vk}] page: ${e.message}`));
      await page.setContent(wrap(rowHtml), {waitUntil: 'load'}); await sleep(400);
      await page.click('[data-picker]'); await sleep(250);
      await page.click(`[data-menu] [data-go="proto:${R.proto}"]`); await sleep(600);
      if (V.vi !== null && !R.tile) { await page.click(`[data-tabs] [data-vi="${V.vi}"]`); await sleep(700); }
      if (!R.tile && await page.$('.topbar [data-load="packed"]')) { await page.click('.topbar [data-load="packed"]'); await sleep(500); }
      const h = helpers(page);
      const target = R.tile ? page.locator('.device.p-share').nth(V.vi) : page.locator(D).first();
      h.target = target;
      let broken = false;
      for (const [code, step] of Object.entries(V.steps)){
        const file = path.join(OUT, `${code}.jpg`);
        if (broken) { fs.rmSync(file, {force: true}); skipped.push(`${code} (earlier step failed)`); continue; }
        try {
          await step(h);
          const png = await target.screenshot();
          const jpg = await toJpeg(shrinker, png, R.tile);
          fs.writeFileSync(file, jpg);
          console.log(`${code}  ${(jpg.length / 1024).toFixed(0)} KB`);
        } catch (e) {
          broken = true; fs.rmSync(file, {force: true}); skipped.push(`${code}: ${e.message.split('\n')[0]}`);
          console.log(`${code}  SKIPPED  ${e.message.split('\n')[0]}`);
        }
      }
      await ctx.close();
    }
  }
  await browser.close();
  if (skipped.length) console.log('skipped:\n  ' + skipped.join('\n  '));
  console.log(errors.length ? 'console errors:\n  ' + errors.join('\n  ') : 'no console errors');
})();
