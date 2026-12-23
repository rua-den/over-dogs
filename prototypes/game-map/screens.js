'use strict';
/* 25 màn của bản đồ toàn game. Dữ liệu mẫu: người chơi vừa tới màn 1-8, đàn cấp 7. Tranh dùng lại từ repo. */
const ART='../p0a5-04/art/', ROS=ART+'roster-v003/', GEAR=ART+'generated-dogs/gear/', YARD=ART+'generated-yard/';
const DOG={vang:ART+'generated-dogs/portraits/vang.webp',collie:ROS+'border-collie-v2.webp',milo:ROS+'milo-v2.webp',golden:ROS+'golden-retriever-v1.webp',lap:ROS+'dachshund-v2.webp',pug:ROS+'pug-v2.webp',
 husky:ROS+'siberian-husky-v2.webp',pq:ROS+'phu-quoc-v3.webp',beagle:ROS+'beagle-v2.webp',pem:ROS+'pembroke-corgi-v1.webp',sam:ROS+'samoyed-v2.webp',poodle:ROS+'poodle-v2.webp',
 card:ROS+'cardigan-v2.webp',chi:ROS+'chihuahua-v2.webp',dal:ROS+'dalmatian-v2.webp',sch:ROS+'schnauzer-v2.webp',co:ROS+'co-vang-v2.webp'};
const SCENE={yard:'../p0a5-03/yard.png',sanphoi:'../p0a5-04/battle/assets/od-san-phoi_v001-play.webp'};

/* Icon mới vẽ, khung 32. Viền nâu đậm và mảng màu ấm để đi cùng bộ icon cũ. */
const O='stroke="#3a2a1c" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"';
const ICON={
 shard:`<path ${O} fill="#f7efd8" d="M10 5c3-2 6 1 5 4l8 8c3-1 6 2 4 5 1 3-3 6-5 3-3 2-6-1-5-4l-8-8c-3 1-6-2-4-5-1-2 3-5 5-3z"/><path d="m13 12 8 8" stroke="#d9b77a" stroke-width="2.5" stroke-linecap="round"/>`,
 dust:`<path ${O} fill="#7fb7c9" d="M16 3l8 9-8 17-8-17z"/><path fill="#c9ebf2" d="M16 5l-5.500 7H16z"/><path d="M8 12h16" ${O}/>`,
 chest:`<path ${O} fill="#b06a32" d="M4 14c0-6 4-8 7-8h10c3 0 7 2 7 8v12H4z"/><path ${O} fill="#f0b942" d="M4 14h24v3H4z"/><path ${O} fill="#ffe08a" d="M13 13h6v7h-6z"/>`,
 star:`<path ${O} fill="#f8c33f" d="M16 3l4 8.500 9 1.200-6.500 6.300 1.600 9.200L16 23.800 7.900 28.200l1.600-9.200L3 12.700l9-1.200z"/>`,
 starx:`<path ${O} fill="#b9ae8c" d="M16 3l4 8.500 9 1.200-6.500 6.300 1.600 9.200L16 23.800 7.900 28.200l1.600-9.200L3 12.700l9-1.200z"/>`,
 tank:`<path ${O} fill="#4d86c6" d="M16 3l11 4v8c0 7-5 12-11 14C10 27 5 22 5 15V7z"/><path fill="#a9cdf0" d="M16 6v20c-4-2-8-6-8-11V9z"/>`,
 bite:`<path ${O} fill="#e0573f" d="M4 8c8-4 16-4 24 0v4c-8-3-16-3-24 0z"/><path ${O} fill="#fff6e2" d="M7 11h6l-3 11zM19 11h6l-3 11z"/>`,
 bark:`<path ${O} fill="#e59a2f" d="M4 12h6l8-7v22l-8-7H4z"/><path d="M22 11c3 3 3 7 0 10M25 7c6 5 6 13 0 18" fill="none" stroke="#3a2a1c" stroke-width="3" stroke-linecap="round"/>`,
 help:`<path ${O} fill="#58a867" d="M16 28C6 21 3 16 3 11c0-7 10-9 13-2 3-7 13-5 13 2 0 5-3 10-13 17z"/><path d="M16 12v9M11.500 16.500h9" stroke="#f3ffe6" stroke-width="3" stroke-linecap="round"/>`,
 lock:`<path d="M10 15v-4a6 6 0 0 1 12 0v4" fill="none" stroke="#3a2a1c" stroke-width="4"/><path ${O} fill="#c8b98a" d="M7 14h18v14H7z"/><circle cx="16" cy="21" r="2.500" fill="#3a2a1c"/>`,
 ad:`<path ${O} fill="#7b62c4" d="M4 7h24v18H4z"/><path ${O} fill="#fff" d="M13 11l8 5-8 5z"/>`,
 medal:`<path ${O} fill="#c94b36" d="M9 3h5l3 9h-5zM23 3h-5l-3 9h5z"/><circle ${O} style="fill:var(--m,#f0b52f)" cx="16" cy="20" r="8"/><circle cx="16" cy="20" r="4" fill="#fff" opacity=".45"/>`,
 cal:`<path ${O} fill="#fff3d0" d="M4 7h24v21H4z"/><path ${O} fill="#c94b36" d="M4 7h24v6H4z"/><path d="M10 4v5M22 4v5" ${O}/><path d="m11 20 4 4 7-7" fill="none" stroke="#3d8a55" stroke-width="3"/>`,
 tower:`<path ${O} fill="#d9b277" d="M10 14h12v15H10z"/><path ${O} fill="#b8503a" d="M6 14 16 9l10 5zM9 8l7-6 7 6z"/><path fill="#3a2a1c" d="M14 21h4v8h-4z"/>`,
 forge:`<path ${O} fill="#9aa3a0" d="M5 5h16v8H5z"/><path ${O} fill="#b06a32" d="M11 13h5v16h-5z"/><path ${O} fill="#ffd257" d="m25 12 1.500 3.500L30 17l-3.500 1.500L25 22l-1.500-3.500L20 17l3.500-1.500z"/>`,
 shop:`<path ${O} fill="#fff3d0" d="M6 14h20v14H6z"/><path ${O} fill="#d8583f" d="M4 6h24l1 8H3z"/><path fill="#fff3d0" d="M10 7h4v6h-4zM18 7h4v6h-4z"/><path ${O} fill="#8a5a30" d="M13 19h6v9h-6z"/>`,
 skill:`<circle ${O} fill="#f0b942" cx="16" cy="16" r="13"/><path ${O} fill="#d8482f" d="M18 5 8 18h7l-2 9 11-14h-7z"/>`
};
const ic=(k,s=22)=>`<svg class="ic" width="${s}" height="${s}" viewBox="0 0 32 32" aria-hidden="true">${ICON[k]}</svg>`;
const SPR={bowl:[1,1],rice:[2,1],coin:[3,1],home:[0,2],bag:[1,2],quest:[2,2],map:[3,2],gear:[0,3],flag:[1,3],shield:[2,3],paw:[3,3],face:[0,1]};
const sp=(k,s=24)=>`<i class="sx" style="width:${s}px;height:${s}px;background-position:${SPR[k][0]*33.333}% ${SPR[k][1]*33.333}%"></i>`;
const dog=(k,s=56,st='')=>`<img class="im" src="${DOG[k]}" width="${s}" height="${s}" alt="" draggable="false" style="${st}">`;
const gr=(k,s=44)=>`<img class="im" src="${GEAR+k}.webp" width="${s}" height="${s}" alt="" draggable="false">`;
const foe=(k,s=54,row=0)=>`<i class="foe" style="width:${s}px;height:${s}px;background-image:url(${ART}battle-idle-v1/${k}.png);background-position-y:${row*33.333}%"></i>`;
const bg=(u,x='')=>`<div class="bg" style="background-image:url(${u});${x}"></div>`;
const res=(c='86',r='340',x='')=>`<div class="res"><span class="chip">${sp('coin',22)}${c}</span><span class="chip">${sp('rice',22)}${r}</span>${x}</div>`;
/* t = điểm bấm tới màn khác. q = bấm được nhưng không vẽ đường (quay lại, thanh dưới). */
const t=(id,label)=>`data-to="${id}" data-label="${label}"`;
const q=(id,label)=>`data-to="${id}" data-label="${label}" data-quiet`;
const stars=(n,s=16,m=5)=>`<span class="stars">${Array.from({length:m},(_,i)=>ic(i<n?'star':'starx',s)).join('')}</span>`;
const mt=(p,c='')=>`<div class="mt ${c}"><i style="width:${p}%"></i></div>`;
const NAV=[['B1','Nhà',()=>sp('home',26)],['D1','Đàn cún',()=>sp('paw',26)],['C1','Bản đồ',()=>sp('map',26)],['D6','Túi',()=>sp('bag',26)],['F1','Cửa hàng',()=>ic('shop',24)]];
const dock=on=>`<div class="dock">${NAV.map(([id,n,i])=>`<div class="${on===id?'on':''}" ${on===id?'':on==='B1'?t(id,n):q(id,n)}>${i()}${n}</div>`).join('')}</div>`;
const head=(title,back,right='')=>`<div class="row"><div class="x" ${q(back,'Quay lại')}>‹</div><h4 class="grow">${title}</h4>${right}</div>`;
const mini=(k,lv,role,r=1,s=50)=>`<div class="av r${r}" style="height:${s+8}px">${dog(k,s)}<span class="rl">${ic(role,18)}</span><span class="lv">${lv}</span></div>`;
const unit=(c,r,body,hp,f)=>`<div class="un ${f?'f':''}" style="left:${10+c*64}px;top:${42+r*54}px"><i class="sh"></i>${body}<div class="hp mt ${f?'foe':''}"><i style="width:${hp}%"></i></div></div>`;
const FOES=(h=[100,100,100,100,100])=>unit(1,0,foe('rat',54,0),h[0],1)+unit(3,0,foe('beetle',54,0),h[1],1)+unit(2,1,foe('crow',54,0),h[2],1)+unit(0,2,foe('rat',54,2),h[3],1)+unit(4,2,foe('beetle',54,1),h[4],1);
const board=(b,units,home='')=>`<div class="board" style="background-image:url(${b})"><div class="grid"></div>${home}${units}</div>`;

