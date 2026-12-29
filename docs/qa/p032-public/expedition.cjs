'use strict';
// Independent actual Godot Web test. The only writes to IndexedDB outside
// the game occur on a new QA origin BEFORE the engine starts: a genuine M90
// fixture and locale preference. Combat, receipt, and future writes are real.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),http=require('node:http');
const {chromium}=require('playwright');const {PNG}=require('pngjs');
const [dist,fixture,geometryFile,out,language,dimension,input]=process.argv.slice(2);
if(!dist||!fixture||!geometryFile||!out||!['vi','en'].includes(language)||!['touch','mouse'].includes(input))throw Error('dist fixture geometry out vi|en WxH touch|mouse');
const [width,height]=dimension.split('x').map(Number);
if(![320,412].includes(width)||![568,915].includes(height))throw Error('Use a verified physical native geometry');
const sha=b=>crypto.createHash('sha256').update(b).digest('hex'),seed=fs.readFileSync(fixture),env=JSON.parse(seed),old=JSON.parse(env.body),geom=JSON.parse(fs.readFileSync(geometryFile)),pck=fs.readFileSync(path.join(dist,'index.pck')),expectedPck=sha(pck);
const check=(a,m)=>{if(!a)throw Error(m)};
check(env.version===5&&old.player.claimed===90&&old.player.seen.includes('epilogue:bua-com-chung')&&!old.player.expedition,'Requires genuine acknowledged old M90 save');
check(env.checksum===sha(Buffer.from('5\n'+env.revision+'\n'+env.body)),'Seed checksum');
fs.mkdirSync(out,{recursive:true});
const proof={fixtureSHA:sha(seed),geometrySHA:sha(fs.readFileSync(geometryFile)),PCKSHA:expectedPck,PCKbytes:pck.length,language,input,width,height,pck:[],screens:[],actions:[],errors:[],transfers:[]};
const mime={'.html':'text/html; charset=utf-8','.js':'text/javascript','.png':'image/png','.bin':'application/octet-stream','.pck':'application/octet-stream'};
const server=http.createServer((req,res)=>{
 const target=new URL(req.url,'http://127.0.0.1').pathname;
 if(target==='/qa-seed'){res.writeHead(200,{'content-type':'text/html'});res.end('<!doctype html><title>Private QA</title>');return}
 if(!/^\/[a-zA-Z0-9_.-]+$/.test(target)){res.writeHead(404);res.end();return}
 const f=path.join(dist,target.slice(1));if(!fs.existsSync(f)){res.writeHead(404);res.end();return}
 const stat=fs.statSync(f);res.writeHead(200,{'content-type':mime[path.extname(f)]||'application/octet-stream','content-length':stat.size,'cache-control':'no-store'});
 const stream=fs.createReadStream(f);if(target==='/index.pck'){const h=crypto.createHash('sha256'),t={method:req.method,bytes:0,size:stat.size,finished:false};proof.transfers.push(t);stream.on('data',b=>{h.update(b);t.bytes+=b.length});stream.on('end',()=>{t.sha=h.digest('hex')});res.on('finish',()=>{t.finished=true;t.done=Date.now()})}
 stream.pipe(res);
});
let browser;
(async()=>{try {
 const url='https://overdogs-playtest.milo-5238.chatgpt.site'; proof.target=url;
 browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});proof.browser=browser.version();
 const context=await browser.newContext({viewport:{width,height},screen:{width,height},deviceScaleFactor:1,isMobile:input==='touch',hasTouch:input==='touch',locale:language==='vi'?'vi-VN':'en-US',reducedMotion:'reduce'});
 const page=await context.newPage();
 page.on('pageerror',e=>proof.errors.push(String(e)));
 page.on('console',m=>{if(m.type()==='error'||/SCRIPT ERROR|null function|RuntimeError|memory access out of bounds|was freed or unreferenced while a signal/i.test(m.text()))proof.errors.push(m.text())});
 page.on('requestfailed',r=>proof.errors.push(r.url()+' '+JSON.stringify(r.failure())));
 await page.goto(url+'/index.icon.png');
 proof.gpu=await page.evaluate(()=>{const gl=document.createElement('canvas').getContext('webgl2');const e=gl?.getExtension('WEBGL_debug_renderer_info');return {webgl2:!!gl,renderer:e?gl.getParameter(e.UNMASKED_RENDERER_WEBGL):null}});
 check(proof.gpu.webgl2,'Actual browser WebGL2 required');
 await page.evaluate(({seed,language})=>new Promise((yes,no)=>{const req=indexedDB.open('/userfs',21);req.onerror=()=>no(req.error);req.onupgradeneeded=()=>{const s=req.result.createObjectStore('FILE_DATA');s.createIndex('timestamp','timestamp',{unique:false})};req.onsuccess=()=>{const db=req.result,tx=db.transaction('FILE_DATA','readwrite'),s=tx.objectStore('FILE_DATA'),t=new Date('2026-12-27T00:00:00Z'),base='/userfs/godot/app_userdata/OverDogs';for(const d of ['/userfs/godot','/userfs/godot/app_userdata',base,base+'/save'])s.put({timestamp:t,mode:16877},d);s.put({timestamp:t,mode:33188,contents:new Uint8Array(seed)},base+'/save/save.json');s.put({timestamp:t,mode:33188,contents:new TextEncoder().encode('[display]\n\nlanguage="'+language+'"\n')},base+'/locale.cfg');tx.oncomplete=()=>{db.close();yes(true)};tx.onerror=()=>no(tx.error)}}),{seed:Array.from(seed),language});
 const cdp=await context.newCDPSession(page);await cdp.send('Network.enable',{maxTotalBufferSize:125000000,maxResourceBufferSize:35000000});
 const reqs=new Map(),bodyJobs=[];
 cdp.on('Network.requestWillBeSent',e=>{if(new URL(e.request.url).pathname!='/index.pck')return;const t={method:e.request.method,redirect:!!e.redirectResponse,initiator:e.initiator.type,type:e.type,bytes:0};proof.pck.push(t);reqs.set(e.requestId,t)});
 cdp.on('Network.responseReceived',e=>{const t=reqs.get(e.requestId);if(t){t.status=e.response.status;t.cache=e.response.fromDiskCache;t.worker=e.response.fromServiceWorker;t.contentLength=Object.entries(e.response.headers).find(([k])=>k.toLowerCase()==='content-length')?.[1]}});
 cdp.on('Network.dataReceived',e=>{const t=reqs.get(e.requestId);if(t)t.bytes+=e.dataLength});
 cdp.on('Network.loadingFailed',e=>{const t=reqs.get(e.requestId);if(t)t.failure=e.errorText});
 cdp.on('Network.loadingFinished',e=>{const t=reqs.get(e.requestId);if(t){t.finished=Date.now();bodyJobs.push(cdp.send('Network.getResponseBody',{requestId:e.requestId}).then(o=>{const b=Buffer.from(o.body,o.base64Encoded?'base64':'utf8');t.bodySize=b.length;t.bodySHA=sha(b)}).catch(e=>{t.bodyError=String(e)}))}});
 const store=async()=>page.evaluate(()=>new Promise((yes,no)=>{const q=indexedDB.open('/userfs',21);q.onerror=()=>no(q.error);q.onsuccess=()=>{const db=q.result,tx=db.transaction('FILE_DATA','readonly'),g=tx.objectStore('FILE_DATA').get('/userfs/godot/app_userdata/OverDogs/save/save.json');g.onerror=()=>no(g.error);g.onsuccess=()=>{const e=JSON.parse(new TextDecoder().decode(g.result.contents));db.close();yes({version:e.version,revision:e.revision,checksum:e.checksum,state:JSON.parse(e.body)})}}}));
 const wait=ms=>page.waitForTimeout(ms);
 const snap=async label=>{const buf=await page.screenshot({path:path.join(out,label+'.png')});const png=PNG.sync.read(buf);check(png.width===width&&png.height===height,'Physical framebuffer mismatch');proof.screens.push({label,sha:sha(buf),width,height,wall:Date.now()})};
 const waitBoot=async()=>{await page.waitForFunction(()=>{const c=document.querySelector('canvas'),s=document.querySelector('#status');return c&&c.offsetWidth>0&&(!s||getComputedStyle(s).display==='none'||getComputedStyle(s).visibility==='hidden')},{},{timeout:90000});await wait(1800)};
 const checkTransfers=async expected=>{await Promise.all(bodyJobs);check(proof.pck.length===expected,'PCK request count');for(const t of proof.pck)check(t.method==='GET'&&t.initiator==='script'&&t.type==='Fetch'&&t.status===200&&!t.cache&&!t.worker&&!t.redirect&&!t.failure&&t.bytes===pck.length&&Number(t.contentLength)===pck.length&&t.bodySize===pck.length&&t.bodySHA===expectedPck&&t.finished,'Full PCK GET not verified '+JSON.stringify(t));for(const t of proof.transfers)check(t.method==='GET'&&t.finished&&t.bytes===pck.length&&t.sha===expectedPck,'Full server PCK response not verified')};
 const point=label=>{const g=geom[label];check(g?.physical?.length===4,'Native geometry missing '+label);const [x,y,w,h]=g.physical;const a=Math.round(x+w/2),b=Math.round(y+h/2);check(a>=0&&a<width&&b>=0&&b<height&&w>=15&&h>=15,'Offscreen native geometry '+label);return [a,b]};
 const tap=async(label,screen=null)=>{const [x,y]=point(label);if(input==='touch')await page.touchscreen.tap(x,y);else await page.mouse.click(x,y);proof.actions.push({label,x,y});await wait(650);if(screen)await snap(screen)};
 const waitSave=async predicate=>{for(let i=0;i<300;i++){try{const s=await store();if(predicate(s))return s}catch(e){}await wait(350)}throw Error('Actual receipt not observed')};
 const same=(a,b)=>JSON.stringify(a)===JSON.stringify(b);
 const unchanged=(a,b,dRice,dStone,clear)=>{const x=JSON.parse(JSON.stringify(a.state)),y=JSON.parse(JSON.stringify(b.state));check(y.player.rice===x.player.rice+dRice&&y.player.stone===x.player.stone+dStone,'Wallet delta');check(y.player.expedition?.seed===20261228&&y.player.expedition?.rules_version===1&&y.player.expedition?.cleared===clear&&b.version===6&&y.version===6,'v6 watermark');for(const p of [x,y]){delete p.version;delete p.player.rice;delete p.player.stone;delete p.player.expedition}check(same(x,y),'Campaign/roster/day/formation mutated')};
 const html=await page.goto(url+'/?qa=release032',{waitUntil:'load'});check(html.ok(),'public html response');check(await page.locator('meta[name="overdogs-source"]').getAttribute('content')==='c856a29681ec9b20d2482e71e0a7ec44ace81215','wrong public commit');check(await page.locator('meta[name="overdogs-version"]').getAttribute('content')==='29.12.2026-patch003','wrong public version');await waitBoot();await snap('01-yard');await checkTransfers(1);
 const before=await store();proof.before=before;check(before.version===5&&before.state.player.claimed===90&&!before.state.player.expedition,'Old v5 boot without migration');
 await tap('yard-entry-modes','yard-entry-modes');await tap('yard-entry','02-preview-wave1');await tap('preview-start','03-setup-wave1');const pre=await store();check(same(pre,before),'Preview wrote wallet or save');
 // One real UI drag from saved cell to another legal unoccupied cell. It must
 // not alter the campaign's persisted formation.
 const centers=new Map(geom.board.centres.map(v=>[v[0],[v[1],v[2]]]));const from=centers.get(before.state.formation[0]),to=centers.get(17);check(from&&to&&!before.state.formation.includes(17),'Drag geometry');
 if(input==='touch'){await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:from[0],y:from[1],id:1}]});await wait(80);for(let i=1;i<=6;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:from[0]+(to[0]-from[0])*i/6,y:from[1]+(to[1]-from[1])*i/6,id:1}]});await wait(50)}await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]})} else {await page.mouse.move(...from);await page.mouse.down();await page.mouse.move(...to,{steps:6});await page.mouse.up()}
 proof.actions.push({drag:{from,to}});await wait(400);await snap('04-arranged-wave1');check(same(await store(),before),'Setup changed saved formation');
 await tap('battle-start');await wait(1200);await snap('05-live-wave1');
 const w1=await waitSave(s=>s.state.player.expedition?.cleared===1);unchanged(before,w1,470,3,1);proof.wave1=w1;await wait(1800);await snap('06-result-wave1');
 await tap('saved-result-next','07-setup-wave2');check(same(await store(),w1),'Next setup wrote extra reward');
 await tap('battle-start');await wait(1200);await snap('08-live-wave2');const w2=await waitSave(s=>s.state.player.expedition?.cleared===2);unchanged(before,w2,960,6,2);proof.wave2=w2;await wait(1800);await snap('09-result-wave2');
 await tap('result-yard','10-yard-after-two');await snap('11-yard-saved');check(same(await store(),w2),'Yard revisiting changed saved reward');
 await page.reload({waitUntil:'load'});await waitBoot();await snap('12-cold-yard');const cold=await store();proof.cold=cold;check(same(cold.state,w2.state)&&cold.revision>=w2.revision,'Cold v6 regression');
 await tap('resume-yard-entry-modes','resume-yard-entry-modes');await tap('resume-yard-entry','13-cold-wave3-preview');check(same((await store()).state,cold.state),'Cold preview granted');
 await checkTransfers(2);check(proof.errors.length===0,'Console/page/network errors '+JSON.stringify(proof.errors));proof.verdict='PASS';
 } catch(e) {proof.verdict='FAIL';proof.error=String(e.stack||e);process.exitCode=1;} finally{if(browser)await browser.close();if(server.listening)server.close();fs.writeFileSync(path.join(out,'receipt.json'),JSON.stringify(proof,null,2)+'\n');console.log(proof.verdict,proof.error||'',proof.screens.length,'frames')} })();

