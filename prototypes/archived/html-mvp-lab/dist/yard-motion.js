(function(root){
 "use strict";
 const ROSTER=Object.freeze([
  {id:"co-vang",name:"Chó cỏ Việt",variant:"v2"},
  {id:"milo",name:"Milo",variant:"v2"},
  {id:"golden-retriever",name:"Golden Retriever",variant:"v1"},
  {id:"border-collie",name:"Border Collie",variant:"v2"},
  {id:"dachshund",name:"Lạp Xưởng",variant:"v2"},
  {id:"pug",name:"Pug",variant:"v2"}
 ].map(Object.freeze));
 const dirs=["down","left","right","up"], key="overdogs.mvp.lab.economy.v001";
 const centers=[[.17,.65],[.50,.58],[.81,.63],[.18,.86],[.49,.88],[.81,.84]], rates=[1,.89,1.08,.95,1.06,.91];
 const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
 const pct=x=>(x*100).toFixed(2)+"%";
 const durations=(values,cols)=>Array.isArray(values)&&values.length===cols&&values.every(v=>Number.isFinite(v)&&v>=45&&v<=3000);
 function clip(d, kind){
  const rows=kind==="run"?4:1;
  if(!d||d.file!==kind+".webp"||d.rows!==rows||!Number.isInteger(d.columns)||d.columns<2||d.columns>12||
    !Array.isArray(d.cell)||d.cell.length!==2||d.cell[0]!==128||d.cell[1]!==128||
    !durations(d.durationsMs,d.columns)||!Array.isArray(d.pivot)||d.pivot.length!==2||d.pivot.some(v=>!Number.isFinite(v)||v<0||v>128)||
    (kind==="run"&&(!Array.isArray(d.directions)||d.directions.length!==4||new Set(d.directions).size!==4||dirs.some(x=>!d.directions.includes(x)))))return null;
  return {file:d.file,rows,columns:d.columns,cell:d.cell.slice(),pivot:d.pivot.slice(),directions:kind==="run"?d.directions.slice():[],durationsMs:d.durationsMs.slice(),loop:d.loop!==false};
 }
 function normalize(m, dog){
  if(m?.id!==dog.id||m.variant!==dog.variant)return null;
  const run=clip(m.clips?.run,"run"),sleep=clip(m.clips?.sleep,"sleep");
  return run&&sleep?{run,sleep}:null;
 }
 function frame(c,ms){
  const total=c.durationsMs.reduce((a,b)=>a+b,0);
  let x=c.loop?((ms%total)+total)%total:clamp(ms,0,total-1);
  for(let i=0;i<c.columns;i++){x-=c.durationsMs[i];if(x<0)return i;}
  return c.columns-1;
 }
 function heading(dx,dy){
  return Math.abs(dx)>.87*Math.abs(dy)?(dx<0?"left":"right"):(dy<0?"up":"down");
 }
 function plan(i,t,jumpAt=-Infinity,still=false){
  const period=29, [cx,cy]=centers[i], adjusted=t*rates[i]+(i*4.4)+(i%2?1.9:0), phase=adjusted%period, lap=Math.floor(adjusted/period);
  const a=(i*1.61+lap*1.13), sx=.1*Math.cos(a), sy=.053*Math.sin(a*1.1);
  const ex=.09*Math.cos(a+2.15), ey=.061*Math.sin(a+2.25);
  let x=cx+sx,y=cy+sy,dx=0,dy=0, kind="idle", ms=phase*1000,z=0;
  if(still)return {x:cx,y:cy,dir:"down",kind:"idle",ms:0,lift:0};
  if(phase<12){
   // Two little bursts with a sniff between; use ease-in/out at both stops.
   const f=phase<.6?0:phase<3.9?.5*clamp((phase-.6)/3.3,0,1):phase<5.4?.5:.5+.5*clamp((phase-5.4)/3.1,0,1);
   const q=f<=.5?(.5-.5*Math.cos(Math.PI*f*2))*.5:.5+(.5-.5*Math.cos(Math.PI*(f-.5)*2))*.5;
   const bend=Math.sin(Math.PI*q)*.023*Math.sin(a);
   x=cx+sx+(ex-sx)*q; y=cy+sy+(ey-sy)*q+bend;
   dx=ex-sx;dy=ey-sy+.023*Math.PI*Math.cos(Math.PI*q)*Math.sin(a);
   kind=(f<.02||f>.98||(phase>=3.9&&phase<5.4))?"idle":"run";
   if(i%2===0&&phase>6.1&&phase<6.72)z=Math.sin((phase-6.1)/.62*Math.PI)*12;
  }else if(phase<25){
   x=cx+ex;y=cy+ey;kind=(phase>13&&phase<24)?"sleep":"idle";ms=(phase-12)*1000;
  }else{
   const b=a+1.13,d=.1*Math.cos(b),e=.053*Math.sin(b*1.1),f=(phase-25)/4,q=.5-.5*Math.cos(Math.PI*f);
   x=cx+ex+(d-ex)*q;y=cy+ey+(e-ey)*q;dx=d-ex;dy=e-ey;
   kind=f<.035||f>.98?"idle":"run";ms=(phase-25)*1000;
  }
  const age=t-jumpAt;
  if(age>=0&&age<.63){
   z=Math.max(z,Math.pow(Math.sin(age/.63*Math.PI),1.08)*21);kind="run";ms=age*1000;
  }
  return {x:clamp(x,.115,.885),y:clamp(y,.49,.92),dir:heading(dx,dy),kind,ms,lift:z};
 }
 function begin(){
  const floor=root.document.getElementById("yard-floor");if(!floor)return;
  const cue=root.document.getElementById("yard-cue"), pause=root.document.getElementById("yard-pause");
  const motion=root.matchMedia("(prefers-reduced-motion: reduce)");
  let timer=0, last=0,t=0,chosen=-1,stopped=motion.matches;
  try{const data=JSON.parse(root.localStorage.getItem(key)||"null");if(data?.adopted===true)root.document.getElementById("yard-campaign").textContent="Tiếp tục chiến dịch"}catch{}
  const rows=ROSTER.slice(0,6).map((dog,i)=>{
   const wrap=Object.assign(root.document.createElement("button"),{type:"button",className:"yard-dog"});
   wrap.dataset.dog=dog.id;wrap.setAttribute("aria-label",dog.name);wrap.setAttribute("aria-pressed","false");
   const child=type=>{const el=root.document.createElement("span");el.className="yard-"+type;el.setAttribute("aria-hidden","true");wrap.append(el);return el};
   const shadow=child("shadow"),sprite=child("sprite"),tag=child("tag");
   tag.textContent=dog.name; floor.append(wrap);
   const row={dog,wrap,sprite,shadow,clips:null,jumpAt:-Infinity,art:"",frame:"",paintType:""};
   wrap.addEventListener("click",()=>{
    if(chosen>=0)rows[chosen].wrap.setAttribute("aria-pressed","false");chosen=i;
    wrap.setAttribute("aria-pressed","true");row.jumpAt=t;
    cue.textContent=stopped?dog.name+" đang ở ngoài sân.":dog.name+" nghe bạn gọi!";
    paint(row,plan(i,t,row.jumpAt,stopped&&motion.matches));
   });
   const base="assets/yard-motion/"+dog.id+"/";
   fetch(base+"manifest.json").then(r=>{if(!r.ok)throw Error("atlas unavailable");return r.json()}).then(m=>{
    const clean=normalize(m,dog);if(!clean)throw Error("invalid atlas");
    return Promise.all(Object.values(clean).map(c=>new Promise((ok,no)=>{
     const image=new Image(); image.onload=()=>image.naturalWidth===c.columns*128&&image.naturalHeight===c.rows*128?ok():no(Error("dimensions"));
     image.onerror=()=>no(Error("asset unavailable"));image.src=base+c.file;
    }))).then(()=>clean);
   }).then(clips=>{row.clips=clips;wrap.dataset.motionReady="true";paint(row,plan(i,t,row.jumpAt,stopped&&motion.matches))}).catch(()=>{wrap.dataset.motionReady="false";});
   return row;
  });
  const art=(row,p)=>{
   const c=row.clips?.[p.kind], base="assets/yard-motion/";
   const name=c?row.dog.id+"/"+c.file:row.dog.id+"-"+row.dog.variant+".webp", type=c?p.kind:"idle";
   // Approved standalone portraits share their visual center but the original pug tile has larger margins.
   const pivot=c?c.pivot:(row.dog.id==="pug"?[70,120]:[64,115]);
   const column=c?frame(c,p.ms):0, r=c&&p.kind==="run"?Math.max(0,c.directions.indexOf(p.dir)):0;
   const sheet=c?(100*c.columns)+"% "+(100*c.rows)+"%":"100% 100%";
   const pos=c?(c.columns>1?100*column/(c.columns-1):0)+"% "+(c.rows>1?100*r/(c.rows-1):0)+"%":"center";
   if(row.art!==name){row.sprite.style.setProperty("--art",'url("'+base+name+'")');row.sprite.style.setProperty("--px",pct(pivot[0]/128));row.sprite.style.setProperty("--py",pct(pivot[1]/128));row.sprite.style.setProperty("--sheet",sheet);row.art=name;}
   if(row.frame!==pos){row.sprite.style.setProperty("--frame",pos);row.frame=pos;}
   if(row.paintType!==type){row.wrap.dataset.pose=type;row.paintType=type;}
  };
  function paint(row,p){
   // Update only scene position, row order and two shadow variables; no measured layout inside the loop.
   row.wrap.style.left=pct(p.x);row.wrap.style.top=pct(p.y);
   row.wrap.style.zIndex=Math.round(p.y*100);
   row.sprite.style.setProperty("--lift",p.lift.toFixed(1)+"px");
   row.wrap.style.setProperty("--shadow-scale",Math.max(.7,1-p.lift/70).toFixed(2));
   row.wrap.style.setProperty("--shadow-alpha",Math.max(.15,.37-p.lift/105).toFixed(2));
   art(row,p);
  }
  function snap(){rows.forEach((r,i)=>paint(r,plan(i,t,r.jumpAt,stopped&&motion.matches)))}
  function tick(now){
   if(stopped||root.document.hidden){timer=0;last=0;return;}
   if(last&&now-last<1000/33){timer=root.requestAnimationFrame(tick);return;}
   if(last)t+=Math.min(now-last,70)/1000;
   last=now;snap();timer=root.requestAnimationFrame(tick);
  }
  function setPaused(value){
   stopped=value;pause.textContent=value?"Cho cún chạy":"Tạm dừng";pause.setAttribute("aria-pressed",String(value));
   if(timer){root.cancelAnimationFrame(timer);timer=0;}last=0;snap();
   if(!value&&!root.document.hidden)timer=root.requestAnimationFrame(tick);
  }
  pause.hidden=false;pause.addEventListener("click",()=>setPaused(!stopped));
  root.document.addEventListener("visibilitychange",()=>setPaused(stopped));
  motion.addEventListener?.("change",e=>setPaused(e.matches));setPaused(stopped);
 }
 const API={ROSTER,normalize,frame,plan};
 if(typeof module!=="undefined"&&module.exports)module.exports=API;
 if(root.document)begin();
})(typeof window!=="undefined"?window:globalThis);
