/* Read-only asset inspector: no campaign, saved game, art generation, or simulated gait. */
'use strict';
(() => {
  const C=window.OverDogsCanonicalArt;
  if(!C)return;
  const $=id=>document.getElementById(id);
  const labels={down:'Xuống',left:'Trái',right:'Phải',up:'Lên'};
  // Show the exact atlas used by the prototype. Leave the approved portrait
  // manifest and original walk/run clips alone; this is an additional view.
  const B=window.ODBattleIdleCatalog, root=new URL('../../',location.href);
  const ids={ 'vang-puppy':'vang-battle' };
  const available=new Map();
  for(const dog of [...C.roster,...C.household]){
    const battle=B?.clips?.[ids[dog.id]||dog.id];
    if(!battle||!Number.isInteger(battle.cell)||battle.cell<=0||!Array.isArray(battle.ms)
      ||battle.ms.length<2||battle.ms.some(ms=>!Number.isFinite(ms)||ms<=0)||B.directions?.join()!=='down,left,right,up')continue;
    const {file,cell,pivot,ms}=battle;
    const href=new URL(file,root).href;
    if(!href.startsWith(new URL('art/',root).href))continue;
    const prior=dog.clips.find(c=>c.action==='idle'&&C.assetHref(c.asset.file)===href);
    const current={
      id:prior?.id||'battle-idle',label:'Idle · Đứng yên 4 hướng',action:'idle',scope:'battle-idle',
      asset:{file:href,source:prior?.asset.source},
      framesPerDirection:ms.length,loop:true,
      frames:B.directions.flatMap((direction,row)=>(battle.facingMs?.[direction]||ms).map((delay,index)=>({
        direction,index,rect:[index*cell,row*cell,cell,cell],pivot,ms:delay
      })))
    };
    const authored=dog.id==='vang-puppy'?window.ODVangRun:window.ODYardRunCatalog?.[dog.id];
    const run=authored?{id:'yard-run-authored',label:'Run · Chạy 4 hướng',action:'run',scope:'yard-run-authored',
      asset:{file:new URL(authored.file,root).href},framesPerDirection:authored.rows[0].length,loop:true,
      frames:authored.rows.flatMap((row,r)=>row.map((f,i)=>({direction:authored.directions[r],index:i,rect:f.rect,pivot:authored.pivot,ms:f.ms})))
    }:null;
    available.set(dog.id,[current,...(run?[run]:[]),...dog.clips.filter(c=>c!==prior)]);
  }
  const clipsFor=d=>available.get(d.id)||d.clips;
  const reduce=window.matchMedia('(prefers-reduced-motion: reduce)');
  const images=new Map();
  let chosen=C.byId.milo, selectedClip=null, facing='right', idx=0, playing=false, timer=0, scopeToken=0, poseToken=0, ready=false;
  const safeScene=new URLSearchParams(location.search).get('scene');
  if(['one','five','home','ten','return'].includes(safeScene))$('yard-link').setAttribute('href','../../index.html?scene='+safeScene);
  const mk=(tag,cls,txt)=>{const el=document.createElement(tag);if(cls)el.className=cls;if(txt)el.textContent=txt;return el;};
  const clickButton=(label)=>{const b=mk('button',null,label);b.type='button';return b;};
  const sheets=(url)=>{
    if(!images.has(url)){
      const im=new Image();im.decoding='async';im.src=url;
      images.set(url,im.decode().then(()=>im).catch(e=>{images.delete(url);throw e;}));
    }
    return images.get(url);
  };
  function canvasPaint(out, image, rect) {
    const [x,y,w,h]=rect||[0,0,image.naturalWidth,image.naturalHeight];
    if(out.width!==w)out.width=w;
    if(out.height!==h)out.height=h;
    const ctx=out.getContext('2d');
    ctx.imageSmoothingEnabled=false;
    ctx.clearRect(0,0,w,h);
    ctx.drawImage(image,x,y,w,h,0,0,w,h);
  }
  function badgeText(d){
    if(available.has(d.id))return clipsFor(d).some(c=>c.action==='run')?'Idle + chạy':'Idle · 4 hướng';
    if(d.clips.some(c=>c.action==='run'))return 'Có clip chạy';
    if(d.clips.some(c=>c.action==='idle'))return 'Đứng 2 khung';
    if(d.clips.some(c=>c.action==='stand'))return '4 dáng tĩnh';
    return 'Chân dung tĩnh';
  }
  function choose(d,scroll){
    stop();
    chosen=d;facing='right';idx=0;ready=false;
    $('dog-heading').textContent=d.name;
    for(const b of document.querySelectorAll('[data-dog]'))b.setAttribute('aria-pressed',String(b.dataset.dog===d.id));
    $('inspect').dataset.dog=d.id;
    $('inspect').dataset.poseCount='0';
    $('portrait-wrap').hidden=!d.portrait;
    const clips=clipsFor(d);
    $('frame-panel').hidden=!clips.length;
    $('missing').hidden=!!clips.length;
    if(d.portrait){
      $('portrait-caption').textContent=d.type==='yard-story'?'Hình chó con của phần mở đầu':'Dáng ngang đã chốt · '+d.version;
      $('portrait').setAttribute('aria-label','Hình tham chiếu '+d.name);
      const ticket=++scopeToken;
      $('portrait').getContext('2d').clearRect(0,0,$('portrait').width,$('portrait').height);
      sheets(C.assetHref(d.portrait.file)).then(image=>{if(ticket===scopeToken&&d===chosen)canvasPaint($('portrait'),image,d.portrait.rect);}).catch(()=>{$('portrait-caption').textContent='Không tải được hình tham chiếu';});
    }else {scopeToken++;}
    const select=$('clip');select.replaceChildren();
    for(const c of clips){
      const item=mk('option',null,c.label);item.value=c.id;select.append(item);
    }
    selectedClip=clips[0]||null;
    select.value=selectedClip?.id||'';
    select.disabled=clips.length<2;
    updateOrigin();
    draw();
    if(scroll){
      $('dog-heading').focus({preventScroll:true});
      $('inspect').scrollIntoView({block:'start',behavior:'auto'});
    }
  }
  function updateOrigin(){
    const p=selectedClip?.asset.source||chosen.portrait?.source;
    const scope=selectedClip?.scope;
    if(scope==='yard-run-authored'){
      $('provenance').textContent='Cùng khung, nhịp và neo chân với bản nhập Godot. Chưa phải duyệt mỹ thuật cuối.';
      $('source').hidden=false;$('source').href=selectedClip.asset.file;$('source').textContent='Mở atlas Run';return;
    }
    if(scope==='battle-idle'){
      $('provenance').textContent='Idle của prototype, xem đúng atlas và thời lượng từng khung. Chưa phải duyệt animation cho bản sản xuất.';
      $('source').hidden=false;$('source').href=selectedClip.asset.file;
      $('source').textContent='Mở atlas Idle';return;
    }
    $('source').textContent='Xem nguồn đúng phiên bản';
    const use=scope==='lab-idle'||scope==='lab-stand'?'Dáng xem thử của Asset Lab, chưa duyệt thành animation sản xuất.':
      scope==='milo-v002'?'Clip Milo v002 đã xuất, chưa duyệt mỹ thuật; cắn và đánh dấu chỉ là sự kiện hình.':
      scope==='shipped-yard-run'||scope==='prototype-supper'?'Atlas chạy đã có trong bản sân, không phát sinh pose mới.':
      chosen.type==='yard-story'?'Ảnh Vàng con dùng riêng cho mở đầu.':'Chốt đúng hình ngang; không xác nhận chuyển động.';
    $('provenance').textContent=use+(p?' Nguồn '+p.commit.slice(0,7)+'.':'');
    $('source').hidden=!p;
    if(p)$('source').href='https://github.com/rua-den/over-dogs/blob/'+p.commit+'/'+p.path;
  }
  function frame(){
    return selectedClip.frames.find(f=>f.direction===facing&&f.index===idx);
  }
  function controls(){
    const n=selectedClip?.framesPerDirection||0;
    $('prev').disabled=n<2;$('next').disabled=n<2;
    $('play').disabled=n<2||reduce.matches||!ready;
    $('play').textContent=playing?'Dừng':'Phát clip';
    $('play').title=reduce.matches?'Thiết bị đang giảm chuyển động; vẫn có thể xem từng khung.':'';
  }
  function draw(){
    const id=++poseToken;
    if(!selectedClip){$('inspect').dataset.state='portrait-only';$('pose').textContent='';controls();return;}
    const f=frame(), c=selectedClip, name=chosen.name;
    $('inspect').dataset.state='loading';
    $('inspect').dataset.clip=c.id;
    $('inspect').dataset.direction=facing;
    $('inspect').dataset.index=String(idx);
    $('inspect').dataset.poseCount=String(c.framesPerDirection);
    $('frame').setAttribute('aria-label',name+' · '+labels[f.direction]+' · khung '+(f.index+1));
    $('pose').textContent=c.framesPerDirection===1?labels[facing]+' · một dáng tĩnh, không phát':
      'Khung '+(idx+1)+'/'+c.framesPerDirection+' · '+labels[facing]+' · '+f.ms+' ms'+(f.event?' · điểm động tác':'');
    for(const b of $('directions').children)b.setAttribute('aria-pressed',String(b.dataset.dir===facing));
    controls();
    sheets(C.assetHref(c.asset.file)).then(im=>{
      if(id!==poseToken)return;
      canvasPaint($('frame'),im,f.rect);
      canvasPaint($('mini'),im,f.rect);
      ready=true;
      $('inspect').dataset.state='ready';
      controls();
    }).catch(()=>{
      if(id===poseToken){stop();ready=false;$('inspect').dataset.state='error';$('pose').textContent='Không tải được atlas '+c.label;controls();}
    });
  }
  function stop(){
    window.clearTimeout(timer);timer=0;playing=false;
  }
  function step(delta) {
    if(!selectedClip||selectedClip.framesPerDirection<2)return;
    stop();
    const n=selectedClip.framesPerDirection;
    idx=(idx+n+delta)%n;
    draw();
  }
  function schedule(){
    if(!playing||document.hidden||reduce.matches||!selectedClip)return;
    timer=window.setTimeout(()=>{
      const n=selectedClip.framesPerDirection;
      if(idx===n-1&&!selectedClip.loop){stop();controls();return;}
      idx=(idx+1)%n;draw();schedule();
    },frame().ms);
  }
  $('clip').onchange=e=>{
    stop();ready=false;idx=0;
    selectedClip=clipsFor(chosen).find(v=>v.id===e.currentTarget.value);
    updateOrigin();draw();
  };
  for(const [dir,label] of Object.entries(labels)){
    const b=clickButton(label);b.dataset.dir=dir;
    b.onclick=()=>{stop();facing=dir;idx=0;draw();};
    $('directions').append(b);
  }
  $('prev').onclick=()=>step(-1);
  $('next').onclick=()=>step(1);
  $('play').onclick=()=>{
    if(playing){stop();controls();return;}
    if(reduce.matches||!selectedClip||selectedClip.framesPerDirection<2||!ready)return;
    if(!selectedClip.loop&&idx===selectedClip.framesPerDirection-1){idx=0;draw();}
    playing=true;controls();schedule();
  };
  $('light').onclick=()=>$('light').setAttribute('aria-pressed',String($('backdrop').classList.toggle('dark')));
  document.addEventListener('visibilitychange',()=>{if(document.hidden){stop();controls();}});
  reduce.addEventListener('change',()=>{if(reduce.matches)stop();controls();});
  $('inspect').addEventListener('keydown',e=>{
    if(e.altKey||e.shiftKey||e.ctrlKey||e.metaKey||e.target.matches('select,input,textarea'))return;
    if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();step(e.key==='ArrowLeft'?-1:1);}
  });
  for(const [n,label] of [[C.roster.length,'dáng đã chốt'],[C.roster.filter(d=>available.has(d.id)).length+'/'+C.roster.length,'cún có Idle 4 hướng'],[C.household.filter(d=>available.has(d.id)).length+'/'+C.household.length,'cún của sân có Idle']]){
    const el=mk('span');el.append(mk('b',null,String(n)),' '+label);$('numbers').append(el);
  }
  for(const [i,d] of C.roster.entries()){
    const b=clickButton();b.className='dog';b.dataset.dog=d.id;
    const img=mk('img');img.src=C.assetHref(d.portrait.file);img.alt='';img.width=90;img.height=90;img.loading=i<6?'eager':'lazy';
    b.append(img,mk('strong',null,d.name),mk('span','badge'+(!clipsFor(d).length?' still':''),badgeText(d)));
    b.onclick=()=>choose(d,true);$('roster').append(b);
  }
  for(const d of C.household){
    const b=clickButton(d.name);b.dataset.dog=d.id;b.onclick=()=>choose(d,true);$('household').append(b);
  }
  choose(chosen,false);
})();