const S=[];
const add=(id,sec,name,status,why,html,gaps=[])=>S.push({id,sec,name,status,why,html,gaps});

add('A1','A','Gặp Vàng','have','Lần đầu mở game. Đặt tên cho chú chó đi cùng tới cuối game, để tạo gắn bó ngay phút đầu.',
`<div class="bg" style="background-image:url(../p0a5-03/scenes.png);background-size:200% 200%;background-position:left top"></div>
<div class="ctr col" style="margin-top:18px"><h3 style="font-size:40px;text-shadow:0 3px 0 #1a3a30">OverDogs</h3></div><div class="sp"></div>
<div style="position:absolute;left:50%;top:400px;transform:translate(-50%,-100%)">${dog('vang',150)}</div>
<div class="pn col"><h3>Chú chó này đang đợi ai đó</h3><p>Đặt tên cho bạn đồng hành đầu tiên.</p><div class="cd row btw"><b style="font-size:16px">Vàng</b><small>Đổi tên</small></div><div class="bt go" ${t('A2','Đón về')}>Đón Vàng về nhà</div><div class="bt dk" ${t('K4','Đã có bản lưu')}>Tôi đã có bản lưu</div></div>`);

add('A2','A','Bữa đầu và trận đầu','have','Dạy hai việc duy nhất: cho ăn, rồi ra trận. Trận đầu mượn bốn bạn và luôn dễ thắng.',
`${bg(SCENE.yard)}<div class="row btw"><span class="chip">Bước 2 / 3</span>${res('0','1')}</div>
<div class="at" style="left:180px;top:350px">${dog('vang',130)}</div><div class="at" style="left:255px;top:366px">${sp('bowl',56)}</div><div class="sp"></div>
<div class="pn col"><h3>Vàng no rồi. Ngoài sân phơi có tiếng động!</h3><p>Bốn bạn hàng xóm sẽ giúp trận đầu.</p><div class="bt go" ${t('C3','Trận hướng dẫn')}>Ra sân phơi</div></div>`,
[[255,335,'Loop','Trận hướng dẫn chưa giới thiệu kỹ năng','Cho Vàng tung chiêu "Che bạn" ngay trận đầu để người chơi thấy điều đáng chờ.']]);

add('B1','B','Sân nhà','part','Trung tâm của game. Mở lên phải thấy ngay ba thứ: có gì để nhận, có gì nâng được, và màn kế tiếp.',
`${bg(SCENE.yard)}<div class="row btw">${res()}<div class="x" style="background:#133f3bf2;border-color:#c19459" ${t('G1','Cài đặt')}>${sp('gear',26)}</div></div>
<div class="col" style="position:absolute;right:10px;top:66px;gap:6px"><div class="pn ctr col" style="padding:6px;gap:0;width:62px" ${t('B3','Nhiệm vụ')}>${sp('quest',30)}<small><b>2/3</b></small></div><div class="pn ctr col" style="padding:6px;gap:0;width:62px" ${t('B4','Quà 7 ngày')}>${ic('cal',28)}<small><b>Ngày 2</b></small></div></div>
<div class="at" style="left:84px;top:190px" >${dog('golden',74)}</div><div class="at" style="left:205px;top:225px">${dog('collie',72)}</div><div class="at" style="left:92px;top:318px" ${q('D2','Chạm vào Vàng')}>${dog('vang',88)}</div><div class="at" style="left:225px;top:335px">${dog('milo',72)}</div><div class="at" style="left:290px;top:420px">${dog('lap',70)}</div>
<div class="ctr col" style="position:absolute;left:18px;top:352px;gap:0" ${t('B2','Rương vắng nhà')}>${ic('chest',66)}<span class="tg" style="background:#f6c766">Đầy 82%</span></div>
<div class="sp"></div><div class="pn row"><div class="grow"><small>Màn kế tiếp</small><h4>1-8 · Ngõ tre khuya</h4></div><div class="bt go" ${t('C2','Đánh tiếp')}>Đánh tiếp</div></div>${dock('B1')}`,
[[70,372,'Loop','Chưa có rương vắng nhà cho xu và đá rèn','Bản hiện tại chỉ có đất sinh cơm, mà cơm không làm chó mạnh lên. Bản mới: chó ăn cơm để lên cấp.'],[312,540,'Loop','Chưa có nút "Đánh tiếp"','Hiện phải qua bản đồ rồi chọn màn. Rút còn một chạm.']]);

