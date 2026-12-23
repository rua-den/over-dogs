// Run: node prototypes/p0a5-04/tests/battle-idle.test.cjs
// Verifies browser and Godot see identical geometry / ms. No network or renderer dependency.
'use strict';
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const root=path.join(__dirname,'..');
const read=file=>fs.readFileSync(path.join(root,file));
const catalog=JSON.parse(read('battle/idle-catalog.json'));
const browser={};
vm.runInNewContext(read('battle/idle-catalog.js').toString(),browser);
assert.deepEqual(JSON.parse(JSON.stringify(browser.ODBattleIdleCatalog)),catalog);
assert.deepEqual(catalog.directions,['down','left','right','up']);
const known=JSON.parse(read('art/roster-v003/canonical-manifest.json'));
const ids=new Set([...known.roster.map(m=>m.id),'na','vang-battle']);
assert.deepEqual(new Set(Object.keys(catalog.clips)),ids);
let native=0,workshop=0;
for(const id of ids){
  const clip=catalog.clips[id], file=read(clip.file);
  assert.equal(file.subarray(1,4).toString(),'PNG',id+': not PNG');
  assert.ok(clip.ms.length>1 && clip.ms.every(ms=>Number.isInteger(ms)&&ms>0),id+': durations');
  assert.deepEqual([file.readUInt32BE(16),file.readUInt32BE(20)],[clip.cell*clip.ms.length,clip.cell*4],id+': geometry');
  assert.ok(clip.pivot.length===2&&clip.pivot.every(n=>n>=0&&n<clip.cell),id+': support pivot');
  for(const [facing,ms] of Object.entries(clip.facingMs||{})){
    assert.ok(catalog.directions.includes(facing));
    assert.equal(ms.length,clip.ms.length);
    assert.ok(ms.every(n=>Number.isInteger(n)&&n>0));
  }
  const c=known.roster.find(d=>d.id===id)?.clips.find(a=>a.action==='idle');
  if(c){
    assert.equal(clip.file,'art/roster-v003/'+c.asset.file,id+': original sheet');
    assert.equal(c.cellPx,clip.cell);
    for(const direction of catalog.directions){
      const poses=c.frames.filter(f=>f.direction===direction);
      assert.deepEqual(clip.ms,poses.map(f=>f.ms),id+': original durations');
      for(const pose of poses)assert.deepEqual(clip.pivot,pose.pivot);
    }
    native++;
  }else{
    assert.equal(clip.file,'art/battle-idle-v1/'+id+'.png',id+': wrong character or reused proxy');
    workshop++;
  }
}
assert.equal(native,6);assert.equal(workshop,12);
for(const id of ['vang-battle','beagle','cardigan','chihuahua','dalmatian','samoyed']){
  assert.deepEqual(catalog.clips[id].ms,[1180,150],id);
  assert.deepEqual(catalog.clips[id].facingMs,{up:[640,420]},id);
}
for(const id of ['dachshund','pug','poodle','na'])assert.deepEqual(catalog.clips[id].ms,[1060,160],id);
for(const id of ['phu-quoc','schnauzer'])assert.deepEqual(catalog.clips[id].ms,[620,320],id);
assert.deepEqual(catalog.clips.milo.facingScale,{down:0.82});
assert.deepEqual(new Set(Object.keys(catalog.foes)),new Set(['rat','beetle','crow','bog-toad','wisp','root-guardian','kiln-crab']));
for(const [id,clip] of Object.entries(catalog.foes)){
  assert.ok(!Object.hasOwn(catalog.clips,id));
  assert.equal(clip.file,'art/battle-idle-v1/'+id+'.png');
  const file=read(clip.file);
  assert.deepEqual([file.readUInt32BE(16),file.readUInt32BE(20)],[clip.cell*clip.ms.length,clip.cell*4]);
}
console.log('PASS: 18 identities, 6 original Idles with exact durations/pivots + 12 authored exports; browser and Godot catalog identical.');
