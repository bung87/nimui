// usage: node web_alloc.js <dir> <view> [seconds]  -- who allocates while a view is idle (V8 sampling heap profiler, includes garbage)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, view, secs = 3, focus = ''] = process.argv;   // focus: function-name substring -> who is the caller of the allocating function (by allocated KB)
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.xml':'text/xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  const cdp = await page.createCDPSession();
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(1200);
  if (view !== 'tour') { await page.evaluate(v => window.explorerShow(v), +view); await sleep(1500); }
  await cdp.send('HeapProfiler.enable'); await cdp.send('HeapProfiler.startSampling', { samplingInterval: 512, includeObjectsCollectedByMajorGC: true, includeObjectsCollectedByMinorGC: true });
  if (view === 'tour') { const nv = await page.evaluate(() => window.explorerViewCount); for (let v = 0; v < nv; v++) { await page.evaluate(v => window.explorerShow(v), v); await sleep(120); } } else await sleep(secs * 1000);
  const { profile } = await cdp.send('HeapProfiler.stopSampling');
  const self = new Map(); let total = 0;
  (function walk(n) { const k = n.callFrame.functionName || '(anon)'; const s = n.selfSize; if (s) { self.set(k, (self.get(k) || 0) + s); total += s; } (n.children || []).forEach(walk); })(profile.head);
  if (focus) {
    const by = new Map();
    (function walk(n, parent) { if ((n.callFrame.functionName || '').includes(focus) && n.selfSize) { const k = parent || '(root)'; by.set(k, (by.get(k) || 0) + n.selfSize); } (n.children || []).forEach(c => walk(c, n.callFrame.functionName || '(anon)')); })(profile.head, null);
    console.log('callers of ' + focus + ':'); [...by.entries()].sort((a, b) => b[1] - a[1]).slice(0, 8).forEach(([k, v]) => console.log(((v / 1024) | 0).toString().padStart(8) + ' KB  ' + k.slice(0, 90)));
  }
  console.log('allocated while idle: ' + (total / 1048576).toFixed(1) + ' MB over ' + secs + ' s');
  [...self.entries()].sort((a, b) => b[1] - a[1]).slice(0, 22).forEach(([k, v]) => console.log(((v / 1024) | 0).toString().padStart(8) + ' KB  ' + k.slice(0, 90)));
  await browser.close(); srv.close();
})();
