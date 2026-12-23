'use strict';
/* OverDogs P0A.5 B. Original vector UI in OD_UI; art references are unmodified files from c4ef6c4. */
const OD_UI={
paw:'<path d="M7 15q1-4 4-4 2-1 4 1l3 4q1 4-3 4l-3-1-3 1q-4 0-2-5Z"/><ellipse cx="5" cy="10" rx="2" ry="3" transform="rotate(-24 5 10)"/><ellipse cx="10" cy="6" rx="2" ry="3"/><ellipse cx="15.5" cy="6.5" rx="2" ry="3" transform="rotate(13 15 6)"/><ellipse cx="20" cy="10.5" rx="1.8" ry="2.8" transform="rotate(25 20 10)"/>',
rice:'<path d="M3 12h18l-3 8H6z"/><path d="M5 12q-1-4 2-4 0-4 4-3 3-3 5 0 4-1 3 4 3 0 1 3" fill="#fff2ce"/><path d="m8 15 8 0" fill="none"/>',
home:'<path d="m2 11 10-8 10 8h-3v10h-5v-7h-4v7H5V11z"/>',
kennel:'<path d="M3 11 12 3l9 8v9H3z"/><path d="M8 20v-5a4 4 0 0 1 8 0v5" fill="#254b3c"/><path d="M5 10h14" fill="none"/>',
bag:'<path d="M6 7h12l3 14H3z"/><path d="M8 8V7a4 4 0 1 1 8 0v1" fill="none"/><path d="M8 13h8v3H8z" fill="#284d3b"/>',
map:'<path d="m2 6 6-2 7 2 7-3v15l-7 3-7-2-6 2z"/><path d="m8 5 0 13m7-11v13" fill="none"/><circle cx="13" cy="11" r="2" fill="#fee5a4"/>',
journal:'<path d="M5 3h13l2 3v15H4V5z"/><path d="M7 3v18m3-12h6m-6 5h5" fill="none"/>',
settings:'<path d="m9 3 6 0 1 3 3 1 2 4-2 3-1 4-4 1-3 2-3-2-4-1v-4l-2-3 2-4 4-1z"/><circle cx="12" cy="12" r="3" fill="#284d3c"/>',
sun:'<circle cx="12" cy="12" r="5"/><path d="M12 1v3m0 16v3M1 12h3m16 0h3M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2" fill="none"/>',
gate:'<path d="M2 8h20v3H2zm2 3h3v10H4zm13 0h3v10h-3z"/><path d="m2 8 10-5 10 5" fill="none"/>',
flag:'<path d="M5 22V3h13l-3 4 3 4H5"/><path d="M3 21h6" fill="none"/>',
leaf:'<path d="M3 19C1 10 8 4 21 3c0 12-6 20-16 16z"/><path d="m4 20 12-12" fill="none"/>',
arrow:'<path d="m5 12 13 0m-6-6 6 6-6 6" fill="none"/>',back:'<path d="m18 12-13 0m6-6-6 6 6 6" fill="none"/>',coin:'<circle cx="12" cy="12" r="9"/><path d="m12 7 4 5-4 5-4-5z" fill="#665d3b"/>',clock:'<circle cx="12" cy="12" r="9"/><path d="M12 5v7l4 3" fill="none"/>'};
const $=s=>document.querySelector(s), app=$('#app'), esc=s=>String(s).replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]));
function ico(k){return '<svg aria-hidden="true" class="glyph" viewBox="0 0 24 24" stroke="currentColor" fill="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">'+OD_UI[k]+'</svg>'}
function seal(k='rice'){return '<i class="medallion" aria-hidden="true"><svg viewBox="0 0 60 60"><path d="m30 2 7 4 8 1 3 7 7 5v10l3 6-5 7-2 8-8 2-7 6-8-3-8 1-5-7-8-3 1-10-4-7 4-8 1-8 8-3 6-5z" fill="#b57b3f" stroke="#3c523a" stroke-width="2"/><circle cx="30" cy="29" r="21" fill="#f6d388" stroke="#fff0ad" stroke-width="2"/><circle cx="30" cy="29" r="17.5" fill="none" stroke="#7b8050" stroke-dasharray="2 3"/><svg x="17" y="16" width="26" height="26" viewBox="0 0 24 24" fill="#587b49" stroke="#435a3c" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">'+OD_UI[k]+'</svg></svg></i>'}
function btn(id,label,cl='action',icon='',extra=''){return '<button type="button" data-a="'+id+'" class="'+cl+'" '+extra+'>'+(icon?ico(icon):'')+label+'</button>'}
const dogs=[['Vàng','Chó cỏ Việt','vang',0],['Na','Chó cỏ Việt','na',0],['Milo','Welsh Corgi Cardigan','milo',0],['Mây','Husky','pack',3],['Gạo','Golden Retriever','pack',1],['Mực','Border Collie','pack',4],['Bông','Welsh Corgi Pembroke','pack',2],['Đậu','Beagle','pack',5],['Mận','Chó cỏ Việt','pack',0],['Sỏi','Husky','pack',3],['Bắp','Golden Retriever','pack',1],['Nâu','Beagle','pack',5],['Mít','Welsh Corgi Pembroke','pack',2],['Lạp Xưởng','Dachshund','dachshund',0],['Bánh Bao','Pug','pug',0]];
const args=new URLSearchParams(location.search),K='overdogs.p0a5.home.v004',demoKey=args.has('scene')||args.get('demo')==='1';
const qScene=args.get('scene');
// Version only the old six-dog "ten" fixture. Never migrate/reset the earned household.
const sandboxKey=id=>K+'.sandbox.'+id+(id==='ten'?'.crowd-v2':'');
const slot=demoKey?sandboxKey(qScene||'lab'):K;
const yardLimit=()=>qScene==='ten'?10:6;
const outside=()=>state.yard.slice(0,yardLimit());
const crowdDogs=[8,2,10,5,13,14,1,7,3,0];
let rosterScroll=0;
let recovered=false;let state,io='normal',current='welcome',sel=0,last='home',filter='',search='',scrollTop=0,formation=null,battle=null,battleResult=null,scenario='standard',pending='',statusTimer;
function fresh(){return {v:1,adopted:false,name:'Vàng',rice:1,coins:0,food:{0:40},owned:[0],yard:[0],fed:false,mature:false,previousBattleWon:false,award:false,away:null,firstBattleClaimed:false}}
function mature(){let x=fresh();x.adopted=x.fed=x.mature=x.firstBattleClaimed=true;x.previousBattleWon=true;x.rice=6;x.coins=120;x.owned=dogs.map((_,i)=>i);x.yard=[8,2,10,5,13,14];x.owned.forEach(i=>x.food[i]=i===2?30:55+(i%4)*10);return x}
// The optional playtest is a new synthetic household. Never copy from or unlock the real save.
function kilnTrial(){
  const x=fresh(), c=window.OverDogsMVP.fresh(), members=[['vang',0],['collie',5],['milo',2],['golden',10],['dachshund',13]];
  x.adopted=x.fed=x.mature=x.firstBattleClaimed=x.previousBattleWon=true;
  x.owned=members.map(([,n])=>n);x.yard=[...x.owned];x.rice=0;x.coins=0;
  x.food=Object.fromEntries(x.owned.map(n=>[n,65]));
  c.adopted=c.fed=c.tutorialSeen=true;c.prologue='claimed';c.owned=members.map(([id])=>id);c.team=[...c.owned];
  c.dogs=Object.fromEntries(c.owned.map(id=>[id,{food:65,training:0}]));
  c.wallet={rice:0,coins:0};c.cleared=window.ODMVPBattle.stages.map(stage=>stage.id);
  if(!window.OverDogsMVP.valid(c))throw Error('Bộ dữ liệu sân thử chưa đúng.');
  x.campaign=c;return x;
}
function load(){try{let raw=localStorage.getItem(slot);if(!raw)return fresh();let x=JSON.parse(raw);if(!x||x.v!==1||typeof x.adopted!=='boolean'||typeof x.name!=='string'||!Number.isInteger(x.rice)||x.rice<0||!Array.isArray(x.owned)||!Array.isArray(x.yard)||!x.food||x.owned.some(i=>!Number.isInteger(i)||!dogs[i])||x.yard.some(i=>!x.owned.includes(i)))throw Error('save');recovered=true;return x}catch(e){io=e.name==='SecurityError'?'temporary':'invalid';return fresh()}}
function save(){if(io!=='normal')return;try{localStorage.setItem(slot,JSON.stringify(state))}catch(e){io='temporary';note('Bộ nhớ không khả dụng. Lượt này chơi tạm.')}}
// A formation is a non-economic preference of this save slot, not a second save or a match.
// Accept old records with no layout and ignore malformed, out-of-zone or wrong-party entries.
const tutorialOrder=['vang','guest-collie','guest-husky','guest-golden','guest-pembroke'];
function validDeployment(cells){
  return Array.isArray(cells)&&cells.length===5&&new Set(cells).size===5&&cells.every(n=>Number.isInteger(n)&&n>=15&&n<30);
}
function recallDeployment(mode,members){
  const record=state.deployments?.[mode];
  if(!record||!validDeployment(record.cells)||!Array.isArray(record.members)||record.members.length!==5||
     !members.every((id,i)=>id===record.members[i]))return null;
  return record.cells.slice();
}
function rememberDeployment(mode,members,cells){
  if(!validDeployment(cells)||members.length!==5)return;
  const before=recallDeployment(mode,members);
  if(before&&cells.every((n,i)=>before[i]===n))return;
  // Preserve the independent tutorial and campaign preferences. Never carry over a different team.
  const old=state.deployments;
  state.deployments={...(old&&typeof old==='object'&&!Array.isArray(old)?old:{}),[mode]:{members:members.slice(),cells:cells.slice()}};
  save();
}
function dogName(i){return i===0?state.name:dogs[i][0]}function pup(i){let r=dogs[i],portrait=window.OverDogsArtSet?.yardPortrait?.(r[2],r[3]);if(portrait)return '<i aria-hidden="true" class="pup '+r[2]+'" style="background-image:url(&quot;'+esc(portrait)+'&quot;);background-size:100% 100%;background-position:center"></i>';if(r[2]==='milo')return '<i aria-hidden="true" class="pup milo"></i>';let pos=r[2]==='pack'?('0 '+(r[3]*20)+'%'):(r[2]==='vang'?'0 0':'33.333% 0');return '<i aria-hidden="true" class="pup '+r[2]+'" style="background-position:'+pos+'"></i>'}
function note(s){let e=$('#live');e.textContent=s;clearTimeout(statusTimer);statusTimer=setTimeout(()=>{e.textContent=''},2300)}
state=load();if(!recovered&&qScene&&['welcome','home','kennel','profile','bag','return','map','win','loss','loss-battle','one','five','ten','kiln'].includes(qScene)&&io!=='invalid'){state=qScene==='kiln'?kilnTrial():qScene==='welcome'?fresh():mature();if(qScene==='one'){state=fresh();state.adopted=true}if(qScene==='five')state.yard=state.yard.slice(0,5);if(qScene==='ten')state.yard=crowdDogs.slice();if(qScene==='return'){state.rice-=1;state.away={key:'return-demo',rice:3,used:1,claimed:false}};if(qScene==='win'){state.firstBattleClaimed=false;state.award=true}current=({one:'home',five:'home',ten:'home',return:'home',win:'result',loss:'result'})[qScene]||qScene;if(qScene==='loss-battle'){current='stage';scenario='loss-demo'}if(['win','loss'].includes(qScene))battleResult={outcome:qScene==='win'?'won':'lost'};sel=state.yard[0]??0;save()}else{current=io==='invalid'?'saveError':!state.adopted?'welcome':state.award?'result':'home';sel=state.yard[0]??0}
if(qScene==='kiln'){
  // Always offer an exit, even when the trial slot is unavailable or broken.
  document.body.classList.add('od-kiln-trial');
  const ribbon=document.createElement('aside');ribbon.className='od-trial-ribbon';
  const label=document.createElement('strong');label.textContent='SÂN THỬ · Lưu riêng';
  const exit=document.createElement('a');exit.href=location.pathname;exit.textContent='Về lượt chính';
  ribbon.setAttribute('aria-label','Kịch bản thử Sân lò gốm');ribbon.append(label,exit);app.before(ribbon);
  if(io!=='invalid'&&state.firstBattleClaimed&&state.campaign?.cleared?.includes('dau-lang'))current='kilnBrief';
}

