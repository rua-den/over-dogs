'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const E=require(require('node:fs').existsSync(require('node:path').join(__dirname,'../campaign/economy.js'))?'../campaign/economy.js':'../dist/campaign/economy.js');
const t=1700000000000;
const stages=E.STAGE_ORDER.map((id,i)=>({id,costFood:1,winFood:[4,5,5,6,10][i],winCoins:[12,18,24,30,55][i],gearId:['red-collar','cloth-band','soft-paws','guard-band','field-vest'][i]}));
const ram=()=>{const data=new Map;return {getItem:k=>data.has(k)?data.get(k):null,setItem:(k,v)=>data.set(k,String(v))};};
function ok(s,type,fields={},now=t){
  const r=E.dispatch(s,{type,...fields},now);
  assert.equal(r.ok,true,`${type} should succeed, got ${r.reason}`);
  assert.equal(E.valid(r.state),true,`${type} keeps save valid`);
  return r;
}
function fail(s,type,reason,fields={},now=t) {
  const snapshot=JSON.stringify(s);
  const r=E.dispatch(s,{type,...fields},now);
  assert.equal(r.ok,false);assert.equal(r.reason,reason);assert.equal(r.state,s);
  assert.equal(JSON.stringify(s),snapshot);
}
function preCampaign() {
  let s=E.fresh(t);
  for(const [type,obj] of [['tutorialSeen'],['adopt',{name:'Lá'}],['feed',{id:'vang'}],
    ['settlePrologue',{outcome:'won'}],['claimPrologue']]) s=ok(s,type,obj).state;
  for(const id of ['collie','milo','golden','dachshund'])s=ok(s,'recruit',{id}).state;
  return s;
}
function battle(s,stage,outcome='won',now=t){
  const b=ok(s,'beginStage',{stage},now);
  const r=ok(b.state,'settleStage',{stage,outcome,token:b.event.token},now);
  return {begin:b,result:r};
}
function first(s=preCampaign(),now=t){
  return ok(battle(s,stages[0],'won',now).result.state,'claimStage',{stageId:stages[0].id},now).state;
}

