// Browser QA for our isolated local genuine Godot Web exports only.
// Screenshots are actual browser compositor PNGs. Never patch/instrument game/WASM,
// use old profile data, invoke in-game methods, or draw substitute board pixels.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const http = require('node:http');
const {chromium} = require('playwright');
const {PNG} = require('pngjs');
const root = path.resolve(process.argv[2]);
const out = path.resolve(process.argv[3]);
const width = 320, height = 568;
if (!fs.existsSync(path.join(root,'candidate','index.pck'))) {
  throw new Error('An actual release export is mandatory');
}
fs.mkdirSync(out,{recursive:true});
const sha = data => crypto.createHash('sha256').update(data).digest('hex');
const sleep = ms => new Promise(resolve=>setTimeout(resolve,ms));
const mime = {'.html':'text/html; charset=utf-8','.js':'application/javascript','.png':'image/png','.wasm':'application/wasm','.bin':'application/octet-stream','.pck':'application/octet-stream'};
// Passive transfer evidence: no fetch/retry changes. Every case must have one complete, exact script PCK GET, and no failed requests.
let activeCase='';
const sentTransfers=[];
const expectedByURL={};
for(const label of ['candidate','candidate-debug']){
  const key='/'+label+'/index.pck';
  const bytes=fs.readFileSync(path.join(root,label,'index.pck'));
  expectedByURL[key]={size:bytes.length,sha256:sha(bytes)};
}
const pckReq=url=>new URL(url,'http://127.0.0.1').pathname.endsWith('/index.pck');
function slimHeaders(headers){
  const picked={};
  for(const [k,v] of Object.entries(headers||{})){
    const name=k.toLowerCase();
    if(['purpose','sec-purpose','sec-fetch-dest','sec-fetch-mode','sec-fetch-site','range','if-range','content-type','content-length','content-range','cache-control'].includes(name))picked[name]=v;
  }
  return picked;
}
const server=http.createServer((req,res)=>{
  const allowed = /^\/(candidate|candidate-debug)\/[A-Za-z0-9._-]+$/;
  const url = new URL(req.url,'http://127.0.0.1');
  if (!allowed.test(url.pathname)) { res.writeHead(404); res.end('Not found'); return; }
  const file = path.join(root,url.pathname.slice(1));
  if (!fs.existsSync(file)) { res.writeHead(404); res.end('Not found'); return; }
  res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Content-Length':fs.statSync(file).size,'Cache-Control':'no-store'});
  const stream=fs.createReadStream(file);
  if(pckReq(req.url)){
    const row={case:activeCase,url:url.pathname,method:req.method,headers:slimHeaders(req.headers),
      startWallMs:Date.now(),expectedSize:expectedByURL[url.pathname].size,expectedSHA256:expectedByURL[url.pathname].sha256,
      status:200,bytesRead:0,finished:false,closed:false,streamEnded:false};
    sentTransfers.push(row);
    const digest=crypto.createHash('sha256');
    stream.on('data',chunk=>{row.bytesRead+=chunk.length;digest.update(chunk);});
    stream.on('end',()=>{row.streamEnded=true;row.sentSHA256=digest.digest('hex');row.streamEndWallMs=Date.now();});
    stream.on('error',e=>row.streamError=String(e));
    res.on('finish',()=>{row.finished=true;row.finishWallMs=Date.now();row.writableFinished=res.writableFinished;});
    res.on('close',()=>{row.closed=true;row.closeWallMs=Date.now();row.writableFinishedOnClose=res.writableFinished;});
  }
  stream.pipe(res);
});
function fraction(im,box,fn){
  const [x1,y1,x2,y2]=box;let n=0,k=0;
  for(let y=y1;y<y2;y++)for(let x=x1;x<x2;x++){
    const i=(y*im.width+x)*4;n++;if(fn(im.data[i],im.data[i+1],im.data[i+2]))k++;
  }
  return k/n;
}
function diff(a,b,box=[14,130,306,495]){
  const [x1,y1,x2,y2]=box;let n=0,k=0;
  for(let y=y1;y<y2;y++)for(let x=x1;x<x2;x++){
    const i=(y*width+x)*4;n++;
    if(Math.abs(a.data[i]-b.data[i])+Math.abs(a.data[i+1]-b.data[i+1])+Math.abs(a.data[i+2]-b.data[i+2])>55)k++;
  }
  return k/n;
}
const warm=(r,g,b)=>r>80&&g>65&&r>1.1*b&&g>1.04*b;
const mint=(r,g,b)=>g>150&&b>130&&g>r+25&&b>r+15;
const dark=(r,g,b)=>r<60&&g<90&&b<110;
const gold=(r,g,b)=>r>175&&g>120&&r>g*1.02&&g>b*1.3;
function measures(im){
  if(im.width!==width||im.height!==height)throw new Error('Unexpected screenshot dimensions '+im.width+'x'+im.height);
  return {
    headerWarm:fraction(im,[8,7,56,50],warm),
    backGold:fraction(im,[8,7,56,50],gold),
    midWarm:fraction(im,[20,110,300,380],warm),
    lowerWarm:fraction(im,[20,388,300,455],warm),
    lowerDark:fraction(im,[20,388,300,455],dark),
    ctaMint:fraction(im,[113,519,297,550],mint),
    primaryRightMint:fraction(im,[205,518,292,550],mint),
    resultTitleMint:fraction(im,[90,175,232,220],mint),
    resultBodyDark:fraction(im,[20,230,300,290],dark),
    resultHomeMint:fraction(im,[24,300,153,337],mint),
    resultReceiptDark:fraction(im,[22,350,295,389],dark),
  };
}
const isMap=m=>m.headerWarm<.08&&m.backGold<.012&&m.midWarm>.70&&m.lowerDark>.65;
const fullBoard=m=>m.headerWarm<.15&&m.backGold>.012&&m.midWarm>.70&&m.lowerWarm>.75;
const skillCard=m=>m.headerWarm<.15&&m.backGold>.012&&m.midWarm>.65&&m.lowerDark>.65;
const headerOnly=m=>m.headerWarm<.20&&m.backGold>.012&&m.midWarm<.22&&m.lowerDark>.60;
const fatalRE=/was freed or unreferenced while a signal|(?:RuntimeError\s*:?\s*.*(?:null function|function signature mismatch|unreachable|out of bounds))|null function|memory access out of bounds|SCRIPT ERROR|(?:Aborted|abort\()/i;
async function runCase(browser,variant,input,reduce){
  const id=variant+'-'+input+'-'+reduce;
  activeCase=id;
  const dir=path.join(out,id);fs.mkdirSync(dir,{recursive:true});
  const rec={id,variant,input,reducedMotion:reduce,status:'NOT_RUN',phase:'startup',mapClicked:false,snapshots:[],console:[],pageerrors:[],failedRequests:[],fatal:[]};
  const ctx=await browser.newContext({viewport:{width,height},screen:{width,height},deviceScaleFactor:1,
    isMobile:input==='touch',hasTouch:input==='touch',locale:'vi-VN',reducedMotion:reduce});
  const page=await ctx.newPage();
  const cdp=await ctx.newCDPSession(page);
  await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});
  const byId=new Map(),bodyTasks=[];
  rec.pckNetwork=[]; rec.pckExpectedSHA256=expectedByURL['/'+variant+'/index.pck'].sha256;
  rec.pckExpectedSize=expectedByURL['/'+variant+'/index.pck'].size;
  cdp.on('Network.requestWillBeSent',e=>{
    if(!pckReq(e.request.url))return;
    const row={requestId:e.requestId,url:e.request.url,phase:rec.phase,time:e.timestamp,wallTime:e.wallTime,method:e.request.method,
      type:e.type,initiator:e.initiator,headers:slimHeaders(e.request.headers),bytesReceived:0,encodedDataBytes:0};
    byId.set(e.requestId,row);rec.pckNetwork.push(row);
  });
  cdp.on('Network.responseReceived',e=>{
    const row=byId.get(e.requestId);if(!row)return;
    row.response={time:e.timestamp,status:e.response.status,headers:slimHeaders(e.response.headers),
      fromDiskCache:e.response.fromDiskCache,fromServiceWorker:e.response.fromServiceWorker,protocol:e.response.protocol,mime:e.response.mimeType};
  });
  cdp.on('Network.dataReceived',e=>{const row=byId.get(e.requestId);if(row){row.bytesReceived+=e.dataLength;row.encodedDataBytes+=e.encodedDataLength;}});
  cdp.on('Network.loadingFailed',e=>{const row=byId.get(e.requestId);if(row)row.failure={time:e.timestamp,reason:e.errorText,canceled:e.canceled,type:e.type,blockedReason:e.blockedReason};});
  cdp.on('Network.loadingFinished',e=>{
    const row=byId.get(e.requestId);if(!row)return;row.finished={time:e.timestamp,encodedDataLength:e.encodedDataLength};
    bodyTasks.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{
      const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');
      row.bodyLength=b.length;row.bodySHA256=sha(b);row.bodyBase64=o.base64Encoded;
      row.bodyExact=(b.length===rec.pckExpectedSize&&row.bodySHA256===rec.pckExpectedSHA256);
    }).catch(err=>{row.bodyError=String(err);}));
  });
  const add=(type,text)=>{
    const row={phase:rec.phase,type,text};
    if(type==='pageerror'||type==='error'||fatalRE.test(text))rec.fatal.push(row);
    if(type==='pageerror')rec.pageerrors.push(row);else rec.console.push(row);
  };
  page.on('console',m=>add(m.type(),m.text()));
  page.on('pageerror',err=>add('pageerror',String(err.stack||err)));
  page.on('requestfailed',req=>rec.failedRequests.push({phase:rec.phase,url:req.url(),error:req.failure()?.errorText}));
  page.on('crash',()=>add('pageerror','Browser page crashed'));
  let last;
  async function snap(label,save=true){
    const data=await page.screenshot({type:'png',scale:'css',timeout:15000});
    const im=PNG.sync.read(data);const m=measures(im);last={im,m};
    if(save){
      const file=label+'.png';fs.writeFileSync(path.join(dir,file),data);
      rec.snapshots.push({phase:rec.phase,file,sha256:sha(data),...m});
      console.log(id,label,JSON.stringify(m));
    }
    return last;
  }
  async function waitVisual(label,predicate,timeout=18000){
    const limit=Date.now()+timeout;
    while(Date.now()<limit){
      // On fatal logs still capture the actual partial/frozen framebuffer before reporting.
      const x=await snap(label,false);
      if(rec.fatal.length){await snap(label+'-fatal');throw new Error('Runtime error observed at '+rec.phase);}
      if(predicate(x))return await snap(label);
      await sleep(350);
    }
    await snap(label+'-timeout');
    throw new Error('Visual state not reached: '+label);
  }
  async function tap(x,y){
    if(x<0||x>=width||y<0||y>=height)throw new Error('Off screen pointer');
    if(input==='touch')await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);
  }
  try{
    await page.goto('http://127.0.0.1:'+server.address().port+'/'+variant+'/index.html',{waitUntil:'domcontentloaded',timeout:45000});
    await page.waitForFunction(()=>{const el=document.getElementById('status');if(!el||el.classList.contains('od-failed'))return true;const s=getComputedStyle(el);return el.hidden||s.visibility==='hidden'||s.display==='none';},null,{timeout:120000});
    if(await page.locator('#status.od-failed').count())throw new Error('Actual Godot bootstrap failure');
    rec.actualMediaReduce=await page.evaluate(()=>window.matchMedia('(prefers-reduced-motion: reduce)').matches);
    if(rec.actualMediaReduce!==(reduce==='reduce')) throw new Error('Actual standard browser matchMedia does not match fixture');
    const box=await page.locator('#canvas').boundingBox();
    rec.canvas=box;
    if(!box||Math.abs(box.width-width)>.1||Math.abs(box.height-height)>.1||Math.abs(box.x)>.1||Math.abs(box.y)>.1)
      throw new Error('Canvas CSS viewport not expected: '+JSON.stringify(box));
    rec.phase='starter';rec.starterPhaseWallMs=Date.now();
    const starter=await waitVisual('01-starter-ready',x=>x.m.headerWarm>.30&&x.m.ctaMint>.60,variant==='candidate-debug'?90000:30000);
    // Default starter Vàng: real UI, not a seed or save edit.
    rec.phase='adopt';await tap(160,529);
    const feed=await waitVisual('02-feed-ready',x=>x.m.headerWarm>.30&&x.m.ctaMint>.60&&diff(starter.im,x.im)>.09);
    rec.phase='feed';await tap(160,529);
    await waitVisual('03-learn-ready',x=>x.m.headerWarm>.30&&x.m.ctaMint>.60&&diff(feed.im,x.im)>.09);
    rec.phase='learn';await tap(160,529);
    await waitVisual('04-map-unselected',x=>isMap(x.m)&&x.m.ctaMint<.20);
    rec.phase='select-m1';await tap(81,307);
    await waitVisual('05-map-selected',x=>isMap(x.m)&&x.m.ctaMint>.60);
    rec.phase='open-m1';rec.mapClicked=true;await tap(186,535);
    await waitVisual('06-board-coach',x=>fullBoard(x.m)&&x.m.ctaMint<.20,24000);
    // These positions are from actual 320×568 native Vàng coach frame; actual
    // in-canvas unit tap must open skill inspector, then indicated legal cell.
    rec.phase='inspect-dog';await tap(160,355);
    await waitVisual('07-inspector',x=>skillCard(x.m)&&x.m.ctaMint<.20);
    rec.phase='place-dog';await tap(160,237);
    const ready=await waitVisual('08-start-ready',x=>fullBoard(x.m)&&x.m.ctaMint>.60);
    rec.phase='start';await tap(218,537);
    await waitVisual('09-battle-started',x=>x.m.backGold>.012&&x.m.midWarm>.6&&diff(ready.im,x.im,[12,510,308,560])>.18);
    // Actual visible speed control ×4, identical native UI position. Combat
    // runs naturally; no simulated outcome, state write or in-game call.
    rec.phase='speed4';await tap(163,535);
    await sleep(300);await snap('10-battle-speed4');
    rec.phase='natural-m1-result';
    const result=await waitVisual('11-m1-natural-win',x=>x.m.resultTitleMint>.07&&x.m.resultBodyDark>.70&&x.m.resultHomeMint>.65&&x.m.resultReceiptDark>.65,90000);
    rec.phase='claim-receipt';await tap(160,370);
    const story=await waitVisual('12-muc-arrival-story',x=>x.m.headerWarm>.18&&x.m.midWarm>.30&&x.m.primaryRightMint>.55&&diff(result.im,x.im)>.18,30000);
    // Explicitly acknowledge the real earned Mực story and check the
    // resulting ordinary first-clear reward summary, not just Victory.
    rec.phase='ack-muc';await tap(225,535);
    await waitVisual('13-m1-receipt-summary',x=>x.m.headerWarm<.18&&x.m.lowerDark>.48&&x.m.primaryRightMint>.50&&diff(story.im,x.im)>.20,30000);
    await sleep(1200);const receipt=await snap('14-m1-receipt-settled');
    rec.phase='return-yard';await tap(31,535);
    await waitVisual('15-yard-next-m2',x=>x.m.headerWarm<.23&&x.m.midWarm>.60&&x.m.ctaMint>.65&&diff(receipt.im,x.im)>.24,30000);
    if(rec.fatal.length||rec.pageerrors.length||rec.failedRequests.length||rec.snapshots.length!==15)throw new Error('Runtime/network or route evidence failure after actual M1 receipt');
    await Promise.allSettled(bodyTasks);
    const received=rec.pckNetwork,served=sentTransfers.filter(r=>r.case===id);
    if(received.length!==1 || served.length!==1) throw new Error('Strict transfer gate: expected exactly one real PCK request per case');
    const r=received[0],t=served[0],wantPath='/'+variant+'/index.pck';
    const endWallMs=(r.wallTime+(r.finished?.time-r.time))*1000;
    const proof=Boolean(r.method==='GET' && new URL(r.url).pathname===wantPath && r.phase==='startup'
      && r.initiator?.type==='script' && r.type==='Fetch' && !r.headers.range && !r.failure && r.response?.status===200
      && !r.response.fromDiskCache && !r.response.fromServiceWorker && r.finished
      && r.bytesReceived===rec.pckExpectedSize && r.bodyLength===rec.pckExpectedSize
      && r.bodySHA256===rec.pckExpectedSHA256 && r.bodyExact===true
      && Number.isFinite(endWallMs) && endWallMs<=rec.starterPhaseWallMs
      && t.method==='GET' && t.url===wantPath && t.status===200 && t.finished && t.streamEnded && t.closed
      && t.writableFinished===true && t.bytesRead===rec.pckExpectedSize
      && t.sentSHA256===rec.pckExpectedSHA256 && t.finishWallMs<=rec.starterPhaseWallMs);
    rec.pckTransferProof={exact:proof,receivedBytes:r.bytesReceived,bodySHA256:r.bodySHA256,serverSHA256:t.sentSHA256,completedBeforeStarter:endWallMs<=rec.starterPhaseWallMs};
    if(!proof)throw new Error('Strict transfer gate: missing exact successful 200 response body and server finish proof');
    rec.status='PASS';rec.phase='complete';
  }catch(err){
    rec.failure=String(err);
    try {const f=await snap('99-final-observed');rec.partialHeader=headerOnly(f.m);} catch(e){rec.screenshotFailure=String(e);}
    rec.status="FAIL";
  }finally{
    await Promise.allSettled(bodyTasks);
    rec.pckServer=sentTransfers.filter(r=>r.case===id);
    fs.writeFileSync(path.join(dir,'report.json'),JSON.stringify(rec,null,2)+'\n');
    await ctx.close();
  }
  return rec;
}
(async()=>{
  let browser;
  const summary={browser:null,capabilities:null,cases:[],result:'NOT_RUN',note:'Actual hosted Chromium software WebGL. Four actual release candidate routes (mouse/touch × actual media preference true/false), two matching official debug routes. Natural battle result and receipt/return Yard, no state injection. Physical Android/Windows/controller not certified.'};
  try{
    await new Promise((yes,no)=>{server.once('error',no);server.listen(0,'127.0.0.1',yes);});
    // Standard explicit ANGLE/SwiftShader software rendering for this trusted
    // loopback-only CI test. No public browsing, sandbox/security bypass, or GPU claim.
    browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
    summary.browser=browser.version();
    const pre=await browser.newPage();
    await pre.goto('about:blank');
    summary.capabilities=await pre.evaluate(()=>{
      const gl=document.createElement('canvas').getContext('webgl2');
      const ext=gl&&gl.getExtension('WEBGL_debug_renderer_info');
      return {webgl2:!!gl,wasm:typeof WebAssembly==='object',gzip:typeof DecompressionStream==='function',
        renderer:ext?gl.getParameter(ext.UNMASKED_RENDERER_WEBGL):null};
    });
    await pre.close();
    console.log('WEB_CAPABILITIES',JSON.stringify(summary.capabilities));
    if(!summary.capabilities.webgl2||!summary.capabilities.wasm||!summary.capabilities.gzip){
      summary.reason='Required runtime capabilities unavailable; actual Web test NOT_RUN';
      process.exitCode=2;return;
    }
    for(const input of ['mouse','touch']){
      for(const reduce of ['reduce','no-preference']){
        summary.cases.push(await runCase(browser,'candidate',input,reduce));
      }
    }
    for(const reduce of ['reduce','no-preference']){
      summary.cases.push(await runCase(browser,'candidate-debug','mouse',reduce));
    }
    const cand=summary.cases;
    const candidatesPassed=cand.length===6&&cand.every(x=>x.status==='PASS'&&x.mapClicked&&!x.fatal.length&&!x.pageerrors.length&&!x.failedRequests.length&&x.snapshots.length===15&&x.pckTransferProof?.exact===true&&typeof x.actualMediaReduce==='boolean');
    summary.verdict={candidatePassed:candidatesPassed,
      actualReleasePasses:cand.filter(x=>x.variant==='candidate'&&x.status==='PASS').length,
      actualDebugPasses:cand.filter(x=>x.variant==='candidate-debug'&&x.status==='PASS').length,
      actualTouchPasses:cand.filter(x=>x.input==='touch'&&x.status==='PASS').length};
    summary.result=candidatesPassed?'PASS_ACTUAL_RELEASE_GAMEPLAY':'FAIL_OR_INCONCLUSIVE';
    if(summary.result!=='PASS_ACTUAL_RELEASE_GAMEPLAY')process.exitCode=1;
  }catch(err){summary.failure=String(err.stack||err);summary.result='FAIL_OR_INCONCLUSIVE';process.exitCode=1;}
  finally{
    fs.writeFileSync(path.join(out,'loopback-transfers.json'),JSON.stringify(sentTransfers,null,2)+'\n');
    fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify(summary,null,2)+'\n');
    console.log('ACTUAL_WEB_AB',JSON.stringify({result:summary.result,capabilities:summary.capabilities,verdict:summary.verdict,cases:summary.cases.map(x=>({id:x.id,status:x.status,phase:x.phase,failure:x.failure}))}));
    if(browser)await browser.close();
    await new Promise(resolve=>server.close(resolve));
  }
})();
