// Browser regression tests for the DOM backend (needs: npm i puppeteer-core @sparticuz/chromium).
// usage: node tools/js/run_tests.js [webdir]      (webdir contains index.html/dialogs.html/canvas.html + bundles)
const chromium = require('@sparticuz/chromium').default || require('@sparticuz/chromium');
const puppeteer = require('puppeteer-core'); const fs = require('fs'); const path = require('path');
const web = path.resolve(process.argv[2] || 'web');
let failures = 0;
const check = (ok, name, info = '') => { console.log((ok ? 'PASS  ' : 'FAIL  ') + name + (info ? '  (' + info + ')' : '')); if (!ok) failures++; };
const wait = ms => new Promise(r => setTimeout(r, ms));
const texts = page => page.evaluate(() => Array.from(document.querySelectorAll('#nimui-root div')).filter(d => d.children.length === 0 && d.textContent).map(d => d.textContent));
const rectOfText = (page, t) => page.evaluate(t => { const d = Array.from(document.querySelectorAll('#nimui-root div')).find(d => d.children.length === 0 && d.textContent === t); if (!d) return null; const r = d.getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width, h: r.height }; }, t);

(async () => {
  const browser = await puppeteer.launch({ args: chromium.args, executablePath: await chromium.executablePath(), headless: 'shell' });
  const errors = [];
  async function open(file, { xml, w = 800, h = 600, dsf = 1 } = {}) {
    const page = await browser.newPage();
    await page.setViewport({ width: w, height: h, deviceScaleFactor: dsf });
    page.on('pageerror', e => errors.push(String(e.stack || e).slice(0, 300)));
    if (xml) await page.evaluateOnNewDocument(x => { window.nimuiXml = x; }, xml);
    await page.goto('file://' + path.join(web, file));
    await wait(1500);
    return page;
  }

  // 1. default demo: renders, text is real DOM text, native input edits
  let page = await open('index.html');
  let t = await texts(page);
  check(t.includes('nimui on the DOM backend'), 'demo renders label text as DOM text');
  check(t.includes('Button') && t.includes('Checkbox'), 'buttons and checkbox rendered');
  const roles = () => page.evaluate(() => Array.from(document.querySelectorAll('#nimui-root [role]')).map(e => e.getAttribute('role') + (e.getAttribute('aria-checked') ? '[' + e.getAttribute('aria-checked') + ']' : '')));
  let r0 = await roles();
  check(r0.includes('button') && r0.includes('checkbox[false]') && r0.includes('slider') && r0.includes('progressbar'), 'ARIA roles exposed for widgets', r0.join(','));
  await page.mouse.click(178, 52); await wait(300);
  check((await roles()).includes('checkbox[true]'), 'aria-checked follows the checkbox state');
  const unlabeled = await page.evaluate(() => Array.from(document.querySelectorAll('#nimui-root [role=button]')).filter(e => !e.getAttribute('aria-label')).length);
  check(unlabeled === 0, 'no unlabeled button roles', String(unlabeled));
  await page.mouse.click(80, 92); await page.keyboard.type(' abc'); await wait(200);
  check((await page.evaluate(() => document.querySelector('#nimui-root input').value)) === 'Edit me abc', 'typing goes to the native input');
  await page.mouse.click(210, 92); await wait(400);
  t = await texts(page); check(t.includes('One') && t.includes('Two'), 'dropdown popup lists its items');
  await page.mouse.click(190, 130); await wait(300);
  t = await texts(page); check(t.includes('Two') && !t.includes('One'), 'choosing an item closes the popup and shows it');
  await page.close();

  // 2. list / textarea / table
  page = await open('index.html', { xml: fs.readFileSync(path.join(__dirname, 'demo_lists.xml'), 'utf8'), w: 600, h: 260 });
  const before = await rectOfText(page, 'Item 0');
  await page.mouse.move(100, 50); await page.mouse.wheel({ deltaY: 120 }); await wait(500);
  const after = await rectOfText(page, 'Item 0');
  const t5 = await texts(page);
  check(before && (after === null || after.y < before.y) && t5.includes('Item 4'), 'wheel scrolls the list (Item 0 leaves, Item 4 shows)', JSON.stringify([before && before.y, after && after.y]));
  await page.mouse.click(100, 160); await page.keyboard.press('End'); await page.keyboard.press('Enter'); await page.keyboard.type('two'); await wait(200);
  check((await page.evaluate(() => document.querySelector('#nimui-root textarea').value)) === 'line one\ntwo', 'textarea multi-line editing');
  await page.close();

  // 2b. touch: a swipe scrolls the list (touch events are mapped to mouse events)
  {
    const tp = await browser.newPage(); await tp.setViewport({ width: 600, height: 260, hasTouch: true });
    await tp.evaluateOnNewDocument(x => { window.nimuiXml = x; }, fs.readFileSync(path.join(__dirname, 'demo_lists.xml'), 'utf8'));
    tp.on('pageerror', e => errors.push(String(e).slice(0, 300)));
    await tp.goto('file://' + path.join(web, 'index.html')); await wait(1500);
    await tp.touchscreen.touchStart(100, 90);
    for (let y = 90; y >= 20; y -= 10) { await tp.touchscreen.touchMove(100, y); await wait(20); }
    await tp.touchscreen.touchEnd(); await wait(600);
    const tt = await texts(tp);
    check(!tt.includes('Item 0') && tt.includes('Item 4'), 'touch swipe scrolls the list');
    await tp.close();
  }

  // 3. file dialogs
  page = await open('dialogs.html', { w: 520, h: 160 });
  const dl = '/tmp/dl_test'; fs.rmSync(dl, { recursive: true, force: true }); fs.mkdirSync(dl);
  const cdp = await page.createCDPSession(); await cdp.send('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: dl });
  fs.writeFileSync('/tmp/pick.txt', 'hello from disk');
  const [chooser] = await Promise.all([page.waitForFileChooser({ timeout: 5000 }), page.mouse.click(60, 28)]);
  await chooser.accept(['/tmp/pick.txt']); await wait(800);
  t = await texts(page); check(t.some(s => s.includes('opened pick.txt') && s.includes('hello from disk')), 'open dialog reads the chosen file', t.join('|').slice(0, 80));
  await page.mouse.click(190, 28); await wait(1200);
  const files = fs.readdirSync(dl);
  check(files.length === 1 && files[0] === 'hello.txt' && fs.readFileSync(path.join(dl, files[0]), 'utf8') === 'saved from nimui in the browser', 'save dialog downloads hello.txt with the right content', files.join(','));
  await page.close();

  // 4. canvas + HiDPI
  page = await open('canvas.html', { w: 300, h: 220, dsf: 2 });
  const cv = await page.evaluate(() => { const c = document.querySelector('canvas'); return { w: c.width, cssW: c.style.width }; });
  check(cv.w === 480 && cv.cssW === '240px', 'canvas backing store follows devicePixelRatio', JSON.stringify(cv));
  const painted = await page.evaluate(() => { const c = document.querySelector('canvas'); const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let n = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 0) n++; return n; });
  check(painted > 1000, 'canvas has drawn pixels', String(painted));
  const enc = (await texts(page)).find(x => x.startsWith('png bytes'));
  check(!!enc && /png bytes: \d{3,}/.test(enc.replace(/\n/g, ' ')) && enc.replace(/\n/g, ' ').includes('sig: 137,80,78,71'), 'imageToBytes re-encodes an image as PNG', enc);
  await page.close();

  // 5. web font: provision any system TTF as assets/fonts/webserif.ttf
  const sysFonts = ['/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf', '/usr/share/fonts/dejavu/DejaVuSerif.ttf', '/Library/Fonts/Georgia.ttf'];
  const sysFont = sysFonts.find(f => fs.existsSync(f));
  if (sysFont) { fs.mkdirSync(path.join(web, 'assets/fonts'), { recursive: true }); fs.copyFileSync(sysFont, path.join(web, 'assets/fonts/webserif.ttf')); }
  if (fs.existsSync(path.join(web, 'assets/fonts/webserif.ttf'))) {
    page = await open('index.html', { xml: fs.readFileSync(path.join(__dirname, 'demo_font.xml'), 'utf8'), w: 500, h: 160 });
    const ff = await page.evaluate(() => ({ loaded: Array.from(document.fonts).some(f => f.family.includes('webserif') && f.status === 'loaded'),
      used: Array.from(document.querySelectorAll('#nimui-root div')).some(d => d.style.font.includes('webserif')) }));
    check(ff.loaded && ff.used, 'custom font file is loaded through FontFace and used', JSON.stringify(ff));
    await page.close();
  } else console.log('SKIP  web font test (no web/assets/fonts/webserif.ttf)');

  // 6. performance / virtualisation: 4000 data rows must keep the DOM small and syncs fast
  {
    let items = '', rows = '';
    for (let i = 0; i < 2000; i++) { items += `<item text="Row ${i}"/>`; rows += `<item name="Name ${i}" age="${i % 90}"/>`; }
    const big = `<hbox padding="8" style="spacing:10px;"><listview width="220" height="300"><data>${items}</data></listview>` +
      `<tableview width="300" height="300"><header><column id="name" text="Name" width="170"/><column id="age" text="Age" width="80"/></header><data>${rows}</data></tableview></hbox>`;
    page = await open('index.html', { xml: big, w: 600, h: 340 });
    await page.waitForFunction(() => window.__nimuiStats && window.__nimuiStats.syncs > 1, { timeout: 60000 });
    await page.mouse.move(100, 100);
    for (let i = 0; i < 20; i++) { await page.mouse.wheel({ deltaY: 100 }); await wait(40); }
    const st = await page.evaluate(() => ({ s: window.__nimuiStats, els: document.querySelectorAll('#nimui-root *').length }));
    check(st.els < 600, 'virtual lists keep the DOM small with 4000 rows', st.els + ' elements');
    check(st.s.maxMs < 60 && st.s.totalMs / st.s.syncs < 15, 'DOM sync is fast', 'max ' + st.s.maxMs.toFixed(1) + 'ms avg ' + (st.s.totalMs / st.s.syncs).toFixed(1) + 'ms');
    await page.close();
  }

  // 7. filters map to CSS
  page = await open('index.html', { xml: fs.readFileSync(path.join(__dirname, 'demo_filters.xml'), 'utf8'), w: 420, h: 190 });
  const css = await page.evaluate(() => Array.from(document.querySelectorAll('#nimui-root div')).map(d => d.style.cssText).join('\n'));
  for (const [needle, name] of [['grayscale(', 'grayscale'], ['blur(', 'blur'], ['hue-rotate(', 'hue-rotate'], ['invert(', 'invert'], ['box-shadow', 'box/drop shadow'], ['outline', 'outline']])
    check(css.includes(needle), 'filter maps to CSS: ' + name);
  await page.close();

  check(errors.length === 0, 'no uncaught page errors', errors.join(' || '));
  await browser.close();
  console.log('failures: ' + failures);
  process.exit(failures ? 1 : 0);
})().catch(e => { console.log('ERR', e.message.slice(0, 500)); process.exit(1); });