test('new puppy is alone, tutorial/rename and real case gate',()=>{
  let s=E.fresh(t);
  assert.deepEqual(s.owned,['vang']);assert.deepEqual(s.team,['vang']);assert.equal(s.wallet.rice,1);
  fail(s,'feed','not-owned',{id:'vang'});
  fail(s,'beginStage','prologue-locked',{stage:stages[0]});
  s=ok(s,'adopt',{name:'Mầm'}).state;
  assert.equal(s.name,'Mầm');
  fail(s,'settlePrologue','must-feed',{outcome:'won'});
  assert.equal(ok(s,'feed',{id:'vang'}).state.fed,true);
});
test('prologue loss free, reward claim exactly once, recruit separate',()=>{
  let s=ok(E.fresh(t),'adopt').state;s=ok(s,'feed',{id:'vang'}).state;
  s=ok(s,'settlePrologue',{outcome:'lost'}).state;
  assert.equal(s.wallet.rice,0);
  fail(s,'recruit','prologue-locked',{id:'collie'});
  s=ok(s,'settlePrologue',{outcome:'won'}).state;
  assert.equal(s.wallet.rice,0);assert.equal(s.prologue,'pending');
  s=ok(s,'claimPrologue').state;assert.equal(s.wallet.rice,3);assert.deepEqual(s.owned,['vang']);
  fail(s,'claimPrologue','nothing-to-claim');
  fail(s,'settlePrologue','already-settled',{outcome:'won'});
});
test('five authored team slots and locked campaign stage order',()=>{
  let s=preCampaign();
  assert.equal(s.owned.length,5);assert.equal(E.ROSTER.length,6);
  fail(s,'team','bad-team',{ids:['vang','vang']});
  fail(s,'team','bad-team',{ids:['vang','pug']});
  fail(s,'recruit','campaign-locked',{id:'pug'});
  fail(s,'beginStage','stage-locked',{stage:stages[2]});
  s=ok(s,'team',{ids:['vang']}).state;
  fail(s,'beginStage','need-five',{stage:stages[0]});
});
test('one rice per attempt; loss has no extra cost; stale token rejected',()=>{
  const s=preCampaign();
  const b=battle(s,stages[0],'lost');
  assert.equal(b.begin.state.wallet.rice,2);
  assert.equal(b.result.state.wallet.rice,2);
  fail(b.result.state,'settleStage','stale-result',{stage:stages[0],outcome:'won',token:b.begin.event.token});
  const c=ok(b.result.state,'beginStage',{stage:stages[0]});
  assert.notEqual(c.event.token,b.begin.event.token);
  fail(c.state,'settleStage','stale-result',{stage:stages[1],outcome:'won',token:c.event.token});
});
test('campaign reward does not credit until claim; replay and reload never duplicate',()=>{
  const start=preCampaign();
  const b=battle(start,stages[0]);
  assert.equal(b.result.state.wallet.rice,2);assert.equal(b.result.state.wallet.coins,0);
  fail(b.result.state,'beginStage','reward-pending',{stage:stages[0]});
  fail(b.result.state,'claimStage','nothing-to-claim',{stageId:stages[2].id});
  const m=ram();assert.equal(E.save(b.result.state,m),true);
  const r=ok(E.load(m,t).state,'claimStage',{stageId:stages[0].id});
  assert.equal(r.event.rice,4);assert.equal(r.event.coins,12);
  assert.equal(r.event.gear,'red-collar');assert.equal(r.event.unlockedLand,true);
  assert.equal(r.state.wallet.rice,6);
  assert.equal(r.state.land.stageId,stages[0].id);
  assert.equal(E.save(r.state,m),true);
  const read=E.load(m,t).state;
  fail(read,'claimStage','nothing-to-claim');
  const replay=battle(read,stages[0]).result;
  assert.equal(replay.event.previouslyCleared,true);
  assert.equal(replay.event.pending,false);
  assert.equal(replay.state.wallet.coins,12);
});
test('first clear pays for true sixth recruit; six never field together',()=>{
  let s=first();s=ok(s,'recruit',{id:'pug'}).state;
  assert.equal(s.owned.length,6);assert.equal(s.team.length,5);assert.equal(s.wallet.coins,2);
  fail(s,'team','bad-team',{ids:s.owned});
  s=ok(s,'team',{ids:['vang','collie','milo','golden','pug']}).state;
  const b=ok(s,'beginStage',{stage:stages[1]});
  assert.deepEqual(b.event.team.map(x=>x.id),s.team);
});
test('ten real items and clamped training affect the battle stats snapshot',()=>{
  let s=first();assert.equal(E.GEAR.length,10);
  const before=E.stats(s,'vang');assert.equal(before.health,155);
  s=ok(s,'equip',{id:'vang',itemId:'red-collar'}).state;
  assert.equal(E.stats(s,'vang').health,before.health+14);
  s=ok(s,'buyGear',{itemId:'reed-collar'}).state;
  s=ok(s,'equip',{id:'vang',itemId:'reed-collar'}).state;
  assert.equal(s.gear['red-collar'],null);
  assert.equal(E.stats(s,'vang').speed,before.speed+7);
  s=ok(s,'train',{id:'vang'}).state;
  const battleVang=ok(s,'beginStage',{stage:stages[1]}).event.team[0];
  assert.equal(battleVang.health,before.health+8+6);assert.equal(battleVang.power,before.power+2);
  assert.equal(battleVang.name,'Lá');assert.equal(battleVang.range,1);
});
test('free recovery when empty; never hunger death or negative food',()=>{
  let s=preCampaign();
  for(let i=0;i<3;i++)s=battle(s,stages[0],'lost').result.state;
  assert.equal(s.wallet.rice,0);
  fail(s,'beginStage','not-enough-rice',{stage:stages[0]});
  s=ok(s,'gather').state;assert.equal(s.wallet.rice,2);assert.equal(s.owned.length,5);
  fail(s,'gather','rice-not-empty');
});
test('territory preview/committed claim, six-hour cap and backward clock',()=>{
  let s=first();const before=JSON.stringify(s);
  assert.equal(E.awayPreview(s,t+4*60_000).income,0);
  assert.equal(E.awayPreview(s,t+5*60_000).income,1);
  assert.equal(JSON.stringify(s),before);
  const wake=t+8*60*60_000;
  const p=E.awayPreview(s,wake);
  assert.equal(p.rice,72);assert.equal(p.clampedMs,2*60*60_000);assert.equal(p.elapsedMs,6*60*60_000);
  assert.equal(p.spent,6);assert.equal(p.unpaid,54);
  const post=ok(s,'claimAway',{},wake);
  assert.equal(post.event.rice,72);
  assert.equal(post.state.wallet.rice,72);
  assert.equal(post.state.owned.length,5);
  fail(post.state,'claimAway','nothing-to-claim',{},wake);
  const rewind=ok(post.state,'touch',{},wake-86_400_000).state;
  assert.equal(rewind.tickAt,wake);assert.equal(rewind.away.clockRollback,true);
  assert.equal(E.awayPreview(rewind,wake).rice,0);
  assert.equal(E.awayPreview(rewind,wake+5*60_000).rice,1);
});
test('keep dog in kennel unpaid, territory keeper counted once',()=>{
  let s=first();s=ok(s,'recruit',{id:'pug'}).state;
  const dau=s.dogs.pug.food,van=s.dogs.vang.food;
  const p=ok(s,'touch',{},t+30*60_000).state;
  assert.equal(p.away.spent,5);
  assert.equal(p.dogs.pug.food,dau);
  assert.equal(p.dogs.vang.food,van+10);
});
test('reopen paid run abandons without grant, preserves public save keys',()=>{
  const m=ram();const publicKey='overdogs.web.playtest.v001';m.setItem(publicKey,'public');
  const b=ok(preCampaign(),'beginStage',{stage:stages[0]});
  assert.equal(E.save(b.state,m),true);const got=E.load(m,t);
  assert.equal(got.status,'ok');assert.equal(got.abandoned,true);assert.equal(got.state.activeRun,null);
  assert.equal(got.state.wallet.rice,2);
  assert.equal(got.state.wallet.coins,0);assert.equal(m.getItem(publicKey),'public');
  assert.equal(got.state.cleared.length,0);
});
test('malformed save remains unmodified; bad time or duplicate gear denied',()=>{
  const m=ram();m.setItem(E.KEY,'not json');
  assert.equal(E.load(m,t).status,'invalid');assert.equal(m.getItem(E.KEY),'not json');
  const bad=first();bad.land.nextIncomeAt=0;
  assert.equal(E.valid(bad),false);
  const other=first();other.gear['red-collar']=other.gear['reed-collar']='vang';
  assert.equal(E.valid(other),false);assert.equal(E.save(other,m),false);
});
test('all five stages playable sequentially, boss reachable without grinding',()=>{
  let s=preCampaign();
  stages.forEach((stage,i)=>{
    s=ok(battle(s,stage).result.state,'claimStage',{stageId:stage.id}).state;
    assert.equal(s.cleared.length,i+1);
  });
  assert.ok(s.cleared.includes('dau-lang'));assert.equal(s.wallet.coins,139);
});

