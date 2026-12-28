'use strict';
// Exact unmodified official Site export, separate QA origin and synthetic earned M68 save.
// No routes intercepted; no JS/WASM state injection, fake game, or battle-state edit.
const fs=require('fs'),http=require('http'),crypto=require('crypto'),path=require('path');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const [snapDir,dist,seedfile,expectedPck,geomFile,inputKind]=process.argv.slice(2);
const receipt=JSON.parse(fs.readFileSync(geomFile,'utf8')),g=receipt.geom;
const W=receipt.w,H=receipt.h,lang=receipt.lang, touch=inputKind==='touch';
if(!receipt.pass||receipt.errors.length||!['mouse','touch'].includes(inputKind)||!/^[0-9a-f]{64}$/.test(expectedPck))throw Error('missing candidate/native geometry/input');
if(!(snapDir.startsWith('/tmp/od-formation-')||snapDir.startsWith(process.env.RUNNER_TEMP+'/')))throw Error('isolated output required');
fs.mkdirSync(snapDir,{recursive:true});const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const seed=fs.readFileSync(seedfile),pck=fs.readFileSync(path.join(dist,'index.pck'));if(sha(seed)!=='650318bb47d066f5054ced9585c96139d1e7a61c6a1481973aecfed13802be9b'||sha(pck)!==expectedPck)throw Error('fixture or package hash mismatch');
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

