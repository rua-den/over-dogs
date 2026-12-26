// Diagnostic-only ordinary source-checkpoint capture on actual local genuine Godot Web exports.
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
if (!fs.existsSync(path.join(root,'baseline','index.pck')) || !fs.existsSync(path.join(root,'trace-release','index.pck'))) {
  throw new Error('Original baseline and instrumented release actual packages are mandatory');
}
fs.mkdirSync(out,{recursive:true});
const sha = data => crypto.createHash('sha256').update(data).digest('hex');
const sleep = ms => new Promise(resolve=>setTimeout(resolve,ms));
const mime = {'.html':'text/html; charset=utf-8','.js':'application/javascript','.png':'image/png','.wasm':'application/wasm','.bin':'application/octet-stream','.pck':'application/octet-stream'};
const server=http.createServer((req,res)=>{
  const allowed = /^\/(baseline|trace-release|trace-debug|trace-direct)\/[A-Za-z0-9._-]+$/;
  const url = new URL(req.url,'http://127.0.0.1');
  if (!allowed.test(url.pathname)) { res.writeHead(404); res.end('Not found'); return; }
  const file = path.join(root,url.pathname.slice(1));
  if (!fs.existsSync(file)) { res.writeHead(404); res.end('Not found'); return; }
  res.writeHead(200,{'Content-Type':mime[path.extname(file)]||'application/octet-stream','Content-Length':fs.statSync(file).size,'Cache-Control':'no-store'});
  fs.createReadStream(file).pipe(res);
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
  };
}
const isMap=m=>m.headerWarm<.08&&m.backGold<.012&&m.midWarm>.70&&m.lowerDark>.65;
const fullBoard=m=>m.headerWarm<.15&&m.backGold>.012&&m.midWarm>.70&&m.lowerWarm>.75;
const skillCard=m=>m.headerWarm<.15&&m.backGold>.012&&m.midWarm>.65&&m.lowerDark>.65;
const headerOnly=m=>m.headerWarm<.20&&m.backGold>.012&&m.midWarm<.22&&m.lowerDark>.60;
const fatalRE=/was freed or unreferenced while a signal|(?:RuntimeError\s*:?\s*.*(?:null function|function signature mismatch|unreachable|out of bounds))|null function|memory access out of bounds|SCRIPT ERROR|(?:Aborted|abort\()/i;
async function runCase(browser,variant,input,reduce){
  const id=variant+'-'+input+'-'+reduce;
  const dir=path.join(out,id);fs.mkdirSync(dir,{recursive:true});
  const rec={id,variant,input,reducedMotion:reduce,status:'NOT_RUN',phase:'startup',mapClicked:false,snapshots:[],console:[],pageerrors:[],failedRequests:[],fatal:[]};
  const ctx=await browser.newContext({viewport:{width,height},screen:{width,height},deviceScaleFactor:1,
    isMobile:input==='touch',hasTouch:input==='touch',locale:'vi-VN',reducedMotion:reduce});
  const page=await ctx.newPage();
  const add=(type,text)=>{
    const row={phase:rec.phase,type,text};
    if(type==='pageerror'||fatalRE.test(text))rec.fatal.push(row);
    if(type==='pageerror')rec.pageerrors.push(row);else rec.console.push(row);
  };
  page.on('console',m=>add(m.type(),m.text()));
  page.on('pageerror',err=>add('pageerror',String(err.stack||err)));
  page.on('requestfailed',req=>rec.failedRequests.push({phase:rec.phase,url:req.url(),error:req.failure()?.errorText}));
  page.on('crash',()=>add('pageerror','Browser page crashed'));
  let last;
  // Preserve the previously reproduced independent late-startup callback error
  // verbatim. In this diagnostic-only run (never release approval), if the actual
  // starter screen remains reachable, continue to the requested battle trace.
  const lateStartupError=e=>e.type==='pageerror'&&['startup','starter'].includes(e.phase)&&/Cannot read properties of null \(reading 'style'\)/.test(e.text)&&/onProgress/.test(e.text)&&/animateProgress/.test(e.text);
  const unexpectedFatal=()=>rec.fatal.filter(e=>!lateStartupError(e));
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
      if(unexpectedFatal().length){await snap(label+'-fatal');throw new Error('Runtime error observed at '+rec.phase);}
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
    await page.waitForFunction(()=>{const el=document.getElementById('status');if(!el||el.classList.contains('od-failed'))return true;const style=getComputedStyle(el);return el.hidden||style.visibility==='hidden'||style.display==='none';},null,{timeout:120000});
    if(await page.locator('#status.od-failed').count())throw new Error('Actual Godot bootstrap failure');
    const box=await page.locator('#canvas').boundingBox();
    rec.canvas=box;
    if(!box||Math.abs(box.width-width)>.1||Math.abs(box.height-height)>.1||Math.abs(box.x)>.1||Math.abs(box.y)>.1)
      throw new Error('Canvas CSS viewport not expected: '+JSON.stringify(box));
    rec.phase='starter';
    const starter=await waitVisual('01-starter-ready',x=>x.m.headerWarm>.30&&x.m.ctaMint>.60,variant==='trace-debug'?90000:30000);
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
    await sleep(1200);
    await snap('10-battle-running');
    if(unexpectedFatal().length)throw new Error('Runtime failure after actual Start');
    rec.status=rec.fatal.length?'ROUTE_COMPLETED_WITH_SEPARATE_LATE_STARTUP_ERROR':'PASS';rec.phase='complete';
  }catch(err){
    rec.failure=String(err);
    try {const f=await snap('99-final-observed');rec.partialHeader=headerOnly(f.m);} catch(e){rec.screenshotFailure=String(e);}
    rec.status=rec.mapClicked&&rec.fatal.some(e=>/was freed or unreferenced while a signal|null function|function signature mismatch/i.test(e.text)&&e.phase==='open-m1')?'REPRODUCED_EXACT_SIGNATURE':rec.mapClicked&&rec.partialHeader?'FAILED_HEADER_ONLY':'FAIL';
  }finally{
    rec.checkpoints=rec.console.filter(e=>e.text.includes('WEB_BATTLE_CP'));
    rec.lateStartupErrors=rec.fatal.filter(lateStartupError);
    rec.lastCheckpoint=rec.checkpoints.at(-1)||null;
    fs.writeFileSync(path.join(dir,'report.json'),JSON.stringify(rec,null,2)+'\n');
    await ctx.close();
  }
  return rec;
}
(async()=>{
  let browser;
  const summary={browser:null,capabilities:null,cases:[],result:'NOT_RUN',note:'DIAGNOSTIC ONLY. Actual hosted Chromium software WebGL, fresh mouse/reduced motion. Baseline release vs same print-instrumented source release and official matching debug template. Late known startup callback error preserved, can continue diagnostic if actual starter is usable. No release pass, no physical mobile/Windows/controller certification.'};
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
    // Expected failures are the evidence. Keep genuine baseline and both trace
    // variant reports, exact last marker and missing continuation.
    for(const variant of ['baseline','trace-release','trace-debug','trace-direct']){
      if(!fs.existsSync(path.join(root,variant,'index.pck'))){
        summary.cases.push({id:variant,status:'NOT_RUN',variant,reason:'Actual debug export or integrity check unavailable; see retained build logs',checkpoints:[]});
        continue;
      }
      const item=await runCase(browser,variant,'mouse','reduce');
      summary.cases.push(item);
      console.log('DIAGNOSTIC_ROUTE',item.id,item.status,'checkpoints=',item.checkpoints.length,'last=',JSON.stringify(item.lastCheckpoint));
    }
    const base=summary.cases.find(x=>x.variant==='baseline');
    const rel=summary.cases.find(x=>x.variant==='trace-release');
    const dbg=summary.cases.find(x=>x.variant==='trace-debug');
    const direct=summary.cases.find(x=>x.variant==='trace-direct');
    summary.verdict={baselineExactReproduced:base?.status==='REPRODUCED_EXACT_SIGNATURE',
      releaseTraceAttempted:!!rel?.mapClicked,debugTraceAttempted:!!dbg?.mapClicked,directTraceAttempted:!!direct?.mapClicked,
      releaseLastCheckpoint:rel?.lastCheckpoint||null,debugLastCheckpoint:dbg?.lastCheckpoint||null,directLastCheckpoint:direct?.lastCheckpoint||null,
      releaseCheckpointCount:rel?.checkpoints?.length||0,debugCheckpointCount:dbg?.checkpoints?.length||0,directCheckpointCount:direct?.checkpoints?.length||0,
      releaseRoute:rel?.status,debugRoute:dbg?.status,directRoute:direct?.status};
    const ready=summary.verdict.baselineExactReproduced&&summary.verdict.releaseTraceAttempted&&summary.verdict.debugTraceAttempted&&summary.verdict.directTraceAttempted;
    summary.result=ready?'DIAGNOSTIC_EVIDENCE_READY_NOT_RELEASE':'DIAGNOSTIC_PARTIAL_OR_INCONCLUSIVE';
    if(!ready)process.exitCode=2;
  }catch(err){summary.failure=String(err.stack||err);summary.result='FAIL_OR_INCONCLUSIVE';process.exitCode=1;}
  finally{
    fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify(summary,null,2)+'\n');
    console.log('ACTUAL_WEB_AB',JSON.stringify({result:summary.result,capabilities:summary.capabilities,verdict:summary.verdict,cases:summary.cases.map(x=>({id:x.id,status:x.status,phase:x.phase,failure:x.failure}))}));
    if(browser)await browser.close();
    await new Promise(resolve=>server.close(resolve));
  }
})();
