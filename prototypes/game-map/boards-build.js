'use strict';
/* Hai bảng: mặc đồ (lớp thật của repo, chạy từng khung) và công nghệ. */
const ART4='../p0a5-04/art/';
const GDOG=[['vang','Vàng','vang','battle-idle-v1/vang-battle.png','run-v2/vang-battle.png'],['milo','Milo','milo','roster-v003/atlas/milo/idle.png','run-v2/milo.png'],['collie','Mực','collie','roster-v003/atlas/lab/border-collie.png','run/border-collie.webp'],
 ['golden','Bắp','golden','roster-v003/atlas/lab/golden-retriever.png','run/golden-retriever.webp'],['lap','Lạp Xưởng','dachshund','battle-idle-v1/dachshund.png','run/dachshund.webp'],['pug','Bánh Bao','pug','battle-idle-v1/pug.png','run/pug.webp']];
GDOG[1][4]='../../p0a5-03/milo256.png'; /* đúng tờ mà lớp đồ của Milo được vẽ khớp */
const DIRS=['Trước','Trái','Phải','Sau'];
const GSLOT=[['collar','Vòng cổ',[['red-collar','Vòng đỏ'],['reed-collar','Vòng cói'],['tin-collar','Vòng thiếc']]],['band','Khăn',[['cloth-band','Khăn vải'],['blue-band','Khăn xanh'],['guard-band','Đai giữ cổng']]],['paws','Giày',[['soft-paws','Giày mềm'],['leather-paws','Giày da'],['runner-paws','Giày chạy']]],['vest','Áo',[['field-vest','Áo đồng']]]];
const worn={collar:null,band:'blue-band',paws:'leather-paws',vest:'field-vest'};
let fashion=['nonla','ran'];
/* Điểm neo của Vàng, đo tay trên ô 128px. Mỗi khung: đầu x,y | mắt x,y | cổ x,y. Hàng: trước, trái, phải, sau. */
const VA={idle:[[[64,43,64,59,64,84],[64,46,64,62,64,84]],[[47,42,39,58,41,84],[49,45,41,60,41,84]],[[81,42,89,58,87,84],[79,45,87,60,87,84]],[[64,44,0,0,64,66],[64,47,0,0,64,68]]],
 run:[[[64,51,64,65,64,87],[64,54,64,68,64,90],[64,49,64,63,64,85],[65,49,65,63,65,85]],[[46,53,33,70,43,91],[47,52,35,70,44,92],[51,46,41,62,49,84],[48,43,36,58,43,80]],[[82,52,95,68,85,90],[79,48,91,65,81,88],[78,42,89,58,80,82],[80,42,92,58,83,82]],[[64,38,0,0,64,60],[64,44,0,0,64,66],[64,42,0,0,64,64],[64,44,0,0,64,66]]]};
const fashionSheet=(mode,items)=>{const rows=VA[mode],n=rows[0].length;let g='';
 rows.forEach((fr,d)=>fr.forEach((a,k)=>{const side=d===1||d===2,tilt=d===1?6:d===2?-6:0,hw=side?22:25;let s='';
  for(const i of items){
   if(i==='nonla'||i==='len'||i==='tet')s+=`<g transform="rotate(${tilt} ${a[0]} ${a[1]})">${WEAR[i]([a[0],a[1],hw])}</g>`;
   else if(i==='kinh'){if(d===0)s+=WEAR.kinh(0,[a[2],a[3],17]);else if(side){const f=d===1?-1:1;s+=`<path ${P} fill="#1d2430" d="M${a[2]-f*5} ${a[3]-4}h${f*13}v5q${-f*2} 5 ${-f*7} 5t${-f*6}-5z"/><path ${P} fill="none" d="M${a[2]-f*5} ${a[3]-3}l${-f*13} -1"/>`;}}
   else if(d===3)s+=`<path ${P} fill="${i==='ran'?'#f7f1e2':'#e0573f'}" d="M${a[4]-19} ${a[5]-5}Q${a[4]} ${a[5]+1} ${a[4]+19} ${a[5]-5}v4Q${a[4]} ${a[5]+5} ${a[4]-19} ${a[5]-1}z"/>`;
   else s+=WEAR[i](0,0,[a[4],a[5],side?15:17]);
  }
  g+=`<svg x="${k*128}" y="${d*128}" width="128" height="128" viewBox="0 0 128 128">${s}</svg>`;}));
 return `url("data:image/svg+xml,${encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" width="${n*256}" height="1024" viewBox="0 0 ${n*128} 512">${g}</svg>`)}")`;};
