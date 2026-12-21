'use strict';
const test=require('node:test'), A=require('node:assert/strict'), fs=require('node:fs'),vm=require('node:vm');
const paths=['art/asset-set.js','economy.js','mvp-battle.js','battle/battle.js','app.js'];
const read=p=>fs.readFileSync('dist/'+p,'utf8');
const key='overdogs.mvp.lab.economy.v001', publicKey='overdogs.web.playtest.v001';
function harness(store=new Map(),time={n:1700000000000}) {
  const app={dataset:{},html:'',handlers:{},set innerHTML(x){this.html=x;},get innerHTML(){return this.html;},addEventListener(k,f){this.handlers[k]=f;}};
  const notes={textContent:''}, listeners={}, taps=[], cues=[];
  let camp,prologue,combat,opening;
  const c={console,URL,Map,URLSearchParams,setTimeout:()=>0,clearTimeout:()=>0,
    Date:class extends Date{static now(){return time.n;}},
    location:{search:"",href:"https://mvp.local/",reload(){}},
    localStorage:{getItem:k=>store.get(k)??null,setItem:(k,v)=>store.set(k,v)},
    document:{hidden:false,currentScript:{src:"https://mvp.local/battle/battle.js"},querySelector:s=>({"#app":app,"#nickname":{value:"Quýt"},"#live":notes,"#combat-slot":{}}[s]||null),addEventListener(k,f){listeners[k]=f;}},
    addEventListener(k,f){listeners[k]=f},
    OverDogsBootReady:{then(f){f();return{catch(){}}}},
    OverDogsSound:{cue(k){cues.push(k)},paint(){},buttonHTML(){return ""}}
  };c.window=c;vm.createContext(c);
  for(const p of paths){
    if(p==="app.js"){
      combat=c.ODMVPBattle;opening=c.OverDogsBattle;
      c.ODMVPBattle={...combat,mount(h,o){camp=o;return{destroy(){}}}};
      c.OverDogsBattle={...opening,mount(h,o){prologue=o;return{destroy(){}}}};
    }
    vm.runInContext(read(p),c,{filename:p});
  }
  return {app,notes,cues,store,time,c,taps,listeners,combat,opening,
    get campaign(){return camp},get prologue(){return prologue},
    get state(){return JSON.parse(store.get(key)||"null")},
    touch(id){taps.push(id);app.handlers.click({target:{closest:()=>({dataset:{a:id}})}})},
    engage(){return camp.onStart()},
    finish(){const r=combat.simulate(camp.stageId,camp.squad,camp.formation||undefined);camp.onResult(r);return r;}
  };
}
function start(h) {
  A.equal(h.app.dataset.scene,"intro");
  h.touch("helpNext");h.touch("helpNext");h.touch("helpNext");
  A.equal(h.app.dataset.scene,"welcome");
  h.touch("adopt");A.equal(h.state.name,"Quýt");A.deepEqual(h.state.owned,["vang"]);
  h.touch("map");A.equal(h.app.dataset.scene,"home");
  h.touch("feed:vang");A.equal(h.state.wallet.rice,0);A.equal(h.state.dogs.vang.food,75);
  h.touch("map");h.touch("prologueStage");h.touch("prologueBattle");
  A.equal(h.app.dataset.scene,"battle");
  const won=h.opening.simulate(h.opening.standard,"Quýt");
  A.equal(won.outcome,"won");h.prologue.onResult(won);A.equal(h.app.dataset.scene,"result");
  h.touch("claimPrologue");A.equal(h.state.wallet.rice,3);A.equal(h.app.dataset.scene,"recruit");
  h.touch("claimPrologue");A.equal(h.state.wallet.rice,3);
  for(const id of ["muc","may","bap","bo"])h.touch("recruitDog:"+id);
  A.equal(h.state.owned.length,5);A.equal(h.state.team.length,5);
}
function enter(h,id){h.touch("map");h.touch("stage:"+id);A.equal(h.app.dataset.scene,"stage");h.touch("battle");A.equal(h.app.dataset.scene,"battle");}
function gear(h,id,item){h.touch("dog:"+id);h.touch("gear");h.touch("equip:"+item);}
function train(h){for(const c of h.state.team){h.touch("dog:"+c);h.touch("train:"+c);}}
test("actual opening, prologue, recruitment and unmodified public save",()=>{
 const store=new Map([[publicKey,"guest exact"],["overdogs-dog-ballot-v2","ballot exact"]]);
 let p=harness(store);start(p);p=harness(store);A.equal(p.state.name,"Quýt");A.equal(p.state.owned.length,5);
 A.equal(store.get(publicKey),"guest exact");A.equal(store.get("overdogs-dog-ballot-v2"),"ballot exact");
});
test("organic real-engine route clears all five stages, unlocks land and trains/uses gear, keeps six owned",()=>{
 const p=harness();start(p);const ids=["ngo-tre","san-phoi-giu-co","bo-muong","ben-nuoc","dau-lang"];const fights=[];
 for(const [i,id] of ids.entries()){
  enter(p,id);const before=p.state.wallet.rice;
  A.notEqual(p.engage(),false);
  A.equal(p.state.wallet.rice,before-1);
  const r=p.finish();fights.push({id,won:r.outcome,seconds:r.rounds*.3});
  A.equal(r.outcome,"won",id);A.equal(p.app.dataset.scene,"result");
  A.equal(p.state.cleared.length,i);
  p.touch("claimStage");A.equal(p.state.cleared.length,i+1);
  const after=p.state.wallet.rice;p.touch("claimStage");A.equal(p.state.wallet.rice,after);
  if(i===0){
    A.ok(p.state.land);A.ok(Object.hasOwn(p.state.gear,"red-collar"));
    const old=p.c.OverDogsMVP.stats(p.state,"vang").health;gear(p,"vang","red-collar");
    A.equal(p.c.OverDogsMVP.stats(p.state,"vang").health,old+14);
    p.touch("recruit");p.touch("recruitDog:dau");A.equal(p.state.owned.length,6);
  }
  if(i===1){gear(p,"bap","cloth-band");train(p);}
  if(i===2){gear(p,"may","soft-paws");train(p);}
  if(i===3){gear(p,"vang","guard-band");for(const c of p.state.team){p.touch("dog:"+c);p.touch("feed:"+c);}train(p);}
 }
 A.deepEqual(p.state.cleared,ids);
 A.equal(p.state.owned.length,6);A.equal(p.state.team.length,5);
 A.ok(Object.hasOwn(p.state.gear,"field-vest"));
 p.touch("team");p.touch("toggle:bo");p.touch("toggle:dau");A.ok(p.state.team.includes("dau"));A.ok(!p.state.team.includes("bo"));
 console.log(JSON.stringify({fights}));
});
test("loss is paid once, retreated/no reward, test actual land expiry/claim from local time",()=>{
 let p=harness();start(p);enter(p,"ngo-tre");p.engage();const paid=p.state.wallet.rice;
 p.campaign.onResult({outcome:"lost",rounds:6,turns:4});
 A.equal(p.state.wallet.rice,paid);A.equal(p.state.pendingStage,null);A.equal(p.state.cleared.length,0);
 p.touch("retry");A.equal(p.app.dataset.scene,"stage");p.touch("battle");p.engage();
 const win=p.finish();A.equal(win.outcome,"won");p.touch("claimStage");A.ok(p.state.land);
 const prev=p.state.wallet.rice;
 p.time.n+=5*60000;p=harness(p.store,p.time);
 p.touch("away");A.match(p.app.innerHTML,/Chờ nhận <strong>1/);p.touch("claimAway");A.equal(p.state.wallet.rice,prev+1);
 p.touch("claimAway");A.equal(p.state.wallet.rice,prev+1);
 p.time.n-=6*60000;p=harness(p.store,p.time);p.touch("away");A.match(p.app.innerHTML,/Giờ máy đã lùi/);
});

