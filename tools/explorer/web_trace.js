// usage: node web_trace.js <dir>   -- Chrome trace of the page load: time per event type on the renderer main thread (compile, GC, layout, ...)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir] = process.argv; const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  await page.tracing.start({ categories: ['devtools.timeline', 'v8', 'v8.execute', 'disabled-by-default-v8.compile', 'blink', 'cc'] });
  await page.goto('http://localhost:' + srv.address().port + '/', { waitUntil: 'domcontentloaded' });
  await page.waitForFunction(() => window.explorerViewCount > 0); await new Promise(r => setTimeout(r, 1200));
  const buf = await page.tracing.stop(); const ev = JSON.parse(Buffer.from(buf).toString()).traceEvents;
  const agg = new Map();
  for (const e of ev) { if (e.ph !== 'X' || !e.dur) continue; const k = e.name; const a = agg.get(k) || [0, 0]; a[0] += e.dur; a[1]++; agg.set(k, a); }
  const want = ['v8.compile', 'V8.CompileCode', 'V8.ParseProgram', 'V8.ParseFunction', 'V8.CompileIgnition', 'EvaluateScript', 'FunctionCall', 'MinorGC', 'MajorGC', 'V8.GC_SCAVENGER', 'V8.GC_MARK_COMPACTOR', 'UpdateLayoutTree', 'Layout', 'Paint', 'PrePaint', 'Layerize', 'RunTask', 'ParseHTML', 'v8.run'];
  for (const k of want) if (agg.has(k)) console.log((agg.get(k)[0] / 1000).toFixed(0).padStart(7), 'ms', String(agg.get(k)[1]).padStart(6), 'x', k);
  console.log('--- top other events'); [...agg.entries()].filter(([k]) => !want.includes(k)).sort((a, b) => b[1][0] - a[1][0]).slice(0, 12).forEach(([k, v]) => console.log((v[0] / 1000).toFixed(0).padStart(7), 'ms', String(v[1]).padStart(6), 'x', k));
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
