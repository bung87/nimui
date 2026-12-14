// usage: node web_mutations.js <dir> <view...>  -- what the DOM does while a view is idle: mutations per second grouped by kind/attribute (finds animations / needless style churn)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const http = require('http'); const fs = require('fs'); const path = require('path');
const [,, dir, ...views] = process.argv;
const types = {'.html':'text/html','.js':'text/javascript','.png':'image/png','.svg':'image/svg+xml','.xml':'text/xml'};
const srv = http.createServer((q, r) => { let p = path.join(dir, q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, {'content-type': types[path.extname(p)] || 'application/octet-stream'}); r.end(d); } }); });
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  await new Promise(r => srv.listen(0, r));
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage(); await page.setViewport({ width: 1100, height: 720 });
  await page.goto('http://localhost:' + srv.address().port + '/'); await page.waitForFunction(() => window.explorerViewCount > 0); await sleep(1200);
  for (const v of views) {
    await page.evaluate(v => window.explorerShow(v), +v); await sleep(1200);
    const res = await page.evaluate(() => new Promise(done => {
      const cnt = {}; const ex = {};
      const mo = new MutationObserver(ms => ms.forEach(m => { const k = m.type + (m.attributeName ? ':' + m.attributeName : '') + ' <' + (m.target.nodeType === 1 ? m.target.tagName.toLowerCase() : '#') + '>'; cnt[k] = (cnt[k] || 0) + 1; if (m.type === 'childList' && !ex.__t) { const r = m.target.getBoundingClientRect(); ex.__t = Math.round(r.x) + ',' + Math.round(r.y) + ' ' + Math.round(r.width) + 'x' + Math.round(r.height) + ' children=' + m.target.children.length + ' html=' + m.target.outerHTML.slice(0, 400); } if (!ex[k] && m.target.nodeType === 1) ex[k] = (m.type === 'childList' ? '+' + [...m.addedNodes].map(n => n.nodeName + ':' + ((n.getAttribute && n.getAttribute('style')) || '').slice(0, 60)).join(',') + ' -' + m.removedNodes.length + ' ' : '') + (m.target.getAttribute('style') || '').slice(0, 90) + ' | ' + (m.target.className || ''); }));
      mo.observe(document.body, { subtree: true, attributes: true, childList: true, characterData: true });
      setTimeout(() => { mo.disconnect(); done({ cnt, ex }); }, 1500);
    }));
    if (res.ex.__t) console.log('first childList target:', res.ex.__t); console.log('view', v, Object.values(res.cnt).reduce((a, b) => a + b, 0), 'mutations / 1.5 s');
    Object.entries(res.cnt).sort((a, b) => b[1] - a[1]).slice(0, 5).forEach(([k, n]) => console.log('  ', String(n).padStart(5), k, '  e.g.', res.ex[k]));
  }
  await browser.close(); srv.close();
})();