test("calm onboarding: bowl/first landmark and no working late-system controls",()=>{
 const h=harness();
 h.touch("settings");A.equal(h.app.dataset.scene,"settings");
 h.touch("settingsBack");A.equal(h.app.dataset.scene,"intro");
 h.touch("helpDone");h.touch("adopt");
 A.equal(h.app.dataset.flow,"opening");A.equal(h.app.dataset.back,"yard");
 A.match(h.app.innerHTML,/Bát cơm đầu tiên/);A.equal((h.app.innerHTML.match(/class="pet"/g)||[]).length,1);
 A.match(h.app.innerHTML,/class="foodBowl"/);A.doesNotMatch(h.app.innerHTML,/class="dock"|data-a="bag"|data-a="gear"|data-a="away"/);
 h.touch("dog:vang");A.match(h.app.innerHTML,/Độ no/);A.doesNotMatch(h.app.innerHTML,/data-a="train|data-a="gear"|Chỉ số trong trận/);
 h.touch("feed:vang");h.touch("map");A.equal(h.app.dataset.back,"map");
 A.match(h.app.innerHTML,/class="mapPoint".*Sân phơi/);A.doesNotMatch(h.app.innerHTML,/class="dock"|mvp-stage/);
 h.touch("gear");A.equal(h.app.dataset.scene,"map");
 h.touch("prologueStage");A.equal(h.app.dataset.back,"map");h.touch("prologueBattle");A.equal(h.app.dataset.scene,"battle");
});

test("pending prologue, partially recruited and unlocked generation survive reload",()=>{
 let h=harness();h.touch("helpDone");h.touch("adopt");h.touch("feed:vang");h.touch("map");h.touch("prologueStage");h.touch("prologueBattle");
 h.prologue.onResult(h.opening.simulate(h.opening.standard,"Quýt"));
 h=harness(h.store,h.time);A.match(h.app.innerHTML,/Ba phần cơm đang chờ/);A.doesNotMatch(h.app.innerHTML,/class="dock"/);
 h.touch("claimPrologue");A.equal(h.app.dataset.flow,"gather");
 A.match(h.app.innerHTML,/Đón Mực/);A.doesNotMatch(h.app.innerHTML,/Đón Mây|class="dock"/);
 h.touch("recruitDog:may");A.deepEqual(h.state.owned,["vang"]);
 h.touch("recruitDog:muc");h=harness(h.store,h.time);
 A.match(h.app.innerHTML,/2\/5 cún/);h.touch("recruit");A.match(h.app.innerHTML,/Đón Mây/);
 for(const id of ["may","bap","bo"])h.touch("recruitDog:"+id);
 h.touch("map");A.match(h.app.innerHTML,/class="mapPoint".*Ngõ tre/);A.doesNotMatch(h.app.innerHTML,/class="mvp-region"/);
 h.touch("bag");A.doesNotMatch(h.app.innerHTML,/data-a="gear"|data-a="away"/);
 enter(h,"ngo-tre");h.engage();A.equal(h.finish().outcome,"won");h.touch("claimStage");
 h=harness(h.store,h.time);A.equal(h.app.dataset.flow,"campaign");A.match(h.app.innerHTML,/class="dock"/);
 h.touch("bag");A.match(h.app.innerHTML,/data-a="gear"/);
 h.touch("away");A.match(h.app.innerHTML,/Thu hoạch đất/);
 h.touch("map");A.equal((h.app.innerHTML.match(/class=mvp-region/g)||[]).length,3);
 h.touch("yardbook");A.match(h.app.innerHTML,/Tuyển cún/);
});
