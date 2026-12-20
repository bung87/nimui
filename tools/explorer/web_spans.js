// usage: node tools/explorer/web_spans.js <web dir> [dark]
// the explorer's code tab must show syntax-highlighted text (styled spans) that scrolls with the textarea
const chromium = require('@sparticuz/chromium').default; const puppeteer = require('puppeteer-core'); const http=require('http'),fs=require('fs'),path=require('path');
const dir=process.argv[2], mode=process.argv[3]||'';
const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p,(e,d)=>{ if(e){r.writeHead(404);r.end();}else{r.writeHead(200,{'content-type':p.endsWith('.js')?'text/javascript':p.endsWith('.html')?'text/html':p.endsWith('.ttf')?'font/ttf':'application/octet-stream'});r.end(d);}});});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
(async()=>{await new Promise(r=>srv.listen(0,r));const b=await puppeteer.launch({args:chromium.args,executablePath:await chromium.executablePath(),headless:'shell'});const p=await b.newPage();await p.setViewport({width:1280,height:800});const errs=[];p.on('pageerror',e=>errs.push(String(e)));
await p.goto('http://localhost:'+srv.address().port+'/');await p.waitForFunction(()=>window.explorerViewCount>0);await sleep(900);
if(mode==='dark') await p.evaluate(()=>window.explorerTheme('dark'));
await p.evaluate(()=>window.explorerShow(43));await sleep(1000);
await p.mouse.click(487,35);await sleep(900);
const info=await p.evaluate(()=>{const t=[...document.querySelectorAll('textarea')].sort((a,b)=>b.clientHeight-a.clientHeight)[0];const d=t.previousElementSibling;return {cls:t.className,hasHl:!!d&&d.tagName==='DIV',spans:d?d.querySelectorAll('span').length:0,tScroll:t.scrollTop,color:getComputedStyle(t).color,fill:getComputedStyle(t).webkitTextFillColor}});
console.log(JSON.stringify(info)); let bad=0; const chk=(n,ok)=>{console.log((ok?'PASS  ':'FAIL  ')+n); if(!ok) bad++;}; chk('highlight layer behind the code textarea', info.hasHl && info.cls.includes('nimui-hl')); chk('many coloured runs', info.spans>200); chk('textarea text is transparent', info.fill.includes('0, 0, 0, 0'));
await p.mouse.move(700,300);for(let i=0;i<6;i++){await p.mouse.wheel({deltaY:100});await sleep(80)}await sleep(400);
const sc=await p.evaluate(()=>{const t=[...document.querySelectorAll('textarea')].sort((a,b)=>b.clientHeight-a.clientHeight)[0];return [t.scrollTop,t.previousElementSibling.scrollTop]});
console.log('scrollTop textarea/hl',JSON.stringify(sc)); chk('textarea scrolled', sc[0]>0); chk('layer scroll follows the textarea', sc[0]===sc[1]);
await p.screenshot({path:'/tmp/hl_web'+(mode||'')+'.png',clip:{x:326,y:54,width:760,height:260}});
chk('no page errors', errs.length===0); console.log('failures:',bad); await b.close();srv.close(); process.exit(bad?1:0);})();