function jump(to){if(current==='kennel')scrollTop=$('.kenGrid')?.scrollTop||0;if(current==='yardRoster')rosterScroll=$('.yard-roster')?.scrollTop||0;if((current==='battle'||current==='campaignFight')&&to!==current){battle?.destroy?.();battle=null}current=to;render()}
// Source: the project's own P0A.5-03 courtyard and 4×4 UI atlas. HUD reads live balances.
const yardIcon=n=>'<i aria-hidden="true" class="yardIcon" style="background-position:'+(n%4*100/3)+'% '+(Math.floor(n/4)*100/3)+'%"></i>';
function headerUI(){return state.adopted?'<header class="od-hud">'+btn('kennel',yardIcon(15)+outside().length+' cún','count')+btn('bag','<span class="stock">'+yardIcon(6)+state.rice+'</span><span class="cash">'+yardIcon(7)+state.coins+'</span>','wallet','','aria-label="Túi: '+state.rice+' phần cơm, '+state.coins+' xu"')+btn('settings',yardIcon(12),'gear','','aria-label="Cài đặt · Kịch bản thử"')+'</header>':'<header class="top"><strong class="brand">'+yardIcon(15)+'OverDogs</strong>'+btn('settings',yardIcon(12),'round','','aria-label="Cài đặt · Kịch bản thử"')+'</header>'}
function nav(){
  // Report the current destination; a permanently gold Xếp đội looked like the first task even before feeding.
  const active=({campaignTeam:'lineup',campaignItems:'bag',campaignGear:'bag',campaignTrail:'map',campaignStage:'map'})[current] || current;
  return '<nav class="dock od-dock" aria-label="Điều hướng">'+[['kennel','Chuồng',8],['bag','Túi',9],['map','Bản đồ',11],['lineup','Xếp đội',15]].map(([id,l,k])=>btn(id,yardIcon(k)+l,'','',id===active?'aria-current="page"':'')).join('')+'</nav>'
}
function layout(bg,mid='',bottom='',dock=true,header=headerUI()){if(current==='map')mid+=btn('home','Về sân','yardBack','home');app.dataset.back=bg;app.dataset.scene=current;app.innerHTML='<div class="shell">'+header+'<section class="view">'+mid+'</section>'+(bottom||'<div></div>')+(dock?nav():'<div></div>')+'</div>'}
function slab(over,title,desc,buttons,stamp=''){return '<section class="slab"><div class="row">'+(stamp?seal(stamp):'')+'<div class="stamptxt"><span class="eyebrow">'+over+'</span><h2>'+title+'</h2></div></div>'+(desc?'<p>'+desc+'</p>':'')+(buttons||'')+'</section>'}
function book(over,title,inner,back='home',classes=''){return '<section class="book '+classes+'"><div class="bookhead"><div><div class="over">'+over+'</div><h1>'+title+'</h1></div>'+btn(back,'','','back','aria-label="Quay lại"')+'</div>'+inner+'</section>'}
const yardSpots={1:[[50,62]],5:[[24,48],[63,31],[75,59],[27,78],[61,83]],6:[[24,45],[71,32],[64,58],[27,76],[74,86],[37,22]],10:[[16,38],[35,49],[57,31],[78,41],[22,76],[48,78],[79,73],[41,32],[62,58],[63,59]]};
function yard(){const ids=outside(),positions=yardSpots[ids.length]||yardSpots[10];return '<div class="label">'+ico('sun').replace('class="glyph"','width="12" height="12"')+' Xóm nhỏ · Sân nhà</div><div class="zone" aria-label="Cún ngoài sân">'+ids.map((id,j)=>{let p=positions[j];return '<button aria-label="Chọn '+esc(dogName(id))+'" aria-pressed="'+(id===sel)+'" data-a="dog:'+id+'" class="pet" data-kind="'+esc(dogs[id][2]==='pack'?'pack:'+dogs[id][3]:dogs[id][2])+'" style="left:'+p[0]+'%;top:'+p[1]+'%;z-index:'+Math.floor(p[1])+'">'+pup(id)+(id===sel?'<span class="tag">'+esc(dogName(id))+'</span>':'')+'</button>'}).join('')+(!state.fed?btn('feed:0','','foodBowl','','aria-label="Cho cún ăn từ bát cơm"'):'')+'</div>'}
function home(){let h,t,b,stamp;if(state.away&&!state.away.claimed){let a=state.away;h='Sổ sân · Khi vắng mặt';t='Quà đang chờ ở hiên';b='<p>Đất sân phơi gửi '+a.rice+' phần cơm. Đàn đã dùng '+a.used+' phần trước khi bạn về.</p><div class="actionrow">'+btn('collectAway','Nhận '+a.rice+' phần','action','rice')+btn('hideAway','Để sau','sub')+'</div>';stamp='clock'}else if(state.award){h='Thưởng trận đầu';t='Ba phần cơm đang chờ';b=btn('claim','Nhận 3 phần cơm','action','rice');stamp='rice'}else if(!state.fed){h='01 / 03 · Chăm sóc';t='Bát cơm đầu tiên';b='<p>'+esc(state.name)+' đánh hơi bên chiếc bát. Trong túi có một phần cơm.</p>'+btn('feed:'+sel,'Cho '+esc(dogName(sel))+' ăn','action','rice');stamp='rice'}else if(!state.mature&&!state.firstBattleClaimed){h='02 / 03 · Ra khỏi cổng';t='Một trận ở sân phơi';b='<p>Bốn cún hàng xóm sẽ giúp '+esc(state.name)+' trong trận đầu.</p>'+btn('map','Xem bản đồ xóm','action','map');stamp='flag'}else{h='Sổ sân · '+outside().length+' ngoài sân / '+state.owned.length+' sở hữu';t=esc(dogName(sel))+' ở sân nhà';b='<div class="actionrow">'+btn('profile','Xem hồ sơ','action','paw')+btn('quests','Nhiệm vụ','sub','journal')+'</div>';stamp='leaf'}let visible=!(state.away&&!state.away.claimed&&pending==='hideAway');if(!visible){h='Sổ sân · '+outside().length+' cún';t='Sân nhà hôm nay';b=btn('showAway','Mở lại thẻ thu hoạch','action','clock');stamp='home'}const expanded=!state.firstBattleClaimed||state.award||!!(state.away&&!state.away.claimed);
  const toys='<div class="yard-tools">'+btn('yardRoster',ico('kennel')+'Chọn cún','yard-list-open','','aria-label="Chọn cún trong danh sách sân"')+btn('runDemo','Chạy 4 hướng','motions')+'</div>'+btn('ball','<i></i>','ballBtn','','aria-label="Ném bóng"');
  layout('yard',yard()+toys,expanded?slab(h,t,'',b,stamp):'');window.ODYardRoam.mount($('.zone'),{allowVangRun:state.fed===true,vangWorn:CampaignUI.profileData(0)?.worn.map(g=>g.id)||[]})}