const cellOf=(cls,mode,d,k)=>`<i class="wc ${mode} ${cls}" data-k="${k}" data-d="${d}"></i>`;
const paintWear=root=>{
 root.querySelectorAll('.wc.g').forEach(e=>{const D=GDOG[+e.dataset.k],m=e.classList.contains('run')?'run':'idle';const ls=['collar','band','paws','vest'].filter(s=>worn[s]).map(s=>`url(${ART4}gear-${D[2]}-${m}-v1/${worn[s]}.png)`);e.style.backgroundImage=[...ls,`url(${ART4}${D[m==='run'?4:3]})`].join(',');e.style.backgroundPositionY=+e.dataset.d/3*100+'%';});
 const sh={idle:fashionSheet('idle',fashion),run:fashionSheet('run',fashion)};
 root.querySelectorAll('.wc.f').forEach(e=>{const m=e.classList.contains('run')?'run':'idle';e.style.backgroundImage=`${sh[m]},url(${ART4}${GDOG[0][m==='run'?4:3]})`;e.style.backgroundPositionY=+e.dataset.d/3*100+'%';});
 root.querySelectorAll('[data-wear]').forEach(b=>b.setAttribute('aria-pressed',worn[b.dataset.slot]===(b.dataset.wear||null)));
 root.querySelectorAll('[data-fashion]').forEach(b=>b.setAttribute('aria-pressed',fashion.includes(b.dataset.fashion)));
};
const okTag=(k,t)=>`<b class="tagx ${k}">${t}</b>`;
const wearBoard=()=>`<div class="wear"><h2>Các dạng khi cún mặc đồ</h2><p class="lead">Lớp đồ thật trong repo, đang chạy từng khung. Bấm món để thay cho cả 6 con.</p>
<div class="picks">${GSLOT.map(s=>`<div><b>${s[1]}</b><button data-slot="${s[0]}" data-wear="">Không</button>${s[2].map(i=>`<button data-slot="${s[0]}" data-wear="${i[0]}">${i[1]}</button>`).join('')}</div>`).join('')}</div>
<div class="wgrid"><span></span><b class="span4">Đứng thở</b><b class="span4">Chạy</b><span></span>${[...DIRS,...DIRS].map(d=>`<small>${d}</small>`).join('')}${GDOG.map((D,k)=>`<b class="nm">${D[1]}</b>${['idle','run'].map(m=>DIRS.map((_,d)=>cellOf('g',m,d,k)).join('')).join('')}`).join('')}</div>
<h3>Đồ thời trang mới, thử trên Vàng</h3><p class="lead">Bản phác, neo vào đầu, mắt, cổ ở cả 24 khung. Mũ và nơ cần tranh thật.</p>
<div class="picks"><div>${[['nonla','Nón lá'],['len','Mũ len'],['tet','Khăn đóng'],['kinh','Kính râm'],['ran','Khăn rằn'],['no','Nơ đỏ']].map(i=>`<button data-fashion="${i[0]}">${i[1]}</button>`).join('')}</div></div>
<div class="wgrid"><b class="nm">Vàng</b>${['idle','run'].map(m=>DIRS.map((_,d)=>cellOf('f',m,d,0)).join('')).join('')}</div>
<div class="wside"><h3>Dạng nào có, dạng nào thiếu</h3>${[['ok','Có','Ảnh hồ sơ mặc đồ','6 con, 10 món'],['ok','Có','Đứng thở, 4 hướng','6 con, 10 món'],['ok','Có','Chạy, 4 hướng','6 con, 10 món'],['mid','Phác','Mũ, kính, nơ','Mới thử trên Vàng'],['no','Thiếu','Ra đòn và tung chiêu','Chưa có cả dáng không mặc đồ'],['no','Thiếu','Trúng đòn, ngã','Chưa có cả dáng không mặc đồ'],['no','Thiếu','Ngồi, nằm, ăn mừng','Cần cho chụp ảnh và sàn diễn'],['no','Thiếu','6 cún còn lại của đợt đầu','Có dáng chạy, chưa có lớp đồ']].map(r=>`<div class="wr">${okTag(r[0],r[1])}<span><b>${r[2]}</b><br>${r[3]}</span></div>`).join('')}
<h3>Nên bán món nào trước</h3><div class="wr">${okTag('ok','Rẻ')}<span><b>Mũ, kính</b><br>Vẽ 4 hướng rồi neo. Điểm neo đo một lần, dùng cho mọi món sau</span></div><div class="wr">${okTag('no','Đắt')}<span><b>Áo, giày</b><br>Phải khớp từng khung: 24 khung mỗi cún, 12 cún là 288 khung cho một món</span></div>
<h3>Đồ đẹp và đồ chiến đấu</h3><p>Hai lớp riêng. Đồ đẹp che đồ chiến đấu, chỉ số vẫn tính. Có nút “hiện đồ chiến đấu”.</p></div></div>`;

