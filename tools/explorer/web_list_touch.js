// usage: node web_list_touch.js <dir> <view> <x> <y> [dy=-60] [slow]  -- touch swipe starting at (x,y) of the given explorer view; saves /tmp/lt_before.png /tmp/lt_after.png
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, view, X, Y, DY = '-60', slow = ''] = process.argv; const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720, hasTouch: true });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(800);
  await page.evaluate(v => window.explorerShow(v), +view); await sleep(900);
  await page.screenshot({ path: '/tmp/lt_before.png' });
  if (process.env.WHEEL) { await page.mouse.move(+X, +Y); await page.mouse.wheel({ deltaY: 110 }); await sleep(900); await page.screenshot({ path: '/tmp/lt_after.png' }); await browser.close(); srv.close(); return; }
  const cdp = await page.createCDPSession(); const x = +X, y = +Y, dy = +DY, n = slow ? 20 : 8;
  const ev = (t, yy) => cdp.send('Input.dispatchTouchEvent', { type: t, touchPoints: t === 'touchEnd' ? [] : [{ x, y: yy }] });
  await ev('touchStart', y); await sleep(60);
  for (let i = 1; i <= n; i++) { await ev('touchMove', y + dy * i / n); await sleep(slow ? 40 : 16); }
  await ev('touchEnd'); await sleep(900);
  await page.screenshot({ path: '/tmp/lt_after.png' });
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
