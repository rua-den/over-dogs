'use strict';
/* Honest, finite same-host cold-profile timing observer. Actual official PCKs;
 * never instrument game code, create saves, fake readiness or modify packages. */
const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),crypto=require('node:crypto'),{performance}=require('node:perf_hooks');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const [out,oldDir,newDir,oldSha,newSha]=process.argv.slice(2);
if(!out||!oldSha||!newSha)throw Error('expected isolated output, two actual packages, two exact hashes');
fs.mkdirSync(out,{recursive:true});const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const BASE_SHA='51c2d6aa7a3eff7f155e234f75c669a328e03ead767b02887bf1ebca11cdf10d';
if(oldSha!==BASE_SHA)throw Error('old exact published patch023 required');
const packages={base:{dir:oldDir,sha:oldSha,files:new Map()},candidate:{dir:newDir,sha:newSha,files:new Map()}};
for(const pack of Object.values(packages)){
 for(const n of fs.readdirSync(pack.dir)){
  if(!/^[a-zA-Z0-9_.-]+$/.test(n))throw Error('unexpected package path');
  pack.files.set(n,fs.readFileSync(path.join(pack.dir,n)));
 }
 if(pack.files.size!==10||sha(pack.files.get('index.pck'))!==pack.sha)throw Error('exact official ten-file package required');
 pack.size=pack.files.get('index.pck').length;
}
if(packages.base.size!==23665240||packages.candidate.size===packages.base.size)throw Error('exact known published PCK and actual smaller candidate required');
const types={'.html':'text/html','.js':'application/javascript','.bin':'application/octet-stream','.pck':'application/octet-stream','.png':'image/png'};
const transfers=new Map();
const server=http.createServer((req,res)=>{
 const m=new URL(req.url,'http://127.0.0.1/').pathname.match(/^\/(base|candidate)\/([A-Za-z0-9-]+)\/([A-Za-z0-9_.-]+)$/);
 if(!m){res.writeHead(404);res.end();return;}
 const [,variant,id,n]=m,pack=packages[variant],data=pack.files.get(n);
 if(!data){res.writeHead(404);res.end();return;}
 res.writeHead(200,{'content-type':types[path.extname(n)]||'application/octet-stream','content-length':data.length,'cache-control':'no-store'});
 if(n==='index.pck'){
  const t={variant,id,method:req.method,url:req.url,bytes:data.length,sha:sha(data),startWall:Date.now(),finished:false};
  if(!transfers.has(id))transfers.set(id,[]);transfers.get(id).push(t);
  res.on('finish',()=>{t.finished=true;t.finishWall=Date.now();t.writableFinished=res.writableFinished});
 }
 res.end(data);
});
const sleep=ms=>new Promise(r=>setTimeout(r,ms));const chk=(ok,msg)=>{if(!ok)throw Error(msg)};
const fatalRE=/SCRIPT ERROR|null function|RuntimeError|memory access out of bounds|was freed or unreferenced while a signal|Aborted/i;
function frac(im,box,fn){const[x1,y1,x2,y2]=box;let n=0,k=0;for(let y=y1;y<y2;y++)for(let x=x1;x<x2;x++){let i=(y*im.width+x)*4;n++;if(fn(im.data[i],im.data[i+1],im.data[i+2]))k++;}return k/n;}
const warm=(r,g,b)=>r>80&&g>65&&r>1.1*b&&g>1.04*b;
const mint=(r,g,b)=>g>150&&b>130&&g>r+25&&b>r+15;
function starter(raw){const im=PNG.sync.read(raw);chk(im.width===320&&im.height===568,'unexpected canvas screenshot dimensions');return {headerWarm:frac(im,[8,7,56,50],warm),ctaMint:frac(im,[113,519,297,550],mint)};}
async function run(browser,origin,variant,id){
 const pack=packages[variant],rec={variant,id,expectedSize:pack.size,expectedSha:pack.sha,network:[],fatal:[],pageErrors:[],failed:[],status:'NOT_RUN',polls:0};
 const ctx=await browser.newContext({viewport:{width:320,height:568},screen:{width:320,height:568},deviceScaleFactor:1,hasTouch:true,isMobile:true,locale:'vi-VN',reducedMotion:'reduce'});
 const page=await ctx.newPage(),cdp=await ctx.newCDPSession(page);
 await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});
 const byId=new Map(),jobs=[];
 const expectedURL=origin+'/'+variant+'/'+id+'/index.pck';
 cdp.on('Network.requestWillBeSent',e=>{if(!new URL(e.request.url).pathname.endsWith('/index.pck'))return;
  const r={url:e.request.url,requestId:e.requestId,time:e.timestamp,wall:e.wallTime,method:e.request.method,type:e.type,initiator:e.initiator.type,redirect:!!e.redirectResponse,range:Object.keys(e.request.headers).some(k=>k.toLowerCase()==='range'),bytes:0};
  byId.set(e.requestId,r);rec.network.push(r);
 });
 cdp.on('Network.responseReceived',e=>{let r=byId.get(e.requestId);if(r)r.response={time:e.timestamp,status:e.response.status,cache:e.response.fromDiskCache,worker:e.response.fromServiceWorker,length:Object.entries(e.response.headers).find(([k])=>k.toLowerCase()==='content-length')?.[1]};});
 cdp.on('Network.dataReceived',e=>{let r=byId.get(e.requestId);if(r)r.bytes+=e.dataLength;});
 cdp.on('Network.loadingFailed',e=>{let r=byId.get(e.requestId);if(r)r.failure=e.errorText;});
 cdp.on('Network.loadingFinished',e=>{let r=byId.get(e.requestId);if(r){r.finished=e.timestamp;jobs.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');r.bodyLength=b.length;r.bodySha=sha(b);}).catch(e=>r.bodyError=String(e)));}});
 page.on('console',m=>{if(m.type()==='error'||fatalRE.test(m.text()))rec.fatal.push(m.text());});
 page.on('pageerror',e=>rec.pageErrors.push(String(e)));page.on('requestfailed',r=>rec.failed.push([r.url(),r.failure()?.errorText]));
 const t0=performance.now();rec.navStartWall=Date.now();
 try{
  const doc=await page.goto(origin+'/'+variant+'/'+id+'/index.html',{waitUntil:'domcontentloaded',timeout:90000});chk(doc?.status()===200,'actual document status');rec.domContentLoadedMs=performance.now()-t0;
  await page.waitForFunction(()=>{const el=document.getElementById('status');if(!el||el.classList.contains('od-failed'))return true;const s=getComputedStyle(el);return el.hidden||s.visibility==='hidden'||s.display==='none';},null,{timeout:120000});
  chk(!(await page.locator('#status.od-failed').count()),'actual engine bootstrap failure');
  rec.engineStatusHiddenMs=performance.now()-t0;
  chk(await page.evaluate(()=>window.matchMedia('(prefers-reduced-motion: reduce)').matches),'actual motion preference mismatch');
  const box=await page.locator('#canvas').boundingBox();chk(box&&Math.abs(box.width-320)<=.1&&Math.abs(box.height-568)<=.1,'actual canvas dimensions');
  const deadline=performance.now()+90000;
  let image,measure;
  while(performance.now()<deadline){
   const tShotStart=performance.now();
   const data=await page.screenshot({type:'png',scale:'css',timeout:15000});rec.polls++;
   const m=starter(data);
   if(rec.fatal.length||rec.pageErrors.length||rec.failed.length)throw Error('actual startup error observed');
   if(m.headerWarm>.30&&m.ctaMint>.60){image=data;measure=m;rec.firstVisibleScreenshotStartMs=tShotStart-t0;rec.firstVisibleScreenshotEndMs=performance.now()-t0;rec.firstVisibleWall=Date.now();break}
   await sleep(100);
  }
  chk(image,'actual starter pixel threshold timeout');rec.measures=measure;rec.starterSha=sha(image);
  const file=id+'.png';fs.writeFileSync(path.join(out,file),image);rec.file=file;
  await Promise.allSettled(jobs);
  const sv=transfers.get(id)||[];chk(rec.network.length===1&&sv.length===1,'one direct actual PCK transfer only');const r=rec.network[0],q=sv[0];
  const endWall=(r.wall+(r.finished-r.time))*1000;chk(r.url===expectedURL&&r.method==='GET'&&r.type==='Fetch'&&r.initiator==='script'&&!r.redirect&&!r.range&&!r.failure&&r.response?.status===200&&!r.response.cache&&!r.response.worker&&r.finished&&r.bytes===r.bodyLength&&r.bytes===pack.size&&r.bodySha===pack.sha&&Number(r.response.length)===pack.size&&q.method==='GET'&&q.bytes===pack.size&&q.sha===pack.sha&&q.finished&&q.writableFinished&&endWall<=rec.firstVisibleWall&&q.finishWall<=rec.firstVisibleWall,'strict complete actual direct PCK hash/body before actual starter');
  rec.pckTransferMs=1000*(r.finished-r.time);rec.pckTtfbMs=1000*(r.response.time-r.time);
  chk(!rec.fatal.length&&!rec.pageErrors.length&&!rec.failed.length,'actual runtime/network faults');rec.status='PASS';
 }catch(e){rec.failure=String(e);try{const b=await page.screenshot({type:'png',scale:'css'});fs.writeFileSync(path.join(out,id+'-failed.png'),b);}catch(q){rec.frameFailure=String(q);}}
 finally{await Promise.allSettled(jobs);rec.server=transfers.get(id)||[];await ctx.close();fs.writeFileSync(path.join(out,id+'.json'),JSON.stringify(rec,null,2)+'\n');}
 return rec;
}
function stats(values){const a=values.slice().sort((x,y)=>x-y),mid=a.length/2;return {values,median:a.length%2?a[Math.floor(mid)]:(a[mid-1]+a[mid])/2,min:a[0],max:a.at(-1),range:a.at(-1)-a[0]};}
let browser;const report={note:'Same hosted Chromium process, independent fresh no-cache contexts, sequential alternating balanced AB/BA test, loopback normal official packages only, preload and starter timings include frame detection/instrumentation; not physical device/network/game FPS/human performance claim.',cases:[],pairs:[['base','candidate'],['candidate','base'],['base','candidate'],['candidate','base']],result:'NOT_RUN'};
(async()=>{try{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const origin='http://127.0.0.1:'+server.address().port;
 browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});report.chromium=browser.version();
 const pre=await browser.newPage();await pre.goto('about:blank');report.capabilities=await pre.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');let e=gl?.getExtension('WEBGL_debug_renderer_info');return {webgl2:!!gl,wasm:typeof WebAssembly==='object',renderer:e?gl.getParameter(e.UNMASKED_RENDERER_WEBGL):null}});await pre.close();chk(report.capabilities.webgl2&&report.capabilities.wasm,'genuine WebGL2 runtime unavailable');
 for(let i=0;i<report.pairs.length;i++)for(const v of report.pairs[i]){const r=await run(browser,origin,v,'pair'+(i+1)+'-'+v);report.cases.push(r);console.log(r.id,r.status,r.firstVisibleScreenshotEndMs,r.pckTransferMs,r.failure||'');}
 chk(report.cases.length===8&&report.cases.every(c=>c.status==='PASS'),'at least all four exact paired fresh starter receipts required');
 report.measurements={};
 for(const v of ['base','candidate']){const rs=report.cases.filter(r=>r.variant===v);report.measurements[v]={starter:stats(rs.map(r=>r.firstVisibleScreenshotEndMs)),transfer:stats(rs.map(r=>r.pckTransferMs)),statusHidden:stats(rs.map(r=>r.engineStatusHiddenMs))};}
 report.result='PASS_MEASURED_STARTUP_ONLY';
 }catch(e){report.error=String(e);report.result='FAIL_OR_INCONCLUSIVE';process.exitCode=1;}
 finally{fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify(report,null,2)+'\n');console.log(report.result,JSON.stringify(report.measurements||{}));if(browser)await browser.close();server.close();}
})();
