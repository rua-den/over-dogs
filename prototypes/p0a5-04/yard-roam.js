/* Live courtyard movement adapted from prototype-supper / P0A.5-03 (c4ef6c4).
   All positions, pace, ball and demo state are ephemeral, never household state. */
(() => {
  'use strict';
  const clamp=(v,lo,hi)=>Math.min(hi,Math.max(lo,v));
  const route=[[24,41],[65,41],[65,68],[24,68]];
  const dirs=['Xuống','Trái','Phải','Lên'];
  const startAt=[1,2,0,3];
  function heading(x,y,last){
    if(Math.abs(x)+Math.abs(y)<.01)return last??0;
    const horizontal=Math.abs(x)>Math.abs(y)*(last===1||last===2 ? .82 : 1.18);
    return horizontal?(x>0?2:1):(y>0?0:3);
  }
  function cycle(p,dx,dy,dt){
    const dir=heading(dx,dy,p.dir);
    if(dir!==p.dir)p.phase=0;
    p.dir=dir;p.running=true;p.phase=(p.phase+dt*clamp(p.v*.43,7,14))%4;
  }
  function normalize(rect,x,y){
    return [clamp((x-rect.left)*100/rect.width,14,86),clamp((y-rect.top)*100/rect.height,32,82)];
  }
  const held=p=>p.pointerHeld||p.keyHeld;
  const distance=(p,x,y,ratio)=>Math.hypot(p.x-x,(p.y-y)*ratio);
  function nearest(ps,x,y,ratio){
    return ps.filter(p=>p.clip&&!held(p)).sort((a,b)=>distance(a,x,y,ratio)-distance(b,x,y,ratio)).slice(0,3);
  }
  if(typeof module!=='undefined')module.exports={heading,cycle,normalize,nearest};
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

  function aim(p){p.tx=rand(13,87);p.ty=rand(32,84);p.v=rand(12,26);p.chasing=false}
  function move(p,dx,dy,len,dt,ratio){
    const step=Math.min(dt*p.v,len);
    if(!step)return;
    cycle(p,dx,dy,step/p.v);
    p.x+=dx/len*step;p.y+=dy/len*step/ratio;
  }
  function tickHome(s,dt){
    const {ps,ratio}=s;
    for(const p of ps){
      p.running=false;
      if(!p.clip||held(p))continue;
      if(p.wait>0){p.wait-=dt;continue}
      const dx=p.tx-p.x,dy=(p.ty-p.y)*ratio,len=Math.hypot(dx,dy);
      if(len<1.2){
        if(p.chasing&&s.ball&&distance(p,s.ball.x,s.ball.y,ratio)<4)expireIn(s,250);
        p.wait=rand(.45,2.6);aim(p);continue;
      }
      move(p,dx,dy,len,dt,ratio);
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
    dt*=s.slow ? .5 : 1;
    const target=route[s.waypoint];
    const dx=target[0]-a.x,dy=(target[1]-a.y)*s.ratio,len=Math.hypot(dx,dy);
    if(len<.001){s.waypoint=(s.waypoint+1)%4;return}
    move(a,dx,dy,len,dt,s.ratio);
    cycle(b,dx,dy,Math.min(dt,len/b.v));b.x=a.x+19;b.y=a.y+5;
  }
  function drawFour(p){
    const pose=p.running?Math.floor(p.phase):1;
    if(p.drawnDir===p.dir&&p.drawnPose===pose)return;
    p.drawnDir=p.dir;p.drawnPose=pose;
    p.icon.style.backgroundPosition=(pose*100/3)+'% '+(p.dir*100/3)+'%';
    p.el.dataset.dir=String(p.dir);p.el.dataset.frame=String(pose);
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
    p.showIdle?.(facing[p.dir],!p.running);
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
  function schedule(){if(yard&&(yard.demo||yard.ps.some(p=>p.clip))&&!yard.paused&&!pref.matches&&!document.hidden&&!raf)raf=requestAnimationFrame(advance)}
  function advance(ts){
    raf=0;
    if(!yard||yard.paused||!yard.zone.isConnected||document.hidden||pref.matches)return;
    const dt=last?clamp((ts-last)/1000,0,.06):0;last=ts;
    if(yard.demo){if(dt)tickRoute(yard,dt)}else tickHome(yard,dt);
    refresh(yard);schedule();
  }
  function clearBall(s){
    if(!s.ball)return;
    clearTimeout(ballTimer);ballTimer=0;s.ball.el.remove();s.ball=null;
    for(const p of s.ps)if(p.chasing){aim(p);p.wait=.2;draw(p)}
  }
  function expireIn(s,ms){
    if(!s.ball)return;
    const at=performance.now()+ms;
    if(s.ball.until<=at)return;
    s.ball.until=at;clearTimeout(ballTimer);
    ballTimer=setTimeout(()=>{if(yard===s)clearBall(s)},ms);
  }
  function sync(){
    stop();
    if(yard){
      if(yard.ball?.until<=performance.now())clearBall(yard);
      if(pref.matches){
        for(const p of yard.ps){if(p.chasing)aim(p);p.running=false}
        refresh(yard);
      }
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
  function mount(zone,{demo=false,label=null,pace=null,pause=null,reduced=null}={}){
    unmount();if(!zone)return;
    const idles=demo?null:window.ODBattleIdle?.create();
    const ps=[...zone.querySelectorAll('.pet')].map((el,i)=>{
      const icon=el.querySelector('.pup'),type=el.dataset.kind;
      const clip=Object.hasOwn(files,type)?new URL(files[type],src).href:null;
      const p={el,icon,clip,x:parseFloat(el.style.left),y:parseFloat(el.style.top),wait:i===0?.4:i*.08,phase:0,dir:demo?2:0};
      if(idles&&Object.hasOwn(idleDogs,type))p.showIdle=idles.actor(icon,i,idleDogs[type],'down');
      if(clip){
        el.dataset.atlas=type;
        icon.style.backgroundImage='url('+JSON.stringify(clip)+')';
        icon.style.backgroundSize='400% 400%';
      }
      aim(p);
      if(demo){p.v=23;return p}
      el.addEventListener('pointerdown',()=>{p.pointerHeld=true});
      for(const ev of ['pointerup','pointercancel','lostpointercapture','pointerleave'])el.addEventListener(ev,()=>{p.pointerHeld=false});
      el.addEventListener('focus',()=>{p.keyHeld=el.matches(':focus-visible')});
      el.addEventListener('blur',()=>{p.keyHeld=false});
      return p;
    });
    yard={zone,ps,idles,demo,label,pace,pause,reduced,ratio:1.78,waypoint:1,slow:false,paused:false,ball:null};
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
    const el=document.createElement('span');el.className='od-ball';el.setAttribute('aria-hidden','true');
    el.style.left=x+'%';el.style.top=y+'%';s.zone.append(el);s.ball={x,y,el,until:Infinity};
    if(!pref.matches)nearest(s.ps,x,y,s.ratio).forEach((p,i)=>{
      p.tx=clamp(x+[0,-12,12][i],13,87);p.ty=clamp(y+(i?5:1),32,84);
      p.v=rand(31,38);p.wait=0;p.chasing=true;draw(p);
    });
    expireIn(s,4000);return true;
  }
  window.ODYardRoam=Object.freeze({mount,mountGate,unmount,toss,steer,setPace,setPaused});
})();
