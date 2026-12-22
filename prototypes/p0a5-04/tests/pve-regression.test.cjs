// Fixed simulation receipt from main 7c5224f before switching enemies to pests/monsters.
// Excludes names/art by design; includes every move, damage, timing, HP, goal and outcome.
'use strict';
const A=require('node:assert/strict'),C=require('node:crypto');
require('../battle/battle.js');
require('../campaign/battle.js');
const E=require('../campaign/economy.js'),tutorial=global.OverDogsBattle,campaign=global.ODMVPBattle;
const keys=['rat','beetle','crow','bog-toad','wisp','root-guardian'];
const enemyShapes=[
 ['rat','beetle','rat','crow','rat'],['beetle','beetle','rat','crow','rat'],
 ['bog-toad','beetle','crow','crow','bog-toad'],['bog-toad','bog-toad','wisp','beetle','wisp'],
 ['root-guardian','bog-toad','beetle','wisp','wisp']
];
for(let i=0;i<5;i++){
  const stage=campaign.stages[i];A.deepEqual(stage.foes.map(f=>f.art),enemyShapes[i],stage.id);
  for(const foe of stage.foes){A.ok(keys.includes(foe.art));A.ok(!/chó|corgi|husky|pembroke|beagle|collie|phú quốc/iu.test(foe.breed));}
}
A.equal(campaign.stages.at(-1).foes[0].name,'Hộ Vệ Đa Cổ');
const actual=[];
for(const form of [tutorial.standard,tutorial.loss,[15,16,18,25,29],[28,26,15,24,20]]){
  actual.push(tutorial.simulate(form));
  for(const stage of campaign.stages)actual.push(campaign.simulate(stage.id,E.ROSTER.slice(0,5),form));
}
A.equal(actual.length,24);const hash=C.createHash('sha256').update(JSON.stringify(actual)).digest('hex');
A.equal(hash,'6dafe470e21af3fd3cbfafcca3cc7adc162f15c9390ea303f2dad86109637965');
console.log('PASS: 25/25 campaign foe assignments + root guardian; 24/24 complete battle traces match pre-PvE main 7c5224f.');
