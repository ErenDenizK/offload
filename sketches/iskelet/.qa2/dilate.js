// slow-motion shots: performance.now runs at K x, so the spring runtime steps slowly; screenshots land at virtual times
const {chromium} = require('playwright'); const fs = require('fs'), path = require('path');
const K = 0.06, SAMPLER = fs.readFileSync(path.join(__dirname, 'sampler.js'), 'utf8');
const sleep = ms => new Promise(r => setTimeout(r, ms));
module.exports = async function (opts, scenario) {
  const browser = await chromium.launch(); const ctx = await browser.newContext({viewport: {width: opts.w || 390, height: 820}, deviceScaleFactor: 1, reducedMotion: opts.reduced ? 'reduce' : 'no-preference'});
  await ctx.addInitScript(k => { const b = performance.now.bind(performance), t0 = b(); performance.now = () => t0 + (b() - t0) * k; const raf = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = cb => raf(t => cb(t0 + (t - t0) * k)); }, K);
  const page = await ctx.newPage(); await page.goto('file://' + path.join(__dirname, opts.file || 'snapshot.html')); await sleep(1500);
  await page.addScriptTag({content: SAMPLER});
  const shot = async (name) => page.screenshot({path: path.join(__dirname, 'shots', name + '.png')});
  const vt = () => page.evaluate(() => performance.now());
  const waitV = async (ms) => { const t = await vt(); await page.waitForFunction(([t, ms]) => performance.now() - t >= ms, [t, ms], {polling: 'raf', timeout: 60000}); };
  await scenario({page, shot, waitV, sleep, K});
  await browser.close();
};
