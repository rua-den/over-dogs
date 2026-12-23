/* OverDogs private neighborhood MVP. Deterministic 300ms ATB; this file does not touch saves, rewards or currency. */
(() => {
  'use strict';
  const COLS=5, ROWS=6, TICK_MS=300;
  const STANDARD=Object.freeze([22,16,18,25,29]);
  const STAKE_CELLS=Object.freeze([10,12,14]);
  const STAKE_NAMES=['Trái','Giữa','Phải'];
  const HOLD_MS=20000, LIMIT_MS=90000;
  const PX=p=>p%COLS, PY=p=>Math.floor(p/COLS);
  const distance=(p,q)=>Math.abs(PX(p)-PX(q))+Math.abs(PY(p)-PY(q));
  const legal=f=>Array.isArray(f)&&f.length===5&&new Set(f).size===5&&f.every(p=>Number.isInteger(p)&&p>=15&&p<30);
  const artAliases={vang:'vang-battle',collie:'border-collie',husky:'siberian-husky',golden:'golden-retriever',pembroke:'pembroke-corgi',beagle:'beagle',cardigan:'cardigan'};
  const artIDs=new Set(['vang-battle','na','milo','co-vang','golden-retriever','pembroke-corgi','siberian-husky','border-collie','beagle','cardigan','phu-quoc','chihuahua','pug','dachshund']);
  const scriptURL=typeof document!=='undefined'&&document.currentScript?.src||null;
  const src=(name,breed,art,health,power,speed,range,pos,pattern='near')=>({name,breed,art,health,power,speed,range,pos,pattern});
  const stages=[
   {id:'ngo-tre',name:'Ngõ tre',region:'Xóm nhỏ',regionId:'xom-nho',goal:'eliminate',description:'Đẩy lùi lũ chuột, bọ và quạ đang phá ngõ. Hai con chuột đánh cánh nhắm vào cún yếu.',winFood:4,winCoins:12,gearId:'red-collar',costFood:1,foes:[
     src('Chuột kho','Chuột đồng','rat',100,16,88,1,1),src('Bọ sừng','Bọ cánh cứng','beetle',112,17,86,1,3),src('Chuột rơm','Chuột đồng','rat',92,17,116,1,10,'weak'),src('Quạ xám','Quạ đồng','crow',85,14,92,2,2),src('Chuột nhắt','Chuột đồng','rat',88,17,117,1,14,'weak')]},
   {id:'san-phoi-giu-co',name:'Giữ sân phơi',region:'Xóm nhỏ',regionId:'xom-nho',goal:'hold',description:'Đừng để bọ và chuột chiếm sân. Giữ ít nhất 2 trong 3 cọc đủ 20 giây cộng dồn; trận tối đa 90 giây.',winFood:5,winCoins:18,gearId:'cloth-band',costFood:1,foes:[
     src('Bọ vỏ đất','Bọ cánh cứng','beetle',119,17,102,1,5),src('Bọ sừng','Bọ cánh cứng','beetle',135,19,83,1,7),src('Chuột rơm','Chuột đồng','rat',96,16,111,2,9),src('Quạ đen','Quạ đồng','crow',102,15,97,2,2),src('Chuột kho','Chuột đồng','rat',125,18,94,1,3)]},
   {id:'bo-muong',name:'Bờ mương',region:'Bờ mương',regionId:'bo-muong',goal:'eliminate',description:'Hai con quạ núp sau đám cóc, chực mổ cún yếu. Trải đội hình dọc bờ mương.',winFood:5,winCoins:24,gearId:'soft-paws',costFood:1,foes:[
     src('Cóc bùn','Cóc đầm','bog-toad',165,23,86,1,6),src('Bọ bờ mương','Bọ cánh cứng','beetle',158,22,92,1,8),src('Quạ nước','Quạ đồng','crow',115,24,96,3,0,'weak'),src('Quạ sậy','Quạ đồng','crow',116,23,103,3,4,'weak'),src('Cóc rêu','Cóc đầm','bog-toad',111,26,109,1,12,'weak')]},
   {id:'ben-nuoc',name:'Bến nước',region:'Bờ mương',regionId:'bo-muong',goal:'eliminate',description:'Đốm lửa ma lập lòe sau tuyến cóc đầm. Dàn cún bảo vệ hai cánh để che cho bạn yếu.',winFood:6,winCoins:30,gearId:'guard-band',costFood:1,foes:[
     src('Cóc đá','Cóc đầm','bog-toad',175,26,96,1,7),src('Cóc lau','Cóc đầm','bog-toad',135,28,128,1,10,'weak'),src('Lửa sương','Đốm lửa ma','wisp',138,27,120,1,14,'weak'),src('Bọ bèo','Bọ cánh cứng','beetle',160,25,91,2,2),src('Lửa bến','Đốm lửa ma','wisp',122,25,104,3,3,'weak')]},
   {id:'dau-lang',name:'Thủ lĩnh đầu làng',region:'Đầu làng',regionId:'dau-lang',goal:'eliminate',description:'Hộ Vệ Đa Cổ nhấc rễ ở lượt hai, quét ngang ở lượt ba. Tách đàn để tránh đòn lan.',winFood:10,winCoins:55,gearId:'field-vest',costFood:1,boss:true,foes:[
     src('Hộ Vệ Đa Cổ','Mộc linh','root-guardian',325,38,103,2,7,'boss'),src('Cóc rễ','Cóc đầm','bog-toad',145,26,84,1,11),src('Bọ vỏ cây','Bọ cánh cứng','beetle',145,26,86,1,13),src('Lửa lá','Đốm lửa ma','wisp',129,23,110,1,1,'weak'),src('Lửa rêu','Đốm lửa ma','wisp',115,24,100,3,3,'weak')]}
  ];
  const deepFreeze=x=>{for(const v of Object.values(x))if(v&&typeof v==='object')deepFreeze(v);return Object.freeze(x);};deepFreeze(stages);
  // A non-economic neighborhood side route. Do not include in the five required stages.
  const sideStage=deepFreeze({id:'san-lo-gom',name:'Sân lò gốm',region:'Ngoại truyện · Đầu làng',goal:'eliminate',
    description:'Mẻ gốm vừa ra lò bỗng cựa mình! Cua Gốm giữ giữa sân, còn hai đốm lửa rình ở hai mép. Che cho cún đánh xa khi bọ tràn tới.',
    foes:[src('Cua Gốm','Linh vật lò gốm','kiln-crab',238,30,98,1,7),
          src('Bọ đất nung','Bọ cánh cứng','beetle',146,22,90,1,10),src('Bọ tro','Bọ cánh cứng','beetle',146,22,90,1,14),
          src('Lửa men lam','Đốm lửa ma','wisp',104,25,105,3,0,'weak'),src('Lửa than','Đốm lửa ma','wisp',104,25,105,3,4,'weak')]});
  const byId=new Map([...stages,sideStage].map(s=>[s.id,s]));
  function validateSquad(squad){
    if(!Array.isArray(squad)||squad.length!==5)throw Error('Chọn đúng năm cún.');
    if(new Set(squad.map(u=>u?.id)).size!==5)throw Error('Không xếp cùng một cá thể hai lần.');
    return squad.map((u,i)=>{
      if(!u||!(typeof u.id==='string'&&u.id.length>0||Number.isSafeInteger(u.id))||typeof u.name!=='string'||!u.name.trim())throw Error('Thiếu thông tin cún thứ '+(i+1));
      const rangeCheck=(k,min,max)=>{if(!Number.isSafeInteger(u[k])||u[k]<min||u[k]>max)throw Error('Chỉ số '+k+' ngoài phạm vi cho '+u.name);return u[k];};
      const art=artAliases[u.art]||u.art;
      return {id:u.id,name:u.name.trim().slice(0,54),breed:String(u.breed||'Chó cỏ').slice(0,44),art:artIDs.has(art)?art:'co-vang',health:rangeCheck('health',1,2000),power:rangeCheck('power',1,300),speed:rangeCheck('speed',1,1000),range:rangeCheck('range',1,4)};
    });
  }
  function getStage(stageId){
    const s=byId.get(stageId);if(!s)throw Error('Không tìm thấy stage: '+String(stageId));return s;
  }
  function createMatch(stage,formation,squad){
    const units=[...squad,...stage.foes].map((u,id)=>({name:u.name,breed:u.breed,art:u.art,max:u.health,hp:u.health,spd:u.speed,pow:u.power,range:u.range,id,
      rosterId:id<5?u.id:null,foe:id>=5,pos:id<5?formation[id]:u.pos,atb:0,acts:0,dir:id<5?1:-1,pattern:u.pattern||'near',windup:false,
      stake:null}));
    if(stage.goal==='hold'){
      for(const team of [units.slice(0,5),units.slice(5)]){
        // Fixed starting assignments: left/right flank deployment changes which cún reaches each cọc.
        const flank=[...team].sort((a,b)=>PX(a.pos)-PX(b.pos)||a.id-b.id);
        flank.forEach((u,i)=>u.stake=STAKE_CELLS[i===0?0:i===4?2:1]);
        const middle=flank.slice(1,4);middle[0].stake=STAKE_CELLS[0];middle[2].stake=STAKE_CELLS[2];
      }
    }
    return {stage,units,tick:0,logs:[],outcome:null,reason:null,stakes:STAKE_CELLS.map(cell=>({cell,owner:null,contested:false})),hold:[0,0],timedOut:false};
  }
  const alive=u=>u.hp>0;
  function pathTo(u,m,isGoal){
    const blocked=new Set(m.units.filter(alive).filter(v=>v.id!==u.id).map(v=>v.pos));
    const seen=new Set(blocked);seen.add(u.pos);
    const todo=[[u.pos,null]];
    for(let i=0;i<todo.length;i++){
      const [cell,first]=todo[i];if(isGoal(cell))return first;
      for(const p of [cell+(u.foe?COLS:-COLS),cell-1,cell+1,cell+(u.foe?-COLS:COLS)]){
        if(p>=0&&p<COLS*ROWS&&!seen.has(p)&&distance(cell,p)===1){seen.add(p);todo.push([p,first??p]);}
      }
    }
    return null;
  }
  const setDirection=(u,p)=>{if(PX(p)!==PX(u.pos))u.dir=PX(p)>PX(u.pos)?1:-1;};
  const unitDamage=(amount,t)=>{const n=Math.min(t.hp,amount);t.hp-=n;return n;};
  function act(u,m){
    const enemies=m.units.filter(v=>alive(v)&&u.foe!==v.foe)
      .sort((a,b)=>distance(u.pos,a.pos)-distance(u.pos,b.pos)||a.hp-b.hp||a.id-b.id);
    const reachable=enemies.filter(v=>distance(u.pos,v.pos)<=u.range);
    if(u.pattern==='weak')reachable.sort((a,b)=>a.hp-b.hp||distance(u.pos,a.pos)-distance(u.pos,b.pos)||a.id-b.id);
    const t=reachable[0]||enemies[0];
    const event=(type,text,target=t?.id??null,damage=0,splash=[])=>({actor:u.id,target,damage,splash,type,text:u.name+' '+text,tick:m.tick});
    if(u.pattern==='boss'&&reachable.length&&u.acts%3===2){u.windup=true;return event('windup','nhấc rễ, sắp quét ngang!');}
    if(reachable.length){
      setDirection(u,t.pos);
      if(u.windup&&u.pattern==='boss'){
        u.windup=false;
        const damage=unitDamage(u.pow,t);
        const splash=enemies.filter(v=>v.id!==t.id&&distance(t.pos,v.pos)===1).map(v=>[v.id,unitDamage(Math.max(1,Math.floor(u.pow*.55)),v)]);
        return event('splash','quét rễ trúng '+t.name+' −'+damage+(splash.length?' · '+splash.length+' cún lân cận':''),t.id,damage,splash);
      }
      const special=u.acts%3===0, damage=unitDamage(u.pow+(special?Math.floor(u.pow*.30):0),t);
      return event('hit',(special?'tung chiêu':u.foe?({rat:'vồ',beetle:'húc','kiln-crab':'kẹp',crow:'mổ','bog-toad':'phóng lưỡi trúng',wisp:'phóng lửa về phía','root-guardian':'quật rễ trúng'}[u.art]||'đánh'):u.range>=2?'sủa':'cắn')+' '+t.name+' −'+damage,t.id,damage);
    }
    if(u.stake!==null){
      const stake=m.stakes.find(s=>s.cell===u.stake);
      if(distance(u.pos,u.stake)<=1){return event('guard','giữ cọc '+STAKE_NAMES[STAKE_CELLS.indexOf(u.stake)],null);}
      const p=pathTo(u,m,cell=>distance(cell,u.stake)<=1);
      if(p!==null){setDirection(u,p);u.pos=p;return event('mark','tới cọc '+STAKE_NAMES[STAKE_CELLS.indexOf(u.stake)],null);}
    }
    if(enemies.length){
      const desired=u.pattern==='weak'?[...enemies].sort((a,b)=>a.hp-b.hp||a.id-b.id)[0]:null;
      const p=(desired?pathTo(u,m,c=>distance(c,desired.pos)<=u.range):null)??pathTo(u,m,c=>enemies.some(v=>distance(c,v.pos)<=u.range));
      if(p!==null){setDirection(u,p);u.pos=p;return event('move','tiến lên');}
    }
    return event('wait','chờ mở đường');
  }
  const finish=(m,outcome,reason)=>{m.outcome=outcome;m.reason=reason;};
  function updateStakes(m){
    for(const stake of m.stakes){
      const occupants=m.units.filter(u=>alive(u)&&distance(u.pos,stake.cell)<=1);
      const a=occupants.some(u=>!u.foe), b=occupants.some(u=>u.foe);
      stake.contested=a&&b;
      if(a!==b)stake.owner=a?'ally':'foe';
    }
    const held=k=>m.stakes.filter(s=>!s.contested&&s.owner===k).length;
    if(held('ally')>=2)m.hold[0]=Math.min(HOLD_MS,m.hold[0]+TICK_MS);
    if(held('foe')>=2)m.hold[1]=Math.min(HOLD_MS,m.hold[1]+TICK_MS);
    const [a,b]=m.hold;
    if(a>=HOLD_MS||b>=HOLD_MS){finish(m,a===b?'draw':a>b?'won':'lost','hold-target');}
    else if(m.tick*TICK_MS>=LIMIT_MS){m.timedOut=true;finish(m,a===b?'draw':a>b?'won':'lost','hold-timeout');}
  }
  function step(m){
    if(m.outcome)return;
    m.tick++;
    const active=m.units.filter(alive);
    for(const u of active)u.atb+=u.spd;
    for(const u of active){
      if(!alive(u)||u.atb<1000)continue;
      u.atb-=1000;u.acts++;
      m.logs.push(act(u,m));
      if(m.stage.goal==='eliminate'&&!m.units.some(v=>v.foe!==u.foe&&alive(v))){finish(m,u.foe?'lost':'won','elimination');return;}
    }
    if(m.stage.goal==='hold'){updateStakes(m);return;}
    // Safety bound for P4, separate from the 90s Design rule for the hold stage.
    if(m.tick>=600){m.timedOut=true;finish(m,'draw','duration-guard');}
  }
  function resultData(m,form){
    return {stageId:m.stage.id,battleKey:m.stage.id,formation:[...form],outcome:m.outcome,reason:m.reason,rounds:m.tick,turns:m.logs.length,detail:{
      seconds:m.tick*TICK_MS/1000,finalHp:m.units.map(u=>u.hp),squadIds:m.units.slice(0,5).map(u=>u.rosterId),
      trace:m.logs.map(l=>[l.tick,l.actor,l.target,l.damage,l.type,l.splash]),timedOut:m.timedOut,
      objective:m.stage.goal==='hold'?{goal:'hold',targetMs:HOLD_MS,limitMs:LIMIT_MS,allyMs:m.hold[0],foeMs:m.hold[1],stakes:m.stakes.map(s=>({...s}))}:{goal:m.stage.goal}
    }};
  }
  function el(tag,attrs={},children=[]){
    const node=document.createElement(tag);
    Object.entries(attrs).forEach(([key,value])=>{
      if(key==='class') node.className=value;
      else if(key==='text') node.textContent=value;
      else if(key==='click') node.addEventListener('click',value);
      else if(key==='action') node.dataset.action=value;
      else node.setAttribute(key,value);
    });
    node.append(...children);return node;
  }
  const button=(text,action,click,klass='')=>el('button',{type:'button',class:'od-b-btn '+klass,text,action,click});
  // One approved portrait per adult; derive only a horizontal facing transform, never substitute a breed.
  const locks={'co-vang':'co-vang-v2','border-collie':'border-collie-v2','golden-retriever':'golden-retriever-v1','siberian-husky':'siberian-husky-v2','pembroke-corgi':'pembroke-corgi-v1','beagle':'beagle-v2','cardigan':'cardigan-v2','phu-quoc':'phu-quoc-v3','milo':'milo-v2','dachshund':'dachshund-v2','pug':'pug-v2'};
  const dogSrc=(u,face,base)=>u.foe?new URL(u.art==='kiln-crab'?'../art/generated-yard/kiln-crab.webp':'../battle/assets/unknown-foe.svg',scriptURL).href:u.art==='vang-battle'?new URL('../battle/assets/dog-vang.png',scriptURL).href:new URL('../art/roster-v003/'+locks[u.art]+'.webp',scriptURL).href;
  const image=(u,face='down',base)=>el('img',{class:'od-b-dog',alt:'',draggable:'false',src:dogSrc(u,face,base)});
  function meter(kind,fill){
    const i=el('i');i.style.width=Math.min(100,Math.max(0,fill))+'%';
    return el('span',{class:'od-b-meter '+kind},[i]);
  }
  function renderToken(u,setup,last,pick,base) {
    const token=el('div',{class:'od-b-token '+(u.foe?'foe':'ally')+
      (last?.actor===u.id?' acting':'')+(u.windup?' windup':'')+(pick===u.id?' picked':''),
      'data-unit':u.id,style:'--direction:'+u.dir,'aria-hidden':'true'});
    const side=el('i',{class:'od-b-sign '+(u.foe?'triangle':'diamond')});
    token.append(side,image(u,u.dir<0?'left':'right',base));
    if(!setup)token.append(el('div',{class:'od-b-bars'},[meter(u.hp/u.max<=.3?'hp low':'hp',u.hp/u.max*100),meter('atb',u.atb/10)]));
    return token;
  }
  function mount(host, options={}){
    if(!host || !host.replaceChildren) throw Error('Battle mount expects host DOM element.');
    const stage=getStage(options.stageId),squad=validateSquad(options.squad);
    const base=STANDARD;
    const fallbackBase=scriptURL?new URL('assets/dogs/',scriptURL).href:'assets/dogs/';
    const imageBase=options.assetBase?String(options.assetBase).replace(/\/?$/,'/'):fallbackBase;
    let form=legal(options.formation)?[...options.formation]:[...base], selected=null;
    let match=null, id=0, pause=false, speed=1, last=0, fraction=0,endDelay=0, destroyed=false, didEnd=false;
    const audio=globalThis.OverDogsSound;
    let nextCue=0,started=false;
    let stakeRefs=[], holdStatus=null;
    let tokenRefs=new Map(), panel=null, score=null, log=null, eventText=null, currentClock=null, controls=null;
    const wrap=el('section',{class:'od-b-wrap od-mvp-battle','aria-label':stage.name,'data-stage':stage.id});
    host.replaceChildren(wrap);
    const idle=globalThis.ODBattleIdle?.create();
    const destroy=()=>{destroyed=true;cancelAnimationFrame(id);idle?.destroy();if(wrap.parentNode===host)wrap.remove();};
    const back=(retreated=false)=>{destroy();if(retreated)options.onRetreat?.({stageId:stage.id,rounds:match.tick,formation:[...form]});options.onBack?.({stageId:stage.id,started,retreated});};
    const changed=()=>options.onFormationChange?.([...form]);
    function choice(cell){
      const here=form.indexOf(cell);
      if(selected===null){if(here>=0)selected=here;}
      else if(here===selected)selected=null;
      else{
        const from=form[selected];form[selected]=cell;
        if(here>=0)form[here]=from;
        selected=null;changed();
      }
      setup('cell'+cell);
    }
    function board(m,setupMode){
      const mat=el('div',{class:'od-b-board','aria-label':'Bàn 5 cột × 6 hàng'});
      tokenRefs=new Map();stakeRefs=[];idle?.clear();
      for(let cell=0;cell<COLS*ROWS;cell++){
        const n=cell>=15?' home':' away';
        const unit=m.units.find(u=>u.pos===cell);
        let tile;
        if(setupMode&&cell>=15){
          tile=button('', 'cell'+cell,()=>choice(cell),'od-b-tile'+n+(selected!==null?' available':'')+(unit?.id===selected?' chosen':''));
          tile.setAttribute('aria-label','Ô '+(cell+1)+(unit?' · '+unit.name:' · trống'));
          if(unit?.id===selected)tile.setAttribute('aria-pressed','true');
        }else tile=el('div',{class:'od-b-tile'+n,'aria-hidden':'true'});
        tile.style.gridArea=(PY(cell)+1)+' / '+(PX(cell)+1);
        mat.append(tile);
        if(stage.goal==='hold'&&STAKE_CELLS.includes(cell)){
          const mark=el('span',{class:'od-mvp-stake','aria-hidden':'true',text:'◇','data-owner':'empty'});
          tile.append(mark);stakeRefs.push(mark);
        }
      }
      for(const u of m.units){
        if(u.hp<=0) continue;
        const token=renderToken(u,setupMode,m.logs.at(-1),selected,imageBase);
        token.style.gridArea=(PY(u.pos)+1)+' / '+(PX(u.pos)+1);
        const worn=u.foe?[]:u.rosterId==='vang'?(options.wornByOwner?.vang??options.vangWorn):
          Object.hasOwn(options.wornByOwner??{},u.rosterId)?options.wornByOwner[u.rosterId]:[];
        tokenRefs.set(u.id,token);mat.append(token);idle?.add(token,u,false,worn);
      }
      return el('div',{class:'od-b-scene'},[mat]);
    }
    function head(setupMode){
      const title=el('div',{class:'od-b-title'},[
        el('h1',{text:stage.name}),el('small',{text:setupMode?stage.region:'ATB · TỰ ĐỘNG'})
      ]);
      const go=button(setupMode?'Bản đồ':'Rút lui',setupMode?'back':'retreat',setupMode?()=>back():retreat,'od-b-back');
      score=el('strong',{class:'od-b-score',text:'5 : 5','aria-label':'Cún và quái còn trên sân'});
      const tools=el('div',{class:'od-b-headtools'},[score]);
      if(audio){const volume=el('button',{class:'od-media-quick',type:'button','data-od-sound':'mute','aria-label':'Âm thanh'});tools.prepend(volume);}
      return el('header',{class:'od-b-top'},[go,title,tools]);
    }
    function portraits(m,setupMode){
      const rail=el('div',{class:'od-b-rail','aria-label':'Năm cún đội mình'});
      m.units.slice(0,5).forEach(u=>{
        const item=el(setupMode?'button':'div',{
          class:'od-b-portrait'+(selected===u.id?' picked':'')+(u.hp<=0?' out':''),
          'data-portrait':u.id,'aria-label':u.name+' · '+u.breed,
          ...(setupMode?{type:'button',click:()=>{
            selected=selected===u.id?null:u.id;setup('portrait'+u.id);
          }}:{})
        },[image(u,'down',imageBase),el('b',{text:u.name}),meter('hp',u.hp/u.max*100)]);
        if(setupMode)item.setAttribute('aria-pressed',String(selected===u.id));
        item.dataset.action='portrait'+u.id;
        rail.append(item);
      });
      return rail;
    }
    function setup(focusAction=''){
      started=false;const m=createMatch(stage,form,squad);
      const selectedDog=selected===null?null:m.units[selected];
      const text=selectedDog
        ? selectedDog.name+' · '+selectedDog.breed+' · '+(selectedDog.range===1?'Cận chiến':'Tầm xa')+'. Chạm ô trống hoặc đồng đội.'
        :stage.goal==='hold'?'Chọn cún, đổi ô. Tách hai cánh để giữ 2/3 cọc.':'Chọn cún rồi chạm ô để đổi chỗ. Đẩy lùi hết quái trên sân.';
      wrap.dataset.mode='setup';idle?.pause(false);
      wrap.replaceChildren(head(true),board(m,true),el('section',{class:'od-b-dock'},[
        portraits(m,true),el('p',{class:'od-b-instruction',text}),
        el('div',{class:'od-b-actions'},[
          button('Xếp lại','reset',()=>{form=[...base];selected=null;changed();setup('reset');}),
          button('Bắt đầu','start',start,'gold')
        ])
      ]));
      audio?.paint();
      if(focusAction)wrap.querySelector('[data-action="'+focusAction+'"]')?.focus({preventScroll:true});
    }
    function retreat(){
      if(!match||match.outcome) return;
      const before=pause;pause=true;idle?.pause(true);
      const box=el('div',{class:'od-b-confirm',role:'dialog','aria-modal':'true','aria-label':'Rời trận?'},[
        el('h2',{text:'Rời trận?'}),el('p',{text:options.retreatMessage||'Giữ đội hình. Phần cơm dùng để xuất phát không hoàn lại.'}),
        button('Ở lại','stay',()=>{box.remove();pause=before;updateControls('retreat');}),
        button('Về bản đồ','leave',()=>back(true),'gold')
      ]);
      wrap.append(box);box.querySelector('button').focus();
    }
    function updateControls(focusAction){
      idle?.pause(pause);
      const rateButtons=[1,2,4].map(n=>{
        const b=button('×'+n,'speed'+n,()=>{speed=n;updateControls('speed'+n);},speed===n?'current':'');
        b.setAttribute('aria-pressed',String(speed===n));return b;
      });
      controls.replaceChildren(...rateButtons,button(pause?'Tiếp tục':'Tạm dừng','pause',()=>{pause=!pause;updateControls('pause');},pause?'gold':''));
      if(focusAction)wrap.querySelector('[data-action="'+focusAction+'"]')?.focus({preventScroll:true});
    }
    function start(){
      if(started||options.onStart?.({stageId:stage.id,squadIds:squad.map(u=>u.id),formation:[...form]})===false)return;
      started=true;selected=null;match=createMatch(stage,form,squad);pause=false;speed=1;
      fraction=0;endDelay=0;last=performance.now();didEnd=false;
      wrap.dataset.mode='fight';
      eventText=el('p',{class:'od-b-events',text:'Chó tự đánh khi thanh ATB đầy.'});
      currentClock=el('span',{class:'od-b-clock',text:'0,0 giây'});
      log=el('div',{class:'od-b-readout'},[eventText,currentClock]);
      controls=el('div',{class:'od-b-actions od-b-control','aria-label':'Điều khiển trận'});
      holdStatus=stage.goal==='hold'?el('p',{class:'od-mvp-hold','aria-label':'Thời lượng giữ cọc',text:'Mình 0,0 / 20s · Địch 0,0 / 20s'}):null;
      panel=el('section',{class:'od-b-dock'},[portraits(match,false),...(holdStatus?[holdStatus]:[]),log,controls]);
      wrap.replaceChildren(head(false),board(match,false),panel);
      audio?.paint();nextCue=0;
      updateControls();id=requestAnimationFrame(frame);
    }
    function refresh(beforeTick){
      if(audio)nextCue=audio.batch(match.logs,nextCue,tokenRefs);
      const acting=new Map();
      for(let i=match.logs.length-1;i>=0 && match.logs[i].tick>beforeTick;i--){const event=match.logs[i];if(!acting.has(event.actor))acting.set(event.actor,event.target);}
      const lastEvent=match.logs.at(-1);
      score.textContent=match.units.filter(u=>!u.foe&&u.hp>0).length+' : '+match.units.filter(u=>u.foe&&u.hp>0).length;
      for(const u of match.units){
        const token=tokenRefs.get(u.id);
        if(u.hp<=0){token.hidden=true;continue;}
        token.style.gridArea=(PY(u.pos)+1)+' / '+(PX(u.pos)+1);
        token.style.setProperty('--direction',String(u.dir));const visible=token.querySelector('.od-b-dog');const src=dogSrc(u,u.dir<0?'left':'right',imageBase);if(visible&&visible.src!==src) visible.src=src;
        token.classList.toggle('acting',lastEvent?.actor===u.id);
        token.classList.toggle('windup',u.windup);
        const bars=token.querySelector('.od-b-bars');
        bars.replaceChildren(meter(u.hp/u.max<=.3?'hp low':'hp',u.hp/u.max*100),meter('atb',u.atb/10));
      }
      idle?.sync(match.units,acting);
      panel.firstChild.replaceWith(portraits(match,false));
      const sec=ms=>(ms/1000).toFixed(1).replace('.',',');
      currentClock.textContent=sec(match.tick*TICK_MS)+(holdStatus?' / 90s':' giây');
      if(holdStatus){
        const names={ally:'Mình',foe:'Địch',empty:'Trống',contested:'Tranh chấp'};
        match.stakes.forEach((s,i)=>{const mark=stakeRefs[i];const owner=s.contested?'contested':s.owner||'empty';
          mark.dataset.owner=owner;mark.textContent=({ally:'◆',foe:'▲',contested:'×',empty:'◇'})[owner];
          mark.setAttribute('title','Cọc '+STAKE_NAMES[i]+': '+names[owner]);
        });
        holdStatus.textContent='Mình '+sec(match.hold[0])+' / 20s · Địch '+sec(match.hold[1])+' / 20s';
        holdStatus.setAttribute('aria-label',holdStatus.textContent+'. '+match.stakes.map((s,i)=>STAKE_NAMES[i]+': '+names[s.contested?'contested':s.owner||'empty']).join(', '));
      }
      if(lastEvent)eventText.textContent=lastEvent.text;
    }
    function frame(now){
      if(destroyed||didEnd)return;
      const delta=Math.max(0,Math.min(250,now-last));last=now;
      if(!pause && !document.hidden){
        fraction+=delta*speed;
        let before=match.tick;
        while(fraction>=TICK_MS&&!match.outcome){step(match);fraction-=TICK_MS;}
        if(before!==match.tick)refresh(before);
        if(match.outcome){
          endDelay+=delta;
          if(endDelay>=450){
            didEnd=true;idle?.pause(true);if(match.outcome!=='draw')audio?.cue(match.outcome==='won'?'victory':'defeat');
            const data=resultData(match,form);
            if(options.onResult)options.onResult(data);
            else {
              wrap.dataset.mode='done';
              const title=match.outcome==='won'?'Thắng!':match.outcome==='draw'?'Hòa!':'Thua trận';
              panel.replaceChildren(el('p',{class:'od-b-instruction',text:title+' '+data.turns+' lượt.'}),
                el('div',{class:'od-b-actions'},[button('Về bản đồ','back',()=>back()),button('Xếp lại','retry',()=>setup(),'gold')]));
            }
            return;
          }
        }
      }
      id=requestAnimationFrame(frame);
    }
    setup();return {destroy,getFormation:()=>[...form]};
  }
  function simulate(stageId,squad,formation=STANDARD){
    if(!legal(formation))throw Error('Đội hình không hợp lệ.');
    const m=createMatch(getStage(stageId),formation,validateSquad(squad));
    while(!m.outcome)step(m);
    return resultData(m,formation);
  }
  globalThis.ODMVPBattle=Object.freeze({mount,simulate,stages,sideStage,standard:STANDARD});
})();
