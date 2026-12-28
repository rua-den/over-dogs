// Browser QA against the genuine already-public Godot release over normal HTTPS only.
// Screenshots are actual browser compositor PNGs. Never patch/instrument game/WASM,
// use old profile data, invoke in-game methods, or draw substitute board pixels.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const {chromium} = require('playwright');
const {PNG} = require('pngjs');
const PUBLIC='https://overdogs-playtest.milo-5238.chatgpt.site/';
const PCK='https://overdogs-playtest.milo-5238.chatgpt.site/index.pck';
const EXPECT_SIZE=23232052;
const EXPECT_SHA='b8a8fc74fd02e63d0b41f2812ef4ea485e39df30bd728fdd01fc4bc6d8e96936';
const out = path.resolve(process.argv[2]);
const width = 320, height = 568;
fs.mkdirSync(out,{recursive:true});
const sha = data => crypto.createHash('sha256').update(data).digest('hex');
const sleep = ms => new Promise(resolve=>setTimeout(resolve,ms));
// Passive transfer evidence from actual Chrome. Never use an HTTP proxy or alter public traffic.
const pckReq=url=>new URL(url).pathname.endsWith('/index.pck');
function slimHeaders(headers){
  const picked={};
  for(const [k,v] of Object.entries(headers||{})){
    const name=k.toLowerCase();
    if(['purpose','sec-purpose','sec-fetch-dest','sec-fetch-mode','sec-fetch-site','range','if-range','content-type','content-length','content-range','cache-control'].includes(name))picked[name]=v;
  }
  return picked;
}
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
  const dir=path.join(out,id);fs.mkdirSync(dir,{recursive:true});
  const rec={id,variant,input,reducedMotion:reduce,status:'NOT_RUN',phase:'startup',mapClicked:false,snapshots:[],console:[],pageerrors:[],failedRequests:[],fatal:[]};
  const ctx=await browser.newContext({viewport:{width,height},screen:{width,height},deviceScaleFactor:1,
    isMobile:input==='touch',hasTouch:input==='touch',locale:'vi-VN',reducedMotion:reduce});
  const page=await ctx.newPage();
  const cdp=await ctx.newCDPSession(page);
  await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});
  const byId=new Map(),bodyTasks=[];rec.inputs=[];rec.saves={};
  const eq=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
  const ensure=(x,m)=>{if(!x)throw Error(m)};
  const nativeGeometry={"actual-start":[117.333335876465,512.974975585938,195.555541992188,47.9249877929688],"cancel-back":[7.11111116409302,514.75,46.2222213745117,46.1500244140625],"cancel-move":[7.11111116409302,63.0125007629395,59.5555610656738,46.1499977111816],"cancel-select":[131.555557250977,111.824996948242,58.6666717529297,46.1499938964844],"cell-15":[7.11111116409302,63.0125007629395,59.5555610656738,46.1499977111816],"cell-16":[69.3333358764648,63.0125007629395,59.555549621582,46.1499977111816],"cell-17":[131.555557250977,63.0125007629395,58.6666717529297,46.1499977111816],"cell-18":[192.888885498047,63.0125007629395,58.6666717529297,46.1499977111816],"cell-19":[254.222229003906,63.0125007629395,58.6666564941406,46.1499977111816],"cell-20":[7.11111116409302,111.824996948242,59.5555610656738,46.1499938964844],"cell-21":[69.3333358764648,111.824996948242,59.555549621582,46.1499938964844],"cell-22":[131.555557250977,111.824996948242,58.6666717529297,46.1499938964844],"cell-23":[192.888885498047,111.824996948242,58.6666717529297,46.1499938964844],"cell-24":[254.222229003906,111.824996948242,58.6666564941406,46.1499938964844],"cell-25":[7.11111116409302,160.637496948242,59.5555610656738,46.1499938964844],"cell-26":[69.3333358764648,160.637496948242,59.555549621582,46.1499938964844],"cell-27":[131.555557250977,160.637496948242,58.6666717529297,46.1499938964844],"cell-28":[192.888885498047,160.637496948242,58.6666717529297,46.1499938964844],"cell-29":[254.222229003906,160.637496948242,58.6666564941406,46.1499938964844],"cold-claim-skip":[7.11111116409302,514.75,85.3333358764648,46.1500244140625],"coldScreen":"reward","commit":{"newrev":4,"oldrev":3,"storedCells":[16.0,15.0,18.0,25.0,17.0],"storedTeam":["vang","muc"]},"do-swap":[69.3333358764648,63.0125007629395,59.555549621582,46.1499977111816],"draft":[22,16,18,25,29],"expected_cells":[16,15,18,25,17],"expected_squad":["vang","muc","milo","bap","lap"],"expected_team":["vang","muc"],"firstEmpty":15,"guest-move":[131.555557250977,63.0125007629395,58.6666717529297,46.1499977111816],"guest-select":[254.222229003906,160.637496948242,58.6666564941406,46.1499938964844],"initial_formation":[22,16,18,25,29],"initial_team":["vang","muc"],"intro-M1-home":[0.0,0.0,56.8888893127441,46.1499977111816],"intro-M1-setup":[60.4444465637207,511.199981689453,252.444442749023,49.6999816894531],"intro-M1-start":[62.2222213745117,512.974975585938,250.666656494141,47.9249877929688],"intro-adopt":[16.0,505.875,288.0,46.1500244140625],"intro-feed":[16.0,505.875,288.0,46.1500244140625],"intro-learn":[16.0,505.875,288.0,46.1500244140625],"intro-map-M1":[55.8577766418457,282.225006103516,51.5555534362793,51.4750061035156],"intro-skip-coach":[7.11111116409302,512.974975585938,93.3333358764648,47.9249877929688],"map-fight":[60.4444465637207,511.199981689453,252.444442749023,49.6999816894531],"save-commit":[60.4444465637207,514.75,252.444442749023,46.1500244140625],"save-move":[7.11111116409302,63.0125007629395,59.5555610656738,46.1499977111816],"save-select":[131.555557250977,111.824996948242,58.6666717529297,46.1499938964844],"select-swap":[7.11111116409302,63.0125007629395,59.5555610656738,46.1499977111816],"setup-point-15":[39.1111106872559,291.987487792969],"setup-point-16":[99.5555572509766,291.987487792969],"setup-point-17":[160.0,291.987487792969],"setup-point-18":[220.444442749023,291.987487792969],"setup-point-19":[280.888885498047,291.987487792969],"setup-point-20":[39.1111106872559,352.337493896484],"setup-point-21":[99.5555572509766,352.337493896484],"setup-point-22":[160.0,352.337493896484],"setup-point-23":[220.444442749023,352.337493896484],"setup-point-24":[280.888885498047,352.337493896484],"setup-point-25":[39.1111106872559,412.6875],"setup-point-26":[99.5555572509766,412.6875],"setup-point-27":[160.0,412.6875],"setup-point-28":[220.444442749023,412.6875],"setup-point-29":[280.888885498047,412.6875],"stage-cancel":[7.11111116409302,514.75,46.2222213745117,46.1500244140625],"stage-pending-cancel":[7.11111116409302,514.75,46.2222213745117,46.1500244140625],"stage-pending-team":[7.11111116409302,512.974975585938,48.0,47.9249877929688],"stage-save":[60.4444465637207,514.75,252.444442749023,46.1500244140625],"stage-team":[7.11111116409302,512.974975585938,48.0,47.9249877929688],"stage-team2":[7.11111116409302,512.974975585938,48.0,47.9249877929688],"yard-map":[235.555557250977,463.274993896484,67.5555572509766,46.1499938964844],"yard-reopen-team":[162.66667175293,463.274993896484,67.5555572509766,46.1499938964844],"yard-team":[162.66667175293,463.274993896484,67.5555572509766,46.1499938964844]};
  function center(label){let r=nativeGeometry[label];if(!r)throw Error('Missing native geometry '+label);return [Math.round(r[0]+(r[2]||0)/2),Math.round(r[1]+(r[3]||0)/2)]}
  function gridMetrics(im){return Array.from({length:15},(_,i)=>{let c=i+15,r=nativeGeometry['cell-'+c];return fraction(im,[Math.ceil(r[0]+4),Math.ceil(r[1]+4),Math.floor(r[0]+r[2]-4),Math.floor(r[1]+r[3]-4)],(a,b,k)=>a>=28&&a<=55&&b>=63&&b<=94&&k>=60&&k<=94)});}
  const trueGrid=im=>gridMetrics(im).every(v=>v>.35);
  const isYard=x=>x.m.headerWarm<.23&&x.m.midWarm>.60&&x.m.ctaMint>.65;
  async function readSave(){
    // Read-only observer. No seed, no IDB writes, no calls to the game instance.
    let env=await page.evaluate(()=>new Promise((yes,no)=>{
      let req=indexedDB.open('/userfs',21);
      req.onupgradeneeded=()=>{req.transaction.abort();no(Error('User filesystem not present'))};
      req.onerror=()=>no(req.error);
      req.onsuccess=()=>{let db=req.result,tx=db.transaction('FILE_DATA','readonly'),q=tx.objectStore('FILE_DATA').get('/userfs/godot/app_userdata/OverDogs/save/save.json');
      q.onerror=()=>{db.close();no(q.error)};q.onsuccess=()=>{let item=q.result;db.close();if(!item)return yes(null);yes(JSON.parse(new TextDecoder().decode(item.contents)))}
      };
    }));
    if(!env)return null;
    return {revision:env.revision,checksum:env.checksum,saveEnvelopeVersion:env.version,body:JSON.parse(env.body),rawBodySHA256:sha(Buffer.from(env.body))};
  }
  async function waitSave(label,predicate){let deadline=Date.now()+13000,actual=null;while(Date.now()<deadline){
    actual=await readSave();if(actual&&predicate(actual)){rec.saves[label]=actual;return actual} await sleep(200)
  }throw Error(label+' expected genuine saved state never observed '+JSON.stringify(actual))}
  function unchangedExceptFormation(a,b){let x=JSON.parse(JSON.stringify(a.body)),y=JSON.parse(JSON.stringify(b.body));delete x.formation;delete y.formation;return eq(x,y)}
  async function click(label){let [x,y]=center(label);await tap(x,y);await sleep(450)}
  async function drag(from,to){
    let a=center(from),b=center(to);rec.inputs.push({type:'drag',phase:rec.phase,from:a,to:b}); 
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:a[0],y:a[1],id:1,radiusX:2,radiusY:2}]});await sleep(150);
    for(let i=1;i<=9;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:Math.round(a[0]+(b[0]-a[0])*i/9),y:Math.round(a[1]+(b[1]-a[1])*i/9),id:1,radiusX:2,radiusY:2}]});await sleep(52)}
    await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});await sleep(650);
  }

  rec.pckNetwork=[]; rec.pckExpectedSHA256=EXPECT_SHA; rec.pckExpectedSize=EXPECT_SIZE; rec.publicURL=PUBLIC;
  cdp.on('Network.requestWillBeSent',e=>{
    if(!pckReq(e.request.url))return;
    const row={requestId:e.requestId,url:e.request.url,phase:rec.phase,time:e.timestamp,wallTime:e.wallTime,method:e.request.method,
      type:e.type,initiator:e.initiator,headers:slimHeaders(e.request.headers),redirected:Boolean(e.redirectResponse),bytesReceived:0,encodedDataBytes:0};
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
    rec.inputs.push({type:'tap',phase:rec.phase,x,y});if(input==='touch')await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);
  }
  try{
    const documentResponse=await page.goto(PUBLIC,{waitUntil:'domcontentloaded',timeout:90000});
    if(documentResponse?.status()!==200 || new URL(page.url()).origin!==new URL(PUBLIC).origin || !page.url().startsWith('https://'))throw new Error('Public site HTTPS entry is not the actual expected page');
    rec.documentURL=page.url();rec.documentStatus=documentResponse.status();
    const html=await documentResponse.body();
    rec.documentSHA256=sha(html);rec.documentVersion='28.12.2026-patch027';rec.documentSource='9a173848545675b8cdd06aaf6a1ebdaf4ed58f08';
    if(!html.includes(Buffer.from(rec.documentVersion))||!html.includes(Buffer.from(rec.documentSource)))throw new Error('Actual public HTML release/source marker mismatch');
    await page.waitForFunction(()=>{const el=document.getElementById('status');if(!el||el.classList.contains('od-failed'))return true;const s=getComputedStyle(el);return el.hidden||s.visibility==='hidden'||s.display==='none';},null,{timeout:120000});
    if(await page.locator('#status.od-failed').count())throw new Error('Actual Godot bootstrap failure');
    rec.actualMediaReduce=await page.evaluate(()=>window.matchMedia('(prefers-reduced-motion: reduce)').matches);
    if(rec.actualMediaReduce!==(reduce==='reduce')) throw new Error('Actual standard browser matchMedia does not match fixture');
    const box=await page.locator('#canvas').boundingBox();
    rec.canvas=box;
    if(!box||Math.abs(box.width-width)>.1||Math.abs(box.height-height)>.1||Math.abs(box.x)>.1||Math.abs(box.y)>.1)
      throw new Error('Canvas CSS viewport not expected: '+JSON.stringify(box));
    rec.phase='starter';rec.starterPhaseWallMs=Date.now();
    const starter=await waitVisual('01-starter-ready',x=>x.m.headerWarm>.30&&x.m.ctaMint>.60,90000);
    await Promise.allSettled(bodyTasks);
    ensure(rec.pckNetwork.length===1,'exactly one initial engine-initiated public PCK transfer before starter input');
    let initial=rec.pckNetwork[0];
    ensure(initial.method==='GET'&&initial.url===PCK&&initial.phase==='startup'&&initial.initiator?.type==='script'&&initial.type==='Fetch'&&!initial.headers.range&&!initial.failure&&!initial.redirected&&initial.response?.status===200&&initial.response.protocol==='h2'&&!initial.response.fromDiskCache&&!initial.response.fromServiceWorker&&initial.finished&&initial.bytesReceived===EXPECT_SIZE&&initial.bodyLength===EXPECT_SIZE&&initial.bodySHA256===EXPECT_SHA&&initial.bodyExact===true,'missing exact public HTTP2 engine body before first input'); 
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
    const received=rec.pckNetwork;
    if(received.length!==1)throw new Error('Strict public transfer: expected exactly one initial real PCK GET');
    const r=received[0];
    const endWallMs=(r.wallTime+(r.finished?.time-r.time))*1000;
    const proof=Boolean(r.method==='GET' && r.url===PCK && r.phase==='startup'
      && r.initiator?.type==='script' && r.type==='Fetch' && !r.headers.range && !r.failure && !r.redirected
      && r.response?.status===200 && r.response.protocol==='h2' && !r.response.fromDiskCache && !r.response.fromServiceWorker && r.finished
      && r.bytesReceived===EXPECT_SIZE && r.bodyLength===EXPECT_SIZE
      && r.bodySHA256===EXPECT_SHA && r.bodyExact===true
      && Number.isFinite(endWallMs) && endWallMs<=rec.starterPhaseWallMs);
    rec.pckTransferProof={exact:proof,receivedBytes:r.bytesReceived,bodySHA256:r.bodySHA256,completedBeforeStarter:endWallMs<=rec.starterPhaseWallMs};
    if(!proof)throw new Error('Strict public transfer gate: missing exact successful direct HTTPS 200 PCK body proof');
    // Only enter formation after the old natural tutorial route AND strict initial
    // engine body proof. Read-only IDB checks confirm the two earned dogs and no
    // fake or borrowed roster entries.
    await sleep(700);
    const before=await waitSave('earnedM1',s=>s.body.battles===1&&s.body.player.claimed===1&&eq(s.body.player.team,['vang','muc'])&&Object.keys(s.body.player.dogs).length===2);
    const original=before.body.formation.slice();
    ensure(original.length===5&&new Set(original).size===5&&original.every(i=>Number.isInteger(i)&&i>=15&&i<=29),'five distinct canonical positions from natural M1');
    const empty=Array.from({length:15},(_,i)=>i+15).find(i=>!original.includes(i));
    rec.phase='yard-team';await click('yard-team');const initialGrid=await waitVisual('16-team-first-fold',x=>trueGrid(x.im));
    rec.firstFoldCellBackgroundFractions=gridMetrics(initialGrid.im);
    rec.phase='cancel-draft';await click('cell-'+original[0]);await click('cell-'+empty);
    const draft=await snap('17-team-draft-move');
    let cellBox=n=>{let r=nativeGeometry['cell-'+n];return [Math.ceil(r[0]+4),Math.ceil(r[1]+4),Math.floor(r[0]+r[2]-4),Math.floor(r[1]+r[3]-4)]};
    ensure(diff(initialGrid.im,draft.im,cellBox(original[0]))>.04&&diff(initialGrid.im,draft.im,cellBox(empty))>.04,'real source and destination portrait changed in draft');
    await click('cancel-back');await waitVisual('18-cancel-yard',isYard);await sleep(600);
    ensure(eq(await readSave(),before),'cancel leaves entire original envelope and revision unchanged');
    rec.phase='move-swap-guest';await click('yard-team');
    await waitVisual('19-reopen-team-clean',x=>trueGrid(x.im)&&diff(initialGrid.im,x.im,[8,64,312,207])<.04);
    await drag('cell-'+original[0],'cell-'+empty);
    await snap('20-published-drag');
    await click('cell-'+empty);await click('cell-'+original[1]);await snap('21-published-swap');
    let expected=original.slice();expected[0]=original[1];expected[1]=empty;
    const free=Array.from({length:15},(_,i)=>i+15).find(i=>!expected.includes(i));
    const guestOld=expected[4];await click('cell-'+guestOld);await click('cell-'+free);expected[4]=free;
    await snap('22-published-guest-move');
    ensure(eq(await readSave(),before),'drag and tap remain draft until Save');
    rec.phase='formation-save';await click('save-commit');
    const saved=await waitSave('publishedSave',s=>eq(s.body.formation,expected));
    ensure(saved.revision===before.revision+1&&unchangedExceptFormation(saved,before),'single exact save; no battle/receipt/ownership change or borrowed ID');
    await waitVisual('23-team-saved-yard',isYard);
    rec.phase='cold-reload';let reloadResponse=await page.reload({waitUntil:'domcontentloaded',timeout:90000});
    ensure(reloadResponse && [200,304].includes(reloadResponse.status())&&new URL(page.url()).origin===new URL(PUBLIC).origin,'standard browser reload actual public origin');
    const reloadedHtml=await reloadResponse.body();ensure(reloadedHtml.includes(Buffer.from(rec.documentSource))&&reloadedHtml.includes(Buffer.from(rec.documentVersion)),'cold document exact deployed markers');
    await page.waitForFunction(()=>{const el=document.getElementById('status');return !el||el.classList.contains('od-failed')||el.hidden||getComputedStyle(el).display==='none'||getComputedStyle(el).visibility==='hidden'},null,{timeout:120000});
    ensure(!await page.locator('#status.od-failed').count(),'cold reload Godot bootstrap');
    const cold=await waitSave('coldSave',s=>eq(s.body.formation,expected)&&eq(s.body.player.team,before.body.player.team));
    ensure(eq(cold,saved),'same real SaveStore revision and body on standard reload');
    // Story can naturally reappear only if its actual acknowledgment was pending;
    // prior Mực receipt was explicitly acknowledged, so fresh route returns Yard.
    await waitVisual('24-cold-yard',isYard,60000);
    rec.phase='cold-team-confirm';await click('yard-team');
    await waitVisual('25-cold-team',x=>trueGrid(x.im));
    await click('cancel-back');await waitVisual('26-cold-return-yard',isYard);
    rec.phase='next-real-M2';await click('yard-map');
    // Verified actual M2 selected screenshot from attempt 52273587893: map
    // is shorter because the unlocked reward preview adds a second panel.
    const mapM2=await waitVisual('27-next-map-selected',x=>x.m.backGold<.012&&x.m.headerWarm<.08&&x.m.lowerDark>.65&&x.m.ctaMint>.60&&fraction(x.im,[16,145,300,325],warm)>.72&&fraction(x.im,[127,229,167,259],mint)>.40,30000);
    await click('map-fight');
    await waitVisual('28-real-M2-setup',x=>x.m.backGold>.012&&x.m.headerWarm<.20&&x.m.ctaMint>.60&&diff(mapM2.im,x.im,[14,130,306,495])>.45,30000);
    // Exercise actual battle setup: take the first dog exactly from the chosen
    // cell and move to a free cell, then open the real stage Team editor and save.
    // This verifies live dog-to-cell transfer, not merely IDB or UI-grid agreement.
    let stageFree=Array.from({length:15},(_,i)=>i+15).find(i=>!expected.includes(i));
    await drag('setup-point-'+expected[0],'setup-point-'+stageFree);await snap('29-actual-M2-relocation');
    await click('stage-team');
    await waitVisual('30-M2-pending-Team',x=>trueGrid(x.im));
    await click('stage-save');let stageExpected=expected.slice();stageExpected[0]=stageFree;
    const stageSaved=await waitSave('actualM2StageFormation',s=>eq(s.body.formation,stageExpected));
    ensure(unchangedExceptFormation(stageSaved,before),'no extra fight/reward/adoption, actual next-stage relocation and same earned roster');
    await snap('31-M2-stage-save');
    ensure(!rec.fatal.length&&!rec.pageerrors.length&&!rec.failedRequests.length,'runtime/network error after public formation and cold route');
    ensure(rec.snapshots.length===31,'complete actual public framebuffer route');
    rec.formationProof={before:original,saved:expected,stageSaved:stageExpected,revisionBefore:before.revision,revisionSaved:saved.revision,coldRevision:cold.revision,noOtherChanges:true};
    rec.status='PASS';rec.phase='complete';
  }catch(err){
    rec.failure=String(err);
    try {const f=await snap('99-final-observed');rec.partialHeader=headerOnly(f.m);} catch(e){rec.screenshotFailure=String(e);}
    rec.status="FAIL";
  }finally{
    await Promise.allSettled(bodyTasks);
    fs.writeFileSync(path.join(dir,'report.json'),JSON.stringify(rec,null,2)+'\n');
    await ctx.close();
  }
  return rec;
}
(async()=>{
  let browser;
  const summary={browser:null,capabilities:null,cases:[],result:'NOT_RUN',note:'Actual public HTTPS site via standard hosted Chromium software WebGL; one fresh touch emulated profile per matrix job, motion true/false. Natural first battle, recruit, receipt, real formation edit/cancel/drag/save/cold reload and next-stage setup. No state injection; read-only save observation. No proxy, request interception, TLS bypass, public mutation or physical Android certification.'};
  try{
    // Explicit software renderer for the user's own public game only. No TLS/auth/security bypass.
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
    const motion=process.env.OD_MOTION;if(!['reduce','no-preference'].includes(motion))throw Error('One isolated requested motion mode');
    for(const reduce of [motion]){
      summary.cases.push(await runCase(browser,'public','touch',reduce));
    }
    const cand=summary.cases;
    const candidatesPassed=cand.length===1&&cand.every(x=>x.status==='PASS'&&x.mapClicked&&!x.fatal.length&&!x.pageerrors.length&&!x.failedRequests.length&&x.snapshots.length===31&&x.formationProof?.noOtherChanges===true&&x.pckTransferProof?.exact===true&&typeof x.actualMediaReduce==='boolean');
    summary.verdict={candidatePassed:candidatesPassed,
      actualReleasePasses:cand.filter(x=>x.variant==='public'&&x.status==='PASS').length,
      actualTouchPasses:cand.filter(x=>x.input==='touch'&&x.status==='PASS').length};
    summary.result=candidatesPassed?'PASS_ACTUAL_PUBLIC_TOUCH_GAMEPLAY':'FAIL_OR_INCONCLUSIVE';
    if(summary.result!=='PASS_ACTUAL_PUBLIC_TOUCH_GAMEPLAY')process.exitCode=1;
  }catch(err){summary.failure=String(err.stack||err);summary.result='FAIL_OR_INCONCLUSIVE';process.exitCode=1;}
  finally{
    fs.writeFileSync(path.join(out,'summary.json'),JSON.stringify(summary,null,2)+'\n');
    console.log('ACTUAL_WEB_AB',JSON.stringify({result:summary.result,capabilities:summary.capabilities,verdict:summary.verdict,cases:summary.cases.map(x=>({id:x.id,status:x.status,phase:x.phase,failure:x.failure}))}));
    if(browser)await browser.close();
  }
})();
