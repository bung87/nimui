// usage: node web_perf.js <dir> [views=0,41,33,18,12]   -- load time, per-view switch time, JS heap, DOM size of the browser explorer
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path'); const zlib = require('zlib');
const [,, dir, viewsArg = '0,41,33,18,12,6,20,55,70'] = process.argv;
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml','.ttf':'font/ttf'};
let bytes = 0, reqs = 0;
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); return; } reqs++; const gz = (q.headers['accept-encoding'] || '').includes('gzip') && /\.(js|svg|xml|html|css)$/.test(p);
    const body = gz ? zlib.gzipSync(d) : d; bytes += body.length; const h = {'content-type': types[path.extname(p)] || 'application/octet-stream'}; if (gz) h['content-encoding'] = 'gzip'; r.writeHead(200, h); r.end(body); }); });
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  const cdp = await page.createCDPSession(); await cdp.send('Performance.enable');
  const t0 = Date.now(); await page.goto('http://localhost:' + srv.address().port + '/', { waitUntil: 'domcontentloaded' });
  await page.waitForFunction(() => window.explorerViewCount > 0, { timeout: 60000 });
  const tReady = Date.now() - t0;
  await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
  const tFirst = Date.now() - t0;
  const m = async () => { const x = await cdp.send('Performance.getMetrics'); const o = {}; x.metrics.forEach(k => o[k.name] = k.value); return o; };
  let mm = await m();
  console.log(`transfer (gzip, ${reqs} requests): ${(bytes/1024).toFixed(0)} KB`);
  console.log(`ready ${tReady} ms, first frame ${tFirst} ms; script ${(mm.ScriptDuration*1000).toFixed(0)} ms, layout ${(mm.LayoutDuration*1000).toFixed(0)} ms, recalcStyle ${(mm.RecalcStyleDuration*1000).toFixed(0)} ms; JS heap ${(mm.JSHeapUsedSize/1048576).toFixed(1)} MB, DOM nodes ${mm.Nodes}`);
  const res = [];
  for (const v of viewsArg.split(',').map(Number)) {
    const t = await page.evaluate(v => new Promise(r => { const s = performance.now(); window.explorerShow(v); requestAnimationFrame(() => requestAnimationFrame(() => r(performance.now() - s))); }), v);
    await new Promise(r => setTimeout(r, 300));
    res.push(`view ${v}: ${t.toFixed(0)} ms`);
  }
  mm = await m(); console.log(res.join(' | '));
  console.log(`after views: JS heap ${(mm.JSHeapUsedSize/1048576).toFixed(1)} MB, DOM nodes ${mm.Nodes}, script total ${(mm.ScriptDuration*1000).toFixed(0)} ms`);
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 400)); process.exit(1); });
