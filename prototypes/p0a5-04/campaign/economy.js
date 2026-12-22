/* OverDogs P3/P4 prototype economy. Rules are intentionally local-only test balance. */
(function(root) {
  'use strict';
  const VERSION=1, KEY='overdogs.mvp.lab.economy.v001';
  const STAGE_ORDER=Object.freeze(['ngo-tre','san-phoi-giu-co','bo-muong','ben-nuoc','dau-lang']);
  const MIN=60_000, INCOME_MS=5*MIN, FOOD_MS=30*MIN, CAP_MS=6*60*MIN, MAX_RICE=999, MAX_COINS=99999;
  const rows=[
    ['vang','Vàng','Chó cỏ Việt','vang','Vững dạ',155,28,109,1,null,0],
    ['collie','Mực','Border Collie','border-collie','Canh nhà',170,25,94,1,'prologue',0],
    ['milo','Milo','Welsh Corgi Cardigan','milo','Nhanh chân',150,25,113,1,'prologue',0],
    ['golden','Bắp','Golden Retriever','golden-retriever','Sủa xa',121,23,106,3,'prologue',0],
    ['dachshund','Lạp Xưởng','Dachshund','dachshund','Lanh lợi',131,24,104,2,'prologue',0],
    ['pug','Bánh Bao','Pug','pug','Dai sức',147,27,103,2,'campaign',10]
  ];
  // Individual effects are separate from breed/base stats. Classic tutorial guests are unchanged.
  const personalities=Object.freeze({
    vang:{desc:'Vẫn tập được từ 25 độ no thay vì 35.',minFood:25},
    collie:{desc:'Canh tuyến đầu: thêm 10 HP mỗi khi ra trận.',health:10},
    milo:{desc:'Tích thanh hành động nhanh hơn: +4 tốc.',speed:4},
    golden:{desc:'Tiếng sủa nặng hơn: +2 lực cho mỗi đòn.',power:2},
    dachshund:{desc:'Học nhanh: mỗi buổi tập chỉ tốn 1 xu thay vì 2.',price:1},
    pug:{desc:'Mỗi buổi tập chỉ mất 10 độ no thay vì 15.',effort:10}
  });
  const trainingRule=id=>({minFood:personalities[id]?.minFood??35,price:personalities[id]?.price??2,effort:personalities[id]?.effort??15});
  const arts=['vang','collie','milo','golden','dachshund','pug'];
  const ROSTER=Object.freeze(rows.map(([id,name,breed,art,trait,health,power,speed,range,unlock,price],i)=>
    Object.freeze({id,name,breed,art,battleArt:arts[i],trait,health,power,speed,range,unlock,price})));
  const gearRows=[
    ['red-collar','Vòng cổ đỏ','collar',7,14,0,0],
    ['reed-collar','Vòng cổ cói','collar',10,8,0,7],
    ['tin-collar','Vòng cổ thiếc','collar',17,23,2,0],
    ['cloth-band','Khăn cổ vải','band',8,0,3,0],
    ['blue-band','Khăn cổ xanh','band',12,4,4,3],
    ['guard-band','Khăn canh sân','band',18,12,5,0],
    ['soft-paws','Bọc chân mềm','paws',9,0,1,8],
    ['leather-paws','Bọc chân da','paws',14,8,2,7],
    ['runner-paws','Bọc chân chạy','paws',19,0,2,14],
    ['field-vest','Áo canh đồng','vest',24,28,3,0]
  ];
  const GEAR=Object.freeze(gearRows.map(([id,name,slot,price,health,power,speed])=>
    Object.freeze({id,name,slot,price,health,power,speed})));
  const dogBy=Object.freeze(Object.fromEntries(ROSTER.map(x=>[x.id,x])));
  const gearBy=Object.freeze(Object.fromEntries(GEAR.map(x=>[x.id,x])));
  const own=(o,p)=>Object.prototype.hasOwnProperty.call(o,p);
  const num=(v,lo,hi)=>Number.isSafeInteger(v)&&v>=lo&&v<=hi;
  const isObj=v=>!!v&&typeof v==='object'&&!Array.isArray(v);
  const at=n=>num(n,0,8_640_000_000_000_000)?n:0;
  const copy=x=>JSON.parse(JSON.stringify(x));
  const prize=(n,max)=>num(n,0,max)?n:0;
  const phaseNames=['unplayed','lost','pending','claimed'];
  const stageId=v=>typeof v==='string'&&/^[a-z0-9][a-z0-9_-]{0,44}$/.test(v);
  const ledger=()=>({rice:0,spent:0,unpaid:0,produced:0,elapsedMs:0,clampedMs:0,clockRollback:false});
  const dogState=(food=55)=>({food,training:0});
  function fresh(now=Date.now()) {
    return {version:VERSION,adopted:false,name:'Vàng',tutorialSeen:false,fed:false,prologue:'unplayed',
      owned:['vang'],team:['vang'],dogs:{vang:dogState(40)},gear:{},wallet:{rice:1,coins:0},
      cleared:[],pendingStage:null,land:null,away:ledger(),activeRun:null,nextRun:1,
      tickAt:at(now),lastGatherAt:null};
  }
  const validList=(ids,pred,max)=>Array.isArray(ids)&&ids.length<=max&&ids.every(pred)&&new Set(ids).size===ids.length;
  function validStageReward(o) {
    return isObj(o)&&STAGE_ORDER.includes(o.id)&&num(o.rice,0,MAX_RICE)&&num(o.coins,0,MAX_COINS)&&
      (o.gearId===null||own(gearBy,o.gearId));
  }
  function valid(s) {
    if(!isObj(s)||s.version!==VERSION||typeof s.adopted!=='boolean'||typeof s.tutorialSeen!=='boolean'||
       typeof s.fed!=='boolean'||typeof s.name!=='string'||s.name.trim().length<1||s.name.length>28||
       !phaseNames.includes(s.prologue)||!num(s.tickAt,0,8_640_000_000_000_000)||
       !(s.lastGatherAt===null||num(s.lastGatherAt,0,8_640_000_000_000_000))||
       !validList(s.owned,k=>own(dogBy,k),6)||!s.owned.includes('vang')||
       !validList(s.team,k=>s.owned.includes(k),5)||s.team.length<1||
       !isObj(s.dogs)||Object.keys(s.dogs).length!==s.owned.length||
       !s.owned.every(k=>isObj(s.dogs[k])&&num(s.dogs[k].food,0,100)&&num(s.dogs[k].training,0,4))||
       !isObj(s.wallet)||!num(s.wallet.rice,0,MAX_RICE)||!num(s.wallet.coins,0,MAX_COINS)||
       !isObj(s.gear)||Object.keys(s.gear).some(k=>!own(gearBy,k)||(s.gear[k]!==null&&!s.owned.includes(s.gear[k])))||
       !validList(s.cleared,id=>STAGE_ORDER.includes(id),5)||s.cleared.some((id,i)=>id!==STAGE_ORDER[i])||!num(s.nextRun,1,Number.MAX_SAFE_INTEGER-1)||
       !(s.pendingStage===null||validStageReward(s.pendingStage))||
       !(s.activeRun===null||(validStageReward(s.activeRun)&&
         num(s.activeRun.token,1,s.nextRun-1)&&num(s.activeRun.cost,0,12)))||
       !isObj(s.away)||typeof s.away.clockRollback!=='boolean'||
       !['rice','spent','unpaid','produced','elapsedMs','clampedMs'].every(k=>num(s.away[k],0,Number.MAX_SAFE_INTEGER))) return false;
    if(s.nextMealAt!==undefined && !num(s.nextMealAt,s.tickAt+1,Number.MAX_SAFE_INTEGER))return false;
    if(s.land && s.nextMealAt!==undefined && s.nextMealAt!==s.land.nextFoodAt)return false;
    if(s.pendingStage&&s.activeRun) return false;
    const used=new Set();
    for(const [k,holder] of Object.entries(s.gear)) if(holder!==null){
      const pair=holder+':'+gearBy[k].slot;
      if(used.has(pair)) return false;
      used.add(pair);
    }
    return s.land===null||(isObj(s.land)&&stageId(s.land.stageId)&&s.cleared.includes(s.land.stageId)&&
      num(s.land.nextIncomeAt,s.tickAt+1,Number.MAX_SAFE_INTEGER)&&num(s.land.nextFoodAt,s.tickAt+1,Number.MAX_SAFE_INTEGER));
  }
  const storageOr=arg=>{if(arg!==undefined)return arg;try{return root.localStorage;}catch{return null;}};
  function load(storage, now=Date.now()) {
    if(typeof storage==='number'){now=storage;storage=undefined;}
    storage=storageOr(storage);
    if(!storage) return {state:fresh(now),status:'unavailable'};
    try {
      const raw=storage.getItem(KEY);
      if(raw===null) return {state:fresh(now),status:'new'};
      const s=JSON.parse(raw);
      if(!valid(s)) return {state:fresh(now),status:'invalid'};
      // Interrupted battles are never settled on reopening; no refund or duplicate reward.
      const abandoned=!!s.activeRun;
      if(abandoned)s.activeRun=null;
      checkpoint(s,now);
      return {state:s,status:'ok',abandoned};
    } catch { return {state:fresh(now),status:'invalid'}; }
  }
  function save(state,storage) {
    storage=storageOr(storage);
    if(!storage||!valid(state))return false;
    try{storage.setItem(KEY,JSON.stringify(state));return true;}catch{return false;}
  }
  const pass=(extra={})=>({ok:true,reason:null,...extra});
  const fail=reason=>({ok:false,reason});
  const addRice=(s,n)=>{const old=s.wallet.rice;s.wallet.rice=Math.min(MAX_RICE,old+n);return s.wallet.rice-old;};
  const addCoins=(s,n)=>{const old=s.wallet.coins;s.wallet.coins=Math.min(MAX_COINS,old+n);return s.wallet.coins-old;};
  const sat=(a,b)=>Math.min(Number.MAX_SAFE_INTEGER,a+b);
  function totals(s,id) {
    const base=own(dogBy,id)?dogBy[id]:null;
    if(!base||!s.owned.includes(id))return null;
    const n=s.dogs[id].training;
    const value={health:base.health+6*n,power:base.power+2*n,speed:base.speed+3*n,range:base.range};
    for(const k of ['health','power','speed'])value[k]+=personalities[id][k]??0;
    for(const [item,holder] of Object.entries(s.gear))if(holder===id){
      const g=gearBy[item];for(const k of ['health','power','speed'])value[k]+=g[k];
    }
    return value;
  }
  function recruitStatus(s,id) {
    if(!own(dogBy,id)||id==='vang')return fail('unknown-dog');
    if(s.owned.includes(id))return fail('already-owned');
    const d=dogBy[id];
    if(s.prologue!=='claimed')return fail('prologue-locked');
    if(d.unlock==='campaign'&&s.cleared.length===0)return fail('campaign-locked');
    return s.wallet.coins<d.price?fail('not-enough-coins'):pass({price:d.price});
  }
  function normalizeStage(s) {
    if(typeof s==='string')s={id:s};
    if(!isObj(s)||!STAGE_ORDER.includes(s.id))return null;
    const index=STAGE_ORDER.indexOf(s.id), predecessor=STAGE_ORDER[index-1]??null;
    const baseCost=s.costFood??s.entryFood??s.costRice??1;
    const gearId=s.gearId??s.rewards?.gearId;
    return {id:s.id,requires:typeof predecessor==='string'&&stageId(predecessor)?predecessor:null,
      index:num(index,0,5)?index:null,
      entryFood:num(baseCost,0,12)?baseCost:1,
      rice:prize(s.winFood??s.rice??s.rewards?.rice,MAX_RICE),
      coins:prize(s.winCoins??s.coins??s.rewards?.coins,MAX_COINS),
      gearId:own(gearBy,gearId)?gearId:null};
  }
  function stageStatus(s,stage) {
    const d=normalizeStage(stage);
    if(!d)return fail('unknown-stage');
    if(!s.adopted||s.prologue!=='claimed')return fail('prologue-locked');
    if(d.requires&&!s.cleared.includes(d.requires))return fail('stage-locked');
    if(!d.requires&&d.index!==null&&d.index>s.cleared.length&&!s.cleared.includes(d.id))return fail('stage-locked');
    if(s.pendingStage)return fail('reward-pending');
    if(s.activeRun)return fail('battle-active');
    if(s.team.length!==5)return fail('need-five');
    return s.wallet.rice<d.entryFood?fail('not-enough-rice'):pass({cost:d.entryFood,cleared:s.cleared.includes(d.id)});
  }
  function checkpoint(s,now) {
    now=at(now);
    if(now<s.tickAt){if(s.fed||s.land)s.away.clockRollback=true;return;}
    // The first hand-fed bowl opens care; it never consumes an onboarding player's only rice.
    if(!s.fed&&!s.land){s.tickAt=now;return;}
    // v1 migration: inherit the old land clock, or the last known household checkpoint.
    const nextMeal=s.nextMealAt??s.land?.nextFoodAt??s.tickAt+FOOD_MS;
    const effective=Math.min(now,s.tickAt+CAP_MS), skip=now-effective;
    s.away.elapsedMs=sat(s.away.elapsedMs,effective-s.tickAt);
    s.away.clampedMs=sat(s.away.clampedMs,skip);
    const service=serviceIds(s);
    const meals=effective<nextMeal?0:1+Math.floor((effective-nextMeal)/FOOD_MS);
    // At most 12 rounds per catch-up; held food is distinct from unclaimed territory production.
    for(let i=0;i<meals;i++)for(const id of service){
      if(s.wallet.rice>0){s.wallet.rice--;s.away.spent=sat(s.away.spent,1);s.dogs[id].food=Math.min(100,s.dogs[id].food+10);}
      else{s.away.unpaid=sat(s.away.unpaid,1);s.dogs[id].food=Math.max(0,s.dogs[id].food-8);}
    }
    s.nextMealAt=nextMeal+meals*FOOD_MS+skip;
    if(s.land){
      const n=effective<s.land.nextIncomeAt?0:1+Math.floor((effective-s.land.nextIncomeAt)/INCOME_MS);
      s.away.produced=sat(s.away.produced,n);s.away.rice=Math.min(MAX_RICE,s.away.rice+n);
      s.land.nextIncomeAt+=n*INCOME_MS+skip;s.land.nextFoodAt=s.nextMealAt;
    }
    s.tickAt=now;
  }
  function serviceIds(s){return [...new Set([...s.team,...(s.land?[s.owned[0]]:[])])];}
  function awayPreview(s,now=Date.now()){
    const p=copy(s);
    checkpoint(p,now);
    return {...p.away,accrued:p.away.rice,income:p.away.rice,
      walletRice:p.wallet.rice,service:serviceIds(p),nextMealMs:p.nextMealAt?Math.max(0,p.nextMealAt-p.tickAt):null,
      ownedLand:!!p.land, nextInMs:p.land?Math.max(0,Math.min(INCOME_MS,p.land.nextIncomeAt-p.tickAt)):null};
  }
  const actions={
    tutorialSeen(s){s.tutorialSeen=true;return pass();},
    adopt(s,a){if(s.adopted)return fail('already-adopted');
      s.adopted=true;
      const name=typeof a.name==='string'?a.name.trim().slice(0,14):'';
      s.name=name||'Vàng';return pass({name:s.name});},
    feed(s,a){
      if(!s.adopted||!s.owned.includes(a.id))return fail('not-owned');
      if(s.dogs[a.id].food>=100)return fail('already-full');
      if(s.wallet.rice<1)return fail('not-enough-rice');
      s.wallet.rice--;s.dogs[a.id].food=Math.min(100,s.dogs[a.id].food+30);
      if(a.id==='vang')s.fed=true;
      return pass({food:s.dogs[a.id].food});},
    train(s,a){
      if(!s.adopted||!s.owned.includes(a.id))return fail('not-owned');
      const d=s.dogs[a.id];
      if(d.training===4)return fail('training-cap');
      const rules=trainingRule(a.id);
      if(d.food<rules.minFood)return fail('hungry');
      if(s.wallet.coins<rules.price)return fail('not-enough-coins');
      s.wallet.coins-=rules.price;d.food-=rules.effort;d.training++;
      return pass({training:d.training,stats:totals(s,a.id)});},
    settlePrologue(s,a){
      if(!s.adopted||!s.fed)return fail('must-feed');
      if(!['won','lost','draw','retreat'].includes(a.outcome))return fail('bad-result');
      if(['pending','claimed'].includes(s.prologue))return fail('already-settled');
      s.prologue=a.outcome==='won'?'pending':'lost';
      return pass({pending:s.prologue==='pending'});},
    claimPrologue(s){
      if(s.prologue!=='pending')return fail('nothing-to-claim');
      s.prologue='claimed';return pass({rice:addRice(s,3)});},
    recruit(s,a){
      const check=recruitStatus(s,a.id);if(!check.ok)return check;
      s.wallet.coins-=check.price;s.owned.push(a.id);s.dogs[a.id]=dogState();
      if(s.team.length<5)s.team.push(a.id);
      return pass({id:a.id,owned:s.owned.length});},
    team(s,a){
      if(s.activeRun)return fail('battle-active');
      if(!validList(a.ids,id=>s.owned.includes(id),5)||a.ids.length<1)return fail('bad-team');
      s.team=[...a.ids];return pass();},
    buyGear(s,a){
      if(s.prologue!=='claimed')return fail('prologue-locked');
      if(!own(gearBy,a.itemId))return fail('unknown-gear');
      if(own(s.gear,a.itemId))return fail('already-owned');
      const price=gearBy[a.itemId].price;
      if(s.wallet.coins<price)return fail('not-enough-coins');
      s.wallet.coins-=price;s.gear[a.itemId]=null;return pass({itemId:a.itemId,price});},
    equip(s,a){
      if(s.activeRun)return fail('battle-active');
      if(!s.owned.includes(a.id))return fail('not-owned');
      if(!own(s.gear,a.itemId))return fail('gear-not-owned');
      if(a.unequip===true||s.gear[a.itemId]===a.id){s.gear[a.itemId]=null;return pass({equipped:false});}
      const slot=gearBy[a.itemId].slot;
      for(const [k,v] of Object.entries(s.gear))if(v===a.id&&gearBy[k].slot===slot)s.gear[k]=null;
      s.gear[a.itemId]=a.id;return pass({equipped:true,stats:totals(s,a.id)});},
    beginStage(s,a){
      const got=stageStatus(s,a.stage);if(!got.ok)return got;
      if(s.nextRun>=Number.MAX_SAFE_INTEGER-2)return fail('run-limit');
      const d=normalizeStage(a.stage);
      const team=s.team.map(id=>({id,name:id==='vang'?s.name:dogBy[id].name,art:dogBy[id].art,battleArt:dogBy[id].battleArt,breed:dogBy[id].breed,...totals(s,id)}));
      s.wallet.rice-=got.cost;const token=s.nextRun++;
      s.activeRun={id:d.id,rice:d.rice,coins:d.coins,gearId:d.gearId,token,cost:got.cost};
      return pass({token,team,cost:got.cost});},
    settleStage(s,a){
      const id=typeof a.stage==='object'?a.stage?.id:a.stage;
      const active=s.activeRun;
      if(!active||active.id!==id||active.token!==a.token)return fail('stale-result');
      if(!['won','lost','draw','retreat','retreated','abandoned'].includes(a.outcome))return fail('bad-result');
      s.activeRun=null;
      if(a.outcome==='won'&&!s.cleared.includes(id))s.pendingStage={id,rice:active.rice,coins:active.coins,gearId:active.gearId};
      const refund=a.outcome==='draw'?addRice(s,active.cost):0;
      return pass({pending:!!s.pendingStage,previouslyCleared:s.cleared.includes(id),outcome:a.outcome,refund,fatigue:0});},
    claimStage(s,a,now){
      const p=s.pendingStage,id=a.stageId??a.stage?.id??a.stage;
      if(!p||(id!==undefined&&id!==p.id)||s.cleared.includes(p.id)||s.cleared.length>=5)return fail('nothing-to-claim');
      s.pendingStage=null;s.cleared.push(p.id);
      let unlockedLand=false, gear=null;
      if(!s.land){
        // high-water timestamp prevents a backwards device clock from granting double revenue.
        const t=Math.max(s.tickAt,at(now));
        s.land={stageId:p.id,nextIncomeAt:t+INCOME_MS,nextFoodAt:s.nextMealAt??t+FOOD_MS};unlockedLand=true;
      }
      if(p.gearId&&!own(s.gear,p.gearId)){s.gear[p.gearId]=null;gear=p.gearId;}
      return pass({id:p.id,rice:addRice(s,p.rice),coins:addCoins(s,p.coins),gear,unlockedLand});},
    touch(){return pass();},
    acknowledgeCare(s){
      if(s.away.rice>0||!(s.away.spent||s.away.unpaid||s.away.clampedMs||s.away.clockRollback))return fail('nothing-to-claim');
      s.away=ledger();return pass();
    },
    claimAway(s){
      if(!s.land||s.away.rice<1)return fail('nothing-to-claim');
      // Only an explicit claim credits territory income; the persisted high-water mark stays.
      const summary=copy(s.away);
      const credited=addRice(s,s.away.rice);s.away=ledger();
      return pass({...summary,rice:credited});},
    gather(s,a,now){
      if(!s.adopted)return fail('not-adopted');
      if(s.wallet.rice!==0)return fail('rice-not-empty');
      // No waiting gate: a no-rice household always has the free recovery option.
      s.lastGatherAt=Math.max(s.tickAt,at(now));
      return pass({rice:addRice(s,2)});}
  };
  function dispatch(state,action,now=Date.now()) {
    if(!valid(state))return {state,ok:false,reason:'invalid-save',event:null};
    if(!isObj(action)||!own(actions,action.type))return {state,ok:false,reason:'unknown-action',event:null};
    const next=copy(state);checkpoint(next,now);
    const {ok,reason,...event}=actions[action.type](next,action,now);
    if(!ok)return {state,ok,reason,event:null};
    return {state:next,ok:true,reason:null,event:{type:action.type,...event}};
  }
  const api=Object.freeze({VERSION,KEY,STAGE_ORDER,ROSTER,GEAR,fresh,load,save,valid,dispatch,stats:totals,recruitStatus,stageStatus,awayPreview,
    trainingRule,traitText:id=>personalities[id]?.desc??'',rules:Object.freeze({incomeMs:INCOME_MS,foodMs:FOOD_MS,capMs:CAP_MS,maxRice:MAX_RICE,trainingCap:4})});
  if(typeof module!=='undefined'&&module.exports)module.exports=api;
  else root.OverDogsMVP=api;
})(typeof globalThis==='undefined'?this:globalThis);