add('B2','B','Rương vắng nhà','part','Lý do mở game mỗi sáng. Đầy sau 8 giờ, nhận một chạm, rồi dẫn thẳng sang nâng cấp.',
`${bg(SCENE.yard)}<div class="dim"></div><div class="sheet"><div class="ctr col" style="margin-top:-74px">${ic('chest',116)}</div><div class="ctr col" style="gap:3px"><h3>Đàn cún vừa đi tuần về</h3><p>Bạn vắng 6 giờ 34 phút</p></div>
<div class="g3">${[[sp('coin',40),'168','Xu'],[sp('rice',38),'520','Cơm'],[ic('dust',38),'4','Đá rèn']].map(a=>`<div class="cd ctr col" style="gap:2px">${a[0]}<b style="font-size:18px">${a[1]}</b><small>${a[2]}</small></div>`).join('')}</div>
${mt(82,'xp')}<small class="ctr">Đầy sau 1 giờ 26 phút nữa</small><div class="bt go" ${t('D3','Nhận rồi nâng cấp')}>Nhận tất cả</div><div class="bt" ${q('B1','Xem quảng cáo, nhân đôi')}>${ic('ad',22)}Xem quảng cáo, nhận gấp đôi</div></div>`,
[[180,285,'Tranh','Rương mới là icon, cần tranh lớn 3 trạng thái','Đóng, hé, mở bung. Đây là khoảnh khắc nhận thưởng lặp nhiều nhất game.']]);

add('B3','B','Nhiệm vụ ngày','new','Ba việc ngắn, làm xong trong một phiên chơi. Nhiệm vụ luôn trỏ về vòng chơi chính.',
`${bg(SCENE.yard,'filter:brightness(.6)')}${head('Nhiệm vụ hôm nay','B1')}<div class="bk col grow">
${[['Thắng 5 trận','5/5',100,'60 xu',1],['Nâng cấp một cún','1/1',100,'40 đá rèn',1],['Đánh lại 3 màn cũ','0/3',0,'8 mảnh Milo',0]].map(a=>`<div class="cd ${a[4]?'hi':''}"><div class="row btw"><b>${a[0]}</b><span>${a[1]}</span></div><div style="margin:7px 0">${mt(a[2])}</div><div class="row btw"><small>Thưởng: ${a[3]}</small><div class="bt sm ${a[4]?'go':''}" ${a[4]?q('B1','Nhận'):t('C1','Đi đánh lại')}>${a[4]?'Nhận':'Đi ngay'}</div></div></div>`).join('')}
<div class="sp"></div><div class="cd row">${ic('chest',48)}<div class="grow"><b>Xong cả ba</b><div style="margin-top:5px">${mt(66,'xp')}</div></div></div><small class="ctr">Làm mới sau 9 giờ 12 phút</small></div>`,
[[60,560,'Loop','Nhiệm vụ ngày chưa tồn tại','Bản hiện tại chỉ có danh sách hướng dẫn, làm xong là hết.']]);

add('B4','B','Quà 7 ngày','new','Đích gần cho tuần đầu: ngày 7 nhận Husky. Lỡ một ngày thì chuỗi đợi, không mất.',
`${bg(SCENE.yard,'filter:brightness(.6)')}${head('Tuần đầu cùng nhau','B1')}<div class="bk col grow"><p>Mở game đủ 7 ngày, không cần liên tục.</p><div class="g3">
${[[sp('coin',34),'50 xu','Đã nhận'],[sp('rice',34),'40 cơm','Hôm nay'],[ic('dust',34),'3 đá rèn','Ngày 3'],[sp('coin',34),'120 xu','Ngày 4'],[ic('shard',34),'10 mảnh Vàng','Ngày 5'],[gr('blue-band',38),'Khăn xanh','Ngày 6']].map((a,i)=>`<div class="cd ctr col ${i===1?'hi':i===0?'off':''}" style="gap:3px;min-height:104px"><small><b>${a[2]}</b></small>${a[0]}<small>${a[1]}</small></div>`).join('')}</div>
<div class="cd hi row grow">${dog('husky',118)}<div class="col grow" style="gap:4px"><small><b>Ngày 7</b></small><h3>Mây</h3><p>Husky, hỗ trợ, hú cho cả đàn nhanh lên.</p></div></div><div class="bt go" ${q('B1','Nhận quà')}>Nhận quà hôm nay</div></div>`);

