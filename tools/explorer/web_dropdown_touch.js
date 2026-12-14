// usage: node web_dropdown_touch.js <dir> [mouse]  -- opens a dropdown (Dropdowns view) and swipes its list with touch (or mouse drag)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, mode = 'touch', slow = ''] = process.argv;   // slow: 'slow' = small steps with delays like a real finger const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720, hasTouch: true });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(800);
  await page.evaluate(() => window.explorerShow(8)); await sleep(800);
  const cdp = await page.createCDPSession();
  const touch = async (pts) => { for (const [t, x, y] of pts) { await cdp.send('Input.dispatchTouchEvent', { type: t, touchPoints: t === 'touchEnd' ? [] : [{ x, y }] }); await sleep(slow ? 45 : 16); } };
  const dx = 340, dy = 255;                          // searchable dropdown (long list)
  if (mode === 'touch') await touch([['touchStart', dx, dy], ['touchEnd']]); else await page.mouse.click(dx, dy);
  await sleep(700); await page.screenshot({ path: '/tmp/dd_open.png' });
  // swipe up on the list: finger lands on an item (x 300, y 190) and moves 70px up
  const y0 = 340, steps = []; for (let i = 0; i <= 8; i++) steps.push(['touchMove', 340, y0 - i * (slow ? 3 : 9)]);
  if (mode === 'touch') await touch([['touchStart', 340, y0], ...steps, ['touchEnd']]);
  else { await page.mouse.move(340, y0); await page.mouse.down(); for (let i = 1; i <= 8; i++) await page.mouse.move(340, y0 - i * 9); await page.mouse.up(); }
  await sleep(900); await page.screenshot({ path: '/tmp/dd_after.png' });
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
