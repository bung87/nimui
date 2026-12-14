// usage: node web_profile.js <dir> [startup|viewN]   -- CPU profile (top self-time functions) of startup or of one view switch
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, what = 'startup', focus = ''] = process.argv;   // focus: function-name substring -> show its callers (inclusive of nested copies)
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.css':'text/css','.xml':'text/xml','.ttf':'font/ttf'};
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  const cdp = await page.createCDPSession(); await cdp.send('Profiler.enable'); await cdp.send('Profiler.setSamplingInterval', { interval: 200 });
  const url = 'http://localhost:' + srv.address().port + '/';
  if (what === 'startup') { await cdp.send('Profiler.start'); await page.goto(url, { waitUntil: 'domcontentloaded' }); await page.waitForFunction(() => window.explorerViewCount > 0, { timeout: 60000 }); await new Promise(r => setTimeout(r, 300)); }
  else if (what.startsWith('drag')) {   // dragN:x:y  -- show view N, drag the mouse horizontally over (x,y) for ~1.5 s while profiling
    const [, v, X, Y] = what.split(':'); await page.goto(url); await page.waitForFunction(() => window.explorerViewCount > 0); await new Promise(r => setTimeout(r, 800));
    await page.evaluate(v => window.explorerShow(v), +v); await new Promise(r => setTimeout(r, 1000));
    await cdp.send('Profiler.start'); await page.mouse.move(+X, +Y); await page.mouse.down();
    for (let i = 0; i < 90; i++) { await page.mouse.move(+X + 40 + 40 * Math.sin(i / 6), +Y); await new Promise(r => setTimeout(r, 16)); }
    await page.mouse.up(); await new Promise(r => setTimeout(r, 300));
  }
  else if (what === 'tour') {   // tour -- show every view once (like a user browsing the component list) while profiling
    await page.goto(url); await page.waitForFunction(() => window.explorerViewCount > 0); await new Promise(r => setTimeout(r, 1000));
    const nv = await page.evaluate(() => window.explorerViewCount); await cdp.send('Profiler.start');
    for (let v = 0; v < nv; v++) { await page.evaluate(v => window.explorerShow(v), v); await new Promise(r => setTimeout(r, 120)); }
  }
  else if (what.startsWith('idle')) {   // idleN -- show view N and let it run for 2 s (animations, timers)
    await page.goto(url); await page.waitForFunction(() => window.explorerViewCount > 0); await new Promise(r => setTimeout(r, 800));
    await page.evaluate(v => window.explorerShow(v), +what.slice(4)); await new Promise(r => setTimeout(r, 800));
    await cdp.send('Profiler.start'); await new Promise(r => setTimeout(r, 2000));
  }
  else { await page.goto(url); await page.waitForFunction(() => window.explorerViewCount > 0); await new Promise(r => setTimeout(r, 1000)); const v = +what.replace('view', ''); await cdp.send('Profiler.start'); await page.evaluate(v => window.explorerShow(v), v); await new Promise(r => setTimeout(r, 1200)); }
  const { profile } = await cdp.send('Profiler.stop');
  const self = new Map(); const byId = new Map(profile.nodes.map(n => [n.id, n]));
  const dt = profile.timeDeltas; let total = 0;
  if (process.env.INCL_TOP) {   // INCL_TOP=n: top-n functions by inclusive time (a sample counts once per distinct function on its stack)
    const par = new Map(); profile.nodes.forEach(n => (n.children || []).forEach(c => par.set(c, n.id))); const inc = new Map();
    profile.samples.forEach((id, i) => { const seen = new Set(); let p = id, h = 0; while (p && h++ < 300) { const k = byId.get(p).callFrame.functionName || '(anon)'; if (!seen.has(k)) { seen.add(k); inc.set(k, (inc.get(k) || 0) + dt[i] / 1000); } p = par.get(p); } });
    [...inc.entries()].sort((a, b) => b[1] - a[1]).slice(0, +process.env.INCL_TOP).forEach(([k, v]) => console.log(v.toFixed(0).padStart(6), k.slice(0, 90)));
  }
  const parent0 = new Map(); profile.nodes.forEach(n => (n.children || []).forEach(c => parent0.set(c, n.id)));
  const inSub = id => { if (!process.env.SUBTREE) return true; let p = id, h = 0; while (p && h++ < 200) { if (byId.get(p).callFrame.functionName.includes(process.env.SUBTREE)) return true; p = parent0.get(p); } return false; };   // SUBTREE=name: only samples under that function
  profile.samples.forEach((id, i) => { if (!inSub(id)) return; const n = byId.get(id); const f = n.callFrame; const k = (f.functionName || '(anon)') + ' ' + f.url.split('/').pop() + ':' + f.lineNumber; self.set(k, (self.get(k) || 0) + (dt[i] || 0)); total += dt[i] || 0; });
  if (focus) {
    const parent = new Map(); profile.nodes.forEach(n => (n.children || []).forEach(c => parent.set(c, n.id)));
    const callers = new Map();
    profile.samples.forEach((id, i) => { let n = byId.get(id); if (!n.callFrame.functionName.includes(focus)) return; let p = parent.get(id), hops = 0;
      while (p && hops++ < 40) { const f = byId.get(p).callFrame; if (!f.functionName.includes(focus) && !/^nimCopy/.test(f.functionName)) { const k = f.functionName + ':' + f.lineNumber; callers.set(k, (callers.get(k) || 0) + (dt[i] || 0)); break; } p = parent.get(p); } });
    console.log('callers of', focus); [...callers.entries()].sort((a, b) => b[1] - a[1]).slice(0, 14).forEach(([k, v]) => console.log((v / 1000).toFixed(0).padStart(6), 'ms', k.slice(0, 120)));
  }
  if (process.env.INCLUSIVE) {   // INCLUSIVE=1: functions ranked by inclusive time (time while on the stack)
    const parent = new Map(); profile.nodes.forEach(n => (n.children || []).forEach(c => parent.set(c, n.id)));
    const inc = new Map();
    profile.samples.forEach((id, i) => { const seen = new Set(); let p = id, hops = 0; while (p && hops++ < 200) { const f = byId.get(p).callFrame; const k = f.functionName.replace(/__OOZOOZ.*$/, '').replace(/__.*/, '') + ' ' + f.functionName.replace(/^.*?(src|std|pure)Z/, '$1Z').slice(0, 60); if (!seen.has(k)) { seen.add(k); inc.set(k, (inc.get(k) || 0) + (dt[i] || 0)); } p = parent.get(p); } });
    console.log('INCLUSIVE'); [...inc.entries()].sort((a, b) => b[1] - a[1]).slice(0, 45).forEach(([k, v]) => console.log((v / 1000).toFixed(0).padStart(6), 'ms', k.slice(0, 100)));
  }
  console.log('total sampled ms', (total / 1000).toFixed(0));
  [...self.entries()].sort((a, b) => b[1] - a[1]).slice(0, 28).forEach(([k, v]) => console.log((v / 1000).toFixed(0).padStart(6), 'ms', k.slice(0, 110)));
  await browser.close(); srv.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 400)); process.exit(1); });