add('C1','C','Bản đồ chương','part','Cho thấy đường dài phía trước: 6 chương, 60 màn, ba sao mỗi màn, và cửa vào tháp.',
`<div class="bg" style="background-image:url(../p0a5-03/scenes.png);background-size:200% 200%;background-position:left bottom"></div>
<div class="row btw"><span class="chip" style="padding-left:12px" ${t('W1','Xem cả hành trình')}>Chương 1 · Xóm nhỏ ›</span><span class="chip">${ic('star',20)}19/30 ${ic('chest',20)}</span></div>
<svg style="position:absolute;inset:0" width="360" height="640"><path d="M70 480C150 470 200 450 205 400S110 350 95 300s90-40 150-75 20-85-60-95" fill="none" stroke="#ffe6a9" stroke-width="5" stroke-dasharray="4 10" stroke-linecap="round"/></svg>
${[[70,480,5],[150,463,6],[205,400,7]].map(a=>`<div class="nd" style="left:${a[0]}px;top:${a[1]}px" >${a[2]}</div><div style="position:absolute;left:${a[0]-24}px;top:${a[1]+22}px">${stars(a[2]===6?2:3,15,3)}</div>`).join('')}
<div class="nd now" style="left:96px;top:315px" ${t('C2','Chọn màn 1-8')}>8</div><div class="at" style="left:140px;top:312px">${dog('vang',58)}</div><div class="nd lk" style="left:245px;top:225px">9</div><div class="nd lk" style="left:185px;top:130px;width:66px;height:66px">${ic('lock',28)}</div><span class="tg" style="position:absolute;left:226px;top:118px">Trùm chương</span>
<div class="sp"></div><div class="row" style="justify-content:flex-end"><div class="pn ctr col" style="padding:7px;gap:1px;width:78px" ${t('E1','Vào tháp')}>${ic('tower',34)}<small><b>Tháp đèn</b><br>Mở ở màn 20</small></div><div class="pn ctr col" style="padding:7px;gap:1px;width:78px" ${t('E2','Vào trùm tuần')}>${ic('medal',34)}<small><b>Trùm tuần</b><br>Mở ở màn 30</small></div><div class="pn ctr col" style="padding:7px;gap:1px;width:78px" ${t('P3','Đấu xóm')}>${sp('flag',34)}<small><b>Đấu xóm</b><br>Làm sau</small></div></div>${dock('C1')}`,
[[330,60,'Loop','Sao phải đổi được quà','Rương chương ở mốc 10, 20 và 30 sao.'],[205,130,'Loop','Bản hiện tại có 5 màn, cần 60','Vẽ nút và đường bằng dữ liệu, không vẽ cứng vào tranh.'],[30,250,'Tranh','Thiếu tranh bản đồ cho 5 chương sau','Một tranh dọc mỗi chương, chưa gắn nút hay chữ.']]);

add('C2','C','Chi tiết màn','part','Quyết định trước trận: mình đủ sức chưa, đánh để lấy gì, mang ai để khắc chế.',
`${bg(YARD+'ngo-tre.webp','filter:brightness(.7)')}${head('1-8 · Ngõ tre khuya','C1')}<div class="bk col grow"><div class="row btw"><div><small>Sức đội bạn</small><h3>482</h3></div><div style="text-align:right"><small>Gợi ý</small><h3>470</h3></div></div>${mt(76)}<p>Hai con chuột đánh vòng từ hai cánh, nhắm vào cún yếu máu nhất.</p>
<b>Đối thủ</b><div class="row">${['rat','beetle','crow','rat','beetle'].map(k=>`<div class="av grow" style="height:54px">${foe(k,46,0)}</div>`).join('')}</div>
<b>Ba sao</b>${[['Thắng trận',1],['Không cún nào ngã',0],['Thắng dưới 30 giây',0]].map(a=>`<div class="row">${ic(a[1]?'star':'starx',20)}<span>${a[0]}</span></div>`).join('')}
<b>Thưởng lần đầu</b><div class="row"><span class="tg">${sp('coin',20)} 69</span><span class="tg">${sp('rice',18)} 260</span><span class="tg">${ic('dust',18)} 10</span><span class="tg">1 món đồ</span></div><b>Đánh lại</b><div class="row"><span class="tg">${sp('coin',20)} 21</span><span class="tg">${sp('rice',18)} 78</span><small>30% thưởng, 10 trận đầu mỗi ngày</small></div><div class="sp"></div><div class="bt go" ${t('C3','Xếp đội')}>Xếp đội</div></div>`,
[[330,85,'Loop','Chưa có chỉ số sức đội','Người chơi không biết thua vì yếu hay vì xếp sai.'],[180,395,'Loop','Chưa có ba sao','Dùng lại màn cũ mà không cần vẽ thêm.']]);

add('C3','C','Xếp đội','part','Nơi có quyết định chiến thuật duy nhất của Full Auto, nên phải cho thấy hậu quả ngay khi đổi chỗ.',
`${head('Xếp đội','C2',`<span class="chip" style="padding-left:10px">Sức 482</span>`)}
${board(YARD+'ngo-tre.webp',FOES()+unit(2,3,dog('collie',54),100)+unit(1,3,dog('vang',54),100)+unit(3,4,dog('milo',54),100)+unit(1,5,dog('golden',54),100)+unit(3,5,dog('lap',54),100),'<div class="home"></div>')}
<div class="row"><span class="tg">${ic('tank',16)} 2 đỡ đòn: +10% máu</span><span class="tg">${ic('bite',16)} 2 cắn: +8% lực</span></div>
<div class="g5">${mini('vang',7,'tank',2,44)}${mini('collie',7,'tank',1,44)}${mini('milo',7,'bite',1,44)}${mini('golden',7,'bark',2,44)}${mini('lap',7,'bite',1,44)}</div><div class="sp"></div>
<div class="row"><div class="bt" ${t('C8','Đổi cún')}>Đổi cún</div><div class="bt go grow" ${t('C4','Bắt đầu')}>Bắt đầu</div></div>`,
[[150,466,'Loop','Chưa có vai trò và thưởng phối hợp','Hiện đổi bất kỳ con nào cũng thắng khi đã tập đủ cấp.'],[36,500,'Tranh','4 icon vai đã vẽ mới, cần duyệt','Đỡ đòn, cắn, sủa xa, hỗ trợ.']]);

add('C4','C','Trận đấu','part','30–45 giây tự chạy. Phải đọc được ai tung chiêu và vì sao thắng hay thua.',
`<div class="row btw"><div class="x" ${q('C2','Rút lui')}>‹</div><div class="ctr col" style="gap:0"><h4>Ngõ tre khuya</h4><small>0:18</small></div><b style="font-size:17px">5 : 3</b></div>
${board(YARD+'ngo-tre.webp',FOES([64,30,100,0,0]).replace(/<div class="un f" style="left:10px[\s\S]*$/,'')+unit(1,1,dog('vang',54),72)+unit(2,2,dog('collie',54),41)+unit(3,1,dog('milo',54),88)+unit(1,4,dog('golden',54),100)+unit(3,4,dog('lap',54),95)
+`<svg style="position:absolute;inset:0;z-index:0" width="340" height="372"><g fill="none" stroke="#fff3b0" stroke-width="5" stroke-linecap="round" opacity=".9"><path d="M94 250q12-22 24 0"/><path d="M84 238q22-38 44 0"/><path d="M74 226q32-54 64 0"/></g></svg><span class="dmg" style="left:212px;top:52px">46</span><span class="dmg" style="left:70px;top:58px;font-size:17px">24</span>`)}
<div class="pn row" style="padding:7px 10px">${ic('skill',30)}<div class="grow"><small>Bắp tung chiêu</small><br><b>Sủa vang</b></div>${dog('golden',42)}</div>
<div class="g5">${[['vang',72,40],['collie',41,80],['milo',88,65],['golden',100,8],['lap',95,55]].map(a=>`<div class="av" style="padding:3px 5px 6px">${dog(a[0],36)}<div style="width:100%">${mt(a[1])}<div style="height:3px"></div>${mt(a[2],'xp')}</div></div>`).join('')}</div><div class="sp"></div>
<div class="row"><div class="bt">×1</div><div class="bt go">×2</div><div class="bt">×4</div><div class="bt dk grow" ${t('C5','Thắng')}>Thắng</div><div class="bt dk grow" ${t('C6','Thua')}>Thua</div></div>`,
[[100,290,'Tranh','Chỉ Milo có dáng cắn','Cần dáng ra đòn cho 11 chó còn lại, hoặc dùng cú lao người bằng code.'],[50,455,'Loop','Chưa có kỹ năng riêng','Hiện mỗi lượt thứ ba chỉ mạnh thêm 30%, con nào cũng vậy.'],[310,30,'Loop','Thiếu trạng thái hòa và màn giữ cọc','Phần tính trận đã có cả hai, bản vẽ chưa có. Hòa: hoàn phí, cho xếp lại đội.'],[240,65,'Tranh','Thiếu 12 hiệu ứng chiêu','Dùng chung 4 kiểu theo vai trước, đổi màu theo chó.']]);

