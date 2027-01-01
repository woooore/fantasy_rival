import p from 'puppeteer-core';import http from 'http';import fs from 'fs';import path from 'path';
const [,,l='icon',n='60',z='1']=process.argv,root=process.cwd();
const sv=http.createServer((q,s)=>{const f=path.join(root,decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,d)=>{if(e){s.writeHead(404);return s.end()}s.writeHead(200,{'content-type':f.endsWith('.html')?'text/html':'text/javascript'});s.end(d)})}).listen(0,'127.0.0.1');await new Promise(r=>sv.on('listening',r));
const b=await p.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true,protocolTimeout:900000,args:['--use-angle=d3d11','--enable-gpu','--ignore-gpu-blocklist','--force_high_performance_gpu']});
const g=await b.newPage();g.on('console',m=>{if(!/^\[/.test(m.text()))console.log('>',m.text().slice(0,300))});g.on('pageerror',e=>console.log('ERR',e.message));
await g.goto(`http://127.0.0.1:${sv.address().port}/index.html?l=${l}&z=${z}`);await g.waitForFunction('window.ready',{timeout:30000});
const o=await g.evaluate(n=>window.go(n),+n);for(const k of['beauty','mask','front'])if(o[k])fs.writeFileSync(`${l}_${k}.png`,Buffer.from(o[k].split(',')[1],'base64'));fs.writeFileSync(`${l}_pts.json`,JSON.stringify(o.pts));console.log('ms',o.ms|0);await b.close();sv.close();process.exit(0);
