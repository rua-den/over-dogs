/* Documented in idle-catalog.json. The player only samples source pixels; it never moves a whole portrait to simulate an Idle. */
(() => {
  'use strict';
  const catalog = globalThis.ODBattleIdleCatalog;
  if (!catalog || !document.currentScript) return;
  const base = new URL('../', document.currentScript.src);
  const sheets = new Map();
  const aliases = {vang:'vang-battle',collie:'border-collie',husky:'siberian-husky',golden:'golden-retriever',pembroke:'pembroke-corgi'};

  // Exact identity and Idle grid; these are not breed-wide skins. An unfamiliar
  // source clip, opposing unit or moving yard actor keeps its original pixels.
  const fittedIdles=new Map([
    ['vang-battle',{file:'art/battle-idle-v1/vang-battle.png',cell:128,folder:'gear-vang-idle-v1'}],
    ['milo',{file:'art/roster-v003/atlas/milo/idle.png',cell:256,folder:'gear-milo-idle-v1'}],
    ['border-collie',{file:'art/roster-v003/atlas/lab/border-collie.png',cell:256,folder:'gear-collie-idle-v1',owner:'collie'}],
    ['golden-retriever',{file:'art/roster-v003/atlas/lab/golden-retriever.png',cell:256,folder:'gear-golden-idle-v1',owner:'golden'}],
    ['dachshund',{file:'art/battle-idle-v1/dachshund.png',cell:128,folder:'gear-dachshund-idle-v1',owner:'dachshund'}],
    ['pug',{file:'art/battle-idle-v1/pug.png',cell:128,folder:'gear-pug-idle-v1',owner:'pug'}]
  ]);
  const wornSlots=[
    ['field-vest'],['soft-paws','leather-paws','runner-paws'],
    ['cloth-band','blue-band','guard-band'],['red-collar','reed-collar','tin-collar']
  ];
  function registered(identity, {foe,rosterId}, clip, items) {
    const fit=fittedIdles.get(identity);
    if(foe||!fit||(fit.owner&&fit.owner!==rosterId)||clip.file!==fit.file||clip.cell!==fit.cell||clip.ms.length!==2||!Array.isArray(items))return [];
    return wornSlots.map(slot=>slot.find(id=>items.includes(id))).filter(Boolean)
      .map(id=>[id,'art/'+fit.folder+'/'+id+'.png']);
  }
  function sheet(clip) {
    if (!sheets.has(clip.file)) {
      const image=new Image();
      const promise=new Promise((ok,fail)=>{
        image.onload=()=>{
          if(image.naturalWidth!==clip.cell*clip.ms.length || image.naturalHeight!==clip.cell*catalog.directions.length)
            fail(Error('Invalid battle Idle grid: '+clip.file));
          else ok(image);
        };
        image.onerror=()=>fail(Error('Unavailable battle Idle: '+clip.file));
      });
      image.src=new URL(clip.file,base).href;
      sheets.set(clip.file,promise);
      // On a later board creation, recover after a transient decode/network failure.
      promise.catch(()=>{if(sheets.get(clip.file)===promise)sheets.delete(clip.file);});
    }
    return sheets.get(clip.file);
  }

  // At most one timeout per board, scheduled at the next real pose transition.
  // Simulation remains independent: no gameplay time, events or saves enter here.
  function create(){
    const entries=new Map();
    const reduced=window.matchMedia('(prefers-reduced-motion: reduce)');
    let inactive=false, paused=false, ended=false, timeout=0, clock=0, last=performance.now();
    function active(){return !ended&&!paused&&!document.hidden&&!inactive&&!reduced.matches;}
    function advance(){
      const now=performance.now(); if (active()) clock+=Math.max(0,now-last); last=now;
    }
    function paint(v,frame,row){
      if(v.frame===frame && v.row===row)return;
      const {cell}=v.clip,ctx=v.ctx;
      ctx.clearRect(0,0,cell,cell);
      ctx.drawImage(v.image,frame*cell,row*cell,cell,cell,0,0,cell,cell);
      const drawn=[];
      for(const [id,layer] of v.gear){
        if(!layer)continue;
        ctx.drawImage(layer,frame*cell,row*cell,cell,cell,0,0,cell,cell);drawn.push(id);
      }
      if(drawn.length){
        v.canvas.dataset.equippedItems=drawn.join(' ');
        v.canvas.dataset.equippedFrames='idle:'+catalog.directions[row]+':'+frame;
      }else{delete v.canvas.dataset.equippedItems;delete v.canvas.dataset.equippedFrames;}
      if(v.row!==row){
        const facing=catalog.directions[row];
        v.canvas.style.setProperty('--idle-facing-scale',String(v.clip.facingScale?.[facing]??1));
      }
      v.frame=frame;v.row=row;
      v.canvas.dataset.frame=String(frame);v.canvas.dataset.facing=catalog.directions[row];
    }
    function update(){
      clearTimeout(timeout); timeout=0;
      if(ended)return;
      advance();
      let due=Infinity;
      for(const v of entries.values()){
        if(!v.image||v.token.hidden||(v.live&&!v.showIdle))continue;
        const row=catalog.directions.indexOf(v.facing);
        let frame=0;
        if(reduced.matches || v.windup || v.actionUntil>clock) {
          if(v.actionUntil>clock) due=Math.min(due,v.actionUntil-clock);
        } else {
          const durations=v.clip.facingMs?.[v.facing]||v.clip.ms;
          const phase=(clock+v.offset)%v.totals[row];
          let end=0;
          for(let i=0;i<durations.length;i++){
            end+=durations[i];
            if(phase<end){frame=i;due=Math.min(due,end-phase);break;}
          }
        }
        paint(v,frame,row);
      }
      if(active() && Number.isFinite(due))timeout=setTimeout(update,Math.max(1,Math.ceil(due)));
    }
    function setInactive(b){advance();inactive=b;update();}
    const blur=()=>setInactive(true),focus=()=>setInactive(false);
    const vis=()=>{last=performance.now(); update();};
    window.addEventListener('blur',blur);window.addEventListener('focus',focus);
    document.addEventListener('visibilitychange',vis);reduced.addEventListener('change',vis);
    function add(token,u,live=false,wornIds=[]){
      // Never resolve an opposing unit from the canine namespace.
      const group=u.foe?catalog.foes:catalog.clips;
      const identity=u.foe?u.art:(aliases[u.art]||u.art);
      if(!Object.hasOwn(group,identity))return;
      const clip=group[identity];
      const canvas=document.createElement('canvas');canvas.width=canvas.height=clip.cell;
      canvas.className=live?'od-live-idle':'od-idle-frame';canvas.setAttribute('aria-hidden','true');canvas.hidden=true;
      const ctx=canvas.getContext('2d');if(!ctx)return;
      const totals=catalog.directions.map(facing=>(clip.facingMs?.[facing]||clip.ms).reduce((a,b)=>a+b,0));
      // Different individual animals breathe/blink at different times.
      const v={clip,ctx,canvas,totals,token,live,gear:new Map(),showIdle:true,pos:u.pos,facing:u.dir<0?'left':'right',frame:-1,row:-1,image:null,actionUntil:0,windup:false,offset:u.id*193};
      const fallback=token.querySelector('.od-b-dog');
      ctx.imageSmoothingEnabled=false;canvas.dataset.identity=identity;canvas.dataset.faction=u.foe?'foe':'ally';
      canvas.style.transformOrigin=clip.pivot.map(x=>(x*100/clip.cell)+'%').join(' ');
      entries.set(u.id,v);token.append(canvas);
      for(const [id,file] of registered(identity,u,clip,wornIds)){
        v.gear.set(id,null); // stable painter order, independent of download order.
        sheet({file,cell:clip.cell,ms:clip.ms}).then(layer=>{
          if(ended||entries.get(u.id)!==v)return;
          v.gear.set(id,layer);v.frame=-1;update(); // also paint a stationary/reduced-motion actor.
        }).catch(()=>{}); // a missing garment never hides the dog.
      }
      sheet(clip).then(img=>{
        if(ended || entries.get(u.id)!==v)return;
        v.image=img;update();canvas.hidden=live&&!v.showIdle;
        if(live){token.toggleAttribute('data-live-pose',v.showIdle);}else if(fallback)fallback.hidden=true;
      }).catch(()=>{canvas.remove();if(entries.get(u.id)===v)entries.delete(u.id);});
    }
    // Independent of battle units: live scene actors keep their own geometry, hit
    // target, and source artwork fallback. Walking shows their real Run instead.
    function actor(host,id,identity,facing='down',wornIds=[],rosterId=null){
      add(host,{id,art:identity,foe:false,dir:1,rosterId},true,wornIds);
      const v=entries.get(id);if(!v)return null;
      v.facing=facing;host.dataset.actorIdentity=identity;
      return (dir,showIdle)=>{
        if(!catalog.directions.includes(dir)||(v.facing===dir&&v.showIdle===showIdle))return;
        v.facing=dir;v.showIdle=showIdle;
        if(v.image){
          // Paint in the new direction before removing the run art.
          update();v.canvas.hidden=!showIdle;host.toggleAttribute('data-live-pose',showIdle);
        }
      };
    }
    function clear(){entries.clear();clearTimeout(timeout);timeout=0;clock=0;last=performance.now();}
    function direction(a,b){
      const dx=(b%5)-(a%5), dy=Math.floor(b/5)-Math.floor(a/5);
      if(Math.abs(dx)>=Math.abs(dy)&&dx)return dx<0?'left':'right';
      return dy?(dy<0?'up':'down'):null;
    }
    function sync(units,acting){
      advance();
      for(const u of units){
        const v=entries.get(u.id);if(!v)continue;
        if(u.hp<=0){entries.delete(u.id);continue;}
        const target=units[acting.get(u.id)];
        const heading=v.pos!==u.pos?direction(v.pos,u.pos):target?direction(u.pos,target.pos):null;
        if(heading)v.facing=heading;v.pos=u.pos;
        v.windup=Boolean(u.windup);
        if(acting.has(u.id))v.actionUntil=clock+245;
      }
      update();
    }
    return {add,actor,clear,sync,pause(value){advance();paused=Boolean(value);update();},destroy(){
      if(ended)return;ended=true;clear();
      window.removeEventListener('blur',blur);window.removeEventListener('focus',focus);
      document.removeEventListener('visibilitychange',vis);reduced.removeEventListener('change',vis);
    }};
  }
  globalThis.ODBattleIdle=Object.freeze({create});
})();