(async()=>{try{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url='http://127.0.0.1:'+server.address().port;
 browser=await chromium.launch({executablePath:process.env.OD_CHROME||undefined,headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});result.browser=browser.version();
 const ctx=await browser.newContext({viewport:{width:W,height:H},screen:{width:W,height:H},deviceScaleFactor:1,hasTouch:touch,isMobile:touch,locale:lang==='vi'?'vi-VN':'en-US',reducedMotion:'reduce'});
const page=await ctx.newPage();page.on('pageerror',e=>result.browserErrors.push(String(e)));page.on('console',m=>{if(m.type()==='error'||/SCRIPT ERROR|null function|RuntimeError|memory access out of bounds|was freed or unreferenced while a signal/i.test(m.text()))result.consoleErrors.push(m.text())});page.on('requestfailed',r=>result.failedRequests.push([r.url(),r.failure()]));await page.goto(url+'/qa-seed');result.gpu=await page.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');let e=gl&&gl.getExtension('WEBGL_debug_renderer_info');return {webgl2:!!gl,renderer:e?gl.getParameter(e.UNMASKED_RENDERER_WEBGL):null}});if(!result.gpu.webgl2)throw Error('WebGL2 not available');
await page.evaluate(async val=>await new Promise((yes,no)=>{let r=indexedDB.open('/userfs',21);r.onupgradeneeded=()=>{let s=r.result.createObjectStore('FILE_DATA');s.createIndex('timestamp','timestamp',{unique:false});};r.onerror=()=>no(r.error);r.onsuccess=()=>{let db=r.result;let tx=db.transaction('FILE_DATA','readwrite'),s=tx.objectStore('FILE_DATA');const time=new Date('2026-12-27T00:00:00Z');for(const d of ['/userfs/godot','/userfs/godot/app_userdata','/userfs/godot/app_userdata/OverDogs','/userfs/godot/app_userdata/OverDogs/save'])s.put({timestamp:time,mode:16877},d);s.put({timestamp:time,mode:33188,contents:new Uint8Array(val.bytes)},'/userfs/godot/app_userdata/OverDogs/save/save.json');s.put({timestamp:time,mode:33188,contents:new TextEncoder().encode('[display]\nlanguage="'+val.lang+'"\n')},'/userfs/godot/app_userdata/OverDogs/locale.cfg');tx.oncomplete=()=>{db.close();yes(true)};tx.onerror=()=>no(tx.error);}}),{bytes:Array.from(seed),lang});
const cdp=await ctx.newCDPSession(page);await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});const reqs=new Map();const jobs=[];
cdp.on('Network.requestWillBeSent',e=>{if(new URL(e.request.url).pathname!='/index.pck')return;const row={method:e.request.method,url:e.request.url,bytes:0,redirect:!!e.redirectResponse,initiator:e.initiator.type,type:e.type};reqs.set(e.requestId,row);result.pck.push(row)});
cdp.on('Network.responseReceived',e=>{let r=reqs.get(e.requestId);if(r){r.status=e.response.status;r.cache=e.response.fromDiskCache;r.worker=e.response.fromServiceWorker;r.contentLength=Object.entries(e.response.headers).find(([k])=>k.toLowerCase()==='content-length')?.[1]}});
cdp.on('Network.dataReceived',e=>{let r=reqs.get(e.requestId);if(r) r.bytes+=e.dataLength});
cdp.on('Network.loadingFailed',e=>{let r=reqs.get(e.requestId);if(r)r.failure=e.errorText});
cdp.on('Network.loadingFinished',e=>{let r=reqs.get(e.requestId);if(r){r.finished=Date.now();jobs.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');r.bodySize=b.length;r.bodySHA=sha(b)}))}});

 const equal=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
 const wait=ms=>page.waitForTimeout(ms);
 const snap=async n=>{let b=await page.screenshot({path:path.join(snapDir,n+'.png')});let im=PNG.sync.read(b);chk(im.width===W&&im.height===H,'actual PNG dimensions');let row={name:n,width:W,height:H,sha:sha(b),start:Date.now()};result.frames.push(row);return row};
 const load=async label=>{const old=result.pck.length;await page.goto(url+'/index.html',{waitUntil:'load'});await page.waitForFunction(()=>{const s=document.querySelector('#status');return document.querySelector('canvas')&&(!s||getComputedStyle(s).display==='none'||getComputedStyle(s).visibility==='hidden')},{},{timeout:90000});
  for(let i=0;i<200;i++){await Promise.all(jobs);if(result.pck.length===old+1&&result.pck.at(-1).bodySHA&&transfer.at(-1)?.finished)break;await wait(100)}
  const r=result.pck.at(-1),t=transfer.at(-1);chk(result.pck.length===old+1&&r?.method==='GET'&&r.initiator==='script'&&r.type==='Fetch'&&r.status===200&&!r.redirect&&!r.worker&&!r.cache&&!r.failure&&r.bodySHA===expectedPck&&r.bytes===pck.length&&r.bodySize===pck.length&&t?.finished&&t.sha===expectedPck,'strict full engine-initiated PCK transfer before input: '+JSON.stringify(r));
  await wait(1200);await snap(label)};
 function point(k){let [x,y,w,h]=g[k]||[];if(k.startsWith('bench-')&&k!=='bench-viewport'){let [a,b,c,d]=g['bench-viewport'];let xx=Math.max(x,a), yy=Math.max(y,b), rr=Math.min(x+w,a+c), bb=Math.min(y+h,b+d);x=xx;y=yy;w=rr-xx;h=bb-yy}chk(w>=24&&h>=20,k+' not visibly tappable in viewport: '+[x,y,w,h]);x=Math.round(x+w/2);y=Math.round(y+h/2);chk(x>0&&x<W&&y>0&&y<H,'control outside framebuffer: '+k);return [x,y]}
 const click=async(k)=>{let [x,y]=point(k);if(touch)await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);await wait(460);(result.inputs??=[]).push({kind:touch?'touchTap':'mouseClick',k,x,y})};
 const drag=async(a,b)=>{const [x,y]=a,[x2,y2]=b;chk([x,x2].every(n=>n>0&&n<W)&&[y,y2].every(n=>n>0&&n<H),'drag centers inside viewport');if(touch){await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x,y,id:1,radiusX:2,radiusY:2}]});await wait(150);for(let i=1;i<=9;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:Math.round(x+(x2-x)*i/9),y:Math.round(y+(y2-y)*i/9),id:1,radiusX:2,radiusY:2}]});await wait(52)}await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})}else{await page.mouse.move(x,y);await page.mouse.down();await page.mouse.move(x2,y2,{steps:10});await page.mouse.up()}await wait(650);(result.inputs??=[]).push({kind:touch?'physical-CDP-touchDrag':'mouseDrag',from:a,to:b})};
 const saved=async(pred,label)=>{for(let i=0;i<65;i++){let s=await readSave(page);if(pred(s))return s;await wait(180)}await snap(label+'-failure');throw Error(label+': expected real SaveStore state never appeared '+JSON.stringify(await readSave(page)))};
 await load('01-yard');const before=await readSave(page);result.before=before;
 const orig=before.formation, origteam=before.team, edited=g.expected_cells, team=g.expected_team, empty=g.firstEmpty;
 chk(before.claimed===68&&before.version===5&&equal(orig,g.initial_formation)&&equal(origteam,g.initial_team),'actual legacy save state');
 await click('yard-team');await snap('02-team-first-fold');
 await click('cell-'+orig[0]);await click('cell-'+empty);await click('cancel-back');await snap('03-cancel-yard');
 const canceled=await readSave(page);chk(equal(canceled,before),'Back after tap/tap persists nothing');
 await click('yard-team');
 await drag(point('cell-'+orig[0]),point('cell-'+empty));await snap('04-actual-drag');await click('save-commit');
 let single=orig.slice();single[0]=empty;const dragged=await saved(s=>equal(s.formation,single)&&equal(s.team,origteam),'drag-save');chk(dragged.revision===before.revision+1&&dragged.battles===before.battles,'one write for real drag');
 // Repeat identical change by two taps after restoring through actual controls; do not change fixture in the browser.
 await click('yard-team');await click('cell-'+empty);await click('cell-'+orig[0]);await click('save-commit');await saved(s=>equal(s.formation,orig),'restore');
 await click('yard-team');await click('cell-'+orig[0]);await click('cell-'+empty);await click('save-commit');await saved(s=>equal(s.formation,single),'tap-versus-drag');
 await click('yard-team');await click('cell-'+empty);await click('cell-'+orig[1]);await snap('05-swap');await click('bench-'+team[2]);await click('cell-'+orig[2]);await snap('06-direct-replacement');await click('save-commit');
 const after=await saved(s=>equal(s.formation,edited)&&equal(s.team,team),'combined-save');
 for(const k of ['claimed','dogs','battles','rice','stone','shards','bag','slots','meal','seen','speed'])chk(equal(after[k],before[k]),'unchanged ownership/progression '+k);
 result.after=after;
 await load('07-real-cold-boot');const cold=await readSave(page);chk(equal(cold,after),'cold reload retained edited team/cells');
 await click('yard-map');await snap('08-next-map');await click('map-fight');await snap('09-actual-M69-setup');
 // Actual move from predicted start cell re-enters Team at that location, save and read back dog-index change.
 const free=Array.from({length:15},(_,i)=>i+15).find(n=>!edited.includes(n));const a=g['setup-point-'+edited[0]],b=g['setup-point-'+free];
 await drag(a.map(Math.round),b.map(Math.round));await click('stage-team');await snap('10-pending-stage-team');
 await click('stage-cancel');await snap('11-M69-cancel');await click('stage-team2');await click('stage-save');
 let advanced=edited.slice();advanced[0]=free;result.final=await saved(s=>equal(s.formation,advanced)&&equal(s.team,team),'pre-launch position survives actual Team/Cancel');
 chk(result.final.battles===before.battles&&result.final.claimed===before.claimed,'no automatic battle or reward');
 await snap('12-final-setup');chk(!result.browserErrors.length&&!result.failedRequests.length&&!result.consoleErrors.length,'real browser errors');
 result.ok=true;console.log(JSON.stringify({ok:true,shots:result.frames.length,input:inputKind,w:W,h:H,after:after.team,cells:after.formation,pck:expectedPck}));
 }catch(e){result.error=String(e.stack||e);console.error(result.error);process.exitCode=1}finally{fs.writeFileSync(path.join(snapDir,'proof.json'),JSON.stringify(result,null,2));if(browser)await browser.close();server.close()}})();
