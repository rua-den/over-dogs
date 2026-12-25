/* F03–04: placement and an identical scripted HUD replay. This page does not touch a game engine or save. */
(() => {
  'use strict';
  const $=s=>document.querySelector(s), $$=s=>[...document.querySelectorAll(s)];
  const shell=$('.ab-shell'),area=$('.ab-measure'),board=$('#board'),squad=$('#squad');
  const start=$('#start'),pause=$('#pause'),status=$('#status');
  const templates=[
    ['Vàng','vang-battle','dog-vang.png',100],['Mực','border-collie','dog-collie.png',26],['Milo','milo','',100],
    ['Bắp','golden-retriever','dog-golden.png',87],['Lạp Xưởng','dachshund','',100]
  ];
  const stage=globalThis.ODMVPBattle?.stages?.find(s=>s.id==='san-phoi-giu-co');
  if(!stage||!globalThis.ODBattleIdle){status.textContent='Thiếu dữ liệu bản thử. Về sân rồi tải lại.';start.disabled=true;return;}
  const identities=templates.map(([name,art,fallback,hp],id)=>({name,art,fallback,hp,atb:[55,76,32,51,67][id],foe:false,id}));
  stage.foes.forEach((u,index)=>identities.push({name:u.name,art:u.art,fallback:'unknown-foe.svg',hp:100,atb:37+9*index,foe:true,id:index+5}));
  const scene=new URLSearchParams(location.search).get('scene');
  if(['one','five','home','ten','return','welcome','loss','loss-battle'].includes(scene))$('#back').href='../index.html?scene='+encodeURIComponent(scene);
  function el(tag,klass,text){const v=document.createElement(tag);v.className=klass;if(text!==undefined)v.textContent=text;return v;}
  let cols=5,rows=6,form,selected=0,focusIndex=0,mode='setup',idle,actors,tiles,stakes;
  let speed=1,paused=false,elapsed=0,frame=0,last=0,published=-1;
  const end=12000;
  const translate=p=>{const row=Math.floor(p/5);return (row+(cols===6&&row>=3?1:0))*cols+p%5;};
  function dims(){
    const h=area.clientHeight,w=$('.ab-head').clientWidth,sh=Math.floor(h*.6);
    const cell=Math.max(1,Math.floor(Math.min((w-24)/cols,sh/rows)));
    shell.style.setProperty('--scene-h',sh+'px');shell.style.setProperty('--cell',cell+'px');
    $('#dimensions').textContent=cols+'×'+rows+' · Ô '+cell+' × '+cell+' px CSS · Vùng dùng được '+w+' × '+h+' px'+(cell<44?' · Ô dưới 44 px; thử chọn bằng hàng tên.':'.');
  }
  function meters(actor,health,atb,active){
    actor.hp.style.width=health+'%';actor.atb.style.width=atb+'%';
    actor.alert.hidden=health>30;actor.node.toggleAttribute('data-low',health<=30);
    actor.node.parentElement.toggleAttribute('data-acting',active);
  }
  function pick(actor){
    if(mode!=='setup')return;
    selected=actor;status.textContent='Đã chọn '+identities[actor].name+'. Chạm ô trống hoặc cún để đổi.';
    drawPlacement();
  }
  function drawPlacement(){
    tiles.forEach((tile,i)=>{
      const index=form.indexOf(i),enemy=identities.find(u=>u.foe&&translate(stage.foes[u.id-5].pos)===i);
      tile.toggleAttribute('data-selected',index>=0&&index===selected);
      tile.setAttribute('aria-label','Hàng '+(Math.floor(i/cols)+1)+', cột '+(i%cols+1)+': '+(index>=0?identities[index].name+(identities[index].hp<=30?', ít máu':'')+(index===selected?', đang chọn':''):enemy?'quái '+enemy.name:stakes.has(i)?'cọc '+(i%cols===0?'trái':i%cols===2?'giữa':'phải'):'trống'));
    });
    actors.slice(0,5).forEach((a,i)=>tiles[form[i]].append(a.node));
    [...squad.children].forEach((b,i)=>b.setAttribute('aria-pressed',String(i===selected)));
  }
  function move(i){
    if(mode!=='setup')return;
    const previous=form.indexOf(i);
    if(i<(rows-3)*cols){status.textContent='Chỉ xếp cún ở ba hàng dưới.';return;}
    if(selected===null){if(previous>=0)pick(previous);else status.textContent='Chọn một cún trước.';return;}
    if(previous===selected){pick(selected);return;}
    const who=selected,from=form[who];
    if(previous>=0)form[previous]=from;
    form[who]=i;selected=null;
    status.textContent=previous<0?'Đã chuyển '+identities[who].name+'.':'Đã đổi chỗ '+identities[who].name+' và '+identities[previous].name+'.';
    drawPlacement();
  }
  function paintReplay(t){
    const tick=Math.floor(t/200);if(tick===published)return;published=tick;
    const s=tick*.2;
    $('#timer').value=s.toFixed(1).replace('.',',')+'s';
    $('#ours').value=Math.floor(8+s)+'/20';
    $('#theirs').value=Math.min(9,Math.floor(4+s*.45))+'/20';
    const take=Math.floor(s*2)%10,charge=i=>t===0?identities[i].atb:(identities[i].atb+tick*(13+i%3))%100;
    actors.forEach((a,i)=>meters(a,Math.max(7,identities[i].hp-Math.floor(s*.7)*((i%3)+1)),charge(i),mode==='run'&&i===take));
    for(const [position,flag] of stakes){
      const side=position%cols===0?'ally':position%cols===2?(s>=3?'ally':'none'):'foe';
      flag.dataset.owner=side;flag.textContent=side==='ally'?'◆':side==='foe'?'▲':'⚑';
      flag.setAttribute('aria-label','Cọc '+(side==='ally'?'cún giữ':side==='foe'?'quái giữ':'chưa có phe'));
    }
  }
  function controls(){
    board.dataset.phase=mode;board.dataset.paused=String(paused);
    start.disabled=mode!=='setup';
    pause.disabled=mode!=='run';pause.textContent=paused?'Tiếp tục':'Tạm dừng';pause.setAttribute('aria-pressed',String(paused));
    $$('[data-speed]').forEach(b=>{b.disabled=mode!=='run';b.setAttribute('aria-pressed',String(+b.dataset.speed===speed));});
    [...squad.children].forEach(b=>b.disabled=mode!=='setup');
    tiles.forEach(b=>b.disabled=mode!=='setup');
  }
  function raf(now){
    frame=0;if(mode!=='run'||paused||document.hidden)return;
    elapsed=Math.min(end,elapsed+Math.max(0,now-last)*speed);last=now;
    if(elapsed===end){mode='done';idle.pause(true);controls();status.textContent='Kết quả mẫu: Cún giữ sân. Không cộng thưởng.';}
    paintReplay(elapsed);if(mode==='run')frame=requestAnimationFrame(raf);
  }
  function schedule(){cancelAnimationFrame(frame);frame=0;if(mode==='run'&&!paused&&!document.hidden){last=performance.now();frame=requestAnimationFrame(raf);}}
  function reset(layout){
    cancelAnimationFrame(frame);frame=0;idle?.destroy();idle=globalThis.ODBattleIdle.create();
    cols=layout;rows=cols+1;focusIndex=translate(22);selected=0;mode='setup';speed=1;paused=false;elapsed=0;published=-1;
    form=[22,16,18,25,29].map(translate);stakes=new Map();
    board.style.setProperty('--columns',cols);board.style.setProperty('--rows',rows);
    board.dataset.layout=cols+'x'+rows;
    board.replaceChildren(...Array.from({length:cols*rows},(_,i)=>{
      const tile=el('button','ab-tile');tile.type='button';tile.dataset.cell=i;
      tile.tabIndex=i===focusIndex?0:-1;tile.toggleAttribute('data-home',i>=(rows-3)*cols);return tile;
    }));
    tiles=[...board.children];
    for(const old of [10,12,14]){const flag=el('span','ab-flag');tiles[translate(old)].append(flag);stakes.set(translate(old),flag);}
    actors=identities.map(u=>{
      const token=el('span','ab-actor');token.dataset.id=u.art;token.dataset.actor=u.name;token.toggleAttribute('data-foe',u.foe);
      const sign=el('span','ab-marker',u.foe?'▲':'◆'),alert=el('span','ab-low','!');sign.setAttribute('aria-hidden','true');alert.setAttribute('aria-hidden','true');
      if(u.fallback){const img=el('img','ab-art od-b-dog');img.alt='';img.src='../battle/assets/'+u.fallback;img.draggable=false;token.append(img);}
      const bars=el('span','ab-bars'),hp=el('i','ab-hp'),atb=el('i','ab-atb');
      hp.append(el('b',''));atb.append(el('b',''));bars.append(hp,atb);token.append(sign,alert,bars);
      tiles[u.foe?translate(stage.foes[u.id-5].pos):form[u.id]].append(token);
      if(u.foe)idle.add(token,{id:u.id,foe:true,art:u.art,dir:1});
      else idle.actor(token,u.id,u.art,'up');
      return {node:token,hp:hp.firstChild,atb:atb.firstChild,alert};
    });
    squad.replaceChildren(...identities.slice(0,5).map(u=>{
      const button=el('button','ab-btn',u.name);button.type='button';
      button.append(el('small','',u.hp+'% HP'));button.addEventListener('click',()=>pick(u.id));return button;
    }));
    $$('[data-layout]').forEach(b=>b.setAttribute('aria-pressed',String(+b.dataset.layout===cols)));
    status.textContent='Chạm cún rồi chạm ô đích nửa dưới.';
    dims();drawPlacement();paintReplay(0);controls();
  }
  shell.addEventListener('click',e=>{
    const tile=e.target.closest('[data-cell]'),layout=e.target.closest('[data-layout]'),rate=e.target.closest('[data-speed]');
    if(tile){move(+tile.dataset.cell);return;}
    if(layout&&+layout.dataset.layout!==cols){reset(+layout.dataset.layout);return;}
    if(rate&&mode==='run'){speed=+rate.dataset.speed;controls();schedule();}
  });
  board.addEventListener('keydown',e=>{
    const tile=e.target.closest('[data-cell]'),moves={ArrowLeft:-1,ArrowRight:1,ArrowUp:-cols,ArrowDown:cols};
    if(!tile||mode!=='setup'||!(e.key in moves))return;
    e.preventDefault();const from=+tile.dataset.cell,next=from+moves[e.key];
    if(next<0||next>=tiles.length||Math.abs(moves[e.key])===1&&Math.floor(from/cols)!==Math.floor(next/cols))return;
    tiles[focusIndex].tabIndex=-1;focusIndex=next;tiles[next].tabIndex=0;tiles[next].focus();
  });
  start.addEventListener('click',()=>{
    if(mode!=='setup')return;
    mode='run';status.textContent='Đang xem trận mẫu tự chạy. Không cần chạm.';controls();schedule();
  });
  pause.addEventListener('click',()=>{
    if(mode!=='run')return;
    paused=!paused;idle.pause(paused);status.textContent=paused?'Đã tạm dừng. HP và ATB giữ nguyên.':'Đã tiếp tục trận mẫu.';controls();schedule();
  });
  $('#reset').addEventListener('click',()=>reset(cols));
  addEventListener('resize',dims);document.addEventListener('visibilitychange',schedule);
  reset(5);
})();
