'use strict';
/* OverDogs playtest. Mock game rules; presentation uses v002 dog art and v001 UI kit. */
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
function ico(k){if(k!=='sun'&&k!=='back'&&k!=='arrow'&&OD_UI[k])return '<i class="glyph sprite-icon" data-icon="'+k+'" aria-hidden="true"></i>';return '<svg aria-hidden="true" class="glyph" viewBox="0 0 24 24" stroke="currentColor" fill="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">'+OD_UI[k]+'</svg>'}
function seal(k='rice'){return '<i class="medallion" aria-hidden="true"><svg viewBox="0 0 60 60"><path d="m30 2 7 4 8 1 3 7 7 5v10l3 6-5 7-2 8-8 2-7 6-8-3-8 1-5-7-8-3 1-10-4-7 4-8 1-8 8-3 6-5z" fill="#b57b3f" stroke="#3c523a" stroke-width="2"/><circle cx="30" cy="29" r="21" fill="#f6d388" stroke="#fff0ad" stroke-width="2"/><circle cx="30" cy="29" r="17.5" fill="none" stroke="#7b8050" stroke-dasharray="2 3"/><svg x="17" y="16" width="26" height="26" viewBox="0 0 24 24" fill="#587b49" stroke="#435a3c" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">'+OD_UI[k]+'</svg></svg></i>'}
function btn(id,label,cl='action',icon='',extra=''){return '<button type="button" data-a="'+id+'" class="'+cl+'" '+extra+'>'+(icon&&icon!=='arrow'?ico(icon):'')+label+'</button>'}

