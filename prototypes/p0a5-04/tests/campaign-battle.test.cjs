// Test the real mount/DOM event wiring and frame accumulator with a deterministic minimal DOM.
// This is not a browser layout or real touch test.
'use strict';
const assert=require('node:assert/strict');
const path=require('node:path');
class El{
  constructor(tag){this.tag=tag;this.children=[];this.dataset={};this.style={setProperty:(k,v)=>{this.style[k]=v;}};this.attrs={};this.className='';this.events={};
    this.classList={toggle:(k,on)=>{let ks=new Set(this.className.split(' ').filter(Boolean));if(on)ks.add(k);else ks.delete(k);this.className=[...ks].join(' ');}};
  }
  get firstChild(){return this.children[0];}
  append(...els){for(const e of els){e.parentNode=this;this.children.push(e);}}
  replaceChildren(...els){for(const e of this.children)e.parentNode=null;this.children=[];this.append(...els);}
  replaceWith(e){const p=this.parentNode,i=p.children.indexOf(this);p.children[i]=e;e.parentNode=p;this.parentNode=null;}
  setAttribute(k,v){this.attrs[k]=v;}
  remove(){const p=this.parentNode;if(!p)return;p.children=p.children.filter(a=>a!==this);this.parentNode=null;}
  addEventListener(n,cb){this.events[n]=cb;}
  focus(){this.focussed=true;}
  querySelector(s){
    const match=e=>s[0]==='.'?e.className.split(' ').includes(s.slice(1)):
      /^\[data-action=".*"\]$/.test(s)?e.dataset.action===s.slice(14,-2):e.tag===s;
    for(const e of this.children){if(match(e))return e;const below=e.querySelector(s);if(below)return below;}
    return null;
  }
  click(){this.events.click?.();}
}
let clock=0,n=0,pending=new Map();
global.document={createElement:tag=>new El(tag),hidden:false,currentScript:{src:'file://'+path.join(__dirname,'mvp-battle.js')}};
global.performance={now:()=>clock};
global.requestAnimationFrame=cb=>{pending.set(++n,cb);return n;};
global.cancelAnimationFrame=id=>pending.delete(id);
require(require('node:fs').existsSync(path.join(__dirname,'../campaign/battle.js'))?'../campaign/battle.js':'../dist/campaign/battle.js');
const b=global.ODMVPBattle,E=require(require('node:fs').existsSync(require('node:path').join(__dirname,'../campaign/economy.js'))?'../campaign/economy.js':'../dist/campaign/economy.js');
const roster=E.ROSTER.slice(0,5);
const click=(host,a)=>{const node=host.querySelector('[data-action="'+a+'"]');assert.ok(node,'missing '+a);node.click();};
function frames(ms,hidden=false){document.hidden=hidden;try{for(let t=0;t<ms;t+=10){clock+=10;const cur=[...pending.values()];pending.clear();cur.forEach(f=>f(clock));}}finally{document.hidden=false;}}
const early=b.stages[0].id,hold=b.stages[1].id,boss=b.stages.at(-1).id;
function run(stageId,squad,speed,formation=b.standard,exercise=false){
 const host=new El('main'), results=[], starts=[], claims=[];
 const h=b.mount(host,{stageId,squad,formation,onStart:x=>starts.push(x),onResult:x=>results.push(x),onFormationChange:x=>claims.push(x)});
 if(exercise){click(host,'portrait0');click(host,'cell23');assert.equal(claims.at(-1)[0],23);
   click(host,'portrait0');click(host,'cell16');assert.deepEqual(claims.at(-1).slice(0,2),[16,23]);
   click(host,'reset');assert.deepEqual(h.getFormation(),b.standard);}
 click(host,'start');assert.equal(starts[0].stageId,stageId);assert.deepEqual(starts[0].squadIds,squad.map(u=>u.id));click(host,'speed'+speed);
 if(exercise){frames(880);click(host,'pause');const hold=host.querySelector('.od-b-clock').textContent;frames(2000);
 assert.equal(host.querySelector('.od-b-clock').textContent,hold);click(host,'pause');frames(900,true);assert.equal(host.querySelector('.od-b-clock').textContent,hold);}
 frames(91000/speed+1500);
 assert.equal(results.length,1);assert.equal(starts.length,1);h.destroy();assert.equal(host.children.length,0);
 return results[0];
}
assert.deepEqual(b.stages.map(s=>s.id),E.STAGE_ORDER);
assert.equal(new Set(b.stages.map(s=>s.regionId)).size,3);assert.equal(b.stages.filter(s=>s.boss).length,1);
assert.throws(()=>b.simulate(early,roster.slice(1)),/đúng năm/);
assert.throws(()=>b.simulate(early,roster.map(u=>({...u,id:0}))),/một cá thể/);
assert.throws(()=>b.simulate(early,roster,[9,16,17,18,19]),/Đội hình/);
const speedProof=[];
for(const s of b.stages){
 const expected=b.simulate(s.id,roster);
 for(const speed of [1,2,4])assert.deepEqual(run(s.id,roster,speed,b.standard,s.id===early&&speed===1),expected);
 speedProof.push({stage:s.id,outcome:expected.outcome,seconds:expected.detail.seconds,turns:expected.turns});
}
const holdWin=b.simulate(hold,roster);
assert.equal(holdWin.reason,'hold-target');assert.equal(holdWin.detail.objective.allyMs,20000);
const contestant=roster.map(u=>({...u,health:1100,power:1,speed:120}));
const draw=b.simulate(hold,contestant,[15,16,17,18,19]);
assert.equal(draw.outcome,'draw');assert.equal(draw.detail.seconds,90);
assert.equal(draw.reason,'hold-timeout');
assert.ok(draw.detail.objective.stakes.every(s=>s.contested));
assert.deepEqual(run(hold,contestant,4,[15,16,17,18,19]),draw);
const balanced=[
 ['Vàng','vang-battle',148,26,109,1],['Mực','border-collie',160,27,99,1],['Mây','siberian-husky',153,26,104,1],['Bắp','golden-retriever',123,25,117,3],['Bơ','pembroke-corgi',128,23,115,3]
].map(([name,art,health,power,speed,range],i)=>({id:i,name,art,health,power,speed,range}));
const heldBeforeElimination=b.simulate(hold,balanced);
assert.equal(heldBeforeElimination.outcome,'won');assert.ok(heldBeforeElimination.detail.finalHp.slice(5).some(hp=>hp>0));
assert.equal(b.simulate(hold,balanced,[29,23,22,28,24]).outcome,'lost');
const rb=b.simulate(boss,roster,[15,16,17,18,19]);const bossTypes=rb.detail.trace.filter(x=>x[1]===5).map(x=>x[4]);
assert.ok(bossTypes.indexOf('windup')<bossTypes.indexOf('splash'));
assert.ok(rb.detail.trace.some(x=>x[4]==='splash'&&x[5].length>0));
const host=new El('main');let permitted=false,retreated=0,backCalls=0,startCalls=0;
b.mount(host,{stageId:early,squad:roster,onStart(){startCalls++;return permitted},onRetreat(){retreated++},onBack(result){assert.ok(result.retreated);backCalls++}});
click(host,'start');assert.equal(host.querySelector('.od-b-wrap').dataset.mode,'setup');permitted=true;click(host,'start');frames(1000);
click(host,'retreat');click(host,'stay');assert.equal(backCalls,0);
click(host,'retreat');click(host,'leave');assert.equal(startCalls,2);assert.equal(retreated,1);assert.equal(backCalls,1);
b.mount(host,{stageId:early,squad:roster,onBack(result){assert.equal(result.started,false);assert.equal(result.retreated,false);backCalls++}});
click(host,'back');assert.equal(retreated,1);assert.equal(backCalls,2);
let state=E.fresh(0);
function doer(type,o={}){const a=E.dispatch(state,{type,...o},0);assert.ok(a.ok,type+' '+a.reason);state=a.state;return a.event;}
doer('adopt');doer('feed',{id:'vang'});doer('settlePrologue',{outcome:'won'});doer('claimPrologue');
for(const id of roster.slice(1).map(x=>x.id))doer('recruit',{id});
const fullPath=[];
for(const stage of b.stages){
 if(stage.id===hold){
   const failed=doer('beginStage',{stage}),r=run(stage.id,failed.team,4,[28,26,15,24,20]);
   assert.equal(r.outcome,'lost');assert.equal(r.detail.seconds,90);
   doer('settleStage',{stage:stage.id,token:failed.token,outcome:r.outcome});
   assert.equal(state.pendingStage,null);
   const retry=run(stage.id,failed.team,4,b.standard);
   assert.equal(retry.outcome,'won');assert.equal(retry.detail.seconds,53.4);
 }
 const ev=doer('beginStage',{stage});const r=b.simulate(stage.id,ev.team);
 assert.equal(r.outcome,'won',stage.id);assert.deepEqual(r.detail.squadIds,state.team);
 doer('settleStage',{stage:stage.id,token:ev.token,outcome:r.outcome});
 const claim=doer('claimStage',{stageId:stage.id});
 assert.equal(claim.gear,stage.gearId);
 assert.equal(E.dispatch(state,{type:'claimStage',stageId:stage.id},0).ok,false);
 fullPath.push({id:stage.id,seconds:r.detail.seconds,food:state.wallet.rice,coins:state.wallet.coins});
 if(stage.id===early){doer('recruit',{id:'pug'});doer('equip',{id:'vang',itemId:'red-collar'});}
 if(stage.id===hold){doer('equip',{id:'golden',itemId:'cloth-band'});for(const id of state.team)doer('train',{id});}
 if(stage.id==='bo-muong'){doer('equip',{id:'milo',itemId:'soft-paws'});for(const id of state.team)doer('train',{id});}
 if(stage.id==='ben-nuoc'){doer('equip',{id:'vang',itemId:'guard-band'});for(const id of state.team){doer('feed',{id});doer('train',{id});}}
}
assert.equal(state.cleared.length,5);assert.equal(state.owned.length,6);assert.equal(state.team.length,5);
const replay=doer('beginStage',{stage:b.stages[0]});
doer('settleStage',{stage:early,token:replay.token,outcome:'won'});
assert.equal(state.pendingStage,null);
console.log(JSON.stringify({speedProof,fullPath,holdWinBeforeElimination:{seconds:heldBeforeElimination.detail.seconds,enemySurvivors:heldBeforeElimination.detail.finalHp.slice(5).filter(Boolean).length},holdDraw90:{seconds:draw.detail.seconds,stakeStates:draw.detail.objective.stakes},bossTypes,checks:'3 regions, all 5 stages and 3 RAF speeds exact against pure sim; hold with enemy alive, formation loss, hold-timeout tie, boss telegraph and real splash; paid/denied start, retreat/stay/back, inventory+team+loot and duplicate claim/replay checks'},null,2));