const TECH=[
 ['Trong điện thoại','Chạy hết khi không có mạng',[['Engine','Godot 4.8, renderer Compatibility','now'],['Luật trận','GDScript có kiểu, tách khỏi hình ảnh','now'],['Màn hình và trận đấu','Scene của Godot, ảnh PNG từng khung','b0'],['Màn, cún, đồ, giá','Tệp dữ liệu JSON','b0'],['Bản lưu','Có phiên bản và bản dự phòng, sổ mua hàng riêng','b0'],['Âm thanh','Tệp OGG','b0'],['Đóng gói Android','Godot xuất APK/AAB','b0']]],
 ['Dịch vụ Google','Plugin Godot, nối vào khi tới bước bán',[['Mua hàng','godot-google-play-billing, thử sớm ở Bước 1','later'],['Đăng nhập, lưu mây','Play Games Services','later'],['Quảng cáo tự chọn xem','AdMob, chờ chốt độ tuổi người chơi','later'],['Đo người chơi, báo lỗi','Chưa chọn','open']]],
 ['Máy chủ','Làm sau, khi có đấu xóm và sàn diễn',[['API và dữ liệu','Tài khoản, bày trận quái, sàn diễn','later'],['Kiểm kết quả trận','Godot chạy không màn hình, đúng luật trận của game','later'],['Nơi đặt máy chủ','Chưa chọn','open']]],
 ['Công cụ làm game','Máy của mình, người chơi không thấy',[['Kiểm luật','Test viết bằng GDScript','now'],['Giống bản web','Cùng đội hình phải ra đúng từng đòn','now'],['Cân bằng','Máy mô phỏng trên đúng luật trận','b0'],['Tranh','Script Python cắt và khớp khung','now']]]];
const TST={now:'Đang dùng',b0:'Bước 1–2',later:'Làm sau',open:'Chưa chọn'};
const techBoard=()=>`<div class="tech"><h2>Công nghệ sẽ dùng</h2><p class="lead">Đã chọn Godot 4.8 và GDScript. Bản HTML hiện tại giữ làm tham chiếu.</p><div class="tcols">${TECH.map(c=>`<section><h3>${c[0]}</h3><p>${c[1]}</p>${c[2].map(r=>`<div class="tr"><span><b>${r[0]}</b><br>${r[1]}</span><b class="tagx ${r[2]}">${TST[r[2]]}</b></div>`).join('')}</section>`).join('')}</div>
<div class="tdec"><div><h3>Vì sao Godot</h3><p>Một engine làm game, chạy thẳng trên Android, không cần bọc trang web. Cùng một bộ luật trận GDScript dùng cho game, máy cân bằng và sau này là máy chủ kiểm kết quả.</p></div><div><h3>Phải chứng minh trên máy rẻ</h3><p>×4 trong 10 phút, tắt mở 20 lần. Đạt khi 95% khung hình không quá 33 ms và không mất bản lưu. Thử cả máy chip đồ họa Mali.</p></div><div class="warn"><h3>Còn để ngỏ</h3><p>Plugin mua hàng chưa thử với Godot 4.8. Chưa chọn công cụ đo người chơi, báo lỗi và nơi đặt máy chủ.</p></div></div></div>`;
BOARDS.splice(1,0,{id:'DO',name:'Bảng: cún mặc đồ',c:0,r:6,w:2380,h:1630,html:wearBoard,why:'Xem 6 con mặc đồ ở 4 hướng, lúc đứng và lúc chạy. Bấm món để thay.'},{id:'T',name:'Bảng: công nghệ',c:5,r:6,w:2500,h:960,html:techBoard,why:'Từng phần của game dùng gì, bước nào mới cần.'});