add('C5','C','Thắng','part','Khoảnh khắc sướng nhất. Mỗi trận thắng phải chỉ ra một việc làm được ngay.',
`${bg(YARD+'ngo-tre.webp')}<div class="ctr col" style="margin-top:22px;gap:4px">${stars(2,54,3)}<h3 style="font-size:36px;text-shadow:0 3px 0 #1a3a30">Giữ được ngõ!</h3></div>
<div class="row ctr" style="gap:0;height:120px;align-items:flex-end">${dog('milo',82)}${dog('vang',116)}${dog('golden',88)}</div><div class="sp"></div>
<div class="bk col"><div class="g3">${[[sp('coin',36),'+69'],[sp('rice',34),'+260'],[ic('dust',34),'+10']].map(a=>`<div class="cd ctr col" style="gap:0">${a[0]}<b style="font-size:17px">${a[1]}</b></div>`).join('')}</div>
<div class="cd hi row" ${t('D3','Nâng cấp ngay')}>${dog('vang',50)}<div class="grow"><b>Vàng đủ cơm lên cấp 8</b><br><small class="up">+7 máu, +2 lực</small></div><div class="bt go sm">Nâng</div></div>
<div class="row" ${t('C7','Đủ mảnh nhận cún mới')}>${ic('shard',22)}<div class="grow"><small>Qua màn 8: Bánh Bao theo về đàn</small>${mt(100,'xp')}</div><b>›</b></div>
<div class="row"><div class="bt" ${q('B1','Về nhà')}>Về nhà</div><div class="bt go grow" ${t('C2','Màn kế')}>Màn kế 1-9</div></div></div>`,
[[40,420,'Loop','Thắng lại màn cũ đang không có thưởng','Lỗ hổng lớn nhất. Đánh lại cần được 30% thưởng lần đầu.'],[180,190,'Tranh','Thiếu dáng ăn mừng','Bắt đầu với một nhịp nhảy bằng code, vẽ riêng cho Vàng trước.']]);

add('C6','C','Thua','part','Biến thua thành động lực: nói rõ vì sao thua và đưa đúng hai cách sửa. Không hiện gói bán ở đây.',
`${bg(YARD+'ngo-tre.webp','filter:saturate(.5) brightness(.65)')}<div class="ctr col" style="margin-top:34px;gap:5px">${dog('vang',118,'filter:saturate(.7)')}<h3 style="font-size:31px">Đàn cún phải lùi rồi</h3><p>Còn 1 đối thủ. Suýt được!</p></div><div class="sp"></div>
<div class="bk col"><div class="cd"><b>Vì sao thua</b><p>Bắp ngã ở giây 11 vì hai con chuột đánh vòng cánh trái.</p></div>
<div class="cd row" ${t('C3','Đổi vị trí')}>${sp('flag',34)}<div class="grow"><b>Đổi vị trí</b><br><small>Đặt Mực cạnh Bắp để chặn cánh trái</small></div><b>›</b></div>
<div class="cd row" ${t('D3','Đi nâng cấp')}>${sp('rice',32)}<div class="grow"><b>Nâng cấp</b><br><small>Đủ cơm cho 1 cấp của Mực</small></div><b>›</b></div>
<div class="row"><div class="bt" ${q('B1','Về nhà')}>Về nhà</div><div class="bt go grow" ${q('C4','Đánh lại')}>Đánh lại, miễn phí</div></div></div>`,
[[330,355,'Loop','Chưa phân tích lý do thua','Nhật ký trận đã có đủ dữ liệu, chỉ cần tìm con ngã đầu và ai đánh.']]);

add('C7','C','Cún mới về đàn','new','Phần thưởng lớn nhất. Cún mới rải tới màn 52 và tháp tầng 30, mỗi con một chuyện cứu hộ và một cách chơi khác.',
`${bg(SCENE.yard,'filter:brightness(.55)')}<div style="position:absolute;left:180px;top:250px;width:640px;height:640px;transform:translate(-50%,-50%);z-index:-1;background:repeating-conic-gradient(#f6c76655 0 12deg,transparent 12deg 24deg);border-radius:50%;-webkit-mask:radial-gradient(circle,#000 20%,transparent 65%);mask:radial-gradient(circle,#000 20%,transparent 65%)"></div>
<div class="ctr col" style="margin-top:44px"><p>Một bạn mới gõ cửa</p><h3 style="font-size:44px">Bánh Bao</h3></div><div class="ctr row" style="height:210px">${dog('pug',200)}</div><div class="sp"></div>
<div class="bk col"><div class="row"><span class="tg">Pug</span><span class="tg">${ic('help',16)} Hỗ trợ</span>${stars(1,18)}</div><div class="row">${ic('skill',40)}<div><b>Ngủ khì</b><br><small>Hồi máu mọi bạn trong 2 ô, ở lượt thứ 3</small></div></div><small>Vào đàn ở cấp 7, bằng cả đội. Dùng được ngay.</small><div class="row"><div class="bt" ${q('D2','Xem hồ sơ')}>Hồ sơ</div><div class="bt go grow" ${t('D2','Đưa vào đội')}>Đưa vào đội</div></div></div>`,
[[180,250,'Loop','Hiện nhận chó bằng nút trong danh sách','Không có khoảnh khắc nào. Cún tới theo màn, ngày chơi và tầng tháp.']]);

