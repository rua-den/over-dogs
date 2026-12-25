// Test manual indices independently from elapsed-time playback using the actual preview controller and both packed sheets.
'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm'),path=require('node:path');
const here=path.join(__dirname,'..'),listeners={},preference={},frames=new Map();
let counter=0;
const ctx={URL, document:{currentScript:{src:'https://example.test/prototypes/p0a5-04/motion-preview.js'},hidden:false,
  addEventListener:(k,f)=>listeners[k]=f},matchMedia:()=>({get matches(){return preference.reduce},addEventListener:(k,f)=>preference[k]=f}),
  setTimeout:(f,ms)=>{assert.equal(ms,100);const id=++counter;frames.set(id,f);return id},
  clearTimeout:id=>frames.delete(id),dispatchEvent(){},Event:class{}};
ctx.window=ctx;vm.runInNewContext(fs.readFileSync(path.join(here,'motion-preview.js'),'utf8'),ctx);
const m=ctx.ODMotionPreview;const sprite={style:{},dataset:{}},label={};
function pulse(){const pending=[...frames.values()];frames.clear();pending.forEach(fn=>fn())}
const keys=['down','left','right','up'];
const evidence=[];
for(const id of ['na','milo']){
 const expected=JSON.parse(fs.readFileSync(path.join(here,'../p0a5-03',id+'256.json'))).frames;
 assert.equal(expected.length,16);
 m.reset();m.setDog(id);m.mount(sprite,label);
 for(let d=0;d<4;d++){
  m.setDir(d);const seen=[];
  for(let i=0;i<4;i++){
   const spec=expected.find(f=>f.direction===keys[d] && f.index===i);assert.ok(spec);
   const [x,y]=sprite.style.backgroundPosition.split(' ').map(parseFloat);
   assert.equal(Number(sprite.dataset.pose),i);assert.equal(Number(sprite.dataset.direction),d);
   assert.ok(Math.abs(x/100-spec.x/(3*256))<.00001);assert.ok(Math.abs(y/100-spec.y/(3*256))<.00001);
   assert.equal(spec.ms,100);assert.equal(label.textContent,'Khung '+(i+1)+' / 4');seen.push(i);
   m.step();assert.equal(frames.size,0);pulse();assert.equal(m.view().frame,(i+1)%4);
  }
  assert.deepEqual(seen,[0,1,2,3]);assert.equal(m.view().frame,0);evidence.push(id+':'+keys[d]);
 }
}
m.reset();m.mount(sprite,label);assert.equal(frames.size,1);
for(let i=0;i<7;i++){pulse();assert.equal(m.view().frame,(i+1)%4);assert.equal(frames.size,1)}
m.toggle();const saved=m.view().frame;assert.equal(frames.size,0);pulse();assert.equal(m.view().frame,saved);
m.toggle();assert.equal(frames.size,1);ctx.document.hidden=true;listeners.visibilitychange();assert.equal(frames.size,0);
ctx.document.hidden=false;listeners.visibilitychange();assert.equal(frames.size,1);
preference.reduce=true;m.unmount();m.mount(sprite,label);assert.equal(frames.size,0);m.toggle();assert.equal(frames.size,0);m.step();assert.equal(frames.size,0);
m.unmount();assert.equal(frames.size,0);console.log('PASS: 32 exact manual pose/row matches and wrap; 7 timed transitions; hidden/reduced/unmount stop; two independent names and isolated preview.',evidence);