test('draw refunds exact entry cost once; loss never adds extra cost or fatigue',()=>{
 const s=preCampaign();
 const stage={...stages[0],costFood:2};
 const d=battle(s,stage,'draw');
 assert.equal(d.begin.state.wallet.rice,1);
 assert.equal(d.result.event.refund,2);
 assert.equal(d.result.state.wallet.rice,3);
 fail(d.result.state,'settleStage','stale-result',{stage,outcome:'draw',token:d.begin.event.token});
 const l=battle(d.result.state,stage,'lost');
 assert.equal(l.result.event.refund,0);
 assert.equal(l.result.event.fatigue,0);
 assert.equal(l.result.state.wallet.rice,1);
 assert.deepEqual(l.result.state.dogs,s.dogs);
});

test('care opens after first guided meal, independent of land; no invented pre-adoption debt',()=>{
 const hour=3600000,wake=t+hour*24;
 let s=ok(E.fresh(t),'adopt').state;s=ok(s,'touch',{},wake).state;
 assert.equal(s.wallet.rice,1);assert.equal(s.away.unpaid,0);
 s=ok(s,'feed',{id:'vang'},wake).state;
 s=ok(s,'touch',{},wake+30*60000).state;assert.equal(s.away.unpaid,1);
 assert.equal(s.land,null);assert.equal(s.dogs.vang.food,62);
 const snap=JSON.stringify(s);assert.equal(JSON.stringify(ok(s,'touch',{},s.tickAt).state),snap);
 s=ok(s,'acknowledgeCare',{},s.tickAt).state;assert.equal(s.away.unpaid,0);
 s=ok(s,'gather',{},s.tickAt).state;assert.equal(s.wallet.rice,2);
});
test('migrate v1 care deadline without restarting, continuous pre-land cycle, bounded long sleep',()=>{
 let s=first();delete s.nextMealAt;s.land.nextFoodAt=t+17*60000;s=ok(s,'touch',{},t+16*60000).state;
 assert.equal(s.nextMealAt,t+17*60000);s=ok(s,'touch',{},t+17*60000).state;assert.equal(s.away.spent,5);
 const old=preCampaign();delete old.nextMealAt;const now=t+14*86400000;
 const wake=ok(old,'touch',{},now).state;
 assert.equal(wake.away.spent+wake.away.unpaid,12*5);assert.equal(wake.away.rice,0);
 const saved=JSON.stringify(wake);
 const repeats=ok(ok(wake,'touch',{},now-86400000).state,'touch',{},now).state;
 assert.equal(repeats.tickAt,now);assert.equal(repeats.away.spent,wake.away.spent);
 assert.deepEqual(repeats.dogs,JSON.parse(saved).dogs);
 const prior=ok(preCampaign(),'touch',{},t+20*60000).state;
 const land=first(prior,t+20*60000);
 assert.equal(land.nextMealAt,t+30*60000);assert.equal(land.land.nextFoodAt,land.nextMealAt);
});
test('settle old team before swap; off-team keeper served once; resting dog really free',()=>{
 let s=first();s=ok(s,'recruit',{id:'pug'}).state;
 s=ok(s,'team',{ids:['collie','pug']},t+30*60000).state;
 assert.equal(s.away.spent,5);assert.equal(s.dogs.pug.food,55);
 const a=E.awayPreview(s,t+60*60000);assert.deepEqual(a.service,['collie','pug','vang']);
 assert.equal(a.spent+a.unpaid,8);s=ok(s,'touch',{},t+60*60000).state;
 assert.equal(s.dogs.milo.food,65);assert.equal(s.dogs.pug.food,47);
});
test('all six individual personalities change either battle stats or actual training transaction',()=>{
 let s=first();s=ok(s,'recruit',{id:'pug'}).state;
 s.wallet.coins=30;
 for(const id of ['collie','milo','golden']){
   const key={collie:'health',milo:'speed',golden:'power'}[id],n={collie:10,milo:4,golden:2}[id];
   const base=E.ROSTER.find(x=>x.id===id);
   assert.equal(ok(s,'beginStage',{stage:stages[0]}).event.team.find(x=>x.id===id)[key],base[key]+n);
 }
 s.dogs.vang.food=25;s.dogs.milo.food=25;fail(s,'train','hungry',{id:'milo'});
 assert.equal(ok(s,'train',{id:'vang'}).state.dogs.vang.food,10);
 assert.equal(ok(s,'train',{id:'dachshund'}).state.wallet.coins,29);
 assert.equal(ok(s,'train',{id:'pug'}).state.dogs.pug.food,45);
 for(const d of E.ROSTER)assert.ok(E.traitText(d.id).length>=15);
});
