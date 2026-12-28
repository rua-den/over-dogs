'use strict';
/* Genuine Godot only. Isolated non-shipping QA browser origin: sole preloading step puts an old native SaveStore
   envelope in Godot IDBFS before startup. Never writes through game JS/WASM or simulates combat outcomes. */
const fs=require('fs'),http=require('http'),crypto=require('crypto'),path=require('path');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const snapDir=process.argv[2], dist=process.argv[3], seedfile=process.argv[4], expectedPck=process.argv[5], geomfile=process.argv[6];
const geometry=JSON.parse(fs.readFileSync(geomfile,'utf8'));const mode=process.argv[7];if(!['normal','loss-recover'].includes(mode))throw Error('mode');
if(!snapDir.startsWith('/tmp/overdogs-c16-qa-web/'))throw Error('isolated output required');
fs.mkdirSync(snapDir,{recursive:true});const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const seed=fs.readFileSync(seedfile);if(mode==='normal'&&sha(seed)!=='d3a4ad854301115bade3119c772768c663d0bff5fdcf47b282ffd795efc2d5cb')throw Error('unexpected exact genuine old unread M90 seed');if(mode==='loss-recover'&&sha(seed)!=='65627f970ed8bc4539dfa603df9baf879fc20edb3c4759f6ff7724f8d1fb9957')throw Error('unexpected actual legally prepared old no-gear v5 seed');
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
 yes({version:env.version,revision:env.revision,battles:s.battles,claimed:p.claimed,team:p.team,dogs:p.dogs,formation:s.formation,speed:s.speed,rice:p.rice,stone:p.stone,shards:p.shards,seen:p.seen,bag:p.bag,days:p.days,day:p.day,meal:p.meal,slots:p.slots});};};}));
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
const wait=ms=>page.waitForTimeout(ms),tap=async(x,y)=>{await page.touchscreen.tap(x,y);await wait(700)};
const waitSaved=async(test,label)=>{for(let i=0;i<300;i++){try{const p=await readSave(page);if(test(p))return p}catch(e){}await wait(300)}await ss(label+'-timeout');throw Error('actual SaveStore receipt not observed '+label)};
const point=(name,allowTop=false)=>{const g=geometry[name];chk(g&&Array.isArray(g.physical)&&g.physical.length===4,'missing exact actual native UI rect '+name);const [x,y,w,h]=g.physical;const a=Math.round(x+w/2),b=Math.round(y+h/2);chk(a>=0&&a<320&&b>=0&&b<568&&w>=10&&h>=10,'actual native physical UI rect offscreen '+name);if(!allowTop)chk(b>18,'unexpected top-only native control '+name);return [a,b]};
const tapGeo=async(name,frame=null)=>{const [x,y]=point(name,true);await tap(x,y);result.taps??=[];result.taps.push({name,x,y});if(frame)await ss(frame)};
const eq=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
const sameOwner=(a,b)=>eq(a.team,b.team)&&eq(a.dogs,b.dogs)&&eq(a.shards,b.shards)&&eq(a.bag,b.bag)&&eq(a.slots,b.slots);
const before=await readSave(page);result.before=before;
chk(before.claimed===90&&before.version===5&&before.team.join(',')==='vang,muc,milo,bap,lap'&&Object.keys(before.dogs).length===11,'actual old earned M90 test-only profile did not load');
if(mode==='normal'){
 chk(!before.seen.includes('epilogue:bua-com-chung'),'actual unread M90 must be old story');
 await tapGeo('M90-cold-ack','M90-ack-yard');
 const a=await waitSaved(s=>s.claimed===90&&s.seen.includes('epilogue:bua-com-chung'),'M90-ack');
 chk(a.battles===before.battles&&a.rice===before.rice&&a.stone===before.stone&&sameOwner(a,before),'actual M90 ack no double grant or auto battle');
 result.oldAck=a;
}else{
 chk(before.seen.includes('epilogue:bua-com-chung')&&before.team.every(id=>Object.keys(before.dogs[id].gear).length===0),'real legal no-gear source from native Player.equip API did not load');
 result.oldAck=before;
}
await tapGeo('M90-yard-replay90-button','M90-old-replay-setup');
const oldPreview=await readSave(page);chk(oldPreview.claimed===90&&oldPreview.battles===before.battles,'old Yard replay90 opened preview only');
await tapGeo('M90-back-from-preview','M90-back-map');
if(geometry['M90-map-back-to-yard'])await tapGeo('M90-map-back-to-yard','M90-back-yard');
async function enterOptional(prefix){
 await tapGeo(prefix+'-yard-map',prefix+'-map90');
 await tapGeo(prefix+'-C16-activate',prefix+'-map91-selected');
 await tapGeo(prefix+'-M91-marker',prefix+'-map91-confirmed');
 await tapGeo(prefix+'-fight',prefix+'-setup');
}
const LEFT=[24,20,27,22,15],RIGHT=[24,20,27,22,19];
result.physicalDrags=[];result.attempts=[];
async function arrange(label,target){
 const base=geometry[label+'-initial'];chk(base&&base.width===320&&base.height===568&&base.centers.length===15,'exact native physical setup geometry required '+label);
 let cur=base.formation.slice(),currentGeo=base;const old=await readSave(page);
 chk(eq(old.formation,cur),'actual saved prior formation differs from native physical geometry '+label);
 let count=0;
 for(let i=0;i<target.length;i++){
  if(cur[i]===target[i])continue;
  const from=cur[i],other=cur.indexOf(target[i]);
  const positions=new Map(currentGeo.centers.map(r=>[r[0],[r[3],r[4]]]));
  const [x0,y0]=positions.get(from),[x1,y1]=positions.get(target[i]);
  chk([x0,y0,x1,y1].every(Number.isFinite)&&x0>0&&x0<320&&x1>0&&x1<320&&y0>0&&y0<568&&y1>0&&y1<568,'exact native physical board centers');
  await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:x0,y:y0,id:1,radiusX:2,radiusY:2}]});await wait(70);
  for(let q=1;q<=6;q++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:Math.round(x0+(x1-x0)*q/6),y:Math.round(y0+(y1-y0)*q/6),id:1,radiusX:2,radiusY:2}]});await wait(55)}
  await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await wait(420);
  cur[i]=target[i];if(other>=0)cur[other]=from;
  count++;result.physicalDrags.push({attempt:label,from,to:target[i],fromXY:[x0,y0],toXY:[x1,y1],planned:cur.slice()});
  await ss(label+'-drag-'+i);
  currentGeo=geometry[label+'-moved-'+i]||currentGeo;
 }
 chk(eq(cur,target),'actual pointer drag geometry plan '+label);
 const afterPreview=await readSave(page);chk(eq(afterPreview.formation,old.formation)&&afterPreview.claimed===old.claimed&&afterPreview.battles===old.battles,'preview must not persist formation or battle before Start');
 await ss(label+'-arranged');return count;
}
async function resultHome(label){
 const g=geometry[label+'-result-home'];let row=0;
 for(let i=0;i<30&&!row;i++){row=mintRow(PNG.sync.read(await page.screenshot()));if(!row)await wait(350)}
 if(row){result.resultHome??=[];result.resultHome.push({label,method:'observed mint CTA',row});await ss(label+'-result');await tap(86,row);await ss(label+'-yard');return}
 if(g&&g.physical[1]>120){
  await ss(label+'-result');await tapGeo(label+'-result-home',label+'-yard');
  result.resultHome??=[];result.resultHome.push({label,method:'actual native physical CTA'});
  return;
 }
 await ss(label+'-result-undetected');throw Error('real actual result Home CTA not observed '+label);
}
async function fight(label,kind,target,needOne=false){
 const old=await readSave(page);const count=await arrange(label,target);
 if(needOne)chk(count===1,'same formation one physical relocation retry/replay required');
 await tapGeo(label+'-start',label+'-live');
 if(geometry[label+'-4x'])await tapGeo(label+'-4x',label+'-speed4');
 const a=await waitSaved(s=>s.battles===old.battles+1,label+'-battle');
 chk(eq(a.formation,target)&&sameOwner(a,old),'actual native receipt formation/owner mismatch '+label);
 const delta=a.rice-old.rice,stone=a.stone-old.stone;
 if(kind==='loss')chk(a.claimed===90&&delta===0&&stone===0&&!a.seen.includes('epilogue:loi-xom-mo-lai'),'actual legal low-gear natural loss no reward '+label);
 if(kind==='first')chk(a.claimed===91&&delta===1920&&stone===10&&!a.seen.includes('epilogue:loi-xom-mo-lai'),'actual natural first M91 exact grant and pending story '+label);
 if(kind==='replay')chk(a.claimed===91&&delta===576&&stone===3&&a.seen.includes('epilogue:loi-xom-mo-lai')&&Number(a.days.find(x=>x.day===a.day)?.replays)===Number(old.days.find(x=>x.day===old.day)?.replays)+1,'actual genuine new replay exact quota/receipt');
 result.attempts.push({label,kind,before:old,after:a,physicalDrags:count,receipt:{rice:delta,stone}});
 await resultHome(label);return a;
}
await enterOptional('optional-entry');
let a;
if(mode==='loss-recover'){
 await fight('M91-loss-0','loss',LEFT);
 await enterOptional('loss-retry-entry');
 a=await fight('M91-first-1','first',RIGHT,true);
}else{
 a=await fight('M91-first-0','first',LEFT);
}
await tapGeo('M91-first-receipt','M91-first-receipt');
await tapGeo('M91-ending-back-to-map','M91-ending-map91');
let acked=await waitSaved(s=>s.claimed===91&&s.seen.includes('epilogue:loi-xom-mo-lai'),'M91-ending-ack');
chk(acked.rice===a.rice&&acked.stone===a.stone&&acked.battles===a.battles&&sameOwner(acked,a),'actual ending acknowledgement no duplicate grant');
result.endingAck=acked;
await tapGeo('M91-M90-tab-preserved','M91-old-M90-tab');
await tapGeo('M91-M90-marker-preserved','M91-old-M90-selected');
await tapGeo('M91-map-back-yard','M91-yard-after-ending');
if(mode==='normal'){
 await tapGeo('M91-replay-launch-0','M91-replay-setup');
 a=await fight('M91-replay-1','replay',RIGHT,true);
}else a=acked;
const preCold=await readSave(page);result.preCold=preCold;
await page.reload({waitUntil:'load'});
await page.waitForFunction(()=>{let c=document.querySelector('canvas');return c&&c.offsetWidth>0&&(!document.querySelector('#status')||getComputedStyle(document.querySelector('#status')).display==='none'||getComputedStyle(document.querySelector('#status')).visibility==='hidden')},{},{timeout:60000});
await wait(1800);await ss('M91-cold-reload');
result.save=await readSave(page);
chk(eq({...result.save,revision:undefined},{...preCold,revision:undefined})&&result.save.revision>=preCold.revision&&result.save.claimed===91&&result.save.seen.includes('epilogue:loi-xom-mo-lai')&&sameOwner(result.save,a),'actual M91 cold native receipt and ending stable');
await Promise.all(jobs);
for(const x of result.pck){if(x.method!=='GET'||x.initiator!=='script'||x.type!=='Fetch'||x.status!==200||Number(x.contentLength)!==pck.length||x.bytes!==pck.length||x.bodySHA!==expectedPck||x.bodySize!==pck.length||x.redirect||x.worker||x.cache||x.failure||!x.finished)throw Error('strict actual per-navigation direct PCK body transfer failed');}
if(transfer.length!==2||result.pck.length!==2||transfer.some(t=>!t.finished||t.size!==pck.length||t.sha!==expectedPck))throw Error('unexpected genuine navigation/transfer count');
const coldFrame=result.frames.find(f=>f.name==='M91-cold-reload');if(result.pck[1].finished>coldFrame.startMs||transfer[1].finishMs>coldFrame.startMs)throw Error('cold frame preceded exact PCK body');
result.routeStatus='C16_AUTHORED_M91_ACTUAL_WEB_'+mode;result.finish='completed';if(result.browserErrors.length||result.consoleErrors.length||result.failedRequests.length)throw Error('strict page errors');
}catch(e){result.error=String(e.stack||e);process.exitCode=1}finally{result.serverPCK=transfer;fs.writeFileSync(path.join(snapDir,'result.json'),JSON.stringify(result,null,2));if(browser)await browser.close();server.close();console.log(JSON.stringify(result));}})();
