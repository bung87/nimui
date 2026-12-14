// usage: node web_scan.js <dir> <outdir> [first] [last]  -- shows every explorer view in headless Chromium, records page errors + screenshots
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, out, first='0', last='999', theme=''] = process.argv; fs.mkdirSync(out, {recursive: true});
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml','.ttf':'font/ttf'};
const miss = new Set();
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { miss.add(q.url); r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  let errs = [];
  page.on('console', m => { if (m.type() === 'error' && !/404/.test(m.text())) errs.push('console: ' + m.text().slice(0, 200)); });
  page.on('pageerror', e => errs.push(String(e.message || e).slice(0, 300)));
  await page.goto('http://localhost:' + srv.address().port + '/'); await new Promise(r => setTimeout(r, 2500));
  const n = await page.evaluate(() => window.explorerViewCount); console.log('views', n);
  if (theme) { await page.evaluate(t => window.explorerTheme(t), theme); await new Promise(r => setTimeout(r, 800)); }
  let bad = 0;
  for (let i = +first; i <= Math.min(+last, n - 1); i++) {
    errs = [];
    await page.evaluate(i => window.explorerShow(i), i); await new Promise(r => setTimeout(r, 700));
    await page.screenshot({ path: path.join(out, 'w' + i + '.png') });
    if (errs.length) { bad++; console.log('view', i, 'ERRORS:', errs.slice(0, 2).join(' | ')); }
  }
  console.log('views with errors:', bad, ' missing urls:', [...miss].join(' '));
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 500)); process.exit(1); });