// A dog hidden behind another cannot win a pointer hit test; the roster is always reachable.
function selectOutside(id,from){
  if(!outside().includes(id))return;
  sel=id;pending='';last=from;jump('profile');
}
function yardRoster(){
  const ids=outside(),rows=ids.map(id=>{
    const n=esc(dogName(id)),food=state.food[id]??55;
    return '<button type="button" class="yard-row" data-a="yardpick:'+id+'" aria-label="Hồ sơ '+n+'">'
      +'<span class="yard-thumb">'+pup(id)+'</span><span class="yard-row-name"><strong>'+n+'</strong><small>'+esc(dogs[id][1])+'</small></span>'
      +'<span class="yard-fullness'+(food<40?' hungry':'')+'">'+(food<40?'Đói · ':'No ')+food+'%</span>'+ico('arrow')+'</button>';
  }).join('');
  const intro=qScene==='ten'?'Sân thử mật độ · Không đổi đàn đang nuôi.':'Chạm tên hoặc chân dung để chăm đúng bạn, kể cả khi các cún đứng sát nhau.';
  layout('book',book('Ngoài sân: '+ids.length+' · Sở hữu: '+state.owned.length,'Chọn cún trong sân','<p class="caption">'+intro+'</p><div class="yard-roster" role="group" aria-label="Cún đang ngoài sân">'+rows+'</div>','home'));
  $('.yard-roster').scrollTop=rosterScroll;
}
const yardDirections=['Xuống','Trái','Phải','Lên'];
function yardRun(){
  const field='<div class="zone od-run-zone" aria-label="Na và Milo trên đường chạy">'+[
    ['na','Na',24,41],['milo','Milo',43,46]
  ].map(([kind,name,x,y])=>'<span class="pet" role="img" aria-label="'+name+'" data-kind="'+kind+'" style="left:'+x+'%;top:'+y+'%"><i class="pup '+kind+'" aria-hidden="true"></i><span aria-hidden="true" class="tag">'+name+'</span></span>').join('')+'</div>';
  const controls='<section class="slab od-run-controls" aria-label="Điều khiển chạy 4 hướng"><div class="row btw"><strong class="od-run-direction">Chạy 4 hướng</strong>'+btn('runPace','×1','sub','','aria-label="Chạy chậm một nửa" aria-pressed="false"')+btn('runPause','Tạm dừng','sub','','aria-pressed="false"')+'</div>'
    +'<div class="config motion-dirs">'+[1,3,0,2].map(dir=>btn('runDir:'+dir,yardDirections[dir],'choice')).join('')+'</div>'
    +'<small class="od-run-reduced caption" hidden>Đã giảm chuyển động. Chọn hướng để xem dáng đứng.</small>'
    +'<div class="actionrow">'+btn('home','Về sân','sub','home')+btn('motion','Xem từng khung','action')+'</div></section>';
  const header='<header class="od-hud od-run-banner">'+yardIcon(15)+'<strong>Sân thử · Na và Milo</strong></header>';
  layout('yard',field,controls,false,header);
  window.ODYardRoam.mount($('.od-run-zone'),{demo:true,label:$('.od-run-direction'),pace:$('[data-a=runPace]'),pause:$('[data-a=runPause]'),reduced:$('.od-run-reduced')});
}
function motions(){
  const m=window.ODMotionPreview,v=m.view();
  const toggleLabel=v.reduced?'Đã giảm chuyển động':v.paused?'Phát lại':'Tạm dừng';
  const switches='<div class="config">'+[['na','Na'],['milo','Milo']].map(([id,n])=>btn('model:'+id,n,'choice','','aria-pressed="'+(v.dog===id)+'"')).join('')+'</div>';
  const dirs='<div class="config motion-dirs">'+v.dirs.map((n,i)=>btn('dir:'+i,n,'choice','','aria-pressed="'+(v.direction===i)+'"')).join('')+'</div>';
  const display='<div class="od-motion-stage"><div class="od-motion-preview" role="img" aria-label="'+v.name+' chạy '+v.dirs[v.direction]+'"></div><small class="pose-count"></small></div>';
  const playback='<div class="actionrow">'+btn('motionToggle',toggleLabel,'sub','',v.reduced?'disabled':'')+btn('motionStep','Bước 1 khung','action')+'</div>';
  layout('book',book('Sổ chuyển động · '+v.breed,v.name+' chạy 4 hướng','<div class="scroll">'+switches+display+dirs+playback+'<p class="caption">Xem riêng từng nhịp chạy; đàn và đội hình không thay đổi.</p>'+btn('home','Về sân','sub')+'</div>'));
  m.mount($('.od-motion-preview'),$('.pose-count'));
}
window.addEventListener?.('od-motion-preference',()=>{if(current==='motions')render()});
function adopt(){
  if(state.adopted)return jump('home');
  state.name=($('#nickname').value.trim().slice(0,14)||'Vàng');state.adopted=true;sel=0;save();jump('home');
}
function welcome(){layout('gate','<div class="label">Chương 01 · Xóm nhỏ</div><div class="coverHero">'+pup(0)+'</div>','<form class="slab" id="adoption-form"><div class="introline">Tập đầu · Bên cổng tre</div><h1>Một người bạn nhỏ</h1><p>Một chú chó cỏ đứng đợi trước cổng. Bạn gọi cún là gì?</p><label class="sr" for="nickname">Tên cún</label><input id="nickname" value="Vàng" maxlength="14" autocomplete="off" enterkeyhint="go" autocapitalize="words">'+btn('adopt','Đón cún về sân','action','gate').replace('type="button"','type="submit"')+'</form>',false);window.ODYardRoam.mountGate?.($('.coverHero .pup'))}
function kennel(){let match=state.owned.filter(id=>dogName(id).toLocaleLowerCase('vi').includes(search.toLocaleLowerCase('vi'))&&(!filter||(filter==='yard'?state.yard.includes(id):!state.yard.includes(id))));if(match.length&&!match.includes(sel))sel=match[0];let slots=search||filter?match.length:100;
let grid=Array.from({length:slots},(_,j)=>{let id=match[j];return id===undefined?'<span class="crate empty" aria-hidden="true">'+(j+1)+'</span>':'<button type="button" class="crate '+(sel===id?'sel':'')+'" aria-label="'+esc(dogName(id))+' · '+(state.yard.includes(id)?'Ngoài sân':'Trong chuồng')+'" aria-pressed="'+(sel===id)+'" data-a="pick:'+id+'">'+pup(id)+(state.yard.includes(id)?'<b class="state">●</b>':'')+'<span>'+esc(dogName(id))+'</span></button>'}).join('');let who=dogs[sel];
let inner='<p class="count">'+state.owned.length+' cún sở hữu · '+outside().length+' ngoài sân · Đội ra trận quản lý riêng</p><div class="controls"><input id="search" type="search" placeholder="Tìm cún…" value="'+esc(search)+'" aria-label="Tìm tên cún"><select id="filter" aria-label="Lọc theo chỗ ở"><option value="">Tất cả</option><option value="yard" '+(filter==='yard'?'selected':'')+'>Ngoài sân</option><option value="pen" '+(filter==='pen'?'selected':'')+'>Trong chuồng</option></select></div><div class="kenGrid" aria-label="Chuồng 5 cột">'+(grid||'<p class="empty-match">Không tìm thấy cún. Thử tên khác hoặc đổi bộ lọc.</p>')+'</div>'+(match.length?'<div class="ticket"><div class="stamptxt"><b>'+esc(dogName(sel))+'</b><p class="caption">'+who[1]+' · '+(state.yard.includes(sel)?'Ngoài sân':'Trong chuồng')+'</p></div>'+btn('profile','Hồ sơ','sub')+'</div>':'');
layout('book',book('Sổ đàn · 5 cột × 20 ô','Chuồng cún',inner));$('.kenGrid').scrollTop=scrollTop}
function profile(){
  const i=sel,n=esc(dogName(i)),breed=dogs[i][1],full=state.food[i]??55,on=state.yard.includes(i);
  const details=CampaignUI.profileData(i);
  const mode=on?'Ngoài sân':'Trong chuồng';
  const hero=ODDogDetail.hero(details?.id || ({0:'vang',2:'milo',5:'collie',10:'golden',13:'dachshund',14:'pug'})[i],
    n,esc(breed),mode,details?.worn||[],'<div class="avatar">'+pup(i)+'</div>');
  const actions='<div class="actionrow od-detail-actions">'+btn('feed:'+i,'Cho ăn · 1 cơm','action','rice')+
    btn('swap',on?'Vào chuồng':'Ra sân','sub','kennel')+'</div>';
  const tip='<p class="caption od-detail-tip">'+(!state.rice?'Không đủ thức ăn. Mở Túi để kiểm tra cơm.':full===100?'Cún đã no.':'Mỗi phần tăng 30 độ no, tối đa 100.')+'</p>';
  layout('book',book('Thẻ cá thể · OD '+String(i+1).padStart(3,'0'),n,'<div class="scroll od-detail-flow">'+hero+
    ODDogDetail.stats(full,details?.stats)+actions+tip+'</div>',last,'profile od-detail'))
}
function bag(){layout('book',book('Túi đồ · Đã sở hữu','Khẩu phần','<p>Phần thưởng chưa nhận không tính vào túi.</p><div class="statrow">'+ico('rice')+' Cơm <strong>× '+state.rice+'</strong></div><div class="statrow">'+ico('coin')+' Xu <strong>× '+state.coins+'</strong></div><div class="ticket">'+ico('journal')+'<span class="caption">'+(state.award?'Chờ nhận: 3 phần cơm từ trận đầu.':state.away&&!state.away.claimed?'Chờ nhận: '+state.away.rice+' phần từ lãnh thổ.':'Không có phần thưởng chờ nhận.')+'</span></div><div class="floatbottom">'+btn('kennel','Chọn cún để chăm','action','paw')+'</div>'))}
function mapPage(){return CampaignUI.map()}
function stage(){return CampaignUI.prologueBrief()}
function combat(){app.dataset.back='battle';app.dataset.scene='battle';app.innerHTML='<section id="combat-slot" aria-label="Xếp đội và trận sân phơi"></section>';if(!window.OverDogsBattle?.mount){layout('map','',slab('Module đấu chưa có','Chưa mở được sân phơi','Mở bản có thư mục battle đặt cạnh b. Tiến độ trong sân vẫn giữ.',btn('map','Về bản đồ','sub')),false);return}battle=window.OverDogsBattle.mount($('#combat-slot'),{playerName:state.name,battleKey:'san-phoi-01',vangWorn:CampaignUI.profileData(0)?.worn.map(g=>g.id)||[],scenario,case:scenario,formation:formation||recallDeployment('tutorial',tutorialOrder),onFormationChange:f=>{formation=f;rememberDeployment('tutorial',tutorialOrder,f)},onBack:()=>jump('map'),onResult:r=>{battleResult=r;formation=r.formation||formation;state.previousBattleWon=r.outcome==='won';if(state.previousBattleWon&&!state.firstBattleClaimed)state.award=true;save();jump('result')}})}
function result(){let won=battleResult?battleResult.outcome==='won':state.award;let t=won?'Sân phơi là của đàn!':'Mình thử lại nhé';layout('yard','<div class="resultSpace">'+seal(won?'flag':'leaf')+'</div>',slab(won?'Kết quả · Chiến thắng':'Kết quả · Đội mình đã hết cún',t,won?(state.award?'Thưởng chờ nhận: 3 phần cơm. Trong túi hiện có '+state.rice+' phần.':'Phần thưởng lần đầu đã nhận. Không cộng lại khi thắng lại.'):'Không trừ cơm trong trận hướng dẫn. Đổi chỗ cún đứng đầu trước khi thử lại.','<div class="actionrow">'+(won&&state.award?btn('claim','Nhận 3 phần cơm','action','rice'):!won?btn('retry','Xếp đội lại','action','paw'):'')+btn('home','Về sân','sub','home')+'</div>'),false)}
function settings(){
  const keepScene=['one','five','home','ten','return'].includes(qScene)?'?scene='+encodeURIComponent(qScene):'';
  const gallery='<a class="choice roster-link" href="art/roster-v003/gallery.html'+keepScene+'">'+ico('paw')+'Thư viện 16 cún'+ico('arrow')+'</a>';
  const compareScene=['welcome','loss','loss-battle'].includes(qScene)?'?scene='+encodeURIComponent(qScene):keepScene;
  const comparison='<a class="choice roster-link" href="compare/index.html'+compareScene+'">'+ico('flag')+'So sánh bàn cờ'+ico('arrow')+'</a>';
  layout('book',book('Bàn thử · Dữ liệu giả','Kịch bản thử','<div class="scroll">'+(window.OverDogsSound?.controls()||'')+gallery+comparison+'<a class="choice od-kiln-trial-link" href="?scene=kiln">Thử Sân lò gốm · lượt riêng</a>'+'<p>Những nút mở bản mẫu riêng; không thay thế sân bạn đang nuôi.</p><div class="config">'+[['welcome','Lần đầu'],['one','Sân 1 cún'],['five','Sân 5 cún'],['home','Sân 6 cún'],['ten','Sân 10 cún · thử tải'],['return','Trở về có quà'],['loss','Kết quả thua'],['loss-battle','Trận thua mẫu']].map(([k,v])=>btn('example:'+k,v,'choice')).join('')+'</div><div class="ticket">'+ico('journal')+'<span class="caption">Nháp P0A.5 · Sân nhà theo Goal v1. Cún, tài nguyên và thu hoạch là dữ liệu thử.</span></div>'+btn('goOriginal','Về lượt chơi đã lưu','sub','home')+'</div>',state.adopted?'home':'welcome'),'',false)}
