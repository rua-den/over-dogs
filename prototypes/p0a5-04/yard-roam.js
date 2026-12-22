/* P0A.5-03 roaming port. All state is ephemeral and scoped to the home view. */
(() => {
  'use strict';
  const clamp=(v,lo,hi)=>Math.min(hi,Math.max(lo,v)), rand=(lo,hi)=>lo+Math.random()*(hi-lo);
  const paths={milo:['milo',[100,100,100,100]],'pack:0':['co-vang',[84,77,84,77]],
    'pack:1':['golden-retriever',[84,77,84,77]],'pack:4':['border-collie',[100,100,100,100]],
    dachshund:['dachshund',[95,95,105,105]],pug:['pug',[95,95,105,105]]};
  const base=new URL('art/run/',document.currentScript.src);
  const pref=window.matchMedia('(prefers-reduced-motion: reduce)');
  let yard=null,raf=0,last=0;
  function aim(p){p.tx=rand(13,87);p.ty=rand(32,84);p.v=rand(12,26)}
  function tick(ps,dt,ratio){
    for(const p of ps){
      p.running=false;if(p.hold)continue;
      if(p.wait>0){p.wait-=dt;continue}
      const dx=p.tx-p.x,dy=(p.ty-p.y)*ratio,len=Math.hypot(dx,dy);
      if(len<2){p.wait=rand(.45,2.6);aim(p);continue}
      const horizontal=Math.abs(dx)>Math.abs(dy)*([1,2].includes(p.dir)?.82:1.18);
      const dir=horizontal?(dx>0?2:1):(dy>0?0:3);
      if(dir!==p.dir)p.phase=0;
      p.dir=dir;p.running=true;p.phase+=dt*1000;
      if(Math.abs(dx)>1.3)p.face=Math.sign(dx);
      const step=Math.min(dt*p.v,len);p.x+=dx/len*step;p.y+=dy/len*step/ratio;
    }
    for(let i=0;i<ps.length;i++)for(let j=0;j<i;j++){
      const a=ps[i],b=ps[j];let dx=a.x-b.x,dy=(a.y-b.y)*ratio,r=Math.hypot(dx,dy);
      if(r>=15)continue;if(r<.001){dx=.01;dy=0;r=.01}
      const push=(15-r)*.28/r;
      if(!a.hold){a.x+=dx*push;a.y+=dy*push/ratio}
      if(!b.hold){b.x-=dx*push;b.y-=dy*push/ratio}
    }
    for(const p of ps){p.x=clamp(p.x,12,88);p.y=clamp(p.y,31,85)}
  }
  function frame(ms,durations){let t=ms%durations.reduce((a,b)=>a+b,0);for(let i=0;i<4;i++){t-=durations[i];if(t<0)return i}return 0}
  function draw(p){
    const {el,icon}=p;el.style.left=p.x.toFixed(3)+'%';el.style.top=p.y.toFixed(3)+'%';el.style.zIndex=String(Math.round(p.y));
    if(p.running&&p.clip){
      icon.style.backgroundImage='url("'+p.clip+'")';icon.style.backgroundSize='400% 400%';
      icon.style.backgroundPosition=(frame(p.phase,p.durations)*100/3)+'% '+(p.dir*100/3)+'%';icon.style.transform='';
    }else if(p.running&&p.legacy==='na'){
      // Na has a directional sheet. Vàng's sheet is a UI atlas: only its first cell is the standing puppy.
      icon.style.backgroundPosition=(Math.floor(p.phase/110)%4*100/3)+'% '+(p.legacy==='na'?p.dir*100/3:0)+'%';
      icon.style.transform=p.legacy==='vang'?'scaleX('+p.face+')':'';
    }else{
      icon.style.cssText=p.idle;const hop=p.running?Math.abs(Math.sin(p.phase/105))*2:0;icon.style.transform='translateY(-'+hop.toFixed(2)+'px) scaleX('+p.face+')';
    }
  }
  function stop(){if(raf)cancelAnimationFrame(raf);raf=0;last=0}
  function schedule(){if(yard&&!pref.matches&&!document.hidden&&!raf)raf=requestAnimationFrame(advance)}
  function advance(ts){raf=0;if(!yard||!yard.zone.isConnected||document.hidden||pref.matches)return;
    const dt=last?clamp((ts-last)/1000,0,.06):0;last=ts;
    tick(yard.ps,dt,yard.ratio);yard.ps.forEach(draw);schedule()
  }
  function sync(){stop();if(yard){if(pref.matches)for(const p of yard.ps){p.running=false;draw(p)}schedule()}}
  pref.addEventListener('change',sync);document.addEventListener('visibilitychange',sync);
  function unmount(){stop();yard?.observer?.disconnect();yard=null}
  function mount(zone){unmount();if(!zone)return;
    const ps=[...zone.querySelectorAll('.pet')].map((el,i)=>{
      const icon=el.querySelector('.pup'),type=el.dataset.kind,variant=paths[type],p={el,icon,idle:icon.style.cssText,
        x:parseFloat(el.style.left),y:clamp(parseFloat(el.style.top),31,85),wait:i===0?.4:i*.08,phase:i*50,dir:0,face:1,
        clip:variant&&new URL(variant[0]+'.webp',base).href,durations:variant?.[1],legacy:['na','vang'].includes(type)?type:null};
      aim(p);el.addEventListener('pointerdown',()=>{p.hold=true});
      for(const ev of ['pointerup','pointercancel','lostpointercapture','pointerleave'])el.addEventListener(ev,()=>{p.hold=false});
      el.addEventListener('focus',()=>{if(el.matches(':focus-visible'))p.hold=true});
      el.addEventListener('blur',()=>{p.hold=false});return p;
    });
    yard={zone,ps,ratio:1.78};const resize=()=>{if(yard?.zone===zone&&zone.clientWidth)yard.ratio=clamp(zone.clientHeight/zone.clientWidth,.6,3)};
    resize();if(typeof ResizeObserver!=='undefined'){yard.observer=new ResizeObserver(resize);yard.observer.observe(zone)}ps.forEach(draw);schedule();
  }
  function toss(){
    if(!yard||!yard.ps.length)return false;
    const x=rand(25,75),y=rand(45,75),old=yard.zone.querySelector('.od-ball');
    old?.remove();const ball=document.createElement('span');ball.className='od-ball';ball.setAttribute('aria-hidden','true');ball.style.left=x+'%';ball.style.top=y+'%';yard.zone.append(ball);
    yard.ps.forEach((p,i)=>{const a=2*Math.PI*i/yard.ps.length;p.tx=clamp(x+8*Math.cos(a),13,87);p.ty=clamp(y+5*Math.sin(a),32,84);p.v=30;p.wait=0});
    return true;
  }
  window.ODYardRoam=Object.freeze({mount,unmount,toss});
})();