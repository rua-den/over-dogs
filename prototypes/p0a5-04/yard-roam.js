/* Live courtyard movement adapted from prototype-supper / P0A.5-03 (c4ef6c4).
   All positions, pace, ball and demo state are ephemeral, never household state. */
(() => {
  'use strict';
  const clamp=(v,lo,hi)=>Math.min(hi,Math.max(lo,v));
  const route=[[24,41],[65,41],[65,68],[24,68]];
  const dirs=['Xuống','Trái','Phải','Lên'];
  const startAt=[1,2,0,3], ballHold=1.25, stillHoldMs=1850;
  const flank=[0,-10,10], ballRadiusPx=11.5;
  function heading(x,y,last){
    if(Math.abs(x)+Math.abs(y)<.01)return last??0;
    const horizontal=Math.abs(x)>Math.abs(y)*(last===1||last===2 ? .82 : 1.18);
    return horizontal?(x>0?2:1):(y>0?0:3);
  }
  function cycle(p,dx,dy,travel){
    // All stock sheets author the same four-beat sequence in each row.
    // Preserve footfall phase through a turn; idle/acceleration do not count as steps.
    p.dir=heading(dx,dy,p.dir);p.running=true;p.phase=(p.phase+travel*.43)%4;
  }
  function normalize(rect,x,y){
    return [clamp((x-rect.left)*100/rect.width,14,86),clamp((y-rect.top)*100/rect.height,32,82)];
  }
  const held=p=>p.pointerHeld||p.keyHeld;
  const distance=(p,x,y,ratio)=>Math.hypot(p.x-x,(p.y-y)*ratio);
  function nearest(ps,x,y,ratio){
    return ps.filter(p=>(p.clip||p.vangRun)&&!held(p)).sort((a,b)=>distance(a,x,y,ratio)-distance(b,x,y,ratio)).slice(0,3);
  }
  function makeRoll(x,y,ratio,pxPerPercent){
    let ox=86,oy=82;
    if(Math.hypot(x-ox,(y-oy)*ratio)<12){ox=73;oy=73}
    const dx=x-ox,dy=y-oy,len=Math.hypot(dx,dy*ratio);
    return {x,y,ox,oy,dx,dy,duration:clamp(.47+len*.009,.58,1.34),
      height:clamp(len*.48,11,37),distancePx:len*pxPerPercent};
  }
  function sampleRoll(roll,t){
    const u=clamp(t/roll.duration,0,1),progress=1-(1-u)**2;
    const hop=u<=.26?u/.26:u<=.43?(u-.26)/.17:0;
    const lift=4*hop*(1-hop)*roll.height*(u<=.26?1:.24);
    const x=u===1?roll.x:roll.ox+roll.dx*progress;
    const y=u===1?roll.y:roll.oy+roll.dy*progress;
    // The seam turns with ground distance, not a CSS timer or a separate speed.
    const angle=progress*roll.distancePx/ballRadiusPx*180/Math.PI*(roll.dx<0?-1:1);
    return {x,y,lift,angle,motion:u>=1?'resting':lift>.05?'bouncing':'rolling'};
  }
  if(typeof module!=='undefined')module.exports={heading,cycle,normalize,nearest,makeRoll,sampleRoll};
  if(typeof window==='undefined')return;

  const files={
    na:'../p0a5-03/na256.png',milo:'../p0a5-03/milo256.png',
    'pack:0':'art/run/co-vang.webp','pack:1':'art/run/golden-retriever.webp',
    'pack:4':'art/run/border-collie.webp',dachshund:'art/run/dachshund.webp',pug:'art/run/pug.webp'
  };
  // Household identity, not a guessed breed/name. Catalogue and source timing
  // are shared with battle and Godot, but movement/saves stay in this scene.
  const idleDogs={vang:'vang-battle',na:'na',milo:'milo',dachshund:'dachshund',pug:'pug',
    'pack:0':'co-vang','pack:1':'golden-retriever','pack:2':'pembroke-corgi',
    'pack:3':'siberian-husky','pack:4':'border-collie','pack:5':'beagle'};
  const facing=['down','left','right','up'];
  const src=document.currentScript.src, rand=(lo,hi)=>lo+Math.random()*(hi-lo);
  const pref=window.matchMedia('(prefers-reduced-motion: reduce)');
  let yard=null,cover=null,raf=0,last=0,ballTimer=0;

  const vangClip=window.ODVangRun;
  const sheets=new Map(), authored=window.ODYardRunCatalog||{};
  // Fitted layers always use the matching registered body and original animation.
  // One item per slot; order matches the portrait and genuine Idle renderer.
  const wearSlots=[
    ['field-vest'],['soft-paws','leather-paws','runner-paws'],
    ['cloth-band','blue-band','guard-band'],['red-collar','reed-collar','tin-collar']
  ];
  const layerBank=(folder,cell)=>new Map(wearSlots.flat().map(id=>[id,{file:'art/'+folder+'/'+id+'.png',sheet:[cell*4,cell*4]}]));
  const wearSheets=layerBank('gear-vang-run-v1',128);
  // These CSS runners still use the exact stock source/rasterizer and distance
  // clock. Layer registration is by household owner AND actual body/scene.
  const stockWear=new Map([
    ['milo',{id:'milo',action:'dog:2',base:files.milo,cell:256,bank:layerBank('gear-milo-run-v1',256)}],
    ['collie',{id:'border-collie',action:'dog:5',base:files['pack:4'],cell:128,bank:layerBank('gear-collie-run-v1',128)}],
    ['golden',{id:'golden-retriever',action:'dog:10',base:files['pack:1'],cell:128,bank:layerBank('gear-golden-run-v1',128)}],
    ['dachshund',{id:'dachshund',action:'dog:13',base:files.dachshund,cell:128,bank:layerBank('gear-dachshund-run-v1',128)}],
    ['pug',{id:'pug',action:'dog:14',base:files.pug,cell:128,bank:layerBank('gear-pug-run-v1',128)}]
  ]);
  function loadRunSheet(clip){
    if(!clip)return null;
    if(!sheets.has(clip)){
      const image=new Image();
      const job=new Promise(resolve=>{
        image.onload=()=>resolve(image.naturalWidth===clip.sheet[0]&&image.naturalHeight===clip.sheet[1]?image:null);
        image.onerror=()=>resolve(null);image.src=new URL(clip.file,src).href;
      });
      sheets.set(clip,job);job.then(image=>{if(!image)sheets.delete(clip)});
    }
    return sheets.get(clip);
  }
  function attachRun(p,image,clip,id,wornIds=[]){
    const canvas=document.createElement('canvas');canvas.width=canvas.height=clip.cell;
    canvas.className='od-vang-run';canvas.hidden=true;canvas.dataset.runId=id;canvas.setAttribute('aria-hidden','true');
    canvas.style.transformOrigin=clip.pivot.map(x=>(100*x/clip.cell)+'%').join(' ');
    const ctx=canvas.getContext('2d');if(!ctx)return;ctx.imageSmoothingEnabled=false;
    const gear=new Map();
    const run=p.vangRun={canvas,ctx,image,clip,gear,clock:0,row:-1,frame:-1,totals:clip.rows.map(row=>row.reduce((sum,f)=>sum+f.ms,0))};
    if(id==='vang-battle'&&p.ballOnly&&Array.isArray(wornIds)){
      for(const slot of wearSlots){
        const id=slot.find(x=>wornIds.includes(x));if(!id)continue;
        gear.set(id,null); // Decode order cannot change exported z-order.
        loadRunSheet(wearSheets.get(id))?.then(layer=>{
          if(!layer||!canvas.isConnected||p.vangRun!==run)return;
          gear.set(id,layer);run.frame=-1; // Repaint once; reuse existing yard RAF.
        });
      }
    }
    p.icon.append(canvas);p.el.dataset.authoredRun=id;if(p.ballOnly)p.el.dataset.vangRun='ready';
  }
  function attachStockWear(p,owner,items){
    const fit=stockWear.get(owner);
    if(!fit||p.el.dataset.a!==fit.action||p.clip!==new URL(fit.base,src).href||!Array.isArray(items))return;
    const ids=wearSlots.map(slot=>slot.find(id=>items.includes(id))).filter(Boolean);
    if(!ids.length)return;
    const canvas=document.createElement('canvas');canvas.width=canvas.height=fit.cell;
    canvas.className='od-stock-run-gear';canvas.hidden=true;canvas.dataset.runId=fit.id;canvas.setAttribute('aria-hidden','true');
    const ctx=canvas.getContext('2d');if(!ctx)return;ctx.imageSmoothingEnabled=false;
    const gear=new Map(ids.map(id=>[id,null]));
    const run=p.stockWear={canvas,ctx,gear,cell:fit.cell,row:-1,frame:-1};
    p.icon.append(canvas);
    for(const id of ids)loadRunSheet(fit.bank.get(id))?.then(layer=>{
      if(!layer||!canvas.isConnected||p.stockWear!==run)return;
      gear.set(id,layer);run.frame=-1;
    });
  }
  function drawStockWear(p,running){
    const run=p.stockWear;
    if(!run)return;
    if(!running||pref.matches){if(!run.canvas.hidden)run.canvas.hidden=true;return}
    // Mirror the exact drawFour sample without replacing/rescaling the body
    // or restarting its frame clock. Milo inherits the existing single .82 transform.
    const row=p.drawnDir, frame=p.drawnPose, {canvas,ctx,cell}=run;
    if(run.row!==row||run.frame!==frame){
      ctx.clearRect(0,0,cell,cell);
      const ids=[];
      for(const [id,img] of run.gear)if(img){
        ctx.drawImage(img,frame*cell,row*cell,cell,cell,0,0,cell,cell);ids.push(id);
      }
      if(ids.length){
        canvas.dataset.equippedItems=ids.join(' ');
        canvas.dataset.equippedFrames='run:'+facing[row]+':'+frame;
      }else{delete canvas.dataset.equippedItems;delete canvas.dataset.equippedFrames;}
      canvas.dataset.facing=facing[row];canvas.dataset.frame=String(frame);
      run.row=row;run.frame=frame;
    }
    const hidden=!canvas.hasAttribute('data-equipped-items');
    if(canvas.hidden!==hidden)canvas.hidden=hidden;
  }
  function aim(p){
    p.chasing=false;p.speed=0;
    if(p.ballOnly){p.tx=p.x;p.ty=p.y;return}
    p.tx=rand(13,87);p.ty=rand(32,84);p.v=rand(12,26);
  }
  function move(p,dx,dy,len,step,ratio){
    if(!step)return;
    cycle(p,dx,dy,step);
    p.x+=dx/len*step;p.y+=dy/len*step/ratio;
  }
  function tickHome(s,dt){
    const {ps,ratio}=s;
    if(s.ball?.roll){
      const b=s.ball;
      b.age+=dt;
      if(b.age>=b.roll.duration+ballHold)clearBall(s);else renderBall(b,sampleRoll(b.roll,b.age));
    }
    // Track where the ball will be in about one fast stride, not where the old
    // static marker appeared. The original nearest-three assignment stays fixed.
    const lead=s.ball?.roll?sampleRoll(s.ball.roll,s.ball.age+.16):null;
    for(const p of ps){
      p.running=false;
      if(!(p.clip||p.vangRun&&(!p.ballOnly||p.chasing&&lead))||held(p)){p.speed=0;continue}
      if(p.wait>0){p.wait-=dt;continue}
      if(p.chasing&&lead){
        p.tx=clamp(lead.x+flank[p.slot],13,87);
        p.ty=clamp(lead.y+(p.slot?5:1),32,84);
      }
      const dx=p.tx-p.x,dy=(p.ty-p.y)*ratio,len=Math.hypot(dx,dy);
      if(len<1.2){
        if(p.chasing){p.speed=0;continue}
        p.wait=rand(.45,2.6);aim(p);continue;
      }
      // Smooth acceleration and ease into the stop; no change to initial pad
      // locations, chase eligibility, or the authentic background crops.
      const desired=Math.min(p.v,Math.sqrt(len*145)),blend=1-Math.exp(-dt*12);
      p.speed+=(desired-p.speed)*blend;
      move(p,dx,dy,len,Math.min(dt*p.speed,len),ratio);
      // Shared native/browser pose durations; count only consumed motion ticks.
      if(p.vangRun&&p.running)p.vangRun.clock=(p.vangRun.clock+dt*1000)%p.vangRun.totals[p.dir];
    }
    for(let i=0;i<ps.length;i++)for(let j=0;j<i;j++){
      const a=ps[i],b=ps[j];
      if(!a.running&&!b.running)continue;
      let dx=a.x-b.x,dy=(a.y-b.y)*ratio,r=Math.hypot(dx,dy);
      if(r>=15)continue;
      if(r<.001){dx=.01;r=.01}
      // Time-based separation: no push through or movement applied to still artwork.
      const push=(15-r)*Math.min(dt*15,.28)/r;
      if(a.running){a.x+=dx*push;a.y+=dy*push/ratio}
      if(b.running){b.x-=dx*push;b.y-=dy*push/ratio}
    }
    for(const p of ps)if(p.running){p.x=clamp(p.x,12,88);p.y=clamp(p.y,31,85)}
  }
  function tickRoute(s,dt){
    const a=s.ps[0],b=s.ps[1];
    let remaining=a.v*dt*(s.slow ? .5 : 1);
    // Spend the same world's distance at a corner. Returning before consuming
    // the residual step used to insert a visible one-frame pause at every bend.
    while(remaining>1e-6){
      const target=route[s.waypoint],dx=target[0]-a.x,dy=(target[1]-a.y)*s.ratio,len=Math.hypot(dx,dy);
      if(len<1e-6){s.waypoint=(s.waypoint+1)%4;continue}
      const step=Math.min(remaining,len);
      move(a,dx,dy,len,step,s.ratio);cycle(b,dx,dy,step);
      b.x=a.x+19;b.y=a.y+5;remaining-=step;
      if(step>=len-1e-6)s.waypoint=(s.waypoint+1)%4;
    }
  }
  function drawFour(p){
    const pose=p.running?Math.floor(p.phase):1;
    if(p.drawnDir===p.dir&&p.drawnPose===pose)return;
    p.drawnDir=p.dir;p.drawnPose=pose;
    p.icon.style.backgroundPosition=(pose*100/3)+'% '+(p.dir*100/3)+'%';
    p.el.dataset.dir=String(p.dir);p.el.dataset.frame=String(pose);
  }
  function drawVang(p){
    const run=p.vangRun;
    if(!run)return false;
    const active=Boolean(p.running&&(!p.ballOnly||p.chasing)&&!pref.matches);
    if(active){
      const row=run.clip.rows[p.dir];
      let elapsed=run.clock,frame=0;
      while(frame<row.length-1&&elapsed>=row[frame].ms){elapsed-=row[frame].ms;frame++}
      if(run.row!==p.dir||run.frame!==frame){
        const {cell}=run.clip;
        run.ctx.clearRect(0,0,cell,cell);
        const rect=row[frame].rect;
        run.ctx.drawImage(run.image,...rect,0,0,cell,cell);
        const drawn=[];
        for(const [id,layer] of run.gear){
          if(!layer)continue;
          run.ctx.drawImage(layer,...rect,0,0,cell,cell);drawn.push(id);
        }
        if(drawn.length){
          run.canvas.dataset.equippedItems=drawn.join(' ');
          run.canvas.dataset.equippedFrames='run:'+run.clip.directions[p.dir]+':'+frame;
        }else{delete run.canvas.dataset.equippedItems;delete run.canvas.dataset.equippedFrames;}
        run.canvas.dataset.facing=run.clip.directions[p.dir];
        run.canvas.dataset.frame=String(frame);
        run.row=p.dir;run.frame=frame;
      }
    }
    if(run.canvas.hidden===active){
      run.canvas.hidden=!active;p.icon.toggleAttribute('data-live-run',active);
    }
    return active;
  }
  function draw(p){
    const {el}=p;
    if(p.drawnX!==p.x||p.drawnY!==p.y){
      p.drawnX=p.x;p.drawnY=p.y;
      el.style.left=p.x.toFixed(3)+'%';el.style.top=p.y.toFixed(3)+'%';el.style.zIndex=String(Math.round(p.y));
    }
    if(p.drawnChasing!==!!p.chasing){
      p.drawnChasing=!!p.chasing;el.toggleAttribute('data-chasing',p.drawnChasing);
    }
    if(p.clip)drawFour(p);
    const running=p.vangRun?drawVang(p):p.running;
    p.showIdle?.(facing[p.dir],!running);
    drawStockWear(p,running);
  }
  function refresh(s){
    s.ps.forEach(draw);
    if(!s.demo)return;
    const dir=s.ps[0].dir;
    if(s.label&&s.label.dataset.dir!==String(dir)){
      s.label.dataset.dir=String(dir);s.label.textContent='Hướng: '+dirs[dir];
    }
  }
  function stop(){if(raf)cancelAnimationFrame(raf);raf=0;last=0}
  // A compositor frame can see a new motion preference before its change event
  // is delivered. Never leave a bare moving pose on screen when suspending RAF.
  function park(s){
    if(s.ball?.roll)settleWithoutMotion(s);
    for(const p of s.ps){if(p.chasing)aim(p);p.running=false;p.speed=0}
    refresh(s);
  }
  function schedule(){
    if(!yard)return;
    if(pref.matches){park(yard);return}
    if((yard.demo||yard.ball?.roll||yard.ps.some(p=>p.clip||p.vangRun&&!p.ballOnly))&&!yard.paused&&!document.hidden&&!raf)raf=requestAnimationFrame(advance);
  }
  function advance(ts){
    raf=0;
    if(!yard||yard.paused||!yard.zone.isConnected||document.hidden)return;
    if(pref.matches){last=0;park(yard);return}
    const dt=last?clamp((ts-last)/1000,0,.06):0;last=ts;
    if(yard.demo){if(dt)tickRoute(yard,dt)}else tickHome(yard,dt);
    refresh(yard);schedule();
  }
  function clearBall(s){
    if(!s.ball)return;
    clearTimeout(ballTimer);ballTimer=0;s.ball.el.remove();s.ball=null;
    for(const p of s.ps)if(p.chasing){aim(p);p.wait=.2;p.running=false;draw(p)}
  }
  function renderBall(b,pose){
    if(b.pose?.motion==='resting'&&pose.motion==='resting')return;
    b.pose=pose;
    const {x,y,lift,angle,motion}=pose,el=b.el;
    el.style.left=x+'%';el.style.top=y+'%';el.style.zIndex=String(Math.round(y));
    el.style.setProperty('--od-ball-lift',-lift.toFixed(2)+'px');
    el.style.setProperty('--od-ball-spin',angle.toFixed(2)+'deg');
    el.style.setProperty('--od-ball-shadow',String(1-lift/90));
    el.dataset.motion=motion;
  }
  function settleWithoutMotion(s){
    const b=s.ball;if(!b)return;
    const angle=b.pose?.angle||0;
    b.roll=null;
    renderBall(b,{x:b.x,y:b.y,lift:0,angle,motion:'resting'});
    clearTimeout(ballTimer);
    ballTimer=setTimeout(()=>{if(yard===s&&s.ball===b)clearBall(s)},stillHoldMs);
  }
  function sync(){
    stop();
    if(yard){
      if(yard.pace)yard.pace.disabled=pref.matches;
      if(yard.pause)yard.pause.disabled=pref.matches;
      if(yard.reduced)yard.reduced.hidden=!pref.matches;
    }
    schedule();
  }
  pref.addEventListener('change',sync);
  document.addEventListener('visibilitychange',sync);
  function unmount(){
    stop();
    if(cover){cover.destroy();cover=null;}
    if(yard){yard.idles?.destroy();clearBall(yard);yard.observer?.disconnect();yard.zone.removeEventListener('click',tap)}
    yard=null;
  }
  function mount(zone,{demo=false,label=null,pace=null,pause=null,reduced=null,allowVangRun=false,vangWorn=[],wornByOwner={}}={}){
    unmount();if(!zone)return;
    const idles=demo?null:window.ODBattleIdle?.create();
    const ps=[...zone.querySelectorAll('.pet')].map((el,i)=>{
      const icon=el.querySelector('.pup'),type=el.dataset.kind;
      const clip=Object.hasOwn(files,type)?new URL(files[type],src).href:null;
      const p={el,icon,clip,x:parseFloat(el.style.left),y:parseFloat(el.style.top),wait:i===0?.4:i*.08,phase:0,dir:demo?2:0,ballOnly:!demo&&type==='vang'};
      // Two golden dogs use pack:1 but only the roster pet Bắp (10) owns gear.
      // Stage previews and borrowed/neighbour dogs do not pass an owner.
      const owner=type==='vang'?'vang':type==='milo'?'milo':
        type==='pack:4'&&el.dataset.a==='dog:5'?'collie':
        type==='pack:1'&&el.dataset.a==='dog:10'?'golden':
        type==='dachshund'&&el.dataset.a==='dog:13'?'dachshund':
        type==='pug'&&el.dataset.a==='dog:14'?'pug':null;
      const worn=owner==='vang'?(wornByOwner.vang??vangWorn):owner?wornByOwner[owner]:[];
      if(idles&&Object.hasOwn(idleDogs,type))p.showIdle=idles.actor(icon,i,idleDogs[type],'down',worn,owner);
      if(clip){
        el.dataset.atlas=type;
        icon.style.backgroundImage='url('+JSON.stringify(clip)+')';
        icon.style.backgroundSize='400% 400%';
      }
      aim(p);
      if(demo){p.v=23;return p}
      if(p.clip)attachStockWear(p,owner,worn);
      el.addEventListener('pointerdown',()=>{p.pointerHeld=true});
      for(const ev of ['pointerup','pointercancel','lostpointercapture','pointerleave'])el.addEventListener(ev,()=>{p.pointerHeld=false});
      el.addEventListener('focus',()=>{p.keyHeld=el.matches(':focus-visible')});
      el.addEventListener('blur',()=>{p.keyHeld=false});
      return p;
    });
    yard={zone,ps,idles,demo,label,pace,pause,reduced,ratio:1.78,waypoint:1,slow:false,paused:false,ball:null};
    const mounted=yard, puppy=ps.find(p=>p.ballOnly);
    // Warm the reviewed sheet during the first yard, with no pre-meal Run actor.
    if(puppy){
      const pending=loadRunSheet(vangClip);
      if(allowVangRun)pending?.then(image=>{
        if(image&&yard===mounted&&zone.isConnected)attachRun(puppy,image,vangClip,'vang-battle',wornByOwner.vang??vangWorn);
      });
    }
    if(!demo)for(const p of ps){
      const id=idleDogs[p.el.dataset.kind], clip=authored[id];
      if(!clip||p.clip||p.ballOnly)continue;
      loadRunSheet(clip)?.then(image=>{if(image&&yard===mounted&&zone.isConnected){attachRun(p,image,clip,id);schedule()}});
    }
    const resize=()=>{if(yard?.zone===zone&&!demo&&zone.clientWidth)yard.ratio=clamp(zone.clientHeight/zone.clientWidth,.6,3)};
    if(!demo){
      resize();zone.addEventListener('click',tap);
      if(typeof ResizeObserver!=='undefined'){yard.observer=new ResizeObserver(resize);yard.observer.observe(zone)}
    }
    refresh(yard);sync();
  }
  function mountGate(host){
    unmount();if(!host)return;
    cover=window.ODBattleIdle?.create();cover?.actor(host,0,'vang-battle','down');
  }
  function steer(dir){
    if(!yard?.demo||!Number.isInteger(dir)||dir<0||dir>=dirs.length)return;
    const [a,b]=yard.ps,start=startAt[dir];
    if(yard.paused&&!pref.matches)setPaused(false);
    if(!pref.matches){[a.x,a.y]=route[start];b.x=a.x+19;b.y=a.y+5}
    yard.waypoint=(start+1)%4;
    for(const p of yard.ps){p.dir=dir;p.phase=0;p.running=!pref.matches}
    refresh(yard);
  }
  function setPace(){
    if(!yard?.demo||pref.matches)return;
    yard.slow=!yard.slow;yard.pace.textContent=yard.slow?'×0,5':'×1';
    yard.pace.setAttribute('aria-pressed',String(yard.slow));
  }
  function setPaused(paused=!yard?.paused){
    if(!yard?.demo||pref.matches)return;
    yard.paused=paused;yard.pause.textContent=paused?'Tiếp tục':'Tạm dừng';
    yard.pause.setAttribute('aria-pressed',String(paused));
    stop();schedule();
  }
  function tap(e){
    if(yard?.zone!==e.target||e.button!==0)return;
    const rect=yard.zone.getBoundingClientRect();
    if(rect.width&&rect.height)toss(...normalize(rect,e.clientX,e.clientY));
  }
  function toss(x=rand(25,75),y=rand(45,75)){
    const s=yard;
    if(!s||s.demo||!s.ps.length)return false;
    clearBall(s);
    x=clamp(x,14,86);y=clamp(y,32,82);
    const el=document.createElement('span');el.className='od-ball';el.setAttribute('aria-hidden','true');
    for(const klass of ['od-ball-shadow','od-ball-shell']){
      const part=document.createElement('i');part.className=klass;el.append(part);
    }
    s.zone.append(el);window.OverDogsSound?.cue('ball');s.ball={x,y,el,age:0};
    if(pref.matches){settleWithoutMotion(s);return true}
    const roll=makeRoll(x,y,s.ratio,s.zone.clientWidth/100);
    s.ball.roll=roll;renderBall(s.ball,sampleRoll(roll,0));
    nearest(s.ps,x,y,s.ratio).forEach((p,i)=>{
      p.v=rand(31,38);p.wait=0;p.chasing=true;p.slot=i;
      if(p.vangRun)p.vangRun.clock=0;
      draw(p);
    });
    schedule();return true;
  }
  window.ODYardRoam=Object.freeze({mount,mountGate,unmount,toss,steer,setPace,setPaused});
})();