const M=window.OverDogsMVP, sound=window.OverDogsSound;
let state,io,current="intro",selected="vang",introStep=0,returnHelp="",profileBack="home",stageId="",battle=null,battleResult=null,formation=null,resultStage="",noteTimer=null,awayHidden=false,settingsBack="";
const R=()=>M?.ROSTER||[], G=()=>M?.GEAR||[], S=()=>window.ODMVPBattle?.stages||[], by=(list,id)=>list.find(x=>x.id===id);
const dog=id=>by(R(),id), item=id=>by(G(),id), stageBy=id=>by(S(),id), dogState=id=>state.dogs?.[id]||{}, name=id=>id==="vang"?state.name:dog(id)?.name||id;
const wallet=()=>state.wallet, own=id=>state.owned.includes(id), complete=id=>Array.isArray(state.cleared)?state.cleared.includes(id):!!state.cleared?.[id];
const prologueDone=()=>state.prologue==="claimed";
const partyReady=()=>R().filter(x=>x.unlock==="prologue").every(x=>own(x.id));
const nextRecruit=()=>R().find(x=>x.unlock==="prologue"&&!own(x.id));
const canGear=()=>complete("ngo-tre")||Object.keys(state.gear).length>0;
const activeDock=()=>state.adopted&&prologueDone()&&partyReady();
const pendingStageId=()=>state.pendingStage?.stageId||state.pendingStage?.id||"";
const goalLabel=s=>s.goal==="hold"?"Giữ 2/3 cọc trong 20 giây cộng dồn":"Hạ đội đối thủ";
const riceN=n=>Number.isFinite(+n)?+n:0;
const countText=(n,s)=>Math.max(0,n)+" "+s;
const statText=q=>[["HP",q?.health],["Công",q?.power],["Tốc",q?.speed]].filter(([,n])=>Number.isFinite(n)&&n!==0).map(([l,n])=>l+" "+(n>0?"+":"")+n).join(" · ");
const full=id=>dogState(id).hunger??dogState(id).fullness??dogState(id).food??0;
const lvl=id=>dogState(id).level??dogState(id).training??0;
const statusMsg=(reason,backup)=>({
 not_adopted:"Đón Vàng về trước.",already_full:"Cún đã no.",training_cap:"Đã đạt cấp huấn luyện tối đa.",hungry:"Cún cần độ no từ 35 trở lên.",must_feed:"Cho Vàng ăn trước khi rời sân.",not_fed:"Cho Vàng ăn trước khi rời sân.",need_prologue:"Thắng và nhận thưởng trận hướng dẫn trước.",prologue_locked:"Thắng và nhận thưởng trận hướng dẫn trước.",
 insufficient_rice:"Không đủ cơm.",not_enough_rice:"Không đủ cơm; có thể gom cứu trợ nếu túi cạn.",insufficient_coins:"Không đủ xu.",not_enough_coins:"Không đủ xu.",already_owned:"Bạn đã đón cún này rồi.",locked:"Chưa mở điều kiện.",stage_locked:"Vượt và nhận thưởng trận trước để mở.",campaign_locked:"Thắng Ngõ tre rồi mới đón được cún này.",need_five:"Phải chọn đủ 5 cún sở hữu.",team_full:"Đội tối đa 5 cún.",not_owned:"Bạn chưa có cún này.",
 active_run:"Trận đang diễn ra.",battle_active:"Trận đang diễn ra.",pending:"Nhận thưởng đang chờ trước.",reward_pending:"Nhận thưởng đang chờ trước.",already_claimed:"Phần thưởng đã nhận.",fully_fed:"Cún đã no."
})[String(reason||"").replaceAll("-","_")]|| (typeof reason==="string"&&reason.includes(" ") ? reason : backup);
function note(s){let e=$('#live');if(!e)return;e.textContent=s||"";clearTimeout(noteTimer);noteTimer=setTimeout(()=>e.textContent="",3300)}
function save(){if(io!=="normal")return; if(!M.save(state)){io="temporary";note("Trình duyệt không cho lưu, lượt này chỉ chơi tạm.")}}
function act(type,args={},failure="Chưa thực hiện được.") {
  const r=M.dispatch(state,{type,...args});
  if(!r.ok){if(failure)note(statusMsg(r.reason,failure));return null}
  state=r.state;save();return r.event||{};
}
function jump(to){
  if(current==="battle"&&to!=="battle"){battle?.destroy?.();battle=null;}
  current=to;render();
 if(to!=="battle"){const label=app.querySelector?.(".slab h1,.slab h2,.bookhead h1");if(label){label.tabIndex=-1;label.focus({preventScroll:true});}}
}
function iconArt(id){if(id==="vang")return "vang"; const r=dog(id);return r?.art||"co-vang";}
function sprite(id,animated=false){
 const art=iconArt(id), a=animated&&window.OverDogsArtSet?.dogFrames?.[art]>1;
 return '<i aria-hidden="true" class="pup od-sprite'+(a?' idle':'')+'" style="--face:url(assets/dogs/'+art+'-down'+(a?'-idle':'')+'.webp)"></i>';
}
function header(){
 const rice=state.adopted?(activeDock()?btn("bag",String(wallet().rice),"pill","rice",'aria-label="Túi, '+wallet().rice+' phần cơm"'):'<span class="pill readonly-rice">'+ico("rice")+'<span class="sr">Số phần cơm: </span>'+wallet().rice+'</span>'):"";
 return '<header class="top"><div class="brand">'+ico("paw")+'<div class="name"><b>OverDogs</b><small>FROM STRAYS TO STARS</small></div></div><div class="top-right">'+rice+(sound?.buttonHTML()||"")+btn("settings","","round","settings",'aria-label="Cài đặt"')+'</div></header>';
}
function nav(){return '<nav class="dock" aria-label="Điều hướng">'+[["home","Nhà","home"],["yardbook","Đàn chó","kennel"],["bag","Túi","bag"],["map","Bản đồ","map"]].map(([k,l,i])=>btn(k,l,"",i,k===current?'aria-current="page"':"")).join("")+'</nav>'}
function layout(bg,mid="",bottom="",dock=activeDock()){
 app.dataset.back=bg;app.dataset.scene=current;app.dataset.flow=prologueDone()?(partyReady()?"campaign":"gather"):"opening";
 app.innerHTML='<div class="shell">'+header()+'<section class="view">'+mid+'</section>'+(bottom||"<div></div>")+(dock?nav():"<div></div>")+'</div>';
 sound?.paint();
}
function slab(over,title,desc,buttons="",stamp=""){
 return '<section class="slab"><div class="row">'+(stamp?seal(stamp):"")+'<div class="stamptxt"><span class="eyebrow">'+over+'</span><h2>'+title+'</h2></div></div>'+(desc?'<p>'+desc+'</p>':"")+buttons+'</section>';
}
function book(over,title,inner,back="home"){
 layout("book",'<section class="book mvp-book"><div class="bookhead"><div><div class="over">'+over+'</div><h1>'+title+'</h1></div>'+btn(back,"","","back",'aria-label="Quay lại"')+'</div><div class="scroll">'+inner+'</div></section>');
}
function card(title,desc="",buttons="",extra=""){
 return '<section class="mvp-card '+extra+'"><h2>'+title+'</h2>'+(desc?'<p>'+desc+'</p>':"")+buttons+'</section>';
}
const tutorial=[
 ["paw","Đón một người bạn","Chọn tên và đưa Vàng về sân. Lần đầu bạn chỉ có một cún."],
 ["rice","Cho cún ăn","Trong túi có sẵn một phần cơm. Bấm vào bát hoặc nút Cho ăn để Vàng no hơn và mở bản đồ."],
 ["flag","Cùng giành sân phơi","Xếp Vàng và bốn cún hàng xóm. Chọn cún rồi chạm ô để đổi chỗ. Bấm Bắt đầu để đàn tự đấu."]
];
function intro(){
 const [i,title,detail]=tutorial[introStep], last=introStep===tutorial.length-1;
 layout("gate",'<div class="intro-stage"><div class="label">Chương 01 · Xóm nhỏ</div><div class="coverHero">'+sprite("vang",true)+'</div></div>',
 '<section class="slab guide" aria-labelledby="guide-title"><div class="row btw"><span class="eyebrow">Cách chơi · '+(introStep+1)+'/3</span><div class="knot" aria-hidden="true">'+tutorial.map((_,j)=>'<i '+(j===introStep?'class="on"':'')+'></i>').join("")+'</div></div><div class="row"><span class="guide-icon">'+ico(i)+'</span><div><h1 id="guide-title">'+title+'</h1><p>'+detail+'</p></div></div><div class="actionrow">'+btn("helpNext",last?(returnHelp?"Xong":"Vào xóm"):"Tiếp")+btn(introStep?"helpBack":"helpDone",introStep?"Quay lại":"Bỏ qua","sub")+'</div></section>',false);
}
function welcome(){
 layout("gate",'<div class="label">Chương 01 · Xóm nhỏ</div><div class="coverHero">'+sprite("vang",true)+'</div>',
 '<section class="slab"><div class="introline">Tập đầu · Bên cổng tre</div><h1>Một người bạn nhỏ</h1><p>Cuối buổi chiều, một chú chó cỏ đứng đợi bên cổng tre. Bạn gọi cún là gì?</p><label class="sr" for="nickname">Tên cún</label><input id="nickname" value="Vàng" maxlength="14" autocomplete="off">'+btn("adopt","Đón cún về sân","action","gate")+'</section>',false);
}
const positions=[[24,55],[64,35],[76,55],[29,76],[57,81],[38,41]];
function yard(){
 const owned=state.owned.filter(id=>id==="vang"||dog(id)), pets=owned.map((id,j)=>{
  const [x,y]=owned.length===1?[50,62]:(positions[j]||[40,60]);
  return '<button type="button" class="pet" data-a="dog:'+id+'" aria-pressed="'+(selected===id)+'" aria-label="Chọn '+esc(name(id))+'" style="left:'+x+'%;top:'+y+'%;z-index:'+y+'">'+sprite(id,true)+(selected===id?'<span class="tag">'+esc(name(id))+'</span>':"")+'</button>';
 }).join("");
 return '<div class="label">'+ico("sun").replace('class="glyph"','width="12" height="12"')+' Xóm nhỏ · Sân nhà</div><div class="zone" aria-label="Cún ngoài sân">'+pets+(!state.fed?btn("feed:vang","","foodBowl","",'aria-label="Cho '+esc(name("vang"))+' ăn từ bát cơm"'):"")+'</div>';
}
function awayData(){return M.awayPreview(state)}
function awayQty(x){return riceN(x?.pending??x?.pendingRice??x?.claimable??x?.rice??state.away?.pending)}
function home(){
 const aw=awayData(), stash=awayQty(aw), vang=esc(name("vang"));
 if(!state.fed)return layout("yard",yard(),slab("01 / 03 · Chăm sóc","Bát cơm đầu tiên",vang+" đánh hơi bên chiếc bát. Trong túi có một phần cơm.",btn("feed:vang","Cho "+vang+" ăn","action","rice"),"rice"));
 if(state.prologue==="pending")return layout("yard",yard(),slab("03 / 03 · Thưởng trận đầu","Ba phần cơm đang chờ","Cất phần thưởng vào túi trước khi đưa các bạn về sân.",btn("claimPrologue","Nhận 3 phần cơm","action","rice"),"rice"));
 if(pendingStageId())return layout("yard",yard(),slab("Thưởng chờ nhận","Đàn mình có quà","Thưởng chỉ vào túi sau khi bạn nhấn nhận.",btn("result","Xem kết quả","action","rice"),"rice"));
 if(!prologueDone())return layout("yard",yard(),slab("02 / 03 · Ra khỏi cổng","Một trận ở sân phơi","Bốn cún hàng xóm sẽ giúp "+vang+" trong trận đầu.",btn("map","Xem bản đồ xóm","action","map"),"flag"));
 if(!partyReady())return layout("yard",yard(),slab("Bạn bè trong xóm · "+state.owned.length+"/5 cún","Tìm thêm bạn cho "+vang,"Đón bốn bạn đã giúp mình ở sân phơi. Các bạn sẽ tự vào đội còn chỗ.",btn("recruit","Đón bạn tiếp theo","action","paw"),"leaf"));
 if(stash&&!awayHidden)return layout("yard",yard(),slab("Quay lại xóm","Cơm từ đất đang chờ",stash+" phần có thể nhận. Đàn vẫn ở sân như cũ.","<div class=actionrow>"+btn("away","Xem thu chi","action","clock")+btn("hideAway","Để sau","sub")+"</div>","rice"));
 if(state.team.length!==5)return layout("yard",yard(),slab("Sổ sân · "+state.team.length+"/5 trong đội","Xếp đàn trước khi đi","Chọn đủ năm cún để ra trận.",btn("team","Chọn đội","action","flag"),"leaf"));
 if(!complete("ngo-tre"))return layout("yard",yard(),slab("Đội ra trận · 5 cún","Cùng đi qua Ngõ tre","Trận chiến dịch đầu tiên chờ ở bản đồ xóm.",btn("map","Mở bản đồ","action","map"),"flag"));
 layout("yard",yard(),slab("Sổ sân · "+state.owned.length+"/6 cún","Đàn mình sẵn sàng","Chạm một cún để chăm sóc hoặc đổi trang bị.","<div class=actionrow>"+btn("map","Mở bản đồ","action","map")+(state.land?btn("away","Thu chi","sub","clock"):"")+"</div>","leaf"));
}
function yardbook(){
 const list=state.owned.map(id=>{
   const st=M.stats(state,id), active=state.team.includes(id);
   return '<article class="mvp-dog"><div class="mvp-icon">'+sprite(id)+'</div><div><h2>'+esc(name(id))+'</h2><p>'+esc(dog(id)?.breed||"Chó cỏ Việt")+' · No '+full(id)+'/100</p><small>'+(active?"◆ Trong đội":"◇ Dự bị")+' · HP '+st.health+' · Công '+st.power+'</small></div>'+btn("dog:"+id,"Hồ sơ","sub")+'</article>';
 }).join("");
 book("Sổ đàn · Đội "+state.team.length+"/5","Đàn chó",'<div class="actionrow">'+btn("team","Đổi đội","action","flag")+(complete("ngo-tre")&&!own("dau")?btn("recruit","Tuyển cún","sub","paw"):"")+'</div>'+list);
}
function squad(){
 const list=state.owned.map(id=>{
  const slot=state.team.indexOf(id), s=M.stats(state,id);
  return '<article class="mvp-dog"><div class="mvp-icon">'+sprite(id)+'</div><div><h2>'+esc(name(id))+'</h2><p>HP '+s.health+' · Công '+s.power+' · Tốc '+s.speed+'</p><small>'+(slot>=0?"Vị trí "+(slot+1):"Chưa vào đội")+'</small></div>'+btn("toggle:"+id,slot<0?"Thêm":"Bỏ","sub","",'aria-pressed="'+(slot>=0)+'"')+'</article>';
 }).join("");
 book("Trận chiến dịch · "+state.team.length+"/5","Chọn 5 cún",card("Đội ra trận",state.team.length===5?state.team.map(id=>esc(name(id))).join(" · "):"Đang chọn "+state.team.length+"/5. Bỏ một cún để thay dự bị.")+list+'<div class="actionrow">'+btn("map","Về bản đồ","action","map")+btn("recruit","Tuyển thêm","sub","paw")+'</div>',"yardbook");
}
function recruit(){
 if(state.prologue!=="claimed") return book("Sổ xóm nhỏ","Tuyển cún",card("Sau trận hướng dẫn","Thắng và nhận ba phần cơm trước để làm quen các cún hàng xóm.",btn("map","Về bản đồ","action","map")),"yardbook");
 const next=nextRecruit();
 if(!partyReady())return layout("yard",yard(),
  slab("Bạn bè trong xóm · "+state.owned.length+"/5 cún","Đón "+esc(next.name)+" về sân",
   esc(next.breed)+" · "+esc(next.trait)+". Không tốn cơm hay xu. Các bạn đã đón ở ngay ngoài sân.",
   '<div class="actionrow">'+btn("recruitDog:"+next.id,"Đón "+esc(next.name),"action","paw")+btn("home","Về sân","sub","home")+'</div>',"leaf"));
 if(!complete("ngo-tre"))return layout("yard",yard(),slab("Bạn bè trong xóm · 5/5 cún","Đội mình đủ rồi","Đội 5 cún có thể đi Ngõ tre. Bạn đồng hành thứ sáu sẽ xuất hiện sau trận này.",btn(state.team.length===5?"map":"team",state.team.length===5?"Mở bản đồ":"Chọn đội","action","map"),"flag"));
 const content=R().filter(r=>r.id!=="vang").map(r=>{
  const allowed=M.recruitStatus(state,r.id), has=own(r.id);
  const explanation=has?"Đã đón về sân":allowed.ok?(r.cost?.coins??r.price??0)>0?"Chi phí: "+(r.cost?.coins??r.price)+" xu":"Đón miễn phí":" "+statusMsg(allowed.reason,"Mở sau khi thắng trận đầu và có đủ tài nguyên.");
  return '<article class="mvp-dog"><div class="mvp-icon">'+sprite(r.id)+'</div><div><h2>'+esc(r.name)+'</h2><p>'+esc(r.breed)+' · '+esc(r.trait||"Đồng đội")+'</p><small>'+esc(explanation)+'</small></div>'+btn("recruitDog:"+r.id,has?"Đã đón":"Đón về","sub","",has||!allowed.ok?"disabled":"")+'</article>';
 }).join("");
 book("Xóm nhỏ · "+state.owned.length+"/6 cún","Tuyển thêm",'<p>Đội đi trận cần 5 cún. Cún thứ sáu có thể thay một vị trí.</p>'+content+btn("team","Chọn đội","action","flag"),"yardbook");
}
function profile(){
 if(!own(selected))selected=state.owned[0];
 const id=selected, r=dog(id), st=M.stats(state,id), no=full(id);
 if(!prologueDone())return book("Bạn đồng hành đầu tiên · Chó cỏ Việt",esc(name(id)),
  '<div class="mvp-portrait">'+sprite(id,true)+'</div>'+
  card("Độ no",no+"/100",'<div class=meter><i style="width:'+Math.min(100,no)+'%"></i></div>')+
  btn(state.fed?"map":"feed:"+id,state.fed?"Xem bản đồ xóm":"Cho "+esc(name(id))+" ăn","action",state.fed?"map":"rice"),"home");
 const worn=G().filter(g=>state.gear[g.id]===id);
 book("Thẻ chăm sóc · "+esc(r?.breed||"Chó cỏ Việt"),esc(name(id)),
  '<div class="mvp-portrait">'+sprite(id,true)+'</div>'+
  card("Chăm sóc",esc(r?.trait||"Kiên trì")+' · Cấp huấn luyện '+lvl(id)+' · Độ no '+no+'/100','<div class=meter><i style="width:'+Math.min(100,no)+'%"></i></div><div class=actionrow>'+btn("feed:"+id,"Cho ăn · 1 cơm","action","rice")+btn("train:"+id,"Tập · 2 xu","sub","paw")+"</div>")+
  card("Chỉ số trong trận","HP "+st.health+" · Công "+st.power+" · Tốc "+st.speed+" · Tầm "+st.range)+
  (canGear()?card("Đang mặc",worn.length?worn.map(g=>esc(g.name)).join(" · "):"Chưa mặc trang bị.",btn("gear","Thay trang bị","sub","bag")):"")+
  '<p class="caption">Huấn luyện cần độ no từ 35, dùng 2 xu và giảm 15 độ no. Cún không chết vì đói.</p>',profileBack);
}
function gear(){
 if(!own(selected))selected=state.owned[0];const id=selected;
 const all=G().map(g=>{
   const exists=Object.hasOwn(state.gear,g.id), owner=state.gear[g.id], equipped=owner===id, st=statText(g.bonus||g);
   let what=exists?(equipped?"Tháo":owner?"Chuyển mặc":"Mặc"):g.price!=null?"Mua · "+riceN(g.price)+" xu":"Chưa mở";
   let action=exists?(equipped?"unequip:":"equip:")+g.id:"buy:"+g.id;
   return '<article class="mvp-dog mvp-item"><div class="mvp-gear-icon" aria-hidden="true">'+ico(g.slot==="collar"?"coin":g.slot==="armor"?"flag":"bag")+'</div><div><h2>'+esc(g.name)+'</h2><p>'+esc(st||"Trang bị mẫu")+'</p><small>'+(owner?"Đang mặc: "+esc(name(owner)):exists?"Trong túi":"Mẫu phát triển")+'</small></div>'+btn(action,what,"sub","",!exists&&g.price==null?"disabled":"")+'</article>';
 }).join("");
 const st=M.stats(state,id);
 book("10 trang bị mẫu · "+wallet().coins+" xu","Trang bị",'<p>Đang chỉnh cho <strong>'+esc(name(id))+'</strong> · HP '+st.health+' · Công '+st.power+' · Tốc '+st.speed+'. Đồ đổi chỉ số thật; hình đeo mới là mẫu.</p>'+all,"profile");
}
function bag(){
 const aw=awayQty(awayData());
 return book("Tài nguyên & vật phẩm","Túi",'<div class="statrow">'+ico("rice")+' Cơm <strong>× '+wallet().rice+'</strong></div><div class="statrow">'+ico("coin")+' Xu <strong>× '+wallet().coins+'</strong></div>'+
   '<p>Vật phẩm sở hữu: '+Object.keys(state.gear).length+'/10. Phần thưởng chưa nhận không cộng vào túi.</p>'+
   (aw?card("Thu hoạch đất",aw+" phần đang chờ.",btn("away","Xem thu chi","sub","clock")):"")+
   '<div class=actionrow>'+(canGear()?btn("gear","Xem trang bị","action","bag"):"")+(wallet().rice===0?btn("gather","Gom cơm khi cạn",canGear()?"sub":"action","rice"):"")+'</div>');
}
function map(){
 if(state.prologue!=="claimed"){
  return layout("map",'<div class="label">Chương 01 · Bản đồ xóm</div>'+btn("prologueStage","Sân phơi","mapPoint","flag"),
   slab("Lãnh thổ 01 · Tập sự","Sân phơi xóm nhỏ","Trận hướng dẫn miễn phí. Mượn bốn cún hàng xóm; thắng nhận ba phần cơm.",
    '<div class="actionrow">'+btn(state.prologue==="pending"?"result":"prologueStage",state.prologue==="pending"?"Nhận thưởng":"Xem điểm đến","action","flag")+btn("home","Về sân","sub","home")+'</div>'),false);
 }
 if(partyReady()&&!complete("ngo-tre")&&state.team.length===5&&!pendingStageId()){
  return layout("map",'<div class="label">Chương 01 · Bản đồ xóm</div>'+btn("stage:ngo-tre","Ngõ tre","mapPoint","flag"),
   slab("Chiến dịch · Điểm đến đầu tiên","Ngõ tre","Đàn mình đã đủ năm cún. Thắng và nhận thưởng để mở trang bị, đất và điểm đến tiếp theo.",
    '<div class="actionrow">'+btn("stage:ngo-tre","Xem điểm đến","action","flag")+btn("home","Về sân","sub","home")+'</div>'),true);
 }
 const stages=S(), regions=[...new Set(stages.map(s=>s.region))];
 const blocks=regions.map(region=>'<section class=mvp-region><h2>'+esc(region)+'</h2>'+stages.filter(s=>s.region===region).map(s=>{
  const access=M.stageStatus(state,s), won=complete(s.id), allowed=access.ok;
  return '<div class=mvp-stage><div><strong>'+esc(s.name)+'</strong><p>'+(s.boss?"Boss · ":"")+esc(won?"Đã thắng":allowed?goalLabel(s):statusMsg(access.reason,"Chưa mở điều kiện"))+'</p></div>'+btn("stage:"+s.id,"Chi tiết","sub")+'</div>';
 }).join("")+'</section>').join("");
 return book("Chiến dịch · "+stages.filter(x=>complete(x.id)).length+"/"+stages.length,"Bản đồ xóm",
  (state.team.length!==5?card("Cần chọn đủ 5 cún","Đón các bạn hàng xóm và chọn đội trước khi xuất phát.",'<div class=actionrow>'+btn("recruit","Tuyển cún","action","paw")+btn("team","Chọn đội","sub","flag")+'</div>'):"")+
  (pendingStageId()?btn("result","Nhận thưởng đang chờ","action","rice"):"")+
  (blocks||'<p>Chưa tải được chiến dịch. Hãy tải lại trang.</p>'));
}
function detail(){
 const stage=stageBy(stageId);
 if(!stage)return jump("map");
 const status=M.stageStatus(state,stage), fullTeam=state.team.length===5, completed=complete(stage.id);
 let text=esc(stage.description||stage.goal||"Đấu tự động");
 return book(stage.boss?"Boss xóm nhỏ":esc(stage.region),esc(stage.name),
   card("Mục tiêu",esc(goalLabel(stage)))+
   card("Khi xuất trận","Mất 1 phần cơm lúc nhấn Bắt đầu. Hòa được hoàn phần vào trận. Thua không mất thêm ngoài phần cơm đã trả; cún vẫn ở sân.",'<p>'+text+'</p>')+
   card("Thưởng lần đầu",riceN(stage.winFood)+" phần cơm · "+riceN(stage.winCoins)+" xu"+(stage.gearId?" · "+esc(item(stage.gearId)?.name||"Trang bị"):"")+(completed?" · Đã thắng":""))+
   (!status.ok?'<p>'+esc(statusMsg(status.reason,"Chưa mở điều kiện."))+'</p>':"")+
   (!fullTeam?btn("team","Chọn đủ 5 cún","action","flag"):btn("battle","Xếp đội hình","action","paw",status.ok?"":"disabled")),"map");
}
function prologueDetail(){
 return layout("map",'<div class="resultSpace">'+seal("flag")+'</div>',
  slab("Điểm đến · Trận hướng dẫn","Sân phơi",
   "Xếp Vàng và bốn cún hàng xóm. Hạ đội đối thủ để nhận ba phần cơm. Thua không mất cơm.",
   '<div class="actionrow">'+btn("prologueBattle","Xếp đội","action","paw")+btn("map","Quay lại","sub","back")+'</div>'),false);
}
function awayPage(){
 act("touch",{},null);
 const ap=awayData(), held=awayQty(ap), next=Math.ceil((ap.nextInMs||0)/60000);
 if(!state.land)return book("Sân nhà · Thu chi","Lãnh thổ",card("Chưa có nguồn thu","Nhận thưởng sau khi thắng Ngõ tre để mở khoảnh đất đầu tiên. Sân nhà luôn an toàn.",btn("map","Về bản đồ","action","flag")));
 book("Đã mở · "+esc(stageBy(state.land.stageId)?.name||"Ngõ tre"),"Thu hoạch đất",
  card("Cơm đồng mang về","Tích 1 phần mỗi 5 phút. Còn khoảng "+next+" phút đến phần tiếp theo; tối đa 6 giờ được tính mỗi lần trở lại.")+
  '<div class=statrow>'+ico("rice")+' Chờ nhận <strong>'+held+'</strong></div>'+
  '<div class=statrow>'+ico("clock")+' Đàn đã ăn <strong>'+riceN(ap.spent)+'</strong></div>'+
  '<div class=statrow> Chưa đủ cơm <strong>'+riceN(ap.unpaid)+'</strong></div>'+
  '<div class=statrow> Đã hạch toán <strong>'+Math.floor(riceN(ap.elapsedMs)/60000)+' phút</strong></div>'+
  (ap.clampedMs?'<p>Đã áp trần; bỏ qua '+Math.floor(ap.clampedMs/60000)+' phút ngoài giới hạn.</p>':"")+
  (ap.clockRollback?'<p>Giờ máy đã lùi. Không nhận phần trùng.</p>':"")+
  '<p>Cún trong đội và cún canh đất dùng cơm mỗi 30 phút. Cún không chết khi kho hết.</p>'+
  btn("claimAway","Nhận "+held+" phần cơm","action","rice",held?"":"disabled"));
}
let publicFormation=null;
const FORMS="od.mvp.local.formation.v1";
function readFormation(k){
 if(io!=="normal")return null;
 try{const x=JSON.parse(localStorage.getItem(FORMS)||"{}")[k];return Array.isArray(x)&&x.length===5&&new Set(x).size===5&&x.every(n=>Number.isInteger(n)&&n>=15&&n<=29)?x:null}catch{return null;}
}
function writeFormation(k,a){
 if(io!=="normal")return;
 try{const x=JSON.parse(localStorage.getItem(FORMS)||"{}")||{}; x[k]=a;localStorage.setItem(FORMS,JSON.stringify(x))}catch{}
}
function combat(){
 const stage=stageBy(stageId), isPrologue=!stageId;
 if(isPrologue&&(state.prologue==="pending"||state.prologue==="claimed"))return jump("result");
 app.dataset.back="battle";app.dataset.scene="battle";
 app.innerHTML='<section id="combat-slot" aria-label="Xếp đội và trận đấu"></section>';
 if(isPrologue){
   resultStage="";
   battle=window.OverDogsBattle.mount($("#combat-slot"),{
    playerName:state.name,battleKey:"mvp-prologue",formation:publicFormation||readFormation("prologue"),
    onFormationChange:f=>{publicFormation=f;writeFormation("prologue",f)},
    onBack:()=>jump("prologueStage"),
    onResult:r=>{battleResult=r;act("settlePrologue",{outcome:r.outcome},null);if(r.outcome==="won")sound?.cue("win");jump("result");}
   });return;
 }
 if(!stage||!window.ODMVPBattle){note("Chưa tải được chiến dịch.");return jump("map")}
 const ready=M.stageStatus(state,stage);
 if(!ready.ok){note(statusMsg(ready.reason,"Chưa mở trận."));return jump("stage")}
 const squadOf=()=>state.team.map(id=>({id,name:name(id),breed:dog(id).breed,art:dog(id).art,...M.stats(state,id)}));
 const key=stage.id+"-"+state.team.join("-");
 let token=null,result=null;
 resultStage=stage.id;
 battle=window.ODMVPBattle.mount($("#combat-slot"),{
  stageId:stage.id,squad:squadOf(),formation:readFormation(key),
  onFormationChange:f=>writeFormation(key,f),
  onStart:()=>{const e=act("beginStage",{stage},"Không thể vào trận. Kiểm tra cơm và đội hình.");if(!e)return false;token=e.token;},
  onRetreat:()=>{if(token!=null)act("settleStage",{stage,token,outcome:"retreat"},null);token=null;},
  onBack:()=>jump("stage"),
  onResult:r=>{
    if(token==null)return;
    result=act("settleStage",{stage,token,outcome:r.outcome},"Kết quả bị bỏ qua. Hãy xếp lại đội.");token=null;
    if(!result)return jump("stage");
    battleResult={...r,settlement:result}; if(r.outcome==="won")sound?.cue("win");jump("result");
  }
 });
}
function outcomeCopy(value){return value==="won"?"Chiến thắng":value==="draw"?"Hòa":"Chưa thắng"}
function result(){
 const p=state.pendingStage;
 if(p){
  const s=stageBy(p.id), trophy=item(p.gearId);
  return book("Chiến thắng · "+esc(s?.region||"Xóm nhỏ"),esc(s?.name||"Phần thưởng"),card("Đàn về có quà",p.rice+" phần cơm · "+p.coins+" xu"+(trophy?" · "+esc(trophy.name):"")+". Thưởng chỉ cộng một lần.",btn("claimStage","Nhận thưởng","action","rice"))+btn("home","Về sân","sub","home"),"map");
 }
 if(state.prologue==="pending")return layout("yard",'<div class="resultSpace">'+seal("flag")+'</div>',
  slab("03 / 03 · Chiến thắng","Sân phơi là của đàn!","Ba phần cơm đang chờ. Cất phần thưởng rồi đón các bạn hàng xóm về sân.",
   '<div class="actionrow">'+btn("claimPrologue","Nhận 3 phần cơm","action","rice")+btn("home","Về sân","sub","home")+'</div>'),false);
 const s=stageBy(resultStage), r=battleResult;
 if(!r)return jump("home");
 if(!s&&!prologueDone())return layout("yard",'<div class="resultSpace">'+seal("leaf")+'</div>',
  slab("Kết quả · Trận hướng dẫn",r.outcome==="draw"?"Hai đội hòa nhau":"Mình thử lại nhé",
   "Không trừ cơm. Thử đổi chỗ cún đứng đầu khi xếp lại đội.",
   '<div class="actionrow">'+btn("prologueStage","Xếp đội lại","action","paw")+btn("home","Về sân","sub","home")+'</div>'),false);
 const settle=r.settlement;
 const costCopy=!s?"Bài hướng dẫn miễn phí.":r.outcome==="draw"?(settle?.refund?"Đã hoàn "+settle.refund+" phần cơm vì hòa.":"Trận hòa, không nhận thưởng."):"Chi phí vào trận đã trừ lúc bắt đầu."+((settle?.fatigue||0)>0?" Đội vừa đấu giảm "+settle.fatigue+" độ no sau trận thua.":"");
 const retry=state.prologue==="claimed"||s?"retry":"prologueStage";
 return book(s?"Chiến dịch · "+esc(s.region):"Trận hướng dẫn",outcomeCopy(r.outcome),
   card(s?esc(s.name):"Sân phơi",
    esc((r.outcome==="won"?"Phần thưởng lần đầu đã nhận. ":"Đổi vị trí hoặc chỉnh trang bị trước khi thử lại. ")+costCopy)+
    (r.detail?.objective?.summary?" "+esc(r.detail.objective.summary):""),
    '<div class=actionrow>'+btn(retry,"Xếp lại đội","action","paw")+btn("home","Về sân","sub","home")+'</div>'),"map");
}
function settings(){
 book("Bản MVP · Không có tài khoản","Cài đặt",card("Bộ nhớ riêng","Tiến độ dùng riêng trong bản này và lưu trên trình duyệt. Không đổi bản khách, không có bình chọn.")+
  (prologueDone()?card("Luật thử","Thông số, sản lượng và nhịp trận còn tạm. Mục tiêu 15–25 phút chưa đo trọn. Trang bị đổi chỉ số; chưa có đồ đeo lớp riêng, ảnh vùng và boss còn dùng mẫu."):"")+
  btn("help","Xem lại cách chơi","action","journal")+'<a class="sub yard-exit" href="./">Về sân 6 cún</a>',"settingsBack");
}
function errorPage(){
 layout("gate","",slab("Không ghi đè bản lưu","Chưa đọc được sổ sân","Bạn có thể thử đọc lại hoặc chơi tạm. Bản lưu cũ không đổi.",
 '<div class=actionrow>'+btn("reload","Thử lại")+btn("temporary","Chơi tạm","sub")+'</div>'),false);
}
const render=()=>{
 const screen={intro,welcome,home,yardbook,profile,recruit,team:squad,gear,bag,map,stage:detail,prologueStage:prologueDetail,battle:combat,away:awayPage,result,settings,saveError:errorPage};
 (screen[current]||home)();
};
const requireAdopt=()=>{if(state.adopted)return true;jump("welcome");return false};
function finishHelp(){act("tutorialSeen",{},null);const to=returnHelp||"welcome";returnHelp="";jump(to);}
app.addEventListener("click",e=>{
 const b=e.target.closest("[data-a]");if(!b||b.disabled)return;
 const [key,v]=b.dataset.a.split(":");
 if(key==="help"){introStep=0;returnHelp="settings";return jump("intro")}
 if(key==="helpNext"){if(introStep<2){introStep++;return render()}return finishHelp()}
 if(key==="helpBack"){introStep=Math.max(0,introStep-1);return render()}
 if(key==="helpDone")return finishHelp();
 if(key==="reload")return location.reload();
 if(key==="temporary"){io="temporary";state=M.fresh();return jump("intro")}
 if(key==="settings"){if(current!=="settings")settingsBack=current;return jump("settings")}
 if(key==="settingsBack")return jump(settingsBack||(state.adopted?"home":"intro"));
 if(key==="welcome")return jump(key);
 if(key==="adopt"){if(act("adopt",{name:$("#nickname")?.value},"Không đón được cún.")){selected="vang";sound?.cue("adopt");jump("home")}return}
 if(!requireAdopt())return;
 if(!prologueDone()&&["yardbook","bag","team","gear","recruit","recruitDog","toggle","train","buy","equip","unequip","away","claimAway","stage","battle"].includes(key))
   return note("Vượt qua sân phơi trước để mở tính năng này.");
 if(prologueDone()&&!partyReady()&&["yardbook","bag","team","toggle","gear","buy","equip","unequip","away","claimAway","map","stage","battle"].includes(key))
   return jump("recruit");
 if(!canGear()&&["gear","buy","equip","unequip"].includes(key))return note("Thắng Ngõ tre để mở trang bị.");
 if(!state.land&&["away","claimAway"].includes(key))return note("Thắng Ngõ tre và nhận thưởng để mở đất.");
 switch(key){
  case "dog": if(own(v)){selected=v;profileBack=current==="yardbook"?"yardbook":"home";jump("profile")}return;
  case "feed":
    if(act("feed",{id:v},"Cún đã no hoặc không đủ cơm.")){sound?.cue("feed");if(!prologueDone())jump(current);else render();note(name(v)+" ăn một phần cơm.")}return;
  case "train": if(act("train",{id:v},"Huấn luyện cần 2 xu, độ no ít nhất 35 và còn dưới cấp 4.")){render();note(name(v)+" được +1 cấp huấn luyện.")}return;
  case "recruitDog":
    if(current==="recruit"&&nextRecruit()&&v!==nextRecruit().id)return;
    if(act("recruit",{id:v},"Chưa mở điều kiện tuyển cún.")){jump("recruit");note("Đã đón "+name(v)+" về xóm.")}return;
  case "toggle":{
    const next=state.team.includes(v)?state.team.filter(q=>q!==v):[...state.team,v];
    if(next.length<1||next.length>5)return note(next.length>5?"Bỏ một vị trí rồi thêm cún dự bị.":"Giữ ít nhất một cún trong đội.");
    if(act("team",{ids:next},"Không đổi được đội."))render();return;
  }
  case "buy":if(act("buyGear",{itemId:v},"Không đủ xu hoặc trang bị chưa mở.")){render();note("Đã mua "+item(v)?.name+". Hãy bấm Mặc.")}return;
  case "equip":case "unequip":if(act("equip",{id:selected,itemId:v,unequip:key==="unequip"},"Không đổi được trang bị.")){render();note(key==="equip"?"Đã đổi chỉ số của "+name(selected)+".":"Đã tháo trang bị.")}return;
  case "gather":if(act("gather",{},"Chỉ gom cơm cứu trợ khi túi đã cạn.")){render();note("Nhận 2 phần cơm cứu trợ.")}return;
  case "claimPrologue":if(act("claimPrologue",{},"Không còn thưởng hướng dẫn.")){jump("recruit");note("Đã nhận 3 phần cơm. Đón thêm bốn bạn để đủ đội.")}return;
  case "claimStage":{
    const got=act("claimStage",{stageId:pendingStageId()},"Không còn phần thưởng ở đây.");
    if(got){jump("map");note("Đã nhận "+got.rice+" cơm, "+got.coins+" xu"+(got.unlockedLand?". Đã mở đất!":"."))}return;
  }
  case "claimAway":{const got=act("claimAway",{},"Không có cơm chờ nhận.");if(got){awayHidden=true;render();note("Đã nhận "+got.rice+" phần cơm từ đất.")}return}
  case "hideAway":awayHidden=true;return render();
  case "map":if(!state.fed)return note("Cho Vàng ăn phần cơm đầu trước khi rời sân.");return jump("map");
  case "stage":stageId=v;if(stageBy(stageId))return jump("stage");return jump("map");
  case "prologueBattle":if(state.fed&&!prologueDone()){stageId="";return jump("battle")}return;
  case "retry":stageId=resultStage;return jump(stageId?"stage":"prologueStage");
  case "home":awayHidden=false;return jump("home");
  default:if(["yardbook","profile","gear","team","recruit","bag","away","battle","prologueStage","result"].includes(key))return jump(key);
 }
});
if(M){
 const resumed=M.load();state=resumed.state;io=resumed.status==="invalid"?"invalid":resumed.status==="unavailable"?"temporary":"normal";
 current=io==="invalid"?"saveError":state.adopted?"home":state.tutorialSeen?"welcome":"intro";
 if(resumed.status==="ok")save();
 window.OverDogsBootReady.then(()=>{
   render();
   if(resumed.abandoned)note("Bản lưu giữ nguyên. Trận dở không nhận thưởng; phí đã trừ lúc bắt đầu.");
   else if(io==="temporary")note("Bộ nhớ không khả dụng. Lượt này chỉ chơi tạm.");
 }).catch(()=>{});
 document.addEventListener("visibilitychange",()=>{if(io==="normal"&&state.adopted&&state.land){act("touch",{},null);if(!document.hidden&&current!=="battle")render();}});
 window.addEventListener("pagehide",()=>{if(io==="normal"&&state.adopted&&state.land)act("touch",{},null);});
}else{
 const boot=$("#boot-note");if(boot)boot.textContent="Chưa tải được nội dung MVP. Hãy thử tải lại.";
}
