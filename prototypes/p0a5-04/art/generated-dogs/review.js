'use strict';
(() => {
 const M=window.OverDogsLookbook; if(!M)return;
 const $=id=>document.getElementById(id),el=(tag,cls)=>{const x=document.createElement(tag);if(cls)x.className=cls;return x};
 const dirs={down:'Xuống',left:'Trái',right:'Phải',up:'Lên'}, clips={mark:'Đánh dấu',idle:'Đứng thở'};
 const names={stand:'Đứng trụ',shift:'Dồn trọng lượng',leg_lift:'Nhấc chân sau',settle:'Hạ chân',attentive:'Chú ý',relaxed:'Thả lỏng'};
 let action='mark',dir='down',index=0,elapsed=0,playing=false,raf=0,last=0,pins=false,fit=true;
 const switches=(holder,ids,fn)=>{for(const [key,title] of Object.entries(ids)){const b=el('button');b.type='button';b.dataset.key=key;b.textContent=title;b.onclick=()=>fn(key);holder.append(b)}};
 const frame=()=>M.clips[action].frames.find(f=>f.index===index&&f.direction===dir);
 const emit=()=>{const detail=frame().event;if(detail)document.dispatchEvent(new CustomEvent('od:lookbook-frame-event',{detail:{action,dir,index,event:detail}}))};
 const draw=()=>{const c=M.clips[action],r=c.directions.indexOf(dir),f=frame();for(const target of ['pose','mini32','mini48']){const s=$(target);s.style.backgroundImage='url("'+c.file+'")';s.style.backgroundSize=c.columns*100+'% '+c.rows*100+'%';s.style.backgroundPosition=(100*index/(c.columns-1))+'% '+(100*r/(c.rows-1))+'%';s.dataset.index=index;s.dataset.direction=dir;s.dataset.action=action;}
  const hero=$('pose');hero.setAttribute('aria-label','Milo · '+dirs[dir]+' · '+names[f.pose]);hero.replaceChildren();
  if(pins)for(const p of (f.plantedPaws||[])){const n=el('i','pin');n.style.left=p[0]/c.cell*100+'%';n.style.top=p[1]/c.cell*100+'%';hero.append(n)}
  for(const [group,key] of [['clips',action],['dirs',dir]])for(const b of $(group).children)b.setAttribute('aria-pressed',String(b.dataset.key===key));
  $('counter').textContent=(index+1)+'/'+c.columns+' · '+names[f.pose]+' · '+f.ms+' ms'+(f.event?' · sự kiện hình ảnh':'');$('play').textContent=playing?'Dừng':'Chạy';$('pins').disabled=action!=='mark';};
 const stop=()=>{playing=false;cancelAnimationFrame(raf);last=0;elapsed=0};
 const step=(delta)=>{stop();const n=M.clips[action].columns;index=(index+delta+n)%n;draw()}; // stepping never dispatches a timed event
 const advance=(dt)=>{const c=M.clips[action];elapsed+=dt;while(elapsed>=c.durationMs[index]){elapsed-=c.durationMs[index];index=(index+1)%c.columns;emit()}draw()};
 function tick(t){if(!playing)return;if(last)advance(t-last);last=t;raf=requestAnimationFrame(tick)}
 const play=()=>{if(playing)stop();else {playing=true;last=0;raf=requestAnimationFrame(tick)}draw()};
 switches($('clips'),clips,k=>{stop();action=k;index=0;draw()});switches($('dirs'),dirs,k=>{stop();dir=k;index=0;draw()});
 $('prev').onclick=()=>step(-1);$('step').onclick=()=>step(1);$('play').onclick=play;
 $('pins').onclick=()=>{pins=!pins;$('pins').setAttribute('aria-pressed',pins);draw()};$('bg').onclick=()=>{$('bg').setAttribute('aria-pressed',document.body.classList.toggle('dark'))};
 document.addEventListener('visibilitychange',()=>{if(document.hidden){stop();draw()}});
 document.addEventListener('keydown',e=>{if(e.altKey||e.ctrlKey||e.metaKey||e.target?.matches('input,select,textarea'))return;if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();step(e.key==='ArrowLeft'?-1:1)}else if(e.key===' '&&!e.target.closest('button,a')){e.preventDefault();play()}});
 const figure=(src,label,sub,cls)=>{const f=el('figure',cls),im=el('img'),cap=el('figcaption');im.src=src;im.decoding='async';im.alt='';cap.textContent=label;if(sub){const small=el('small');small.textContent=sub;cap.append(small)}f.append(im,cap);return f};
 M.roster.forEach(x=>$('roster').append(figure(x.file,x.name,x.age==='puppy'?'Chó con':x.breed,'tile pet')));M.gear.forEach(x=>$('inventory').append(figure(x.file,x.name,null,'tile')));
 const drawFit=()=>{$('fits').replaceChildren();for(const [id,v] of Object.entries(M.staticTryOn)){const d=M.roster.find(g=>g.id===id);$('fits').append(figure(fit?v.file:d.file,d.name,null,''))}$('fit').setAttribute('aria-pressed',fit);$('fit').textContent=fit?'Đang đeo vòng · tháo ra':'Chưa đeo vòng · mặc thử'};$('fit').onclick=()=>{fit=!fit;drawFit()};
 // Explicit deterministic timing hook is only present in this separate QA page with ?qa=1.
 if(new URLSearchParams(location.search).get('qa')==='1')window.odLookbookQA=Object.freeze({advance,read:()=>({action,dir,index,elapsed,playing,clipLength:M.clips[action].columns})});
 draw();drawFit();
})();
