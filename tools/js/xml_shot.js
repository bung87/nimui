// usage: node xml_shot.js <page.html> <ui.xml> <out.png> [w] [h]
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core');
const fs = require('fs');
const [,, page_, xmlFile, out, w='800', h='600'] = process.argv;
(async () => {
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const page = await browser.newPage();
  await page.setViewport({ width: +w, height: +h });
  const xml = fs.readFileSync(xmlFile, 'utf8');
  await page.evaluateOnNewDocument(x => { window.nimuiXml = x; }, xml);
  page.on('console', m => console.log('[console]', m.type(), m.text().slice(0, 300)));
  page.on('pageerror', e => console.log('[pageerror]', String(e.stack || e).slice(0, 600)));
  await page.goto(page_);
  await new Promise(r => setTimeout(r, 2000));
  await page.screenshot({ path: out });
  await browser.close();
})().catch(e => { console.log('ERR', e.message.slice(0, 500)); process.exit(1); });
