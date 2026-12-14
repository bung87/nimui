// usage: node web_guard.js <dir>  -- guards for the animation/canvas optimisations (exit code 1 on failure)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const dir = process.argv[2]; const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.xml':'text/xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms)); let fails = 0;
const check = (ok, msg) => { console.log((ok ? 'PASS  ' : 'FAIL  ') + msg); if (!ok) fails++; };
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  const errs = []; page.on('pageerror', e => errs.push(String(e)));
  await page.evaluateOnNewDocument(() => { window.__raf = 0; const r = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = f => r(t => { window.__raf++; f(t); }); });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(1200);
  const cdp = await page.createCDPSession(); await cdp.send('Performance.enable');
  const task = async () => (await cdp.send('Performance.getMetrics')).metrics.find(x => x.name === 'TaskDuration').value * 1000;
  const mutations = ms => page.evaluate(ms => new Promise(done => { const c = { childList: 0, attrs: 0 }; const mo = new MutationObserver(l => l.forEach(m => m.type === 'childList' ? c.childList++ : c.attrs++)); mo.observe(document.body, { subtree: true, attributes: true, childList: true }); setTimeout(() => { mo.disconnect(); done(c); }, ms); }), ms);

  // 1. indeterminate progress: no aria-valuenow, role never re-added, spinner sprite updated in place (no childList churn)
  await page.evaluate(() => explorerShow(31)); await sleep(1200);
  const ind = await page.evaluate(() => [...document.querySelectorAll('[role=progressbar]')].map(e => e.hasAttribute('aria-valuenow')));
  check(ind.length > 0 && ind.every(x => x === false), 'indeterminate progressbar has no aria-valuenow (' + ind.length + ' found)');
  const m = await mutations(1500);
  check(m.childList === 0, 'sprite/spinner animation causes no DOM childList churn (' + m.childList + ')');
  check(m.attrs < 1100, 'idle attribute mutations on the animated view stay bounded (' + m.attrs + ' < 1100)');

  // 2. determinate progress keeps its role while the value moves
  await page.evaluate(() => explorerShow(10)); await sleep(1200);
  const roleChurn = await page.evaluate(() => new Promise(done => { let n = 0; const mo = new MutationObserver(l => l.forEach(m => { if (m.attributeName === 'role') n++; })); mo.observe(document.body, { subtree: true, attributes: true }); setTimeout(() => { mo.disconnect(); done(n); }, 1500); }));
  check(roleChurn === 0, 'role attribute is not rewritten while progress values change (' + roleChurn + ')');

  // 3a. option boxes: the dots that are DRAWN must match the selection (a deselected option used to keep its dot)
  await page.evaluate(() => explorerShow(5)); await sleep(900);
  const rad = () => page.evaluate(() => [...document.querySelectorAll('[role=radio]')].map(e => { const r = e.getBoundingClientRect(); return { x: r.x + 10, y: r.y + r.height / 2, on: e.getAttribute('aria-checked') === 'true', dot: !!e.querySelector('[data-id=optionbox-icon] div[style*="option-blue"]'), dis: e.getAttribute('aria-disabled') === 'true' }; }));
  let okDots = true, steps = 0;
  for (const i of [1, 2, 0, 6, 4, 5, 1, 0]) { const r = await rad(); if (r[i].dis) continue; await page.mouse.click(r[i].x, r[i].y); await sleep(200); const t = await rad(); steps++; if (t.some(x => x.on !== x.dot)) okDots = false; }
  check(okDots && steps > 4, 'option box dots drawn == selected state after ' + steps + ' clicks');

  // 3. canvas demo: frame rate and CPU
  await page.evaluate(() => explorerShow(17)); await sleep(1200);
  let busy = 0, fps = 0;   // best of 3: a loaded sandbox can make a single window look slow
  for (let tries = 0; tries < 3; tries++) {
    const t0 = await task(), r0 = await page.evaluate(() => window.__raf); await sleep(2000);
    const b = (await task()) - t0, f = ((await page.evaluate(() => window.__raf)) - r0) / 2;
    if (tries === 0 || b / Math.max(1, f) < busy / Math.max(1, fps)) { busy = b; fps = f; }
    if (b / Math.max(1, f * 2) < 12) break;
  }
  const perFrame = busy / Math.max(1, fps * 2);
  check(fps >= 25, 'canvas view runs at >= 25 fps (' + fps.toFixed(0) + ')');
  check(perFrame < 18, 'canvas view costs < 18 ms of CPU per frame (' + perFrame.toFixed(1) + ')');   // old code: ~29 ms; frame pacing in headless is jittery, per-frame work is not
  check(busy < 2000 * 0.85, 'canvas view leaves CPU headroom (' + (busy / 2000 * 100).toFixed(0) + '% busy < 85%)');
  check(errs.length === 0, 'no uncaught page errors ' + errs.slice(0, 1));
  await browser.close(); srv.close(); console.log('failures: ' + fails); process.exit(fails ? 1 : 0);
})();
