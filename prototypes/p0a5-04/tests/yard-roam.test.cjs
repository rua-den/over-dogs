'use strict';
const assert=require('node:assert/strict');
const frames=new Map(),on={},mq={},pref={matches:false,addEventListener:(k,v)=>mq[k]=v};let seq=0,t=0,seed=1711;
Math.random=()=>((seed=seed*16807%2147483647)-1)/2147483646;
global.window=global;global.matchMedia=()=>pref;
global.document={currentScript:{src:'https://test.invalid/p0a5-04/yard-roam.js'},hidden:false,addEventListener:(k,v)=>on[k]=v};
global.requestAnimationFrame=f=>(frames.set(++seq,f),seq);global.cancelAnimationFrame=id=>frames.delete(id);
const {heading,cycle,normalize,nearest}=require(require('node:fs').existsSync(require('node:path').join(__dirname,'../yard-roam.js'))?'../yard-roam.js':'../dist/yard-roam.js');
assert.deepEqual([[0,4],[-4,0],[4,0],[0,-4]].map(([x,y])=>heading(x,y,0)),[0,1,2,3]);
assert.equal(heading(10,10,2),2);assert.equal(heading(10,10,3),0);assert.equal(heading(0,0,3),3);
const slow={dir:2,phase:0,v:10},normal={dir:2,phase:0,v:23},fast={dir:2,phase:0,v:38};
for(const p of [slow,normal,fast])cycle(p,4,0,.1);
assert.ok(slow.phase<normal.phase&&normal.phase<fast.phase);
assert.ok(Math.abs(slow.phase-.7)<1e-9&&Math.abs(fast.phase-1.4)<1e-9);
const turned={dir:2,phase:3.52,v:23};cycle(turned,0,-4,.016);
assert.equal(turned.dir,3);assert.ok(turned.phase<1&&turned.running);
assert.deepEqual(normalize({left:20,top:5,width:200,height:400},100,185),[40,45]);
assert.deepEqual(normalize({left:20,top:5,width:200,height:400},0,900),[14,82]);
const runners=[
  {id:1,clip:true,x:20,y:50},{id:2,clip:true,x:45,y:52},{id:3,x:50,y:50},
  {id:4,clip:true,x:40,y:51},{id:5,clip:true,x:54,y:52,pointerHeld:true},
  {id:6,clip:true,x:48,y:55},{id:7,clip:true,x:51,y:50,keyHeld:true}
];
assert.deepEqual(nearest(runners,50,50,1.8).map(p=>p.id),[2,6,4]);
assert.deepEqual(nearest([runners[2]],50,50,1.8),[]);
const pet=(kind,i)=>({dataset:{kind},style:{left:(20+i*9)+'%',top:(40+i*4)+'%'},icon:{style:{cssText:''}},
  querySelector(){return this.icon},addEventListener(){},toggleAttribute(){}});
const makeZone=pets=>({isConnected:true,clientWidth:340,clientHeight:460,querySelectorAll:()=>pets,addEventListener(){},removeEventListener(){}});
const kinds=['vang','milo','pack:1','pack:4','pack:0','pack:5'];
const pets=kinds.map(pet),zone=makeZone(pets);
const pos=ps=>ps.map(p=>[parseFloat(p.style.left),parseFloat(p.style.top)]);
function advance(n){for(let i=0;i<n;i++){t+=16.67;const f=[...frames.values()];frames.clear();f.forEach(fn=>fn(t))}}
ODYardRoam.mount(zone);const initial=pos(pets),seen=pets.map(()=>new Set());
for(let i=0;i<300;i++){advance(1);pos(pets).forEach(([x,y],j)=>{assert.ok(x>=12&&x<=88&&y>=31&&y<=85);seen[j].add(x+','+y)})}
assert.equal(seen[0].size,1);assert.equal(seen[5].size,1);
assert.ok(seen.slice(1,5).every(s=>s.size>10));assert.notDeepEqual(pos(pets),initial);assert.equal(frames.size,1);
assert.ok(!pets[0].dataset.atlas&&!pets[5].dataset.atlas);
document.hidden=true;on.visibilitychange();const still=pos(pets);advance(100);assert.deepEqual(pos(pets),still);assert.equal(frames.size,0);
document.hidden=false;on.visibilitychange();assert.equal(frames.size,1);pref.matches=true;mq.change();advance(60);assert.deepEqual(pos(pets),still);assert.equal(frames.size,0);
pref.matches=false;mq.change();ODYardRoam.unmount();advance(80);assert.equal(frames.size,0);
const two=['na','milo'].map(pet),button=()=>({setAttribute(){}});
ODYardRoam.mount(makeZone(two),{demo:true,pace:button(),pause:button()});
ODYardRoam.steer(2);advance(12);assert.ok(pos(two)[0][0]>27);
ODYardRoam.setPaused();const pause=pos(two);advance(50);assert.deepEqual(pos(two),pause);assert.equal(frames.size,0);
ODYardRoam.setPaused();advance(15);assert.ok(pos(two)[0][0]>pause[0][0]);
ODYardRoam.steer(1);advance(30);const full=65-pos(two)[0][0];
ODYardRoam.steer(1);ODYardRoam.setPace();advance(30);const half=65-pos(two)[0][0];
assert.ok(Math.abs(full-2*half)<.01,{full,half});
pref.matches=true;mq.change();const reduced=pos(two);ODYardRoam.steer(3);advance(60);
assert.deepEqual(pos(two),reduced);assert.ok(two.every(p=>p.dataset.dir==='3'&&p.dataset.frame==='1'));
ODYardRoam.unmount();assert.equal(frames.size,0);
console.log('PASS: canonical heading/hysteresis, phase carry/reset and speed, exact/clamped tap, nearest three real runners, stills not faked, pause/resume, half pace, hidden/reduced, one RAF and teardown.');
