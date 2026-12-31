// 사용법: node export.mjs clash|tuna|run → out/<이름>.glb, .json  (크롬 위치가 다르면 CHROME 환경 변수)
import p from 'puppeteer-core'; import http from 'http'; import fs from 'fs'; import path from 'path';
const names = process.argv.slice(2), root = process.cwd(); fs.mkdirSync('out', { recursive: true });
const sv = http.createServer((q, s) => fs.readFile(path.join(root, decodeURIComponent(q.url.split('?')[0])), (e, d) => { if (e) { s.writeHead(404); return s.end(); } s.writeHead(200, { 'content-type': q.url.includes('.html') ? 'text/html' : 'text/javascript' }); s.end(d); })).listen(0, '127.0.0.1');
await new Promise(r => sv.on('listening', r));
const b = await p.launch({ executablePath: process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe', headless: true, args: ['--no-sandbox'] });
const g = await b.newPage(); g.on('pageerror', e => console.log('ERR', e.message)); g.on('console', m => console.log('>', m.text().slice(0, 300)));
await g.goto(`http://127.0.0.1:${sv.address().port}/action.html`); await g.waitForFunction('window.ready', { timeout: 30000 });
for (const n of names) { const o = await g.evaluate(n => window.build(n), n); fs.writeFileSync(`out/${n}.glb`, Buffer.from(o.glb, 'base64')); fs.writeFileSync(`out/${n}.json`, JSON.stringify(o.info)); console.log(n, o.glb.length >> 10, 'KB'); }
await b.close(); sv.close();
