// usage: node web_bench.js <dir> [runs=3] [--update]   -- median startup/view-switch/heap of the browser explorer, normalised by a CPU calibration
// budgets live in tools/perf/budgets.json (units: ms divided by the calibration time, so they travel between machines); exit code 1 when a budget is exceeded
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, runsArg = '3', flag = ''] = process.argv; const runs = +runsArg;
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml','.ttf':'font/ttf'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const median = a => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };
const VIEWS = [0, 6, 12, 18, 20, 32, 41, 55, 70];
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const res = { calib: [], script: [], ready: [], heap0: [], heapEnd: [], viewMed: [], viewMax: [] };
  for (let i = 0; i < runs; i++) {
    const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
    const cdp = await page.createCDPSession(); await cdp.send('Performance.enable');
    // CPU calibration: fixed string/object/array work, similar in flavour to the toolkit's hot paths
    res.calib.push(await page.evaluate(() => { const t = performance.now(); let a = []; for (let i = 0; i < 3000000; i++) { a.push({ k: 'node' + (i % 97), v: [i, 'x' + i] }); if (a.length > 5000) a = []; } return performance.now() - t; }));
    const t0 = Date.now(); await page.goto('http://localhost:' + srv.address().port + '/', { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => window.explorerViewCount > 0, { timeout: 60000 }); res.ready.push(Date.now() - t0);
    await new Promise(r => setTimeout(r, 400));
    const m = async () => { await cdp.send('HeapProfiler.collectGarbage'); const x = await cdp.send('Performance.getMetrics'); const o = {}; x.metrics.forEach(k => o[k.name] = k.value); return o; };
    let mm = await m(); res.script.push(mm.ScriptDuration * 1000); res.heap0.push(mm.JSHeapUsedSize / 1048576);
    const vs = [];
    for (const v of VIEWS) { vs.push(await page.evaluate(v => new Promise(r => { const s = performance.now(); window.explorerShow(v); requestAnimationFrame(() => requestAnimationFrame(() => r(performance.now() - s))); }), v)); await new Promise(r => setTimeout(r, 150)); }
    res.viewMed.push(median(vs)); res.viewMax.push(Math.max(...vs)); mm = await m(); res.heapEnd.push(mm.JSHeapUsedSize / 1048576);
    await page.close();
  }
  await browser.close(); srv.close();
  const calib = median(res.calib);
  const out = { calibMs: +calib.toFixed(0), scriptMs: +median(res.script).toFixed(0), readyMs: +median(res.ready).toFixed(0), heapStartMB: +median(res.heap0).toFixed(1), heapEndMB: +median(res.heapEnd).toFixed(1), viewMedianMs: +median(res.viewMed).toFixed(0), viewMaxMs: +median(res.viewMax).toFixed(0) };
  out.norm = { script: +(out.scriptMs / calib).toFixed(2), ready: +(out.readyMs / calib).toFixed(2), viewMedian: +(out.viewMedianMs / calib).toFixed(2), viewMax: +(out.viewMaxMs / calib).toFixed(2) };
  console.log(JSON.stringify(out));
  const bf = path.join(__dirname, 'budgets.json');
  if (flag === '--update') { const b = { script: out.norm.script * 1.4, ready: out.norm.ready * 1.4, viewMedian: out.norm.viewMedian * 1.5, viewMax: out.norm.viewMax * 1.5, heapStartMB: out.heapStartMB * 1.4, heapEndMB: out.heapEndMB * 1.4 }; for (const k in b) b[k] = +b[k].toFixed(2); fs.writeFileSync(bf, JSON.stringify(b, null, 1)); console.log('budgets written', JSON.stringify(b)); return; }
  if (!fs.existsSync(bf)) { console.log('no budgets.json (run with --update)'); return; }
  const b = JSON.parse(fs.readFileSync(bf)); let bad = 0;
  const chk = (n, v, lim) => { const ok = v <= lim; if (!ok) bad++; console.log((ok ? 'PASS ' : 'FAIL ') + n + ' ' + v + ' (budget ' + lim + ')'); };
  chk('script (x calib)', out.norm.script, b.script); chk('ready (x calib)', out.norm.ready, b.ready); chk('view switch median (x calib)', out.norm.viewMedian, b.viewMedian);
  chk('view switch max (x calib)', out.norm.viewMax, b.viewMax); chk('JS heap at start MB', out.heapStartMB, b.heapStartMB); chk('JS heap after views MB', out.heapEndMB, b.heapEndMB);
  process.exit(bad ? 1 : 0);
})().catch(e => { console.log('ERR', e.message.slice(0, 300)); process.exit(1); });
