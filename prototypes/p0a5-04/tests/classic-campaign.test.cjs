'use strict';
// Run classic DOM event integration at normal callbacks (no browser layout). The prologue and campaign
// mount + RAF paths are tested separately; this suite checks the seam: one save authority and rewards.
const A=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const root=fs.existsSync(path.join(__dirname,'../app.js'))?path.join(__dirname,'..'):path.join(__dirname,'../dist');
const K='overdogs.p0a5.home.v004',m=new Map,history=[];
let now=1_800_000_000_000;
class Clock extends Date {static now(){return now}}
function open(query=''){
 let ctx,seen=[],events={},mounted=0,cleaned=0;
 const N=()=>({dataset:{},style:{setProperty(){}},scrollTop:0,value:'Vàng',focus(){},querySelector(){return null},insertAdjacentHTML(_,s){seen.push(s)},addEventListener:(ev,fn)=>{events[ev]=fn}});
 const main=N(),live=N();Object.defineProperty(main,'innerHTML',{set(x){seen=[x]}});
 const doc={addEventListener(){},baseURI:'https://g.invalid/index.html',currentScript:{src:'https://g.invalid/campaign/battle.js'},querySelector:k=>k==='#app'?main:k==='#live'?live:N()};
 ctx=vm.createContext({document:doc,location:{search:query},URL,URLSearchParams,setTimeout:()=>0,clearTimeout(){},Date:Clock,
   localStorage:{getItem:k=>m.get(k)??null,setItem(k,v){m.set(k,v);history.push(k)}},ODYardRoam:{mount(){mounted++},unmount(){cleaned++}}});
 ctx.window=ctx;for(const name of ['campaign/economy.js','campaign/battle.js'])vm.runInContext(fs.readFileSync(path.join(root,name),'utf8'),ctx);
 const core=ctx.ODMVPBattle;let battleController,classicController,form;
 ctx.OverDogsBattle={mount(el,options){classicController=options;return {destroy(){}}}};
 ctx.ODMVPBattle={...core,mount(el,options){battleController=options;return {destroy(){}}}};
 for(const name of ['ui/dog-detail.js','campaign/panels.js','app.js'])vm.runInContext(fs.readFileSync(path.join(root,name),'utf8'),ctx);
 const click=key=>events.click({target:{closest:()=>({dataset:{a:key}})}});
 return {click,classic:()=>classicController,battle:()=>battleController,core,html:()=>seen.join(''),key:()=>JSON.parse(m.get(K)),mounted:()=>mounted,cleaned:()=>cleaned,
   run:()=>{const b=battleController;A.ok(b.onStart());b.onResult(core.simulate(b.stageId,b.squad))}};
}
function has(page,text){A.ok(page.html().includes(text),text)}
let p=open();has(p,'Một người bạn nhỏ');A.equal(m.size,0);p.click('adopt');p.click('feed:0');p.click('map');p.click('stage');p.click('battle');
const baseForm=[22,16,18,25,29],changedForm=[15,16,18,25,29],campaignForm=[20,16,18,25,29];
A.equal(p.classic().formation,null);
p.classic().onFormationChange(changedForm);
A.equal(p.key().rice,0);A.equal(p.key().campaign.activeRun,null);
p=open();p.click('map');has(p,'đẩy lùi 5 quái phá sân');has(p,'Mở đầu · Sân phơi');has(p,'data-region="bo-muong" data-state="locked"');p.click('stage');has(p,'Tập miễn phí');p.click('battle');
A.deepEqual([...p.classic().formation],changedForm);
const validLayout=m.get(K);const broken=JSON.parse(validLayout);broken.deployments.tutorial.cells=[-1,15,15,200,null];m.set(K,JSON.stringify(broken));
p=open();p.click('map');p.click('stage');p.click('battle');A.equal(p.classic().formation,null);
m.set(K,validLayout);p=open();p.click('map');p.click('stage');p.click('battle');
p.classic().onResult({outcome:'won',formation:[22,16,18,25,29]});
now+=90*60000;p.click('claim');A.equal(p.key().campaign.away.spent,0);
A.equal(p.key().campaign.away.unpaid,3);A.equal(p.key().rice,3);has(p,'Sổ khi vắng');p.click('claim');
A.deepEqual(p.key().owned,[0]);A.equal(p.key().rice,3);A.equal(p.key().campaign.prologue,'claimed');A.ok(p.key().campaign.nextMealAt>p.key().campaign.tickAt);has(p,'Kết bạn với đàn hàng xóm');
m.set('overdogs.mvp.lab.economy.v001','do-not-read-or-touch');let acts=k=>p.click('campaign:'+k);
acts('team');for(const id of ['collie','milo','golden','dachshund'])acts('recruit-'+id);
A.equal(p.key().owned.length,5);A.equal(p.key().campaign.team.length,5);let pathResults=[];
for(let i=0;i<5;i++){
  acts('trail');const next=p.core.stages[i];has(p,'data-stage="'+next.id+'" data-state="next"');
  if(i>0)has(p,'data-stage="'+p.core.stages[i-1].id+'" data-state="done"');
  if(i<4)has(p,'data-stage="'+p.core.stages[i+1].id+'" data-state="locked"');
  acts('stage-'+i);has(p,'Phí xuất phát');has(p,'Thưởng lần đầu');acts('fight');let b=p.battle();A.equal(b.stageId,p.core.stages[i].id);
  if(i===0){A.equal(b.formation,null);b.onFormationChange(campaignForm);p=open();acts('trail');acts('stage-0');acts('fight');b=p.battle();A.deepEqual([...b.formation],campaignForm)}
  else A.deepEqual([...b.formation],campaignForm);
  const r=p.core.simulate(b.stageId,b.squad);A.equal(r.outcome,'won',b.stageId);A.ok(b.onStart());b.onResult(r);
  const pending=p.key().campaign.pendingStage;A.equal(pending.id,b.stageId);
  p=open();p.click('map');has(p,'Chờ nhận thưởng');has(p,'data-region="'+next.regionId+'" data-state="pending"');acts('reward');has(p,'Thưởng chưa cộng vào túi');acts('claim');const post=p.key();
  A.equal(post.campaign.cleared.length,i+1);acts('claim');A.equal(p.key().rice,post.rice);pathResults.push([b.stageId,r.detail.seconds]);
  if(i===0){acts('recruit-pug');A.equal(p.key().owned.length,6);A.equal(p.key().yard.length,6);acts('care-vang');acts('equip-red-collar')}
  if(i===1){acts('care-golden');acts('equip-cloth-band')}
  if(i===2){acts('care-milo');acts('equip-soft-paws')}
  if(i===3){acts('care-vang');acts('equip-guard-band')}
  if(i>0&&i<4)for(const id of p.key().campaign.team){acts('care-'+id);if(i===3)acts('meal');acts('train')}
}
acts('team');acts('toggle-dachshund');acts('toggle-pug');A.equal(p.key().campaign.team.length,5);A.ok(p.key().campaign.team.includes('pug'));
const before=p.key().rice;acts('trail');acts('stage-0');acts('fight');A.equal(p.battle().formation,null);A.ok(p.battle().onStart());p=open();A.equal(p.key().campaign.activeRun,null);A.equal(p.key().rice,before-1);A.equal(p.key().campaign.pendingStage,null);
A.ok(p.key().campaign.land);A.deepEqual([...new Set(history)],[K]);A.equal(m.get('overdogs.mvp.lab.economy.v001'),'do-not-read-or-touch');
const ready=m.get(K);const unknown=JSON.parse(ready);unknown.campaign={future:true};m.set(K,JSON.stringify(unknown));p=open();p.click('map');has(p,'Chưa đọc được chương');A.equal(m.get(K),JSON.stringify(unknown));
m.set(K,ready);const fixture=open('?scene=home');A.deepEqual(JSON.parse(m.get(K+'.sandbox.home')).yard,[8,2,10,5,13,14]);A.equal(m.get(K),ready);
console.log('PASS: original entry + reward once; recruits 1→6; 6 outdoors / 5 active; all five campaign fights with compiled panels, pending reload claim, training, gear, swap, land and abandoned run; ignores separate archive save. '+JSON.stringify(pathResults));