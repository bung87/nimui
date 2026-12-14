const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core');
const [,, url, out, w='800', h='600', wait='1500'] = process.argv;
(async () => {
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage();
  await page.setViewport({ width: +w, height: +h });
  page.on('console', m => console.log('[console]', m.type(), m.text().slice(0, 300)));
  page.on('pageerror', e => console.log('[pageerror]', String(e.stack || e).slice(0, 600)));
  await page.goto(url);
  await new Promise(r => setTimeout(r, +wait));
  await page.screenshot({ path: out });
  const info = await page.evaluate(() => ({ els: document.querySelectorAll('#nimui-root *').length, root: !!document.getElementById('nimui-root') }));
  console.log('dom', JSON.stringify(info));
  await browser.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 500)); process.exit(1); });
