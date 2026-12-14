// usage: node web_slider_mobile.js <dir>  -- slider touch behaviour under mobile emulation (DPR 3, isMobile, real touchscreen pipeline); observable = aria-valuenow
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const dir = process.argv[2]; const VH = +(process.argv[3] || 800); const MOUSE = process.argv[4] === 'mouse'; /* mouse: same gestures through the mouse pipeline (desktop with a short window) */ const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.xml':'text/xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage();
  await page.emulate({ viewport: { width: 412, height: VH, deviceScaleFactor: 3, isMobile: true, hasTouch: true }, userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36' });
  const errs = []; page.on('pageerror', e => errs.push(String(e)));
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(800);
  const info = async () => page.evaluate(() => [...document.querySelectorAll('[role=slider]')].map(e => { const r = e.getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height, now: e.getAttribute('aria-valuenow'), min: e.getAttribute('aria-valuemin'), max: e.getAttribute('aria-valuemax') }; }));
  await page.evaluate(() => window.explorerShow(13)); await sleep(900);
  let s = await info(); console.log('sliders found:', s.length, JSON.stringify(s[0]));
  const horiz = s.find(x => x.w > x.h);
  if (!horiz) { console.log('no horizontal slider'); process.exit(1); }
  const cy = horiz.y + horiz.h / 2;
  const frac = (v) => (v - Number(horiz.min)) / (Number(horiz.max) - Number(horiz.min));
  const run = async (label, startX, dx, kind) => {
    await page.evaluate(() => window.explorerShow(0)); await sleep(150); await page.evaluate(() => window.explorerShow(13)); await sleep(700);
    const before = (await info()).find(x => x.w > x.h);
    if (MOUSE && kind === 'drag') { await page.mouse.move(startX, cy); await page.mouse.down(); for (let i = 1; i <= 12; i++) { await page.mouse.move(startX + dx * i / 12, cy); await sleep(16); } await page.mouse.up(); }
    else if (MOUSE) await page.mouse.click(startX, cy);
    else if (kind === 'drag') { await page.touchscreen.touchStart(startX, cy); for (let i = 1; i <= 12; i++) { await page.touchscreen.touchMove(startX + dx * i / 12, cy); await sleep(16); } await page.touchscreen.touchEnd(); }
    else await page.touchscreen.tap(startX, cy);
    await sleep(400);
    const after = (await info()).find(x => x.w > x.h);
    console.log((before.now === after.now ? 'NO CHANGE  ' : 'changed    ') + label + '  (' + before.now + ' -> ' + after.now + ')  content moved by ' + Math.round(after.y - before.y) + 'px');
  };
  const x0 = horiz.x + frac(Number(horiz.now)) * horiz.w;   // approx knob centre
  console.log('slider rect', Math.round(horiz.x), Math.round(horiz.w), 'value', horiz.now, '| knob centre ~', Math.round(x0));
  await run('drag from knob centre +80px', horiz.x + 7, 80, 'drag');
  await run('drag from 10px right of knob +80px', horiz.x + 17, 80, 'drag');
  await run('drag from 20px right of knob +80px', horiz.x + 27, 80, 'drag');
  await run('tap on track at 60%', horiz.x + horiz.w * 0.6, 0, 'tap');
  console.log('page errors:', errs.length);
  await browser.close(); srv.close();
})();
