// usage: node web_slider_touch.js <dir>   -- how reliably does touch / mouse grab the slider knob and follow the finger? (Sliders view)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir] = process.argv; const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
// the knob = the darkest-bordered 12px wide box; find it by scanning a screenshot row band for the knob border colour is fragile, so use fixed measured geometry from the Sliders view:
// first horizontal slider: track x 291..431 (page), y ~ 104; knob at the left end.
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720, hasTouch: true });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(800);
  await page.evaluate(() => window.explorerShow(13)); await sleep(900);
  const cdp = await page.createCDPSession();
  const knobX = async (y) => { // x of the knob in a screenshot band: find the leftmost run of >=10 px columns containing the slider-knob light fill with dark edges
    const png = await page.screenshot({ clip: { x: 280, y: y - 10, width: 170, height: 20 }, encoding: 'base64' }); return png; };
  const grab = async (label, startX, y, dx, touch) => {
    await page.evaluate(() => window.explorerShow(13)); await sleep(500);          // fresh view each time (knob back at 0)
    const before = await knobX(y);
    const ev = (t, x) => cdp.send('Input.dispatchTouchEvent', { type: t, touchPoints: t === 'touchEnd' ? [] : [{ x, y }] });
    if (touch) { await ev('touchStart', startX); for (let i = 1; i <= 10; i++) { await ev('touchMove', startX + dx * i / 10); await sleep(16); } await ev('touchEnd', 0); }
    else { await page.mouse.move(startX, y); await page.mouse.down(); for (let i = 1; i <= 10; i++) { await page.mouse.move(startX + dx * i / 10, y); await sleep(16); } await page.mouse.up(); }
    await sleep(500); const after = await knobX(y);
    console.log((before === after ? 'KNOB DID NOT MOVE  ' : 'knob moved         ') + label);
  };
  const y = 104;
  await grab('mouse: drag from knob centre (+60px)', 294, y, 60, false);
  await grab('touch: drag from knob centre (+60px)', 294, y, 60, true);
  await grab('touch: drag from 6px right of knob', 306, y, 60, true);
  await grab('touch: drag from 10px right of knob (track)', 310, y, 60, true);
  await grab('touch: tap on track far right', 400, y, 0, true);
  await grab('mouse: click on track far right', 400, y, 0, false);
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
