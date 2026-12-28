'use strict';
/* Genuine Godot only. Isolated non-shipping QA browser origin: sole preloading step puts an old native SaveStore
   envelope in Godot IDBFS before startup. Never writes through game JS/WASM or simulates combat outcomes. */
const fs=require('fs'),http=require('http'),crypto=require('crypto'),path=require('path');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const snapDir=process.argv[2], dist=process.argv[3], seedfile=process.argv[4], expectedPck=process.argv[5], geomfile=process.argv[6];
const geometry=JSON.parse(fs.readFileSync(geomfile,'utf8'));
if(!snapDir.startsWith('/tmp/overdogs-p027-qa-web/'))throw Error('isolated output required');
fs.mkdirSync(snapDir,{recursive:true});const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const seed=fs.readFileSync(seedfile);if(sha(seed)!=='650318bb47d066f5054ced9585c96139d1e7a61c6a1481973aecfed13802be9b')throw Error('unexpected genuine old native M68 seed');
const sch=JSON.parse(seed);const pck=fs.readFileSync(path.join(dist,'index.pck'));if(sha(pck)!==expectedPck)throw Error('unexpected game pck');
const mime={'.html':'text/html','.js':'application/javascript','.bin':'application/octet-stream','.pck':'application/octet-stream','.png':'image/png'};
const transfer=[];const server=http.createServer((req,res)=>{const p=req.url.split('?')[0];if(p==='/qa-seed'){res.writeHead(200,{'content-type':'text/html'});res.end('<!doctype html><title>Isolated QA seed</title>');return;}
if(!/^\/[a-zA-Z0-9_.-]+$/.test(p)){res.writeHead(404);res.end();return;}let fp=path.join(dist,p.slice(1));if(!fs.existsSync(fp)){res.writeHead(404);res.end();return;}
const buf=fs.readFileSync(fp);res.writeHead(200,{'content-type':mime[path.extname(fp)]||'application/octet-stream','content-length':buf.length,'cache-control':'no-store'});if(p==='/index.pck'){let t={method:req.method,size:buf.length,sha:sha(buf),finished:false};transfer.push(t);res.on('finish',()=>{t.finished=true;t.finishMs=Date.now()})}res.end(buf)});
const result={productionMutation:false,readOnlyStoreChecks:true,seedSHA:sha(seed),browserErrors:[],failedRequests:[],consoleErrors:[],pck:[],frames:[]};let browser;
const chk=(x,m)=>{if(!x)throw Error(m)};
// Read the already-existing synthetic profile only; never write game state after engine boot.
const readSave=async page=>page.evaluate(()=>new Promise((yes,no)=>{
 const q=indexedDB.open('/userfs',21);q.onerror=()=>no(q.error);
 q.onsuccess=()=>{const db=q.result,tx=db.transaction('FILE_DATA','readonly'),get=tx.objectStore('FILE_DATA').get('/userfs/godot/app_userdata/OverDogs/save/save.json');
 get.onerror=()=>no(get.error);get.onsuccess=()=>{const env=JSON.parse(new TextDecoder().decode(get.result.contents)),s=JSON.parse(env.body),p=s.player;db.close();
 yes({version:env.version,revision:env.revision,battles:s.battles,claimed:p.claimed,team:p.team,dogs:p.dogs,formation:s.formation,speed:s.speed,rice:p.rice,stone:p.stone,shards:p.shards,seen:p.seen,bag:p.bag,slots:p.slots});};};}));
