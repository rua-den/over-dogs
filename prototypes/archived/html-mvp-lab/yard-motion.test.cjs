'use strict';
const test=require("node:test"),A=require("node:assert/strict"),fs=require("node:fs");
const M=require("./dist/yard-motion.js");
const run={file:"run.webp",cell:[128,128],columns:4,rows:4,directions:["down","left","right","up"],durationsMs:[70,80,90,100],pivot:[64,115],loop:true};
const sleep={file:"sleep.webp",cell:[128,128],columns:2,rows:1,durationsMs:[620,780],pivot:[64,112],loop:true};
test("six named and locked breeds, exact approved portrait copies",()=>{
 A.deepEqual(M.ROSTER.map(x=>x.id),["co-vang","milo","golden-retriever","border-collie","dachshund","pug"]); A.equal(M.ROSTER.length,6);
 for(const dog of M.ROSTER){const file=dog.id+"-"+dog.variant+".webp";
  const path="./dist/assets/yard-motion/"+file;
  A.deepEqual(fs.readFileSync(path),fs.readFileSync("../roster-lock-v003/art/approved/dog-roster-v003/"+file));
 }
});
test("per-lane directional frames, authored timing/pivot and rejection of mismatched files",()=>{
 const dog=M.ROSTER[0], good={id:dog.id,variant:dog.variant,clips:{run,sleep}}, c=M.normalize(good,dog);
 A.equal(c.run.rows,4);A.deepEqual(c.run.directions,["down","left","right","up"]);A.deepEqual(c.sleep.pivot,[64,112]);
 A.deepEqual([0,69,70,150,240,339,340].map(t=>M.frame(c.run,t)),[0,0,1,2,3,3,0]);
 A.deepEqual([0,620,1399,1400].map(t=>M.frame(c.sleep,t)),[0,1,1,0]);
 for(const bad of [{...good,variant:"v3"},{...good,clips:{run:{...run,file:"../run.webp"},sleep}},{...good,clips:{run:{...run,directions:["up","down","right","right"]},sleep}},{...good,clips:{run,sleep:{...sleep,cell:[96,96]}}}])A.equal(M.normalize(bad,dog),null);
});
test("six organic and staggered runs, actual stationary sleep, hops and reduced-motion rest",()=>{
 const counts=M.ROSTER.map(()=>({run:0,sleep:0,hop:0}));
 for(let i=0;i<6;i++)for(let t=0;t<150;t+=.04){
  const p=M.plan(i,t);A.ok(p.x>=.115&&p.x<=.885&&p.y>=.49&&p.y<=.92);
  if(p.kind==="run")counts[i].run++;
  if(p.kind==="sleep"){
   counts[i].sleep++;const next=M.plan(i,t+.02);
   if(next.kind==="sleep"){A.equal(p.x,next.x);A.equal(p.y,next.y);}
   A.equal(p.lift,0);
  }
  if(p.lift>0)counts[i].hop++;
 }
 for(const {run,sleep} of counts){A.ok(run>100);A.ok(sleep>500);}
 A.ok(counts[0].hop>15);
 for(let i=0;i<6;i++){const p=M.plan(i,10,9.8);A.equal(p.kind,"run");A.ok(p.lift>16);const still=M.plan(i,10,9.8,true);A.equal(still.kind,"idle");A.equal(still.lift,0);A.deepEqual(still,M.plan(i,126.42,126.4,true));}
});
test("showcase route contains no write, campaigns continue on the original schema, no votes",()=>{
 const entry=fs.readFileSync("./dist/index.html","utf8"), camp=fs.readFileSync("./dist/campaign.html","utf8"), app=fs.readFileSync("./dist/app.js","utf8"), yard=fs.readFileSync("./dist/yard-motion.js","utf8");
 A.match(entry,/href="campaign\.html"/);A.doesNotMatch(entry,/economy\.js|app\.js/);
 A.match(camp,/economy\.js/);A.match(app,/Về sân 6 cún/);A.doesNotMatch(yard,/setItem|removeItem/);
 for(const doc of [entry,camp,app,yard])A.doesNotMatch(doc,/binh-chon|dog-ballot|assets\/vote\//i);
});