function quests(){layout('book',book('Nhật ký · Chương 01','Việc trong xóm','<div class="quest">'+(state.fed?'✓':'○')+' Cho cún phần cơm đầu</div><div class="quest">'+(state.previousBattleWon||state.firstBattleClaimed?'✓':'○')+' Giành sân phơi</div><div class="quest">'+(state.firstBattleClaimed?'✓':'○')+' Cất thưởng vào túi</div>'+btn(state.fed?'map':'home',state.fed?'Mở bản đồ':'Về sân cho ăn','action','arrow')))}
function render(){window.OverDogsSound?.scene(current);window.ODMotionPreview?.unmount();window.ODYardRoam.unmount();if((state.firstBattleClaimed||state.fed&&current==='campaignLedger')&&CampaignUI.views[current])return CampaignUI.views[current]();let funcs={welcome,home,yardRoster,yardRun,motions,kennel,profile,bag,map:mapPage,stage,battle:combat,result,settings,quests};if(current==='saveError'){layout('gate','',slab('Không ghi đè bản lưu','Chưa đọc được sổ sân','Bạn có thể thử đọc lại hoặc chơi tạm. Bản cũ vẫn giữ nguyên.','<div class="actionrow">'+btn('reload','Thử lại')+btn('guest','Chơi tạm','sub')+'</div>'),false);return}(funcs[current]||home)();if(state.fed||state.firstBattleClaimed)CampaignUI.decorate(current)}
function feed(id){if(!state.owned.includes(id))return;if(!state.rice)return note('Không đủ thức ăn. Túi đang có 0 phần cơm.');if(state.food[id]>=100)return note(dogName(id)+' đã no rồi.');state.food[id]=Math.min(100,(state.food[id]??55)+30);state.rice--;if(id===0)state.fed=true;if(state.fed)CampaignUI.resume(false);else save();render();window.OverDogsSound?.cue('feed',$('.od-detail-hero')||$('.pet[aria-pressed="true"]'));note(dogName(id)+' ăn một phần cơm.')}
app.addEventListener('click',e=>{let b=e.target.closest('[data-a]');if(!b)return;let [a,v]=b.dataset.a.split(':');switch(a){
case 'runDemo':if(current==='home')return jump('yardRun');return;
case 'runDir':if(current==='yardRun')window.ODYardRoam.steer(Number(v));return;
case 'runPace':if(current==='yardRun')window.ODYardRoam.setPace();return;
case 'runPause':if(current==='yardRun')window.ODYardRoam.setPaused();return;
case 'motion':window.ODMotionPreview.reset();return jump('motions');
case 'model':if(current==='motions'){window.ODMotionPreview.setDog(v);render()}return;
case 'dir':if(current==='motions'){window.ODMotionPreview.setDir(Number(v));render()}return;
case 'motionToggle':if(current==='motions'){window.ODMotionPreview.toggle();render()}return;
case 'motionStep':if(current==='motions'){window.ODMotionPreview.step();render()}return;
case 'ball':if(current==='home'){const thrown=window.ODYardRoam.toss();if(thrown)note('Bóng lăn trên sân!')}return;
case 'lineup':if(!state.fed)return note('Cho cún ăn bữa đầu rồi mới xếp đội.');if(!state.firstBattleClaimed)return jump('stage');return CampaignUI.action('team');
case 'adopt':e.preventDefault?.();return adopt();
case 'campaign':return CampaignUI.action(v);case 'feed':if(state.fed&&CampaignUI.hasDog(+v))return CampaignUI.feed(+v);return feed(+v);case 'dog':return selectOutside(+v,'home');
case 'yardRoster':return jump('yardRoster');
case 'yardpick':return selectOutside(+v,'yardRoster');
case 'profile':last=current==='kennel'?'kennel':'home';return jump('profile');
case 'pick':sel=+v;scrollTop=$('.kenGrid').scrollTop;return render();
case 'swap':{if(state.yard.includes(sel)){if(state.yard.length===1)return note('Giữ ít nhất một bạn cún ngoài sân.');state.yard=state.yard.filter(i=>i!==sel)}else{if(state.yard.length>=yardLimit())return note('Sân đang đủ '+yardLimit()+' cún. Chọn một bạn vào chuồng trước.');state.yard.push(sel)}save();render();return note('Đã đổi nơi ở. Đội ra trận không đổi.')}
case 'claim':if(!state.award||state.firstBattleClaimed)return;if(!CampaignUI.claimFirst())return;jump('home');return note('Đã nhận 3 phần cơm.');
case 'collectAway':if(!state.away||state.away.claimed)return;state.away.claimed=true;state.rice+=state.away.rice;save();render();return note('Đã nhận thưởng lãnh thổ.');
case 'hideAway':pending='hideAway';return render();case 'showAway':pending='';return render();case 'example':try{localStorage.removeItem(sandboxKey(v))}catch{}return location.assign('?scene='+encodeURIComponent(v));case 'goOriginal':return location.assign(location.pathname);
case 'retry':scenario='standard';return jump('battle');case 'reload':return location.reload();case 'guest':state=fresh();return jump('welcome');
case 'map':if(!state.fed)return note('Cho cún ăn phần cơm đầu rồi mới ra khỏi sân.');return jump('map');
case 'home':if(!state.adopted)return jump('welcome');if(state.award&&current!=='result')return jump('result');if(!state.yard.includes(sel))sel=state.yard[0];return jump('home');
case 'battle':if(!state.fed)return;return jump('battle');default:if(['kennel','bag','stage','settings','quests','welcome'].includes(a))return jump(a)
}});
document.addEventListener('keydown',e=>{
  if(current!=='yardRun'||e.altKey||e.metaKey||e.ctrlKey||e.repeat)return;
  if(e.key==='Escape'){e.preventDefault();return jump('home')}
  const dir=['ArrowDown','ArrowLeft','ArrowRight','ArrowUp'].indexOf(e.key);
  if(dir!==-1){e.preventDefault();window.ODYardRoam.steer(dir)}
});
app.addEventListener('submit',e=>{if(e.target.id==='adoption-form'){e.preventDefault();adopt()}});
app.addEventListener('change',e=>{if(e.target.id==='filter'){filter=e.target.value;scrollTop=0;render();$('#filter').focus()}});
app.addEventListener('input',e=>{if(e.target.id==='search'){let caret=e.target.selectionStart;search=e.target.value;scrollTop=0;render();let s=$('#search');s.focus();try{s.setSelectionRange(caret,caret)}catch{}}});
if(state.fed||state.firstBattleClaimed)CampaignUI.resume();
document.addEventListener?.('visibilitychange',()=>{if(!document.hidden&&state.fed){
  CampaignUI.resume(false);if(['home','bag','campaignLedger'].includes(current))render();
}});
render();

// No new-art assumption: legacy-only bundles do not request an absent file.
// A mixed/partially extracted package falls back to the previously visible valid atlas.
(()=>{const rel=window.OverDogsArtSet?.miloIdle;if(!rel)return;const u=new URL(rel,document.baseURI),im=new Image();im.onload=()=>{if(im.naturalWidth!==512||im.naturalHeight!==1024)return;app.style.setProperty('--od-milo-idle','url('+JSON.stringify(u.href)+')');app.dataset.miloAtlas='idle-v002'};im.src=u.href})();
