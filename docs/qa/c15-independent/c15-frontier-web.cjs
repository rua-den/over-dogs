'use strict';
/* Real official Godot Web package only. Single old native fixture is hydrated before
 * the engine boots. Afterwards native save readback + physical touchscreen only;
 * no invoking game methods, no state injection, no JS combat or fabricated images. */
const fs=require('node:fs'),http=require('node:http'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const [out,dist,seedPath,expected,geomPath,mode]=process.argv.slice(2);
if(!out?.startsWith('/tmp/overdogs-c15-qa-web/')||!['full-unread','retry-read'].includes(mode))throw Error('isolated QA path/mode');
fs.mkdirSync(out,{recursive:true});
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const seed=fs.readFileSync(seedPath);
const seeds={'full-unread':'1d94dab240209ab1a690cb61f8e6741df42903aa17593ccdb28e5236023bcd4a','retry-read':'127b638324ee0ddf014bb50487489606f51f6cad6f7a46740d6707bb7a33b5f1'};
if(sha(seed)!==seeds[mode])throw Error('exact authorized test-only prior M86 save required');
const geom=JSON.parse(fs.readFileSync(geomPath,'utf8'));
const pck=fs.readFileSync(path.join(dist,'index.pck'));if(sha(pck)!==expected)throw Error('exact official PCK required');
const MIME={'.html':'text/html','.js':'application/javascript','.bin':'application/octet-stream','.pck':'application/octet-stream','.png':'image/png'};
const transfers=[];const server=http.createServer((req,res)=>{
 const p=req.url.split('?')[0];
 if(p==='/qa-seed'){res.writeHead(200,{'content-type':'text/html'});res.end('<!doctype html><title>Disposable C15 QA seed</title>');return;}
 if(!/^\/[a-zA-Z0-9_.-]+$/.test(p)){res.writeHead(404);res.end();return;}
 const fp=path.join(dist,p.slice(1));if(!fs.existsSync(fp)){res.writeHead(404);res.end();return;}
 const data=fs.readFileSync(fp);res.writeHead(200,{'content-type':MIME[path.extname(fp)]||'application/octet-stream','content-length':data.length,'cache-control':'no-store'});
 if(p==='/index.pck'){let t={method:req.method,size:data.length,sha:sha(data),finished:false};transfers.push(t);res.on('finish',()=>{t.finished=true;t.finishMs=Date.now()})}
 res.end(data);
});
const report={mode,productionMutation:false,readOnlyGameplayStorage:true,seedSHA:sha(seed),pckExpected:expected,pck:[],frames:[],routes:[],browserErrors:[],consoleErrors:[],failedRequests:[]};
const chk=(v,m)=>{if(!v)throw Error(m)};
const readSave=page=>page.evaluate(()=>new Promise((yes,no)=>{
 const q=indexedDB.open('/userfs',21);q.onerror=()=>no(q.error);
 q.onsuccess=()=>{const db=q.result,tx=db.transaction('FILE_DATA','readonly'),get=tx.objectStore('FILE_DATA').get('/userfs/godot/app_userdata/OverDogs/save/save.json');
 get.onerror=()=>no(get.error);get.onsuccess=()=>{const e=JSON.parse(new TextDecoder().decode(get.result.contents)),s=JSON.parse(e.body),p=s.player;db.close();
 yes({version:e.version,revision:e.revision,battles:s.battles,claimed:p.claimed,team:p.team,dogs:p.dogs,formation:s.formation,speed:s.speed,rice:p.rice,stone:p.stone,shards:p.shards,seen:p.seen,focus:p.focus,starter:p.starter,days:p.days});};};}));
function mintRow(p){
 const ok=(x,y)=>{let i=(y*p.width+x)*4;const [r,g,b]=p.data.subarray(i,i+3);return r>=68&&r<=171&&g>=184&&b>=150&&g-r>44&&Math.abs(g-b)<45};
 let ys=[];for(let y=252;y<=424;y++){let max=0,n=0,mint=0,right=0;
 for(let x=12;x<=159;x++){if(ok(x,y)){n++;max=Math.max(max,n);mint++}else n=0;}for(let x=177;x<=290;x++)right+=ok(x,y);
 if(max>=48&&mint>=65&&right<20)ys.push(y);}
 if(!ys.length||ys.at(-1)-ys[0]<22||ys.at(-1)-ys[0]>55)return 0;
 return Math.round((ys[0]+ys.at(-1))/2);
}
let browser;
(async()=>{try{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const base='http://127.0.0.1:'+server.address().port;
 browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});report.browser=browser.version();
 const ctx=await browser.newContext({viewport:{width:320,height:568},screen:{width:320,height:568},deviceScaleFactor:1,hasTouch:true,isMobile:true,locale:'vi-VN',reducedMotion:'reduce'});
 const page=await ctx.newPage();page.on('pageerror',e=>report.browserErrors.push(String(e)));
 page.on('console',m=>{if(m.type()==='error'||/SCRIPT ERROR|null function|RuntimeError|memory access out of bounds|was freed or unreferenced while a signal/i.test(m.text()))report.consoleErrors.push(m.text())});
 page.on('requestfailed',r=>report.failedRequests.push([r.url(),r.failure()]));
 await page.goto(base+'/qa-seed');report.gpu=await page.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');let e=gl&&gl.getExtension('WEBGL_debug_renderer_info');return {webgl2:!!gl,renderer:e?gl.getParameter(e.UNMASKED_RENDERER_WEBGL):null}});
 chk(report.gpu.webgl2,'genuine WebGL2 required');
 await page.evaluate(async val=>await new Promise((yes,no)=>{const r=indexedDB.open('/userfs',21);r.onupgradeneeded=()=>{let s=r.result.createObjectStore('FILE_DATA');s.createIndex('timestamp','timestamp',{unique:false})};r.onerror=()=>no(r.error);
 r.onsuccess=()=>{const db=r.result,tx=db.transaction('FILE_DATA','readwrite'),s=tx.objectStore('FILE_DATA'),time=new Date('2026-12-27T00:00:00Z');
 for(const d of ['/userfs/godot','/userfs/godot/app_userdata','/userfs/godot/app_userdata/OverDogs','/userfs/godot/app_userdata/OverDogs/save'])s.put({timestamp:time,mode:16877},d);
 s.put({timestamp:time,mode:33188,contents:new Uint8Array(val)},'/userfs/godot/app_userdata/OverDogs/save/save.json');tx.oncomplete=()=>{db.close();yes(true)};tx.onerror=()=>no(tx.error)}}),Array.from(seed));
 const cdp=await ctx.newCDPSession(page);await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});const byId=new Map(),jobs=[];
 cdp.on('Network.requestWillBeSent',e=>{if(new URL(e.request.url).pathname!='/index.pck')return;const r={method:e.request.method,url:e.request.url,bytes:0,redirect:!!e.redirectResponse,initiator:e.initiator.type,type:e.type};byId.set(e.requestId,r);report.pck.push(r)});
 cdp.on('Network.responseReceived',e=>{let r=byId.get(e.requestId);if(r){r.status=e.response.status;r.cache=e.response.fromDiskCache;r.worker=e.response.fromServiceWorker;r.contentLength=Object.entries(e.response.headers).find(([k])=>k.toLowerCase()==='content-length')?.[1]}});
 cdp.on('Network.dataReceived',e=>{let r=byId.get(e.requestId);if(r)r.bytes+=e.dataLength});
 cdp.on('Network.loadingFailed',e=>{let r=byId.get(e.requestId);if(r)r.failure=e.errorText});
 cdp.on('Network.loadingFinished',e=>{let r=byId.get(e.requestId);if(r){r.finished=Date.now();jobs.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');r.bodySize=b.length;r.bodySHA=sha(b)}))}});
 const wait=ms=>page.waitForTimeout(ms),tap=async(x,y)=>{chk(x>=0&&x<320&&y>=0&&y<568,'offscreen input');await page.touchscreen.tap(x,y);await wait(400)};
 const loaded=async()=>{await page.waitForFunction(()=>{let c=document.querySelector('canvas');return c&&c.offsetWidth>0&&(!document.querySelector('#status')||getComputedStyle(document.querySelector('#status')).display==='none'||getComputedStyle(document.querySelector('#status')).visibility==='hidden')},{},{timeout:90000});await wait(1800)};
 const ss=async n=>{const f=path.join(out,n+'.png'),now=Date.now(),b=await page.screenshot({path:f}),im=PNG.sync.read(b);chk(im.width===320&&im.height===568,'exact actual Web viewport');report.frames.push({name:n,width:im.width,height:im.height,sha:sha(b),startMs:now});return im};
 const until=async(pred,label)=>{for(let i=0;i<240;i++){const s=await readSave(page);if(pred(s))return s;if(report.browserErrors.length||report.consoleErrors.length)break;await wait(400)}await ss(label+'-failed');throw Error('persisted actual transition missing '+label)};
 function checkTrans(i,frame){
  const a=report.pck[i],t=transfers[i];chk(a&&t&&a.method==='GET'&&a.initiator==='script'&&a.type==='Fetch'&&a.status===200&&!a.redirect&&!a.cache&&!a.worker&&!a.failure&&a.bytes===pck.length&&a.bodySize===pck.length&&a.bodySHA===expected&&Number(a.contentLength)===pck.length&&t.finished&&t.size===pck.length&&t.sha===expected&&a.finished<=frame.startMs&&t.finishMs<=frame.startMs,'strict actual direct full-body PCK receipt before UI');
 }
 await page.goto(base+'/index.html',{waitUntil:'load'});await loaded();await ss('M86-first-native-save-screen');await Promise.all(jobs);chk(report.pck.length===1&&transfers.length===1,'exact startup transfer count');checkTrans(0,report.frames[0]);
 let start=await readSave(page);chk(start.version===5&&start.claimed===86,'actual previous frontier86 loaded');
 const initialTeam=JSON.stringify(start.team),initialDogs=JSON.stringify(start.dogs);
 const keep=s=>chk(JSON.stringify(s.team)===initialTeam&&JSON.stringify(s.dogs)===initialDogs,'old team/dogs/equipment changed');
 report.start=start;
 const unreadDogs=s=>Object.keys(s.dogs).filter(id=>id!==s.starter&&!s.seen.includes('story:'+id));
 if(mode==='full-unread')chk(!start.seen.includes('epilogue:vuon-den-sang'),'exact unread prior M86 gate');
 else chk(start.seen.includes('epilogue:vuon-den-sang'),'exact read prior M86');
 // Actual old fixture has pre-existing unread dog arrival stories. Native X11
 // story M86 framebuffer verified the left arrow Skip-all action at (50,536).
 // Never replace those old story flags artificially in the browser.
 if(unreadDogs(start).length){
  await tap(50,536);
  start=await until(s=>s.claimed===86&&unreadDogs(s).length===0,'M86-old-dog-stories-real-ack');keep(start);
  await ss('M86-old-dog-stories-acknowledged');
 }
 if(mode==='full-unread'){
  chk(!start.seen.includes('epilogue:vuon-den-sang'),'old dog stories do not falsely acknowledge M86 ending');
  await tap(162,536);
  start=await until(s=>s.claimed===86&&s.seen.includes('epilogue:vuon-den-sang'),'M86-real-ack');keep(start);
  await ss('M86-acknowledged-yard');
 }else{chk(start.seen.includes('epilogue:vuon-den-sang'),'read prior M86 gate remains acknowledged');await ss('M86-read-old-arrivals-yard')}
 const defaultForm=[22,16,18,25,29];const layoutRows=geom.filter(x=>x.width===320&&x.height===568);
 let routeIndex=0;
 async function arrange(target,n){
  // Exact native framebuffer geometry, not estimated from hidden state. The input
  // path consists only of actual touchscreen taps. No fixture rewrite after boot.
  const g=layoutRows[routeIndex++];chk(g&&g.stage===n,'evidence-backed setup geometry');
  // Godot project canvas_items/expand logical 360×640, native geometry is CanvasItem global logical coordinates. The actual 320×568 framebuffer confirms scale (logical x44→~39, x316→~281).
  const scale=Math.min(320/360,568/640);
  const cur=g.initial.slice(),positions=new Map(g.centers.map(r=>[r[0],[Math.round(r[1]*scale),Math.round(r[2]*scale)]]));
  chk(cur.length===target.length&&cur.every(c=>positions.has(c)&&![20,24,27].includes(c)),'native old-save supply fallback legal');
  // Use actual touch drag rather than tap-select. The existing inspector
  // is a sibling and can resize the board after a selection; drag does not
  // open that inspector. No game API, just Chrome's real pointer stream.
  for(let i=0;i<target.length;i++){if(cur[i]===target[i])continue;const from=cur[i],other=cur.indexOf(target[i]);
   const [x0,y0]=positions.get(from),[x1,y1]=positions.get(target[i]);
   await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:x0,y:y0,id:1,radiusX:2,radiusY:2}]});
   await wait(70);
   for(let q=1;q<=6;q++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:Math.round(x0+(x1-x0)*q/6),y:Math.round(y0+(y1-y0)*q/6),id:1,radiusX:2,radiusY:2}]});await wait(55)}
   await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await wait(400);
   cur[i]=target[i];if(other>=0)cur[other]=from;
   report.physicalDrags??=[];report.physicalDrags.push({routeIndex:routeIndex-1,from,to:target[i],fromXY:[x0,y0],toXY:[x1,y1],planned:cur.slice()});
   await ss('M'+n+'-route'+routeIndex+'-drag-'+i);
  }
  chk(JSON.stringify(cur)===JSON.stringify(target),'native geometry action plan reaches intended ordered legal formation');
  return g;
 }
 async function fight(n,target,kind,alreadyMap=false){
  const label=kind+'-M'+n+'-'+routeIndex,before=await readSave(page);keep(before);
  if(!alreadyMap)await tap(271,480);await ss(label+'-map');
  await tap(179,536);await ss(label+'-initial-setup');
  const geometry=await arrange(target,n);
  await ss(label+'-arranged-setup');
  await tap(203,536);await wait(700);await ss(label+'-live');
  if(before.speed!==4){await tap(163,535);await ss(label+'-speed4')}
  const after=await until(s=>s.battles===before.battles+1,label+'-actual-result');keep(after);
  report.attempted??=[];report.attempted.push({label,target,actual:after.formation,before,after});
  if(JSON.stringify(after.formation)!==JSON.stringify(target))await ss(label+'-formation-mismatch');
  chk(JSON.stringify(after.formation)===JSON.stringify(target),label+' actual saved legal setup does not match physical formation');
  const dr=after.rice-before.rice,ds=after.stone-before.stone;
  if(kind==='loss')chk(after.claimed===n-1&&dr===0&&ds===0,label+' true loss/no award');
  else if(kind==='replay')chk(after.claimed===n&&dr===Math.round((100+20*n)*0.3)&&ds===3&&JSON.stringify(after.seen)===JSON.stringify(before.seen),label+' actual repeat canonical partial reward only');
  else chk(after.claimed===n&&dr===100+20*n&&ds===10,label+' actual first reward exact');
  let row=0;for(let i=0;i<24&&!row;i++){row=mintRow(PNG.sync.read(await page.screenshot()));if(!row)await wait(450)}
  if(!row){await ss(label+'-cta-missing');throw Error('actual result Home CTA not identified '+label)}
  await ss(label+'-result');report.routes.push({n,kind,target,before,after,row,geometry});
  await tap(86,row);await ss(label+'-yard');return after;
 }
 let end=start;
 if(mode==='full-unread'){
  for(let n=87;n<=90;n++)end=await fight(n,defaultForm,'first');
  chk(!end.seen.includes('epilogue:bua-com-chung'),'actual M90 first story awaiting ack');
  await tap(276,88);await ss('M90-pending-receipt');await tap(219,536);
  const acked=await until(s=>s.claimed===90&&s.seen.includes('epilogue:bua-com-chung'),'M90-real-ack-map');keep(acked);
  chk(acked.rice===end.rice&&acked.stone===end.stone&&acked.battles===end.battles&&JSON.stringify(acked.shards)===JSON.stringify(end.shards),'M90 final primary acknowledgment pays no duplicate reward');
  report.finalMapAck=acked; await ss('M90-acknowledged-map');
  report.replay=await fight(90,defaultForm,'replay',true); end=report.replay;
 }else{
  chk(start.team.join(',')==='milo,muc,vang,bao,dau','exact same-power P1');
  await fight(87,[15,17,16,25,21],'loss');
  end=await fight(87,[29,17,16,25,21],'first');
 }
 const pre=await readSave(page);await page.reload({waitUntil:'load'});await loaded();await ss('C15-cold-reload');
 await Promise.all(jobs);chk(report.pck.length===2&&transfers.length===2,'exact two full navigations');checkTrans(1,report.frames.at(-1));
 const reopened=await readSave(page);keep(reopened);
 chk(reopened.claimed===pre.claimed&&reopened.battles===pre.battles&&reopened.rice===pre.rice&&reopened.stone===pre.stone&&JSON.stringify(reopened.seen)===JSON.stringify(pre.seen),'cold actual saved reward/story unchanged');
 report.cold=reopened;
 if(mode==='full-unread')chk(report.replay&&report.replay.claimed===90&&reopened.claimed===90,'actual final primary opened M90 Map, genuine replay and cold receipt succeeded');
 chk(!report.browserErrors.length&&!report.consoleErrors.length&&!report.failedRequests.length,'strict actual runtime/network errors');
 report.finish='PASS_C15_ACTUAL_WEB_'+mode;
 }catch(e){report.error=String(e.stack||e);process.exitCode=1}finally{
 report.serverPCK=transfers;fs.writeFileSync(path.join(out,'result.json'),JSON.stringify(report,null,2));if(browser)await browser.close();server.close();console.log(JSON.stringify({mode,finish:report.finish,error:report.error,routes:report.routes.map(r=>[r.n,r.kind,r.after.claimed,r.after.battles]),frames:report.frames.length,pck:report.pck}));
 }})();