add('D1','D','Đàn cún','part','Danh sách sưu tập. Chỉ rõ con nào nâng được ngay và con nào sắp có.',
`${head('Đàn cún 6/12','B1',res())}<div class="tabs"><span class="on">Tất cả</span><span>Đỡ đòn</span><span>Cắn</span><span>Sủa xa</span><span>Hỗ trợ</span></div>
<div class="bk grow"><div class="g3">${[['vang','Vàng',7,'tank',2,1],['collie','Mực',7,'tank',1,1],['milo','Milo',7,'bite',1,1],['golden','Bắp',7,'bark',2,0],['lap','Lạp Xưởng',7,'bite',1,0],['pug','Bánh Bao',7,'help',1,0]].map((a,i)=>`<div class="cd ctr col" style="gap:3px;position:relative;padding:6px" ${i?q('D2',a[1]):t('D2','Mở hồ sơ')}><div style="width:100%">${mini(a[0],a[2],a[3],a[4],62)}</div><b style="font-size:12px;margin-top:3px">${a[1]}</b>${a[5]?`<span class="tg" style="position:absolute;right:-4px;top:-6px;background:#d8482f;color:#fff">Nâng</span>`:''}</div>`).join('')}
${[['husky','Mây','Quà ngày 7'],['pq','Xoáy','Màn 40'],['beagle','Đậu','Màn 2-10']].map(a=>`<div class="cd ctr col off" style="gap:3px;padding:6px">${dog(a[0],58,'filter:brightness(0) opacity(.55)')}<b style="font-size:12px">${a[1]}</b><small>${a[2]}</small></div>`).join('')}</div></div>${dock('D1')}`);

add('D2','D','Hồ sơ cún','part','Một chỗ để hiểu một con chó: vai, chỉ số, chiêu, đồ. Bốn đường mạnh lên: cho ăn, chiêu, đồ, sao.',
`${bg(SCENE.yard,'filter:brightness(.7)')}${head('Vàng · Chó cỏ Việt','D1',`<span class="tg">${ic('tank',16)} Đỡ đòn</span>`)}
<div style="position:relative;height:178px" class="ctr row">${dog('vang',172)}<div class="col" style="position:absolute;left:0;top:4px"><div class="av r2" style="width:52px;height:52px" ${q('D5','Vòng cổ')}>${gr('red-collar',42)}</div><div class="av" style="width:52px;height:52px" ${q('D5','Khăn')}>${gr('cloth-band',42)}</div></div><div class="col" style="position:absolute;right:0;top:4px"><div class="av" style="width:52px;height:52px">${gr('soft-paws',42)}</div><div class="av" style="width:52px;height:52px;font-size:24px" ${t('D5','Trang bị')}>+</div></div></div>
<div class="bk col grow"><div class="row btw"><h3>Cấp 7</h3><div class="row"><div class="bt sm" ${t('P1','Tập tính')}>Tập tính</div><div class="bt sm" ${t('P4','Tủ đồ')}>Tủ đồ</div></div></div><div class="g3">${[['Máu','223'],['Lực','33'],['Tốc','109']].map(a=>`<div class="cd ctr"><small>${a[0]}</small><br><b style="font-size:18px">${a[1]}</b></div>`).join('')}</div>
<div class="cd row" ${t('D4','Kỹ năng')}>${ic('skill',36)}<div class="grow"><b>Che bạn</b><br><small>Chạy tới bạn dưới nửa máu, dựng khiên, kéo quái về mình</small></div><b>›</b></div><div class="cd row" ${t('D8','Lên sao')}>${ic('shard',30)}<div class="grow"><div class="row btw"><b>Lên 3 sao</b><small>12/15 mảnh</small></div><div style="margin-top:5px">${mt(80,'xp')}</div></div></div><div class="cd row">${sp('paw',30)}<div class="grow"><b>Bạn từ ngày đầu</b><br><small>Đã cùng đi 34 trận, thắng 27</small></div></div><div class="sp"></div><div class="bt go" ${t('D3','Nâng cấp')}>Nâng cấp · ${sp('rice',22)}280</div></div>`,
[[180,215,'Tranh','Chân dung 128 px bị nhòe khi phóng lớn','Cần bản 512 px cho 12 chó, là hình bán được nhiều nhất.']]);

add('D3','D','Nâng cấp','part','Mắt xích đang gãy của core loop. Cơm biến thành sức mạnh thấy được, rồi trả người chơi về đúng màn đang kẹt.',
`${bg(SCENE.yard,'filter:brightness(.55)')}${head('Nâng cấp','D2',res())}<div class="g5">${mini('vang',8,'tank',2,46)}${mini('collie',7,'tank',1,46)}${mini('milo',7,'bite',1,46)}${mini('golden',7,'bark',2,46)}${mini('lap',7,'bite',1,46)}</div>
<div class="ctr col" style="gap:0">${dog('vang',138)}<h3 style="font-size:32px;color:#ffe08a">Cấp 7 → 8</h3></div>
<div class="bk col grow">${[['Máu',223,230,64],['Lực',33,35,48]].map(a=>`<div><div class="row btw"><b>${a[0]}</b><span>${a[1]} → <b class="up">${a[2]}</b></span></div><div style="margin-top:4px">${mt(a[3])}</div></div>`).join('')}
<div class="cd row">${ic('lock',26)}<div class="grow"><b>Cấp 10: chiêu mạnh hơn</b><br><small>Che bạn mạnh 120%</small></div></div><div class="cd row">${ic('shard',26)}<div class="grow"><small>Lên 3 sao: 12/15 mảnh, +15% chỉ số</small>${mt(80,'xp')}</div></div><div class="sp"></div>
<div class="row"><div class="bt go grow" ${t('D7','Cho ăn, lên cấp')}>Cho ăn · ${sp('rice',20)}280</div><div class="bt" ${t('C2','Về màn đang đánh')}>Đánh 1-9</div></div></div>`,
[[180,300,'Loop','Hiện chỉ tập được 4 lần rồi hết','Cần cấp 1–60, lên từ cấp L tốn 40 × L cơm, +4% máu và lực gốc mỗi cấp.'],[300,170,'Tranh','Thiếu hiệu ứng lên cấp và âm thanh','Vòng sáng, số nhảy, tiếng sủa vui.']]);

add('D4','D','Kỹ năng','new','Mỗi chó một chiêu, ba mốc nâng. Đây là lý do chọn con này thay vì con kia.',
`${bg(SCENE.yard,'filter:brightness(.5)')}${head('Che bạn','D2')}<div class="pn ctr col">${ic('skill',84)}<p>Vàng chạy tới bạn dưới nửa máu, dựng khiên và kéo quái về mình. Đổi lại phải rời ô.</p></div>
<div class="bk col grow"><b>Mốc nâng chiêu</b>${[['Cấp 10','Hiệu lực 120%'],['Cấp 25','Hiệu lực 140%'],['Cấp 40','Hiệu lực 160%']].map(a=>`<div class="cd row off" style="opacity:.8">${ic('lock',26)}<div><b>${a[0]}</b><br><small>${a[1]}</small></div></div>`).join('')}
<b>Hợp với</b><div class="row">${['golden','lap','collie'].map(k=>`<div class="av grow" style="height:66px">${dog(k,58)}</div>`).join('')}</div><p>Đứng cạnh Bắp để che khi Bắp bị áp sát.</p></div>`,
[[180,120,'Tranh','Cần 12 icon chiêu','Hiện dùng chung một icon tia chớp làm chỗ giữ.'],[330,300,'Loop','Chiêu chưa có trong phần tính trận','Thêm loại sự kiện "chiêu" vào nhật ký để phát lại đúng.']]);

