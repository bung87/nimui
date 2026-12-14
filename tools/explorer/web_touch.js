// usage: node web_touch.js <dir>   -- scroll bar buttons / thumb drag with mouse and with touch (headless Chromium)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir] = process.argv; const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720, hasTouch: true });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(800);
  await page.evaluate(() => window.explorerShow(12)); await sleep(800);
  const clip = (x, y, w, h) => page.screenshot({ clip: { x, y, width: w, height: h } });
  const same = (a, b) => Buffer.compare(a, b) === 0;
  // classic horizontal bars: x 286..436 (arrows at both ends), y of bar k = 298 + 22*k  (see screenshot)
  const bar = k => ({ x: 286, y: 292 + 22 * k, w: 150, h: 14 });
  const test = async (name, k, act) => { const b = bar(k); const before = await clip(b.x, b.y, b.w, b.h); await act(b); await sleep(500); const after = await clip(b.x, b.y, b.w, b.h); console.log((same(before, after) ? 'NO CHANGE ' : 'changed   ') + name); };
  for (let n = 1; n <= 3; n++) await test('touch: tap left arrow #' + n + ' (bar 4)', 4, async b => { await page.touchscreen.tap(b.x + 7, b.y + 7); });
  for (let n = 1; n <= 3; n++) await test('mouse: click left arrow #' + n + ' (bar 3)', 3, async b => { await page.mouse.click(b.x + 7, b.y + 7); });
  for (let n = 1; n <= 3; n++) await test('touch: tap right arrow #' + n + ' (bar 0)', 0, async b => { await page.touchscreen.tap(b.x + b.w - 7, b.y + 7); });
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
