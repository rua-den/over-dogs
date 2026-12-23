/* Campaign is an extension of the old yard, not a new game menu.
   Only firstBattleClaimed unlocks it. Persist each transition in the old slot once;
   never read the separate MVP Lab key, replace the old record, or mutate it on preview. */
const CampaignUI=(()=>{
  'use strict';
  const E=window.OverDogsMVP,B=window.ODMVPBattle;
  const numId={vang:0,collie:5,milo:2,golden:10,dachshund:13,pug:14};
  const dogId=n=>Object.keys(numId).find(k=>numId[k]===n);
  const names=id=>dogName(numId[id]),spec=id=>E.ROSTER.find(d=>d.id===id);
  const F=Object.freeze({ 'need-five':'Chọn đủ năm cún trong Sổ đàn.', 'stage-locked':'Hoàn thành và nhận thưởng chặng trước.', 'reward-pending':'Nhận phần thưởng đang chờ trước.', 'not-enough-rice':'Hết cơm. Vào Túi để xin hai phần cơm.', 'not-enough-coins':'Chưa đủ xu.', 'training-cap':'Đã tập đủ bốn buổi.', 'hungry':'Cún cần ít nhất 35 độ no để tập.', 'campaign-locked':'Cần thắng và nhận thưởng Ngõ tre.', 'nothing-to-claim':'Chưa có phần để nhận.', 'already-full':'Cún đã no.', 'battle-active':'Còn một trận chưa kết thúc.', 'invalid-save':'Không đọc được chương đã lưu; dữ liệu vẫn được giữ nguyên.'});
  const why=k=>F[k]||'Thao tác chưa khả dụng.';
  let stageIndex=0,subject='vang',lastResult=null,runToken=null;
  function read(now=Date.now()){
    if(!state.fed&&!state.firstBattleClaimed)return null;
    let s;
    if(Object.hasOwn(state,'campaign')){
      if(!E.valid(state.campaign))return null;
      s=JSON.parse(JSON.stringify(state.campaign));
    }else{
      s=E.fresh(now);s.adopted=s.fed=true;s.prologue='claimed';
      s.owned=E.ROSTER.map(d=>d.id).filter(id=>state.owned.includes(numId[id]));
      s.team=s.owned.slice(0,5);s.dogs=Object.fromEntries(s.owned.map(id=>[id,{food:55,training:0}]));
    }
    s.prologue=state.firstBattleClaimed?'claimed':state.award?'pending':'unplayed';s.name=state.name;s.wallet={rice:state.rice,coins:state.coins};
    s.owned.forEach(id=>s.dogs[id].food=state.food[numId[id]]??55);
    return E.valid(s)?s:null;
  }
  function transact(a){
    const before=read();if(!before){note(why('invalid-save'));return null}
    const out=E.dispatch(before,a);
    if(!out.ok){note(why(out.reason));return null}
    const s=out.state;if(a.type==='claimPrologue'){state.award=false;state.firstBattleClaimed=true}state.campaign=s;state.rice=s.wallet.rice;state.coins=s.wallet.coins;
    for(const id of s.owned){const n=numId[id];if(!state.owned.includes(n)){
      state.owned.push(n);if(state.yard.length<6)state.yard.push(n)
    }state.food[n]=s.dogs[id].food}
    save();return out.event;
  }
  function resume(interrupted=true){if(!state.fed&&!state.firstBattleClaimed)return;
    // Legacy saves without a timestamp start now; never retroactively charge unknown time.
    const s=read();if(!s)return;if(s.activeRun&&interrupted){transact({type:'settleStage',stage:s.activeRun.id,token:s.activeRun.token,outcome:'abandoned'})}
    else transact({type:'touch'});
  }
  const link=(key,label,cls='sub',extra='')=>btn('campaign:'+key,label,cls,'',extra);
  const panel=(over,title,html,back='home')=>layout('book',book(over,title,'<div class="scroll od-c-list">'+html+'</div>',back));
  // The pictures are decorative: item names, numbers and buttons keep working without them.
  const row=(n,detail,op='',art='')=>'<div class="ticket od-c-row">'+art+'<div class="stamptxt"><b>'+esc(n)+'</b><p class="caption">'+esc(detail)+'</p></div>'+op+'</div>';
  const gearArt=id=>'<img class="od-c-gear-art" width="40" height="40" loading="lazy" alt="" src="art/generated-dogs/gear/'+encodeURIComponent(id)+'.webp" onerror="this.hidden=true">';
  // Character identity uses the same public art as the yard: young Vàng is never Na.
  const portraitArt=id=>{
    const d=dogs[numId[id]];if(!d)return '';
    const fallback=id==='vang'?'battle/assets/dog-vang.png':window.OverDogsArtSet?.yardPortrait?.(d[2],d[3]);
    const src='art/generated-dogs/portraits/'+encodeURIComponent(id)+'.webp';
    return '<img class="od-c-roster-art" width="40" height="40" alt="" loading="lazy" src="'+src+'" data-fallback="'+esc(fallback||'')+'" onerror="this.onerror=null;if(this.dataset.fallback)this.src=this.dataset.fallback;else this.hidden=true">';
  };
  const lookbook='<a class="od-lookbook" href="art/generated-dogs/review.html" target="_blank" rel="noopener">Xem mẫu vòng trên Milo và Mực ↗ <small>(thẻ mới)</small></a>';
  const fallback=()=>panel('Sổ sân','Chưa đọc được chương xóm',row('Giữ nguyên sổ cũ',why('invalid-save')));
  const say=(s)=>{render();if(s)note(s)};
  // One chapter's route. Terrain and fight settings remain owned by ODMVPBattle.
  const route=[
    {id:'xom-nho',name:'Xóm nhỏ'},
    {id:'bo-muong',name:'Bờ mương'},
    {id:'dau-lang',name:'Đầu làng'}
  ];
  const stages=B?.stages??[];
  const kilnOpen=s=>!!s?.cleared.includes('dau-lang')&&!s.pendingStage&&!s.activeRun;
  const marked=()=>state.kilnWatchWon===true;
  const placeArt=(id,cls='od-map-thumb')=>id==='san-phoi-giu-co'
    ?'<span class="'+cls+' od-map-phoi-art" aria-hidden="true"></span>'
    :'<img class="'+cls+'" alt="" src="art/generated-yard/'+id+'.webp">';
  const stateText={next:'Tiếp theo',pending:'Chờ nhận thưởng',done:'Đã qua',locked:'Chưa mở'};
  const badge=(kind)=>'<span class="od-map-badge" data-state="'+kind+'">'+esc(stateText[kind])+'</span>';
  const stateFor=(s,i)=>!s?'locked':s.pendingStage?.id===stages[i].id?'pending':s.cleared.includes(stages[i].id)?'done':i<=s.cleared.length?'next':'locked';
  const goal=d=>d.boss?'Hạ thủ lĩnh':d.goal==='hold'?'Giữ ít nhất 2/3 cọc':'Đẩy lùi quái';
  const mapAction=(key,label,primary=false,extra='')=>btn(key,esc(label),'od-map-btn'+(primary?' od-map-primary':''),'',extra);
  const cAction=(key,label,primary=false,extra='')=>mapAction('campaign:'+key,label,primary,extra);
  function world(s){
    const filled=s?.cleared.length??0;
    const markers=route.map((r,n)=>{
      if(!s&&n===0){
        const kind=state.award?'pending':'next';
        return '<li data-region="'+r.id+'" data-state="'+kind+'">'+btn('stage','<span class="od-map-pin-number">1</span><span><strong>'+esc(r.name)+'</strong><small>Mở đầu · Sân phơi</small></span>','od-map-pin','','aria-current="step"')+'</li>';
      }
      const own=stages.map((d,i)=>d.regionId===r.id?i:-1).filter(i=>i>=0);
      const count=own.filter(i=>stateFor(s,i)==='done').length;
      const active=own.find(i=>['next','pending'].includes(stateFor(s,i)));
      const status=active===undefined?count===own.length?'done':'locked':stateFor(s,active);
      const text='<span class="od-map-pin-number">'+(n+1)+'</span><span><strong>'+esc(r.name)+'</strong><small>'+count+'/'+own.length+' · '+stateText[status]+'</small></span>';
      if(active!==undefined){
        const op=status==='pending'?'reward':'stage-'+active;
        return '<li data-region="'+r.id+'" data-state="'+status+'">'+btn('campaign:'+op,text,'od-map-pin','','aria-current="step"')+'</li>';
      }
      return '<li data-region="'+r.id+'" data-state="'+status+'"><span class="od-map-pin">'+text+'</span></li>';
    }).join('');
    return '<section class="od-map-world" aria-label="Bản đồ qua ba vùng"><h1>Bản đồ xóm</h1><p class="od-map-count">'+filled+'/'+stages.length+' chặng</p>'+
      '<svg class="od-map-track" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true"><path d="M30 78 C66 68 68 64 68 49 C68 35 45 30 46 19"/></svg><ol class="od-map-pins">'+markers+'</ol></section>';
  }
  function overviewPanel(tag,title,description,art,actions,status){
    return '<section class="od-map-deck" aria-label="Việc tiếp theo">'+placeArt(art,'od-map-deck-art')+
      '<div class="od-map-deck-title"><span>'+esc(tag)+'</span><h2>'+esc(title)+'</h2></div>'+badge(status)+
      '<p>'+esc(description)+'</p><div class="od-map-buttons">'+actions+'</div></section>';
  }
  function map(){
    if(!state.firstBattleClaimed){
      const pending=state.award;
      const copy=pending?'Đã đẩy lùi quái. Nhận 3 cơm để mở tuyến đường.':'Cùng bốn cún hàng xóm đẩy lùi 5 quái phá sân. Thắng nhận 3 cơm.';
      layout('map',world(null),overviewPanel('Mở đầu · Xóm nhỏ','Sân phơi',copy,'san-phoi-giu-co',
        pending?mapAction('claim','Nhận 3 cơm',true):mapAction('stage','Xem điểm đến',true),pending?'pending':'next'));return;
    }
    const s=read();if(!s||!stages.length)return fallback();
    const i=Math.min(stages.length-1,s.cleared.length),d=stages[i],all=s.cleared.length===stages.length,
      status=s.pendingStage?'pending':all?'done':'next',check=E.stageStatus(s,d);
    const text=s.pendingStage?'Nhận thưởng để mở đường tiếp theo.':all?'Đã đi hết 3 vùng. Chọn chặng để thử đội hình khác.':
      check.reason==='need-five'?'Cần 5 cún để xuất phát. Hiện có '+s.team.length+'/5 trong đội.':
      check.reason==='not-enough-rice'?'Cần '+d.costFood+' cơm để xuất phát. Có thể xin cơm miễn phí.':goal(d)+' · '+d.costFood+' cơm/lượt.';
    const primary=s.pendingStage?cAction('reward','Nhận thưởng',true):all?cAction('kiln','Tới sân lò gốm',true):
      check.reason==='need-five'?cAction('team','Tập hợp đàn',true):check.reason==='not-enough-rice'?cAction('gather','Xin 2 cơm',true):cAction('stage-'+i,'Xem chặng',true);
    const chosen=s.pendingStage?stages.find(x=>x.id===s.pendingStage.id):d;
    layout('map',world(s),overviewPanel(all?'Chương 01 · Hoàn tất':chosen.region+' · Chặng '+(stages.indexOf(chosen)+1),
      all?'Đã đi hết tuyến':chosen.name,text,chosen.id,primary+cAction('trail','Lộ trình')+cAction('ledger','Sổ đất'),status));
  }
  function mapDetail(top,title,html,back='map'){
    layout('map',book(top,title,'<div class="scroll od-map-scroll">'+html+'</div>',back,'od-map-sheet'),'',true);
  }
  function summary(label,value){
    return '<div class="od-map-summary"><dt>'+esc(label)+'</dt><dd>'+esc(value)+'</dd></div>';
  }
  function detailArt(id,kind,label,description){
    return '<figure class="od-map-detail-art">'+placeArt(id,'')+'<figcaption>'+badge(kind)+'<strong>'+esc(label)+'</strong></figcaption></figure>'+
      '<p class="od-map-objective">'+esc(description)+'</p>';
  }
  function prologueBrief(){
    mapDetail('Mở đầu · Xóm nhỏ','Sân phơi',detailArt('san-phoi-giu-co',state.award?'pending':state.firstBattleClaimed?'done':'next',
      'Đẩy lùi 5 quái','Cún của bạn và bốn cún hàng xóm đuổi chuột, bọ và quạ. Không cần giữ cọc.')+
      '<dl class="od-map-details">'+summary('Xuất phát','Tập miễn phí')+
      summary('Thưởng lần đầu',state.firstBattleClaimed?'Đã nhận 3 cơm':'3 cơm')+'</dl><div class="od-map-buttons">'+
      (state.award&&!state.firstBattleClaimed?mapAction('claim','Nhận 3 cơm',true):state.fed?mapAction('battle','Xếp đội',true):mapAction('home','Về cho cún ăn',true))+
      mapAction('map','Về bản đồ')+'</div>');
  }
  function append(host,html){if(host)host.insertAdjacentHTML('beforeend',html)}
  function receipt(){
    const s=read();if(!s)return '';
    const a=E.awayPreview(s);
    if(!(a.spent||a.unpaid||a.rice||a.clampedMs||a.clockRollback))return '';
    return link('ledger','Sổ khi vắng · ăn '+a.spent+' · thiếu '+a.unpaid+' · thu '+a.rice,'od-receipt');
  }
  const wornBy=(s,id)=>E.GEAR.filter(g=>s.gear[g.id]===id);
  // One checked household snapshot, keyed by owned identity rather than
  // breed, translated name, portrait or position in the formation.
  function wornForActors(s=read()){
    if(!state.firstBattleClaimed||!s)return {};
    return Object.fromEntries(['vang','milo','collie','golden'].filter(id=>s.owned.includes(id)).map(id=>[id,wornBy(s,id).map(g=>g.id)]));
  }
  function profileData(n){
    if(!state.firstBattleClaimed)return null;
    const s=read(), id=dogId(n);
    if(!s?.owned.includes(id))return null;
    return {id,worn:wornBy(s,id),stats:E.stats(s,id)};
  }
  const detailPanel=(over,title,html,back='home')=>layout('book',book(over,title,
    '<div class="scroll od-c-list od-detail-flow">'+html+'</div>',back,'od-detail'));
  function decorate(view){
    const s=read();if(!s)return;
    if(view==='home'){
      append($('.view'),receipt());
      if(!state.firstBattleClaimed)return;
      const msg=s.pendingStage?'Nhận thưởng chặng':s.owned.length<5?'Kết bạn với đàn hàng xóm':'Tiếp tục hành trình';
      if(s.pendingStage||s.owned.length<5)append($('.view'),link(s.pendingStage?'reward':'team',msg,'yardTip'));
    }else if(!state.firstBattleClaimed){
      if(view==='bag'&&state.fed)append($('.book'),link('ledger','Sổ khẩu phần'));
    }else if(view==='kennel')append($('.book'),link('team','Tuyển bạn · Đội ra trận','sub'));
    else if(view==='bag')append($('.book'),'<div class="actionrow">'+link('items','Trang bị')+link('ledger','Sổ đất')+(!s.wallet.rice?link('gather','Xin 2 cơm','action'):'')+'</div>');
    else if(view==='profile'&&s.owned.includes(dogId(sel))){
      const id=dogId(sel);
      append($('.od-detail-flow'),'<div class="actionrow od-detail-actions">'+link('care-'+id,'Huấn luyện','sub')+
        link('gear-for-'+id,'Trang bị','sub')+'</div>'+row('Tính cách · '+spec(id).trait,E.traitText(id)));
    }
  }
  function team(){
    const s=read();if(!s)return fallback();
    const lines=E.ROSTER.map(d=>{
      const owned=s.owned.includes(d.id),on=s.team.includes(d.id);
      let op='',detail=d.breed+' · '+d.trait;
      if(!owned){const check=E.recruitStatus(s,d.id);detail+=' · '+(d.price?d.price+' xu':'Hàng xóm muốn gia nhập');
        op=check.ok?link('recruit-'+d.id,d.price?'Mời · '+d.price+' xu':'Kết bạn','action'): '<small>'+esc(why(check.reason))+'</small>';
      }else {op='<div class="od-c-ops">'+link('care-'+d.id,'Chăm sóc')+link('toggle-'+d.id,on?'Cho nghỉ':s.team.length===5?'Đội đã đủ':'Ra trận','sub',(!on&&s.team.length===5||on&&s.team.length===1)?'disabled':'')+'</div>';detail+=' · '+(on?'Trong đội':'Đang nghỉ')}
      return row(names(d.id),detail,op,portraitArt(d.id))
    }).join('');
    panel(s.owned.length+'/6 bạn · '+s.team.length+'/5 ra trận','Sổ đàn',row('Đội và sân là hai danh sách riêng','Muốn thay người khi đội đầy: cho một bạn nghỉ rồi chọn bạn khác.')+lines+link('trail','Xem đường qua xóm','action'),'kennel')
  }
  function care(){
    const s=read();if(!s)return fallback();const d=s.dogs[subject],stats=E.stats(s,subject);
    if(!d||!stats)return team();
    const worn=wornBy(s,subject),rule=E.trainingRule(subject);
    detailPanel('Chăm sóc · '+spec(subject).trait,esc(names(subject)),
      ODDogDetail.hero(subject,esc(names(subject)),esc(spec(subject).breed),s.team.includes(subject)?'Trong đội':'Đang nghỉ',worn)+
      ODDogDetail.stats(d.food,stats)+
      row('Phần cơm','Túi: '+s.wallet.rice+' cơm · '+s.wallet.coins+' xu',link('meal','Ăn · 1 cơm','sub',(s.wallet.rice<1||d.food>=100)?'disabled':''))+
      row('Tập sức bền · '+d.training+'/4',rule.price+' xu, −'+rule.effort+' độ no, cần '+rule.minFood+' độ no. +6 sức khỏe, +2 lực đánh, +3 tốc độ.',
        link('train','Tập · '+rule.price+' xu','action',(d.training>=4||d.food<rule.minFood||s.wallet.coins<rule.price)?'disabled':''))+
      row('Đang mặc',worn.map(g=>g.name).join(', ')||'Chưa đeo món nào',link('gear','Chọn đồ'))+
      row('Tính cách · '+spec(subject).trait,E.traitText(subject))+link('team','Về sổ đàn'),'home')
  }
  function gear(){
    const s=read();if(!s)return fallback();if(!s.owned.includes(subject))subject='vang';
    const worn=wornBy(s,subject);
    const fitted='<div class="od-detail-fit-sticky">'+ODDogDetail.hero(subject,esc(names(subject)),esc(spec(subject).breed),
      worn.map(g=>esc(g.name)).join(', ')||'Chưa đeo món nào',worn)+ODDogDetail.loadout(worn)+'</div>';
    const slots={collar:'Vòng cổ',band:'Khăn',paws:'Chân',vest:'Áo'};
    const lines=E.GEAR.map(g=>{
      const owned=Object.hasOwn(s.gear,g.id),who=s.gear[g.id];let detail=[slots[g.slot],g.health?'+'+g.health+' HP':'',g.power?'+'+g.power+' lực':'',g.speed?'+'+g.speed+' tốc':''].filter(Boolean).join(' · ');
      if(owned)detail+=' · '+(who?'Đang đeo: '+names(who):'Trong túi');
      return row(g.name,detail,owned?link('equip-'+g.id,who===subject?'Tháo':who?'Chuyển sang '+names(subject):'Đeo','sub'):link('buy-'+g.id,'Mua · '+g.price+' xu','sub',s.wallet.coins<g.price?'disabled':''),gearArt(g.id))
    }).join('');
    detailPanel(s.wallet.coins+' xu · '+Object.keys(s.gear).length+'/10 món','Trang bị · '+esc(names(subject)),fitted+
      row('Mỗi vị trí đeo một món','Đổi món sẽ cất món cũ vào túi.',link('team','Đổi cún'))+lines+lookbook,'bag')
  }
  function trail(){
    const s=read();if(!s||!stages.length)return fallback();
    const groups=route.map((r,n)=>{
      const indexed=stages.map((d,i)=>({d,i})).filter(x=>x.d.regionId===r.id);
      const passed=indexed.filter(x=>stateFor(s,x.i)==='done').length;
      const lines=indexed.map(({d,i})=>{
        const kind=stateFor(s,i);
        const previous=stages[i-1];
        const reason=kind==='locked'?'Cần nhận thưởng '+previous.name:kind==='pending'?'Thắng rồi · Thưởng chưa cộng':
          kind==='done'?goal(d)+' · Đã nhận thưởng':goal(d)+' · '+d.costFood+' cơm';
        const marked=kind==='pending'?cAction('reward','Nhận thưởng',true):
          kind==='locked'?'<span class="od-map-lock" title="'+esc(reason)+'">Khóa</span>':
          cAction('stage-'+i,kind==='done'?'Đấu lại':'Xem chặng',kind==='next',kind==='next'?'aria-current="step"':'');
        return '<li class="od-map-stop" data-stage="'+d.id+'" data-state="'+kind+'">'+placeArt(d.id)+
          '<div><h3>'+esc(d.name)+'</h3><p>'+esc(reason)+'</p>'+badge(kind)+'</div>'+marked+'</li>';
      }).join('');
      return '<section class="od-map-region" aria-label="'+esc(r.name)+'"><h2><span>'+String(n+1).padStart(2,'0')+'</span>'+
        esc(r.name)+'<small>'+passed+'/'+indexed.length+' chặng</small></h2><ol>'+lines+'</ol></section>';
    }).join('');
    mapDetail('Chương 01 · '+s.cleared.length+'/'+stages.length+' chặng','Lộ trình qua xóm',
      '<div class="od-map-prologue"><div><strong>Mở đầu · Sân phơi</strong>'+badge('done')+'</div>'+mapAction('stage','Đấu tập')+'</div>'+
        groups+'<section class="od-map-region" aria-label="Ngoại truyện"><h2>Ngoại truyện <small>Ngoài 5 chặng chính</small></h2><ol><li class="od-map-stop" data-stage="san-lo-gom">'+placeArt('san-lo-gom')+'<div><h3>Sân lò gốm</h3><p>'+(!kilnOpen(s)?'Mở sau khi nhận thưởng Đầu làng.':marked()?'Đã bảo vệ lò. Có thể chơi lại.':'Giúp thợ gốm giữ lửa. Không tốn cơm.')+'</p></div>'+(kilnOpen(s)?cAction('kiln','Xem sân'):'<span class="od-map-lock">Khóa</span>')+'</li></ol></section><div class="od-map-buttons">'+cAction('team','Chỉnh đội hình')+cAction('ledger','Sổ đất')+'</div>');
  }
  function briefing(){
    const s=read(),d=stages[stageIndex];if(!s||!d)return fallback();const check=E.stageStatus(s,d),kind=stateFor(s,stageIndex);
    const statusFix={
      'reward-pending':['reward','Nhận thưởng'],'not-enough-rice':['gather','Xin 2 cơm'],'need-five':['team','Tập hợp đàn']
    }[check.reason];
    const prize=kind==='done'?'Đã nhận · Đấu lại không cộng thêm':d.winFood+' cơm · '+d.winCoins+' xu · '+E.GEAR.find(g=>g.id===d.gearId).name;
    const team=s.team.length+'/5 · '+s.team.map(names).join(', ');
    mapDetail(d.region+' · Chặng '+(stageIndex+1),esc(d.name),
      detailArt(d.id,kind,goal(d),d.description)+
      '<dl class="od-map-details">'+summary('Phí xuất phát',d.costFood+' cơm/lượt. Thua hoặc rút không có thưởng.'+(d.goal==='hold'?' Hòa hoàn lại cơm.':''))+
      summary('Thưởng lần đầu',prize)+summary('Đội mang theo',team)+'</dl>'+
      (check.ok?'':'<p class="od-map-note">'+esc(why(check.reason))+'</p>')+
      '<div class="od-map-buttons">'+(check.ok?cAction('fight','Xếp đội trên sân',true):statusFix?cAction(...statusFix,true):'')+
      cAction('trail','Về lộ trình')+'</div>');
  }
  function kilnBrief(){
    const s=read();if(!kilnOpen(s))return map();
    const d=B.sideStage;
    mapDetail('Ngoại truyện · Sau Đầu làng',d.name,detailArt(d.id,marked()?'done':'next','Đẩy lùi Cua Gốm và đồng bọn',d.description)+
      '<dl class="od-map-details">'+summary('Xuất phát','Miễn phí · 5 cún trong đội')+summary('Kỷ niệm',marked()?'Đã nhận dấu Giữ lửa.':'Thắng để lưu dấu Giữ lửa. Không có thưởng cơm, xu hay trang bị.')+'</dl>'+
      '<div class="od-map-buttons">'+(s.team.length===5?cAction('kiln-fight','Xếp đội trên sân',true):cAction('team','Chọn đủ 5 cún',true))+cAction('trail','Về lộ trình')+'</div>');
  }
  function kilnFight(s){
    if(!kilnOpen(s)||s.team.length!==5)return kilnBrief();
    const ids=[...s.team],squad=ids.map(id=>({...spec(id),...E.stats(s,id),name:names(id)}));
    app.dataset.back='battle';app.dataset.scene='campaignFight';app.innerHTML='<section id="combat-slot" aria-label="Trận ngoại truyện sân lò gốm"></section>';
    battle=B.mount($('#combat-slot'),{stageId:B.sideStage.id,squad,wornByOwner:wornForActors(s),formation:recallDeployment('campaign',ids),
      onFormationChange:f=>rememberDeployment('campaign',ids,f),onStart:()=>kilnOpen(read()),
      retreatMessage:'Rời lò gốm không mất cơm. Bạn có thể quay lại bất cứ lúc nào.',onBack:()=>jump('kilnBrief'),
      onResult:r=>{lastResult=r;if(r.outcome==='won'&&!marked()){state.kilnWatchWon=true;save()}jump('kilnResult')}
    });
  }
  function kilnResult(){
    if(!lastResult||lastResult.stageId!==B.sideStage.id||!kilnOpen(read()))return kilnBrief();
    const r=lastResult,won=r.outcome==='won';
    panel('Ngoại truyện · Sân lò gốm',won?'Giữ lửa thành công':r.outcome==='draw'?'Lò gốm chưa yên':'Đàn rút về',
      row(won?'Dấu Giữ lửa':'Thử đổi đội hình',won?'Lửa trong lò đã yên. Dấu kỷ niệm đã ghi vào sổ xóm.':'Đừng để hai đốm lửa chạm tới cún đánh xa. Lượt thử lại không mất cơm.')+
      row('Trận vừa rồi',r.turns+' lượt · '+r.detail.seconds+' giây mô phỏng')+link('kiln-fight','Xếp đội lại','action')+link('trail','Về lộ trình'),'map');
  }
  function fight(){
    const s=read();if(stageIndex===-1)return kilnFight(s);
    const d=B.stages[stageIndex];if(!s||!E.stageStatus(s,d).ok)return briefing();
    const squad=s.team.map(id=>({...spec(id),...E.stats(s,id),name:names(id)}));
    app.dataset.back='battle';app.dataset.scene='campaignFight';app.innerHTML='<section id="combat-slot" aria-label="Trận chiến trong xóm"></section>';
    const finish=out=>{if(runToken===null)return false;const ev=transact({type:'settleStage',stage:d.id,token:runToken,outcome:out});
      runToken=null;return !!ev};
    battle=B.mount($('#combat-slot'),{stageId:d.id,squad,wornByOwner:wornForActors(s),formation:recallDeployment('campaign',s.team),
      onFormationChange:f=>rememberDeployment('campaign',s.team,f),onStart:()=>{const ev=transact({type:'beginStage',stage:d});runToken=ev?.token??null;return !!ev},
      onRetreat:()=>finish('retreated'),onBack:()=>jump('campaignBrief'),
      onResult:r=>{if(finish(r.outcome)){lastResult=r;jump('campaignReward')}}
    })
  }
  function reward(){
    const s=read();if(!s)return fallback();const p=s.pendingStage,r=lastResult;
    if(p){const d=B.stages.find(x=>x.id===p.id);panel('Kết quả · Chiến thắng',d.name,row('Thưởng chưa cộng vào túi',p.rice+' cơm · '+p.coins+' xu · '+E.GEAR.find(g=>g.id===p.gearId).name)+link('claim','Nhận thưởng chặng','action'),'map');return}
    const won=r?.outcome==='won',draw=r?.outcome==='draw';
    const whyResult=won?'Đã nhận thưởng lần đầu.':draw?'Hết giờ, không phân thắng bại. Phí cơm đã hoàn lại.':'Không nhận thưởng. Đổi vị trí hoặc trang bị rồi thử lại.';
    panel('Kết quả · '+B.stages[stageIndex].region,won?'Thắng lại':draw?'Hòa trận':'Chưa qua chặng',row(B.stages[stageIndex].name,whyResult)+(r?row('Trận vừa rồi',r.turns+' lượt · '+r.detail.seconds+' giây mô phỏng'):'')+link('again','Xếp lại đội','action')+link('trail','Về bản đồ'),'map')
  }
  function ledger(){const s=read();if(!s)return fallback();const a=E.awayPreview(s);
    const n=a.service.length, mins=Math.ceil((a.nextMealMs??E.rules.foodMs)/60000);
    panel('Sổ thu chi · '+(s.land?'Đất đã giữ':'Đất chưa mở'),'Sổ đất',row(s.land?'Ngõ tre · Nguồn cơm':'Chưa có đất sản xuất',s.land?'Mỗi 5 phút có 1 cơm để nhận. Mỗi 30 phút đàn hoạt động ăn; chó trong chuồng nghỉ miễn phí.':'Vượt Ngõ tre và nhận thưởng để mở nguồn cơm.')+
    row('Khẩu phần tự động',a.service.map(names).join(', ')+' · '+n+' phần mỗi 30 phút. Bữa tới sau '+mins+' phút; đủ '+Math.floor(a.walletRice/n)+' bữa trọn đàn. Chó nghỉ không tiêu cơm; cơm đất chưa nhận không dùng để ăn.')+
    row('Kể từ lần chốt sổ',Math.floor(a.elapsedMs/60000)+' phút · Sản lượng '+a.produced+' · Đã ăn '+a.spent+' · Thiếu '+a.unpaid)+
    row('Chờ nhập túi',a.rice+' phần'+(a.clockRollback?' · Đồng hồ máy đã lùi, không cộng hai lần.':'')+(a.clampedMs?' · Chỉ tính tối đa sáu giờ mỗi đợt.':''),a.rice?link('harvest','Nhận cơm','action'):(a.spent||a.unpaid||a.clampedMs||a.clockRollback)?link('ack','Đã xem','sub'):'')+(state.firstBattleClaimed?link('trail','Về đường qua xóm'):btn('home','Về sân','sub')),'bag')
  }
  function feed(n){const id=dogId(n);if(transact({type:'feed',id})){say(names(id)+' ăn một phần cơm.');window.OverDogsSound?.cue('feed',$('.od-detail-hero')||$('.pet[aria-pressed="true"]'))}}
  function action(key){
    if(!state.firstBattleClaimed&&(!state.fed||!['ledger','ack','harvest'].includes(key)))return;
    const s=read();if(!s)return note(why('invalid-save'));
    if(key.startsWith('recruit-')){const id=key.slice(8);if(transact({type:'recruit',id}))say(names(id)+' đã về với đàn.');return}
    if(key.startsWith('toggle-')){const id=key.slice(7),ids=s.team.includes(id)?s.team.filter(k=>k!==id):[...s.team,id];if(transact({type:'team',ids})){say('Đã cập nhật đội.')}return}
    if(key.startsWith('gear-for-')){const id=key.slice(9);if(s.owned.includes(id)){subject=id;jump('campaignGear')}return}
    if(key.startsWith('care-')){subject=key.slice(5);if(s.owned.includes(subject))jump('campaignCare');return}
    if(key==='kiln'||key==='kiln-fight'){
      if(!kilnOpen(s))return note('Nhận thưởng Đầu làng để mở sân lò gốm.');
      stageIndex=-1;return jump(key==='kiln'?'kilnBrief':'campaignFight');
    }
    if(key.startsWith('stage-')){const i=Number(key.slice(6));if(Number.isInteger(i)&&B.stages[i]&&i<=s.cleared.length){stageIndex=i;jump('campaignBrief')}return}
    if(key.startsWith('equip-')||key.startsWith('buy-')){const buy=key.startsWith('buy-'),itemId=key.slice(buy?4:6);
      const list=current==='campaignGear'?$('.od-detail-flow'):null,offset=list?.scrollTop;
      if(transact(buy?{type:'buyGear',itemId}:{type:'equip',id:subject,itemId})){
        say(buy?'Đã mua và cất vào túi.':'Đã cập nhật món đang đeo.');
        if(!buy)window.OverDogsSound?.cue('equip',$('.od-detail-hero'));
        if(offset!=null){const next=$('.od-detail-flow');next.scrollTop=offset;const target=next.querySelector('[data-a="campaign:'+key+'"]');target?.focus({preventScroll:true})}
      }return}
    switch(key){
      case 'meal':return feed(numId[subject]);case 'train':if(transact({type:'train',id:subject}))say('Đã tập xong một buổi.');return;
      case 'claim':if(s.pendingStage&&transact({type:'claimStage',stageId:s.pendingStage.id})){lastResult=null;jump('map');note('Đã nhận thưởng chặng.')}return;
      case 'ack':if(transact({type:'acknowledgeCare'}))say('Đã ghi nhận sổ khẩu phần.');return;
      case 'harvest':if(transact({type:'claimAway'}))say('Đã nhập cơm từ đất.');return;
      case 'gather':if(transact({type:'gather'}))say('Đã xin được 2 phần cơm.');return;
      case 'items':subject=s.team[0];return jump('campaignGear');
      default:{const to={team:'campaignTeam',trail:'campaignTrail',reward:'campaignReward',ledger:'campaignLedger',gear:'campaignGear',fight:'campaignFight',again:'campaignBrief'}[key];if(to)jump(to)}
    }
  }
  return Object.freeze({map,prologueBrief,decorate,claimFirst:()=>transact({type:'claimPrologue'}),action,resume,feed,profileData,wornForActors,hasDog:n=>read()?.owned.includes(dogId(n)),views:Object.freeze({campaignTeam:team,campaignCare:care,campaignGear:gear,campaignTrail:trail,campaignBrief:briefing,campaignFight:fight,campaignReward:reward,campaignLedger:ledger,kilnBrief,kilnResult})});
})();