function mintRow(p){const good=(x,y)=>{let i=(y*p.width+x)*4;const [r,g,b]=p.data.subarray(i,i+3);return r>=68&&r<=171&&g>=184&&b>=150&&g-r>44&&Math.abs(g-b)<45};let ys=[];for(let y=252;y<=424;y++){let longest=0,cur=0,mint=0,right=0;for(let x=12;x<=159;x++){if(good(x,y)){cur++;longest=Math.max(longest,cur);mint++}else cur=0;}for(let x=177;x<=290;x++)right+=good(x,y);if(longest>=48&&mint>=65&&right<20)ys.push(y);}if(!ys.length||ys[ys.length-1]-ys[0]<22||ys[ys.length-1]-ys[0]>55)return 0;return Math.round((ys[0]+ys[ys.length-1])/2);}
(async()=>{try {await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port;browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});result.browser=browser.version();const ctx=await browser.newContext({viewport:{width:320,height:568},screen:{width:320,height:568},deviceScaleFactor:1,hasTouch:true,isMobile:true,locale:'vi-VN',reducedMotion:'reduce'});
const page=await ctx.newPage();page.on('pageerror',e=>result.browserErrors.push(String(e)));page.on('console',m=>{if(m.type()==='error'||/SCRIPT ERROR|null function|RuntimeError|memory access out of bounds|was freed or unreferenced while a signal/i.test(m.text()))result.consoleErrors.push(m.text())});page.on('requestfailed',r=>result.failedRequests.push([r.url(),r.failure()]));await page.goto(url+'/qa-seed');result.gpu=await page.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');let e=gl&&gl.getExtension('WEBGL_debug_renderer_info');return {webgl2:!!gl,renderer:e?gl.getParameter(e.UNMASKED_RENDERER_WEBGL):null}});if(!result.gpu.webgl2)throw Error('WebGL2 not available');
await page.evaluate(async val=>await new Promise((yes,no)=>{let r=indexedDB.open('/userfs',21);r.onupgradeneeded=()=>{let s=r.result.createObjectStore('FILE_DATA');s.createIndex('timestamp','timestamp',{unique:false});};r.onerror=()=>no(r.error);r.onsuccess=()=>{let db=r.result;let tx=db.transaction('FILE_DATA','readwrite'),s=tx.objectStore('FILE_DATA');const time=new Date('2026-12-27T00:00:00Z');for(const d of ['/userfs/godot','/userfs/godot/app_userdata','/userfs/godot/app_userdata/OverDogs','/userfs/godot/app_userdata/OverDogs/save'])s.put({timestamp:time,mode:16877},d);s.put({timestamp:time,mode:33188,contents:new Uint8Array(val)},'/userfs/godot/app_userdata/OverDogs/save/save.json');tx.oncomplete=()=>{db.close();yes(true)};tx.onerror=()=>no(tx.error);}}),Array.from(seed));
const cdp=await ctx.newCDPSession(page);await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});const reqs=new Map();const jobs=[];
cdp.on('Network.requestWillBeSent',e=>{if(new URL(e.request.url).pathname!='/index.pck')return;const row={method:e.request.method,url:e.request.url,bytes:0,redirect:!!e.redirectResponse,initiator:e.initiator.type,type:e.type};reqs.set(e.requestId,row);result.pck.push(row)});
cdp.on('Network.responseReceived',e=>{let r=reqs.get(e.requestId);if(r){r.status=e.response.status;r.cache=e.response.fromDiskCache;r.worker=e.response.fromServiceWorker;r.contentLength=Object.entries(e.response.headers).find(([k])=>k.toLowerCase()==='content-length')?.[1]}});
cdp.on('Network.dataReceived',e=>{let r=reqs.get(e.requestId);if(r) r.bytes+=e.dataLength});
cdp.on('Network.loadingFailed',e=>{let r=reqs.get(e.requestId);if(r)r.failure=e.errorText});
cdp.on('Network.loadingFinished',e=>{let r=reqs.get(e.requestId);if(r){r.finished=Date.now();jobs.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');r.bodySize=b.length;r.bodySHA=sha(b)}))}});
await page.goto(url+'/index.html',{waitUntil:'load'});await page.waitForFunction(()=>{let c=document.querySelector('canvas');return c&&c.offsetWidth>0&&(!document.querySelector('#status')||getComputedStyle(document.querySelector('#status')).display==='none'||getComputedStyle(document.querySelector('#status')).visibility==='hidden')},{},{timeout:60000});
await page.waitForTimeout(1800);const ss=async n=>{let f=path.join(snapDir,n+'.png');const now=Date.now();const b=await page.screenshot({path:f});let png=PNG.sync.read(b);chk(png.width===320&&png.height===568,'exact browser framebuffer size');result.frames.push({name:n,width:png.width,height:png.height,sha:sha(b),startMs:now});return f;};
await ss('001-first-game-screen');await Promise.all(jobs);let r=result.pck[0];if(result.pck.length!==1||r.method!=='GET'||r.initiator!=='script'||r.type!=='Fetch'||r.status!==200||r.redirect||r.worker||r.cache||r.failure||r.bodySHA!==expectedPck||r.bytes!==pck.length||r.bodySize!==pck.length||!r.finished||r.finished>result.frames[0].startMs||transfer.length!==1||!transfer[0].finished||transfer[0].finishMs>result.frames[0].startMs)throw Error('strict PCK transfer failure');
const wait=ms=>page.waitForTimeout(ms),tap=async(x,y)=>{await page.touchscreen.tap(x,y);await wait(500)};
const before=await readSave(page);
chk(before.claimed===68&&before.battles===1&&before.formation.join(',')==='22,16,18,25,29'&&before.team.join(',')==='vang,muc,milo,bap,lap'&&Object.keys(before.dogs).length===10,'exact old native M68 seed did not load');
result.before=before;
// Actual Yard Map and M69 coexist stage with old ray and two fog enemies.
await tap(269,480);await ss('M69-map');await tap(179,536);await ss('M69-setup-initial');
const target=[17,16,27,19,18];
chk(geometry.stage===69&&geometry.width===320&&geometry.height===568&&JSON.stringify(geometry.initial)===JSON.stringify(before.formation)&&JSON.stringify(geometry.target)===JSON.stringify(target),'actual native M69 geometry and saved default required');
const scale=Math.min(320/360,568/640),positions=new Map(geometry.centers.map(r=>[r[0],[Math.round(r[1]*scale),Math.round(r[2]*scale)]]));
let cur=geometry.initial.slice();result.physicalDrags=[];
for(let i=0;i<target.length;i++){if(cur[i]===target[i])continue;let from=cur[i],other=cur.indexOf(target[i]);const [x0,y0]=positions.get(from),[x1,y1]=positions.get(target[i]);
 await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:x0,y:y0,id:1,radiusX:2,radiusY:2}]});await wait(70);
 for(let q=1;q<=6;q++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:Math.round(x0+(x1-x0)*q/6),y:Math.round(y0+(y1-y0)*q/6),id:1,radiusX:2,radiusY:2}]});await wait(55)}
 await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await wait(350);
 cur[i]=target[i];if(other>=0)cur[other]=from;
 result.physicalDrags.push({from,to:target[i],fromXY:[x0,y0],toXY:[x1,y1],planned:cur.slice()});await ss('M69-drag-'+i);
}
chk(JSON.stringify(cur)===JSON.stringify(target)&&result.physicalDrags.length===4,'four actual legal touch drags planned');
await ss('M69-setup-arranged');await tap(203,536);await wait(400);await ss('M69-live');await tap(163,535);await ss('M69-speed4');
let after=null;for(let i=0;i<300;i++){const p=await readSave(page);if(p.battles===before.battles+1){after=p;break}await wait(400)}
chk(after&&after.claimed===69&&after.battles===before.battles+1&&JSON.stringify(after.formation)===JSON.stringify(target),'actual M69 first-clear not persisted; no forced result');
chk(JSON.stringify(after.team)===JSON.stringify(before.team)&&JSON.stringify(after.dogs)===JSON.stringify(before.dogs)&&JSON.stringify(after.shards)===JSON.stringify(before.shards)&&JSON.stringify(after.seen)===JSON.stringify(before.seen)&&JSON.stringify(after.bag)===JSON.stringify(before.bag)&&JSON.stringify(after.slots)===JSON.stringify(before.slots)&&after.rice-before.rice===1480&&after.stone-before.stone===10,'actual M69 roster/receipt mismatch');
let row=0;for(let i=0;i<18&&!row;i++){row=mintRow(PNG.sync.read(await page.screenshot()));if(!row)await wait(400)}
if(!row){await ss('M69-result-undetected');throw Error('actual result Home button missing');}
result.after=after;result.homeRow=row;await ss('M69-result');await tap(86,row);await ss('M69-yard');
const beforeReload=await readSave(page);await page.reload({waitUntil:'load'});
await page.waitForFunction(()=>{let c=document.querySelector('canvas');return c&&c.offsetWidth>0&&(!document.querySelector('#status')||getComputedStyle(document.querySelector('#status')).display==='none'||getComputedStyle(document.querySelector('#status')).visibility==='hidden')},{},{timeout:60000});await wait(1800);await ss('M69-cold-reload');
result.save=await readSave(page);chk(JSON.stringify(result.save.team)===JSON.stringify(after.team)&&JSON.stringify(result.save.dogs)===JSON.stringify(after.dogs)&&result.save.claimed===69&&result.save.battles===before.battles+1&&JSON.stringify(result.save.formation)===JSON.stringify(target)&&JSON.stringify(result.save.shards)===JSON.stringify(after.shards)&&JSON.stringify(result.save.seen)===JSON.stringify(after.seen)&&JSON.stringify(result.save.bag)===JSON.stringify(after.bag)&&JSON.stringify(result.save.slots)===JSON.stringify(after.slots)&&result.save.rice===after.rice&&result.save.stone===after.stone,'cold reload corrupted M69 receipt');
await Promise.all(jobs);
for(const x of result.pck){if(x.method!=='GET'||x.initiator!=='script'||x.type!=='Fetch'||x.status!==200||Number(x.contentLength)!==pck.length||x.bytes!==pck.length||x.bodySHA!==expectedPck||x.bodySize!==pck.length||x.redirect||x.worker||x.cache||x.failure||!x.finished)throw Error('per-navigation direct transfer failed');}
if(transfer.length!==2||result.pck.length!==2||transfer.some(t=>!t.finished||t.size!==pck.length||t.sha!==expectedPck))throw Error('unexpected navigation/transfer count');
if(result.pck[1].finished>result.frames.find(f=>f.name==='M69-cold-reload').startMs||transfer[1].finishMs>result.frames.find(f=>f.name==='M69-cold-reload').startMs)throw Error('cold-reload UI preceded PCK');
result.routeStatus='PATCH027_M69_NATURAL_CLEAR_COLD_RELOAD';
result.finish='completed';if(result.browserErrors.length||result.consoleErrors.length||result.failedRequests.length)throw Error('strict page errors');}catch(e){result.error=String(e.stack||e);process.exitCode=1}finally{result.serverPCK=transfer;fs.writeFileSync(path.join(snapDir,'result.json'),JSON.stringify(result,null,2));if(browser)await browser.close();server.close();console.log(JSON.stringify(result));}})();
