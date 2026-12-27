'use strict';
// A real headed game is not emulated here. Every gameplay input is a physical tap; readSave
// observes only already-committed receipts. No JS/WASM test hooks, synthetic achievements,
// or storage mutation after the single old-save hydration before Godot starts.
const {readSave,mintRow}=require('../c13-independent/physical-route.cjs');
const {PNG}=require('pngjs');
const chk=(x,n)=>{if(!x)throw Error(n)};
async function play({page,ss,result,mode}){
 const wait=m=>page.waitForTimeout(m), tap=async(x,y)=>{await page.touchscreen.tap(x,y);await wait(500)};
 const until=async(pred,label)=>{for(let i=0;i<360;i++){const s=await readSave(page);if(pred(s))return s;await wait(330)}throw Error('persisted transition missing: '+label)};
 let start=await readSave(page),team=start.team.join(','),dogs=start.dogs.slice().sort(),dom=start.dom;
 chk(start.claimed===82&&start.battles===5&&team==='vang,muc,milo,bap,lap'&&dogs.length===11&&start.dom&&start.dom.level===26,'unmatched authentic M82 save');
 const keep=s=>chk(s.team.join(',')===team&&JSON.stringify(s.dogs.slice().sort())===JSON.stringify(dogs)&&JSON.stringify(s.dom)===JSON.stringify(dom),'old party, roster or Đốm changed');
 const log=result.physicalCampaign=[];let a=start;
 async function fight(n,replay=false){
   const label=(replay?'replay-':'')+'M'+n;
   const before=await readSave(page);chk(before.claimed===(replay?n:n-1),label+' wrong source frontier');
   await tap(271,480);await ss(label+'-map');
   await tap(179,536);await ss(label+'-setup');
   await tap(203,536);await wait(900);await ss(label+'-live');
   const after=await until(s=>s.battles===before.battles+1,label+' real result');keep(after);
   if(after.claimed!==n){await ss(label+'-unwon');throw Error(label+' no authentic first clear, pending diagnosis; do not fudge balance')}
   let row=0;for(let i=0;i<15&&!row;i++){row=mintRow(PNG.sync.read(await page.screenshot()));if(!row)await wait(450)}
   if(!row){await ss(label+'-undetected-cta');throw Error(label+' result button not found')}
   await ss(label+'-result');log.push({label,before,after,row});await tap(86,row);await ss(label+'-yard');return after;
 }
 const reload=async(n)=>{const bef=await readSave(page);await page.reload({waitUntil:'load'});await wait(7000);await ss('M'+n+'-cold-reload');let s=await readSave(page);keep(s);chk(s.claimed===n&&s.battles===bef.battles&&JSON.stringify(s.seen)===JSON.stringify(bef.seen),'cold reload lost or added progress');return s};
 if(mode==='base'){
  chk(start.seen.includes('story:dom'),'base rehearsal requires accepted M82 story');
  await reload(82);a=await fight(82,true);
  chk(a.claimed===82&&a.dogs.length===start.dogs.length&&a.battles===start.battles+1,'baseline replay mutated roster/frontier');
  result.routeStatus='PATCH019_BASELINE_COLD_M82_REAL_REPLAY';result.campaignFinal=a;return;
 }
 chk(start.seen.includes('story:dom'),'C14 journey needs genuine 019 post-receipt start');
 const last=mode==='m83'?83:86;
 for(let n=83;n<=last;n++){a=await fight(n)}
 if(mode==='full'){
  await tap(276,88);await wait(600);await ss('M86-first-receipt');await tap(162,536);await wait(600);await ss('M86-receipt-acknowledged');
  const pre=await readSave(page);chk(pre.claimed===86&&pre.battles===9&&pre.seen.includes('epilogue:vuon-den-sang'),'first-pass M86 receipt or acknowledged epilogue wrong');keep(pre);
  await reload(86);a=await fight(86,true);chk(a.claimed===86&&a.battles===10&&JSON.stringify(a.seen)===JSON.stringify(pre.seen),'M86 replay duplicated story/frontier');keep(a);
 }
 result.campaignFinal=a;result.routeStatus=mode==='full'?'C14_M83_THROUGH_M86_COLD_RELOAD_REPLAY':'C14_M83_FIRST_CLEAR';
}
module.exports={play};