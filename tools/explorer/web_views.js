// usage: node web_views.js <dir> [first] [last]  -- for every view: switch cost (script/layout/style/paint via CDP Performance metrics) + idle cost over 1.5 s afterwards
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, first = 0, last = 999] = process.argv;
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  await page.evaluateOnNewDocument(() => { window.__raf = 0; const r = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = f => r(t => { window.__raf++; f(t); }); });
  const cdp = await page.createCDPSession(); await cdp.send('Performance.enable');
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(1500);
  const m = async () => { const { metrics } = await cdp.send('Performance.getMetrics'); const o = {}; metrics.forEach(x => o[x.name] = x.value); return o; };
  const d = (a, b) => ({ task: (b.TaskDuration - a.TaskDuration) * 1000, script: (b.ScriptDuration - a.ScriptDuration) * 1000, layout: (b.LayoutDuration - a.LayoutDuration) * 1000, style: (b.RecalcStyleDuration - a.RecalcStyleDuration) * 1000, nodes: b.Nodes });
  const n = await page.evaluate(() => window.explorerViewCount); const rows = [];
  const f = x => x.toFixed(0).padStart(5);
  console.log('view  switch(task/script/layout/style) ms | settle 400ms task | idle 1.5s task/script  | DOM nodes');
  for (let v = +first; v <= Math.min(n - 1, +last); v++) {
    await page.evaluate(() => window.explorerShow(0)); await sleep(500);
    const a = await m(); const t0 = Date.now();
    await page.evaluate(v => window.explorerShow(v), v); const sw = Date.now() - t0;
    await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
    const b = await m(); await sleep(400); const c = await m(); const r0 = await page.evaluate(() => window.__raf); await sleep(1500); const e = await m(); const fps = ((await page.evaluate(() => window.__raf)) - r0) / 1.5;
    const s = d(a, b), st = d(b, c), id = d(c, e);
    rows.push({ v, sw, s, st, id, fps });
    console.log(String(v).padStart(3), f(sw), '|', f(s.task), f(s.script), f(s.layout), f(s.style), '|', f(st.task), '|', f(id.task), f(id.script), '|', e.Nodes, '| fps', fps.toFixed(0));
  }
  const top = (k, g) => [...rows].sort((x, y) => g(y) - g(x)).slice(0, 8).map(r => r.v + ':' + g(r).toFixed(0)).join('  ');
  console.log('\nslowest switch (task ms):', top('s', r => r.s.task)); console.log('highest idle cost (1.5s task ms):', top('i', r => r.id.task));
  await browser.close(); srv.close();
})();