add('D5','D','Trang bị','part','So món đang mặc với món mới trước khi đổi. Chọn đồ theo vai của chó.',
`${head('Vòng cổ của Vàng','D2')}<div class="bk col grow"><div class="g2">${[['red-collar','Vòng cổ đỏ','Đang mặc','+2 lực',2,0],['tin-collar','Vòng cổ thiếc','Thay bằng','+3 lực',3,1]].map(a=>`<div class="cd ctr col ${a[5]?'hi':''}" style="gap:4px"><small><b>${a[2]}</b></small><div class="av r${a[4]}" style="width:84px;height:84px">${gr(a[0],70)}</div><b>${a[1]}</b><small class="${a[5]?'up':''}">${a[3]}</small></div>`).join('')}</div>
<b>Trong túi</b><div class="g4">${[['reed-collar',1],['blue-band',2],['guard-band',3],['leather-paws',1],['runner-paws',2],['soft-paws',1],['field-vest',4],['cloth-band',1]].map(a=>`<div class="av r${a[1]}" style="height:66px">${gr(a[0],50)}</div>`).join('')}</div>
<div class="cd"><div class="row btw"><small><b>Thường</b></small><small style="color:#2c7a45"><b>Tốt</b></small><small style="color:#8b3fa4"><b>Quý</b></small></div></div><div class="sp"></div><div class="row"><div class="bt" ${t('D6','Nâng ô')}>Nâng ô</div><div class="bt go grow" ${q('D2','Mặc vào')}>Mặc vòng thiếc</div></div></div>`,
[[70,170,'Tranh','10 món, cần 12','3 bộ, mỗi bộ 4 món, còn thiếu 2 áo. Ba bậc Thường, Tốt, Quý chỉ đổi khung.']]);

add('D6','D','Túi và nâng ô','new','Nâng ô, không nâng món. Đổi món không mất gì. Không ghép đồ, không đập đồ.',
`${head('Túi','B1',`<div class="res"><span class="chip">${ic('dust',20)}14</span></div>`)}<div class="tabs"><span class="on">Nâng ô</span><span>Đồ</span><span>Mảnh cún</span></div>
<div class="bk col grow"><div class="row" style="justify-content:center;gap:16px"><div class="av r3" style="width:104px;height:104px">${gr('tin-collar',86)}<span class="lv">3</span></div><div>${ic('forge',52)}</div></div><div class="ctr"><h4>Ô vòng cổ · cấp 3 → 4</h4><span class="up">+0,75% lực</span></div>
<div class="cd row btw"><span class="row">${ic('dust',24)} Đá rèn</span><b>14 / 3</b></div><b>Trong túi, đổi không mất gì</b><div class="g4">${[['reed-collar',1],['soft-paws',1],['leather-paws',1],['cloth-band',1]].map(a=>`<div class="av r${a[1]}" style="height:64px">${gr(a[0],48)}</div>`).join('')}</div><div class="sp"></div><div class="bt go">Nâng ô · ${ic('dust',20)} 3</div></div>${dock('D6')}`,
[[220,170,'Tranh','Thiếu cảnh lò rèn','Có thể dùng lại nền Sân lò gốm và Cua Gốm làm thợ rèn.']]);

add('E1','E','Tháp đèn 30 tầng','new','Chỗ đi tiếp khi kẹt màn chính. Mở từ màn 20, 5 tầng đổi luật một lần. Không giới hạn lượt.',
`<div class="bg" style="background:linear-gradient(#16264a,#3d4a78 45%,#c0764e 100%);--shade:none"></div>${head('Tháp đèn','C1',`<span class="chip" style="padding-left:10px">Cao nhất 22</span>`)}
<div class="col grow" style="gap:0;align-items:center;justify-content:flex-end">${[[25,'Hai trùm nhỏ',0],[24,'Chỉ dùng 4 cún',0],[23,'Quạ bay nhanh gấp rưỡi',1],[22,'Đã qua',2]].map((a,i)=>`<div style="width:${220+i*26}px;height:13px;background:#a8402e;border-radius:12px 12px 0 0;border:2px solid #4b1b14"></div><div class="row ${a[2]===1?'':''}" style="width:${190+i*26}px;height:${a[2]===1?104:66}px;padding:0 10px;background:${a[2]===1?'#f4cf86':'#8b6547'};color:${a[2]===1?'#3a2a1c':'#ffe9c4'};border:2px solid #4b1b14;border-top:0"><h3>${a[0]}</h3><div class="grow"><b style="font-size:12px">${a[1]}</b></div>${a[2]===1?foe('crow',56,0):a[2]===2?ic('star',24):ic('lock',22)}</div>`).join('')}</div>
<div class="pn col"><div class="row"><div class="grow"><b>Tầng 30: Tuyết về đàn</b><div style="margin-top:5px">${mt(73,'xp')}</div></div>${dog('sam',52)}</div><div class="row"><div class="bt" ${q('C8','Đổi cún')}>Đổi cún</div><div class="bt go grow" ${t('C3','Leo tầng 23')}>Leo tầng 23</div></div></div>`,
[[60,90,'Tranh','Thiếu tranh tháp và nền trời đêm','Hiện vẽ bằng khối màu. Cần một tầng lặp được, một mái, một nền.'],[300,300,'Loop','Tháp chưa tồn tại','Thứ giữ người chơi trong những ngày không qua được màn mới.']]);

add('E2','E','Trùm tuần','new','Mọi người chơi cùng sức mạnh. Ai xếp đội khéo hơn thì được huy chương cao hơn, tiền không giúp được.',
`${bg(YARD+'dau-lang.webp','filter:brightness(.75)')}${head('Trùm tuần','C1',`<span class="chip" style="padding-left:10px">Còn 3 ngày</span>`)}<div class="ctr col" style="gap:2px"><div>${foe('root-guardian',176,0)}</div><h3>Hộ Vệ Đa Cổ</h3><p>Tuần này: đòn quét trúng cả hàng ngang</p></div><div class="sp"></div>
<div class="bk col"><p>Mọi cún về cấp 30, 3 sao, không tính trang bị. Thiếu con nào được mượn con đó.</p><div class="g3">${[['Đồng','Thắng','#b9783f'],['Bạc','Còn 3 cún','#98a1a6'],['Vàng','Dưới 40 giây','#e0a21f']].map((a,i)=>`<div class="cd ctr col ${i===0?'hi':''}" style="gap:2px"><span style="--m:${a[2]}">${ic('medal',36)}</span><b>${a[0]}</b><small>${a[1]}</small></div>`).join('')}</div><div class="row btw"><span>Kỷ lục của bạn</span><b>Thắng, 52 giây</b></div><div class="bt go" ${t('C3','Xếp đội đánh trùm')}>Xếp đội đánh trùm</div></div>`,
[[180,170,'Tranh','Có 2 trùm, cần 6','Hộ Vệ Đa Cổ và Cua Gốm đã có. Còn cần vẽ: Cóc Tía, Vua Chuột, Bù Nhìn Rơm, Thuồng Luồng.']]);

