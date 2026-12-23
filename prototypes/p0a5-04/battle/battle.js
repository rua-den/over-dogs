/* OverDogs P0A.5 • Battle only. This is a mock determinism harness, not a Godot combat implementation. */
(() => {
  'use strict';
  const COLS = 5, ROWS = 6, TICK_MS = 300;
  const STANDARD = Object.freeze([22,16,18,25,29]);
  const LOSS = Object.freeze([27,26,28,16,18]);
  const RIVALS = [6,8,2,0,4];
  // Original P0A.5 combat attributes preserved (Max HP, Speed, ATK, Range).
  // First five are the player's dogs; last five are non-canine pests raiding the courtyard.
  const profile = [
    ['Vàng','Chó cỏ','vang',155,109,28,1],['Mực','Border Collie','collie',190,81,25,1],
    ['Mây','Husky','husky',170,91,24,1],['Bắp','Golden','golden',93,139,19,3],
    ['Bơ','Pembroke Corgi','pembroke',105,116,23,3],['Chuột kho','Chuột đồng','rat',145,93,24,1],
    ['Bọ sừng','Bọ cánh cứng','beetle',152,87,26,1],['Chuột nhắt','Chuột đồng','rat',110,128,20,1],
    ['Quạ đen','Quạ đồng','crow',90,105,20,3],['Quạ xám','Quạ đồng','crow',95,113,21,3]
  ];
  const PX = p => p % COLS;
  const PY = p => Math.floor(p / COLS);
  const distance = (p,q) => Math.abs(PX(p) - PX(q)) + Math.abs(PY(p) - PY(q));
  const legal = order => Array.isArray(order) && order.length === 5 &&
    new Set(order).size === 5 && order.every(p => Number.isInteger(p) && p >=15 && p <30);
  const assetBase = typeof document !== 'undefined' && document.currentScript?.src
    ? new URL('assets/',document.currentScript.src).href : './assets/';
  function createMatch(formation, playerName) {
    return {tick:0, logs:[], outcome:null, units:profile.map(([name,breed,art,max,spd,pow,range],id) => ({
      name: id===0 ? playerName||name : name, breed, art, max, hp:max, spd, pow, range, id,
      foe:id>=5, pos:(id>=5?RIVALS[id-5]:formation[id]), atb:0, acts:0, dir:id>=5?-1:1
    }))};
  }
  function step(m) {
    if (m.outcome) return;
    const active=m.units.filter(u=>u.hp>0);
    m.tick++;
    for(const u of active) u.atb+=u.spd;
    for(const u of active){
      if(u.hp<=0 || u.atb<1000) continue;
      u.atb-=1000; u.acts++;
      const targets=active.filter(v=>v.hp>0&&v.foe!==u.foe)
        .sort((a,b)=>distance(u.pos,a.pos)-distance(u.pos,b.pos)||a.hp-b.hp||a.id-b.id);
      if(!targets.length) break;
      const t=targets[0]; let damage=0, action='';
      if(distance(u.pos,t.pos)<=u.range){
        if(PX(t.pos)!==PX(u.pos)) u.dir=PX(t.pos)>PX(u.pos)?1:-1;
        const special=u.acts%3===0;
        damage=Math.min(t.hp,u.pow+(special?12:0)); t.hp-=damage;
        action=(special?'tung chiêu':u.foe?(u.art==='crow'?'mổ':u.art==='beetle'?'húc':'vồ'):u.range===3?'sủa':'cắn')+' '+t.name+' −'+damage;
      } else {
        const seen=new Set(active.filter(a=>a.hp>0).map(a=>a.pos));
        const todo=[[u.pos,null]]; let moved=false;
        for(let i=0;i<todo.length;i++){
          const [p,first]=todo[i];
          if(first!==null&&targets.some(v=>distance(v.pos,p)<=u.range)){
            if(PX(first)!==PX(u.pos)) u.dir=PX(first)>PX(u.pos)?1:-1;
            u.pos=first; moved=true; break;
          }
          for(const q of [p+(u.foe?COLS:-COLS),p-1,p+1,p+(u.foe?-COLS:COLS)]){
            if(q>=0&&q<COLS*ROWS&&!seen.has(q)&&distance(p,q)===1){
              seen.add(q); todo.push([q,first??q]);
            }
          }
        }
        action=moved?'tiến lên':'chờ mở đường';
      }
      m.logs.push({actor:u.id,target:t.id,damage,text:u.name+' '+action,tick:m.tick});
      if(!targets.some(v=>v.hp>0)){
        m.outcome=u.foe?'lost':'won'; return;
      }
    }
    // Mock safety guard (not a balancing decision or the P2 90s hold objective).
    if(m.tick>=300) m.outcome='lost';
  }
  function resultData(m,form,battleKey){
    return {outcome:m.outcome,rounds:m.tick,turns:m.logs.length,battleKey,formation:[...form],detail:{
      seconds:m.tick*TICK_MS/1000,finalHp:m.units.map(u=>u.hp),trace:m.logs.map(l=>[l.tick,l.actor,l.target,l.damage]),timedOut:m.tick>=300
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
  const image=(u)=>el('img',{class:'od-b-dog',alt:'',draggable:'false',src:u.foe?assetBase+'unknown-foe.svg':(globalThis.OverDogsArtSet?.battlePortrait?.(u.art) || assetBase+'dog-'+u.art+'.png')});
  function meter(kind,fill){
    const i=el('i');i.style.width=Math.min(100,Math.max(0,fill))+'%';
    return el('span',{class:'od-b-meter '+kind},[i]);
  }
  function renderToken(u,setup,last,pick) {
    const token=el('div',{class:'od-b-token '+(u.foe?'foe':'ally')+
      (last?.actor===u.id?' acting':'')+(pick===u.id?' picked':''),
      'data-unit':u.id,style:'--direction:'+u.dir,'aria-hidden':'true'});
    const side=el('i',{class:'od-b-sign '+(u.foe?'triangle':'diamond')});
    token.append(side,image(u));
    if(!setup)token.append(el('div',{class:'od-b-bars'},[meter(u.hp/u.max<=.3?'hp low':'hp',u.hp/u.max*100),meter('atb',u.atb/10)]));
    return token;
  }
  function mount(host, options={}){
    if(!host || !host.replaceChildren) throw Error('Battle mount expects host DOM element.');
    let caseName=options.scenario==='loss-demo'?'loss-demo':'standard';
    const base=caseName==='loss-demo'?LOSS:STANDARD;
    let form=legal(options.formation)?[...options.formation]:[...base], selected=null;
    let match=null, id=0, pause=false, speed=1, last=0, fraction=0,endDelay=0, destroyed=false, didEnd=false;
    const audio=globalThis.OverDogsSound;let nextCue=0;
    let tokenRefs=new Map(), panel=null, score=null, log=null, eventText=null, currentClock=null, controls=null;
    const wrap=el('section',{class:'od-b-wrap','aria-label':'Sân phơi'});
    host.replaceChildren(wrap);
    const idle=globalThis.ODBattleIdle?.create();
    const destroy=()=>{destroyed=true;cancelAnimationFrame(id);idle?.destroy();if(wrap.parentNode===host)wrap.remove();};
    const back=()=>{destroy();options.onBack?.();};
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
      tokenRefs=new Map();idle?.clear();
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
      }
      for(const u of m.units){
        if(u.hp<=0) continue;
        const token=renderToken(u,setupMode,m.logs.at(-1),selected);
        token.style.gridArea=(PY(u.pos)+1)+' / '+(PX(u.pos)+1);
        tokenRefs.set(u.id,token);mat.append(token);idle?.add(token,u,false,!u.foe&&u.id===0?options.vangWorn:[]);
      }
      return el('div',{class:'od-b-scene'},[mat]);
    }
    function head(setupMode){
      const title=el('div',{class:'od-b-title'},[
        el('h1',{text:'Sân phơi'}),el('small',{text:setupMode?'BÀI ĐẤU HƯỚNG DẪN':'ATB • FULL AUTO'})
      ]);
      const go=button(setupMode?'‹ Bản đồ':'Rút lui',setupMode?'back':'retreat',setupMode?back:retreat,'od-b-back');
      score=el('strong',{class:'od-b-score',text:'5 : 5','aria-label':'Cún và quái còn trên sân'});
      const tools=el('div',{class:'od-media-tools'},[score]);
      if(audio)tools.prepend(el('button',{class:'od-media-quick',type:'button','data-od-sound':'mute',text:'Âm'}));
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
        },[image(u),el('b',{text:u.name}),meter('hp',u.hp/u.max*100)]);
        if(setupMode)item.setAttribute('aria-pressed',String(selected===u.id));
        item.dataset.action='portrait'+u.id;
        rail.append(item);
      });
      return rail;
    }
    function setup(focusAction=''){
      const m=createMatch(form,options.playerName);
      const selectedDog=selected===null?null:m.units[selected];
      const text=selectedDog
        ? selectedDog.name+' · '+selectedDog.breed+' · '+(selectedDog.range===1?'Cận chiến':'Tầm xa')+'. Chạm ô trống hoặc đồng đội.'
        :'Chọn cún rồi chạm ô để đổi chỗ. Đẩy lùi cả 5 quái phá sân để thắng.';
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
      const box=el('div',{class:'od-b-confirm',role:'dialog','aria-modal':'true','aria-label':'Rời sân phơi?'},[
        el('h2',{text:'Rời sân phơi?'}),el('p',{text:'Giữ đội hình, không mất thức ăn.'}),
        button('Ở lại','stay',()=>{box.remove();pause=before;updateControls('retreat');}),
        button('Về bản đồ','leave',back,'gold')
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
      selected=null;match=createMatch(form,options.playerName);pause=false;speed=1;
      fraction=0;endDelay=0;last=performance.now();didEnd=false;
      wrap.dataset.mode='fight';
      eventText=el('p',{class:'od-b-events',text:'Chó tự đánh khi thanh ATB đầy.'});
      currentClock=el('span',{class:'od-b-clock',text:'0,0 giây'});
      log=el('div',{class:'od-b-readout'},[eventText,currentClock]);
      controls=el('div',{class:'od-b-actions od-b-control','aria-label':'Điều khiển trận'});
      panel=el('section',{class:'od-b-dock'},[portraits(match,false),log,controls]);
      wrap.replaceChildren(head(false),board(match,false),panel);
      nextCue=0;audio?.paint();updateControls();id=requestAnimationFrame(frame);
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
        token.style.setProperty('--direction',u.dir);
        token.classList.toggle('acting',lastEvent?.actor===u.id);
        const bars=token.querySelector('.od-b-bars');
        bars.replaceChildren(meter(u.hp/u.max<=.3?'hp low':'hp',u.hp/u.max*100),meter('atb',u.atb/10));
      }
      idle?.sync(match.units,acting);
      panel.firstChild.replaceWith(portraits(match,false));
      currentClock.textContent=(match.tick*TICK_MS/1000).toFixed(1).replace('.',',')+' giây';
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
            const data=resultData(match,form,options.battleKey);
            if(options.onResult)options.onResult(data);
            else {
              wrap.dataset.mode='done';
              const title=match.outcome==='won'?'Thắng!':'Thua trận';
              panel.replaceChildren(el('p',{class:'od-b-instruction',text:title+' '+data.turns+' lượt.'}),
                el('div',{class:'od-b-actions'},[button('Về bản đồ','back',back),button('Xếp lại','retry',()=>setup(),'gold')]));
            }
            return;
          }
        }
      }
      id=requestAnimationFrame(frame);
    }
    setup();return {destroy,getFormation:()=>[...form]};
  }
  function simulate(formation,playerName='Vàng'){
    if(!legal(formation))throw Error('Invalid formation');
    const m=createMatch(formation,playerName);while(!m.outcome)step(m);return resultData(m,formation,null);
  }
  globalThis.OverDogsBattle=Object.freeze({mount,simulate,standard:STANDARD,loss:LOSS});
})();

