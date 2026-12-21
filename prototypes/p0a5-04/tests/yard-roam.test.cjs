'use strict';
const assert=require('node:assert/strict');
const frames=new Map(),on={},mq={},pref={matches:false,addEventListener:(k,v)=>mq[k]=v};let seq=0,t=0;
global.window=global;global.matchMedia=()=>pref;
global.document={currentScript:{src:'https://test.invalid/yard-roam.js'},hidden:false,addEventListener:(k,v)=>on[k]=v};
global.requestAnimationFrame=f=>(frames.set(++seq,f),seq);global.cancelAnimationFrame=id=>frames.delete(id);
require(require('node:fs').existsSync(require('node:path').join(__dirname,'../yard-roam.js'))?'../yard-roam.js':'../dist/yard-roam.js');
const kinds=['vang','milo','pack:1','pack:4','pack:0','pack:5'];
const pets=kinds.map((kind,i)=>({dataset:{kind},style:{left:(20+i*9)+'%',top:(40+i*4)+'%'},icon:{style:{cssText:''}},querySelector(){return this.icon},addEventListener(){}}));
const zone={isConnected:true,clientWidth:340,clientHeight:460,querySelectorAll:()=>pets};
const positions=()=>pets.map(p=>[parseFloat(p.style.left),parseFloat(p.style.top)]);
function advance(n){for(let i=0;i<n;i++){t+=16.67;const f=[...frames.values()];frames.clear();f.forEach(fn=>fn(t))}}
ODYardRoam.mount(zone);const initial=positions(),seen=pets.map(()=>new Set());
for(let i=0;i<300;i++){advance(1);positions().forEach(([x,y],j)=>{assert.ok(x>=12&&x<=88&&y>=31&&y<=85);seen[j].add(x+','+y)})}
assert.ok(seen.every(x=>x.size>10));assert.notDeepEqual(positions(),initial);assert.equal(frames.size,1);
document.hidden=true;on.visibilitychange();const still=positions();advance(100);assert.deepEqual(positions(),still);assert.equal(frames.size,0);
document.hidden=false;on.visibilitychange();assert.equal(frames.size,1);pref.matches=true;mq.change();advance(60);assert.deepEqual(positions(),still);assert.equal(frames.size,0);
pref.matches=false;mq.change();ODYardRoam.unmount();advance(80);assert.equal(frames.size,0);console.log('PASS: six independent world positions, bounds, one RAF; hidden, reduced motion and route teardown stop RAF.',seen.map(x=>x.size));