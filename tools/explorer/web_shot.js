// usage: node web_shot.js <dir> <out.png> [w] [h] [clickText1,clickText2,...]   serves <dir> and screenshots the explorer
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, out, w='1100', h='720', clicks=''] = process.argv;
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml','.ttf':'font/ttf','.json':'application/json'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { console.log('[404]', q.url); r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
(async () => {
  await new Promise(r => srv.listen(0, r)); const port = srv.address().port;
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: +w, height: +h });
  page.on('console', m => { if (m.type() !== 'log') console.log('[console]', m.type(), m.text().slice(0, 250)); });
  page.on('pageerror', e => console.log('[pageerror]', String(e.stack || e).slice(0, 500)));
  await page.goto('http://localhost:' + port + '/'); await new Promise(r => setTimeout(r, 2500));
  for (const t of clicks.split(',').filter(Boolean)) {
    const ok = await page.evaluate(t => { const els = [...document.querySelectorAll('*')].filter(e => e.children.length === 0 && e.textContent.trim() === t);
      if (!els.length) return false; els[0].dispatchEvent(new MouseEvent('mousedown', {bubbles: true})); els[0].dispatchEvent(new MouseEvent('mouseup', {bubbles: true})); els[0].click(); return true; }, t);
    console.log('click', t, ok); await new Promise(r => setTimeout(r, 800));
  }
  await page.screenshot({ path: out }); await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 500)); process.exit(1); });