add('F1','F','Cửa hàng','new','Mọi gói ghi rõ bên trong có gì. Món tăng sức mạnh ghi luôn cách kiếm miễn phí.',
`${bg(SCENE.yard,'filter:brightness(.5)')}${head('Cửa hàng','B1',res())}<div class="tabs"><span class="on">Gói</span><span ${t('F3','Ngoại hình')}>Ngoại hình</span><span>Xu</span></div>
<div class="bk col grow"><div class="cd hi row" ${t('F2','Xem gói tân thủ')}>${dog('husky',92)}<div class="grow col" style="gap:4px"><small><b>Mua một lần</b></small><h4>Gói tân thủ</h4><small>Mây, vòng thiếc, 300 xu</small><div class="bt go sm">Xem gói</div></div></div>
<div class="cd row">${sp('paw',56)}<div class="grow"><b>Gói ủng hộ</b><br><small>Rương luôn nhân đôi, không cần xem quảng cáo</small></div><div class="bt sm">Mua</div></div>
<b>Đổi bằng xu, mới mỗi ngày</b><div class="g3">${[[ic('shard',36),'3 mảnh Milo','90'],[ic('dust',36),'5 đá rèn','60'],[sp('paw',42),'Mũ cơ bản','40']].map(a=>`<div class="cd ctr col" style="gap:3px">${a[0]}<small>${a[1]}</small><div class="bt sm" style="width:100%">${sp('coin',18)}${a[2]}</div></div>`).join('')}</div></div>${dock('F1')}`,
[[60,190,'Loop','Giá thật để trống có chủ ý','Chỉ đặt giá sau khi đạt ngưỡng người chơi quay lại.']]);

add('F2','F','Chi tiết gói','new','Không hộp ngẫu nhiên. Thấy từng món, thấy đường kiếm miễn phí, rồi mới quyết định.',
`${bg(SCENE.yard)}<div class="dim"></div><div class="sheet"><div class="row btw"><h3>Gói tân thủ</h3><div class="x" ${q('F1','Đóng')}>×</div></div><div class="cd ctr row" style="height:150px">${dog('husky',140)}<div class="col" style="text-align:left;gap:4px"><h4>Mây</h4><span class="tg">${ic('help',16)} Hỗ trợ</span><small>Hú cho cả đàn nhanh lên</small></div></div>
<div class="g3">${[[ic('shard',38),'10 mảnh Mây'],[gr('tin-collar',44),'Vòng thiếc'],[sp('coin',40),'300 xu']].map(a=>`<div class="cd ctr col" style="gap:3px">${a[0]}<small><b>${a[1]}</b></small></div>`).join('')}</div>
<div class="cd"><b>Kiếm miễn phí</b><p>Mây đến ở quà ngày 7. Vòng thiếc rơi từ màn 2-4. Đã có Mây thì đổi thành 10 mảnh.</p></div><div class="bt go" ${t('F4','Mua qua Google Play')}>Mua qua Google Play</div><small class="ctr">Đã mua rồi? Khôi phục ở Cài đặt</small></div>`);

add('F3','F','Mua ngoại hình','new','Thứ nên bán lâu dài: chó mặc đồ. Thấy ngay trên chó của mình trước khi mua, không cộng chỉ số.',
()=>`${bg(SCENE.yard,'filter:brightness(.8)')}${head('Ngoại hình','F1')}<div class="ctr row" style="height:206px">${dress('milo',196,['nonla','no'])}</div>
<div class="bk col grow"><div class="cd hi row">${wearIcon('nonla',52)}${wearIcon('no',46)}<div class="grow"><b>Bộ Ra Chợ</b><br><small>Nón lá, nơ đỏ, nền ảnh chợ quê</small></div></div><b>Mặc được cho cả đàn</b><div class="g4">${[['vang'],['golden'],['pug'],['husky']].map(a=>`<div class="av" style="height:72px">${dress(a[0],64,['nonla','no'])}</div>`).join('')}</div><p>Mua một lần, mọi cún mặc được. Không tăng sức mạnh.</p><div class="sp"></div><div class="row"><div class="bt" ${t('P4','Tủ đồ')}>Tủ đồ</div><div class="bt go grow" ${t('F4','Mua bộ')}>Mua bộ này</div></div></div>`,
[[330,100,'Tranh','Mới có 6 món phác, cần khoảng 24 món mở bán','Chia 6 bộ: Ra Chợ, Tết, Trung Thu, Mùa Mưa, Học Trò, Phi Hành Gia.']]);

add('G1','G','Cài đặt','part','Âm thanh, ngôn ngữ, và cửa vào tài khoản, hộp thư, quyền riêng tư.',
`${bg(SCENE.yard,'filter:brightness(.55)')}${head('Cài đặt','B1')}<div class="bk col grow">${[['Nhạc nền',70],['Tiếng động',90]].map(a=>`<div class="cd"><div class="row btw"><b>${a[0]}</b><span>${a[1]}%</span></div><div style="margin-top:7px">${mt(a[1])}</div></div>`).join('')}${[['Giảm chuyển động','Tắt'],['Ngôn ngữ','Tiếng Việt'],['Tài khoản và bản lưu','›','K3'],['Khôi phục mua hàng','›','F4'],['Hộp thư','›','K6'],['Quyền riêng tư','›','K7']].map(a=>`<div class="cd row btw" style="min-height:44px" ${a[2]?t(a[2],a[0]):''}><b>${a[0]}</b><span>${a[1]}</span></div>`).join('')}</div>`);

const SECTIONS=[
 {k:'A',n:'Mở đầu',c:[0,1],r:0},{k:'B',n:'Sân nhà',c:[2,5],r:0},{k:'G',n:'Hệ thống',c:[6,6],r:0},
 {k:'C',n:'Core loop: chiến dịch',c:[0,6],r:1},{k:'D',n:'Chó mạnh lên',c:[7,12],r:1},
 {k:'E',n:'Đi tiếp khi kẹt',c:[0,1],r:2},{k:'F',n:'Bán vật phẩm',c:[2,4],r:2}];
/* Vòng lặp chính, vẽ nét đậm. */
const CORE=[['C2','C3'],['C3','C4'],['C4','C5'],['C5','D3'],['D3','C2']];
