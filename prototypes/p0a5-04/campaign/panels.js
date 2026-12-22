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
  const tip=(s)=>s.pendingStage?'Có thưởng đang chờ nhận.':s.team.length<5?'Kết bạn trong Chuồng để có năm cún ra trận.':s.cleared.length===5?'Đàn đã đi hết ba vùng. Có thể thử lại đội hình khác.':'Đổi đội hình, cho ăn hoặc tập trước khi ra khỏi cổng.';
  const selected=s=>B.stages[Math.min(4,s.cleared.length)];
  function map(){
    const s=read();if(!s)return fallback();const stage=selected(s);
    const mid='<div class="label">Chương 01 · Bản đồ xóm</div>'+link('trail',stage.name,'mapPoint');
    const foot='<div class="actionrow">'+link(s.pendingStage?'reward':s.team.length<5?'team':'trail',s.pendingStage?'Nhận thưởng':s.team.length<5?'Tập hợp đàn':'Chọn chặng','action')+link('ledger','Sổ đất')+'</div>';
    layout('map',mid,slab(stage.region+' · '+s.cleared.length+'/5 chặng','Đường qua xóm',tip(s),foot,'flag'))
  }
  function append(host,html){if(host)host.insertAdjacentHTML('beforeend',html)}
  function receipt(){
    const s=read();if(!s)return '';
    const a=E.awayPreview(s);
    if(!(a.spent||a.unpaid||a.rice||a.clampedMs||a.clockRollback))return '';
    return link('ledger','Sổ khi vắng · ăn '+a.spent+' · thiếu '+a.unpaid+' · thu '+a.rice,'od-receipt');
  }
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
    else if(view==='profile'&&s.owned.includes(dogId(sel)))append($('.scroll'),row('Tính cách · '+spec(dogId(sel)).trait,E.traitText(dogId(sel)))+link('care-'+dogId(sel),'Huấn luyện · Trang bị','action'))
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
    if(!d||!stats)return team();const worn=E.GEAR.filter(g=>s.gear[g.id]===subject).map(g=>g.name);
    const rule=E.trainingRule(subject);
    panel('Hồ sơ · '+spec(subject).trait,esc(names(subject)),row('Tính cách · '+spec(subject).trait,E.traitText(subject))+row('Buổi tập '+d.training+'/4','HP '+stats.health+' · Lực '+stats.power+' · Tốc '+stats.speed+' · No '+d.food+'/100')+
      row('Tập sức bền',rule.price+' xu, −'+rule.effort+' độ no; cần '+rule.minFood+' độ no. +6 HP, +2 lực, +3 tốc.',link('train','Tập · '+rule.price+' xu','action',''+(d.training>=4||d.food<rule.minFood||s.wallet.coins<rule.price?'disabled':'')))+
      row('Phần cơm','Túi: '+s.wallet.rice+' cơm · '+s.wallet.coins+' xu',link('meal','Ăn · 1 cơm','sub',(s.wallet.rice<1||d.food>=100)?'disabled':''))+
      row('Đang mặc',worn.join(', ')||'Chưa đeo món nào',link('gear','Chọn đồ'))+link('team','Về sổ đàn'),'home')
  }
  function gear(){
    const s=read();if(!s)return fallback();if(!s.owned.includes(subject))subject='vang';
    const slots={collar:'Vòng cổ',band:'Khăn',paws:'Chân',vest:'Áo'};
    const lines=E.GEAR.map(g=>{
      const owned=Object.hasOwn(s.gear,g.id),who=s.gear[g.id];let detail=[slots[g.slot],g.health?'+'+g.health+' HP':'',g.power?'+'+g.power+' lực':'',g.speed?'+'+g.speed+' tốc':''].filter(Boolean).join(' · ');
      if(owned)detail+=' · '+(who?'Đang đeo: '+names(who):'Trong túi');
      return row(g.name,detail,owned?link('equip-'+g.id,who===subject?'Tháo':who?'Chuyển sang '+names(subject):'Đeo','sub'):link('buy-'+g.id,'Mua · '+g.price+' xu','sub',s.wallet.coins<g.price?'disabled':''),gearArt(g.id))
    }).join('');
    panel(s.wallet.coins+' xu · '+Object.keys(s.gear).length+'/10 món','Đồ của '+esc(names(subject)),row('Mỗi vị trí đeo một món','Đổi vật phẩm sẽ cất món cũ vào túi. Đổi cún ở Sổ đàn.',link('team','Đổi cún'))+lookbook+lines,'bag')
  }
  function trail(){
    const s=read();if(!s)return fallback();
    const lines=B.stages.map((d,i)=>{
      const locked=i>s.cleared.length,done=s.cleared.includes(d.id);
      return row((i+1)+'. '+d.name,d.region+' · '+(d.boss?'Thủ lĩnh':d.goal==='hold'?'Giữ 2/3 cọc':'Đẩy lùi quái')+' · '+(locked?'Chưa mở':done?'Đã qua':'Chưa qua'),link('stage-'+i,locked?'Đang khóa':done?'Đấu lại':'Xem chặng','sub',locked?'disabled':''))
    }).join('');
    panel('3 vùng · '+s.cleared.length+'/5 chặng','Đường qua xóm',row('Chặng hướng dẫn','Sân phơi · 5 cún đẩy lùi 5 quái phá sân',btn('stage','Đấu tập','sub'))+
    (s.pendingStage?link('reward','Nhận thưởng đang chờ','action'):'')+lines+link('team','Chỉnh đội hình'),'map')
  }
  function briefing(){
    const s=read();if(!s)return fallback();const d=B.stages[stageIndex],check=E.stageStatus(s,d);
    const extra=d.goal==='hold'?' · Hòa hoàn lại cơm.':'';
    panel(d.region+' · Chặng '+(stageIndex+1),d.name,row('Mục tiêu',d.description)+
    row('Xuất phát',d.costFood+' cơm/lượt; thua hoặc rút không có thưởng.'+extra)+
    row('Thưởng lần đầu',d.winFood+' cơm · '+d.winCoins+' xu · '+E.GEAR.find(g=>g.id===d.gearId).name)+
    row('Đội mang theo',s.team.map(names).join(', '))+
    (check.ok?link('fight','Xếp đội trên sân','action'):row('Chưa thể vào trận',why(check.reason),link(check.reason==='reward-pending'?'reward':check.reason==='not-enough-rice'?'gather':'team',check.reason==='reward-pending'?'Nhận thưởng':check.reason==='not-enough-rice'?'Xin 2 cơm':'Tập hợp đàn')))+link('trail','Về danh sách'),'map');
  }
  function fight(){
    const s=read(),d=B.stages[stageIndex];if(!s||!E.stageStatus(s,d).ok)return briefing();
    const squad=s.team.map(id=>({...spec(id),...E.stats(s,id),name:names(id)}));
    app.dataset.back='battle';app.dataset.scene='campaignFight';app.innerHTML='<section id="combat-slot" aria-label="Trận chiến trong xóm"></section>';
    const finish=out=>{if(runToken===null)return false;const ev=transact({type:'settleStage',stage:d.id,token:runToken,outcome:out});
      runToken=null;return !!ev};
    battle=B.mount($('#combat-slot'),{stageId:d.id,squad,formation:recallDeployment('campaign',s.team),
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
  function feed(n){const id=dogId(n);if(transact({type:'feed',id}))say(names(id)+' ăn một phần cơm.')}
  function action(key){
    if(!state.firstBattleClaimed&&(!state.fed||!['ledger','ack','harvest'].includes(key)))return;
    const s=read();if(!s)return note(why('invalid-save'));
    if(key.startsWith('recruit-')){const id=key.slice(8);if(transact({type:'recruit',id}))say(names(id)+' đã về với đàn.');return}
    if(key.startsWith('toggle-')){const id=key.slice(7),ids=s.team.includes(id)?s.team.filter(k=>k!==id):[...s.team,id];if(transact({type:'team',ids})){say('Đã cập nhật đội.')}return}
    if(key.startsWith('care-')){subject=key.slice(5);if(s.owned.includes(subject))jump('campaignCare');return}
    if(key.startsWith('stage-')){const i=Number(key.slice(6));if(Number.isInteger(i)&&B.stages[i]&&i<=s.cleared.length){stageIndex=i;jump('campaignBrief')}return}
    if(key.startsWith('equip-')||key.startsWith('buy-')){const buy=key.startsWith('buy-'),itemId=key.slice(buy?4:6);
      if(transact(buy?{type:'buyGear',itemId}:{type:'equip',id:subject,itemId}))say(buy?'Đã mua và cất vào túi.':'Đã cập nhật món đang đeo.');return}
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
  return Object.freeze({map,decorate,claimFirst:()=>transact({type:'claimPrologue'}),action,resume,feed,hasDog:n=>read()?.owned.includes(dogId(n)),views:Object.freeze({campaignTeam:team,campaignCare:care,campaignGear:gear,campaignTrail:trail,campaignBrief:briefing,campaignFight:fight,campaignReward:reward,campaignLedger:ledger})});
})();