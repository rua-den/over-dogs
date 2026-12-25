'use strict';
(() => {
const $=id=>document.getElementById(id), dlg=$('nativeAudit'), data=NATIVE_AUDIT, urlByImage=new Map();
const create=(tag,txt)=>{const n=document.createElement(tag); if(txt!==undefined)n.textContent=txt; return n;};
const link=(txt,path)=>{const a=create('a',txt);a.href=path;return a;};
const add=(id,txt)=>$(id).append(document.createTextNode(txt));
const issues=[...dlg.querySelectorAll('details[id]')].map(d=>d.id);
function openIssue(id){if(!issues.includes(id))return; if(!dlg.open)dlg.showModal();const issue=$(id);issue.open=true;issue.scrollIntoView({block:'start'});}
$('inspect').addEventListener('click',e=>{const b=e.target.closest('[data-audit-issue]');if(b)openIssue(b.dataset.auditIssue);});
$('openAudit').addEventListener('click',()=>dlg.showModal());
dlg.querySelectorAll('nav a').forEach(a=>a.addEventListener('click',e=>{e.preventDefault();$(a.hash.slice(1)).scrollIntoView({block:'start'});}));
dlg.querySelectorAll('[data-audit-frame]').forEach(b=>b.addEventListener('click',()=>{dlg.close();document.querySelector('#layers [data-go="'+b.dataset.auditFrame+'"]')?.click();}));
const total=data.dogs.length*data.items.length, fitted=data.dogs.reduce((s,d)=>s+Object.keys(d.layers).length,0);
add('artOpen',(total-fitted)+'/'+total+' cặp chưa có PNG trên thân. Không tính là đã sửa bởi UX-001.');
add('auditCount',data.dogs.length+' chó Godot × '+data.items.length+' món; '+fitted+'/'+total+' cặp có PNG đúng danh tính. Danh mục HTML cũ không phải roster playable.');
data.dogs.forEach(d=>{const o=create('option',d.name+' · '+d.breed);o.value=d.id;$('auditDog').append(o);});
function draw(){const d=data.dogs.find(x=>x.id===$('auditDog').value), rows=$('auditRows'), head=$('auditDogHeading');rows.replaceChildren();head.replaceChildren();
 if(d.portrait){const img=create('img');img.src=d.portrait;img.alt='Chân dung '+d.name;img.width=48;img.height=48;head.append(img);}
 head.append(create('b',d.name+' · '+Object.keys(d.layers).length+'/'+data.items.length+' lớp mặc'));
 data.items.forEach(item=>{const tr=create('tr');tr.append(create('th',item.name));const a=create('td'),b=create('td');
 a.append(item.icon?link(item.icon.endsWith('.svg')?'SVG tạm':'Icon',item.icon):'Thiếu icon');
 if(d.layers[item.id])b.append(link('Mở PNG',d.layers[item.id]));else {b.textContent='Thiếu';b.className='audit-badge';}tr.append(a,b);rows.append(tr);});}
$('auditDog').onchange=draw;draw();
for(const [label,script] of [['Đặt tên / cho ăn / vào trận đầu','intro'],['Sân / bát cơm / mở rương','home'],['Bản đồ / sáu chương','map'],['Tháp đèn / chọn tầng','tower'],['Tháp / thưởng riêng','tower_reward'],['Danh sách đàn','dogs'],['Hồ sơ / lên cấp / bốn ô đồ','dog'],['Túi / mặc / cởi / thiếu tranh','bag'],['Xếp đội / chưa đủ cún','team'],['Đón cún / nhận thưởng','reward'],['Ảnh của đàn / lưu ảnh','photo'],['Cài đặt / xác nhận xóa','settings'],['Trận / sắp ô / đang đánh / kết quả','battle'],['Đo khung hình (debug)','bench']]){
 const path=['battle','bench'].includes(script)?'../../game/ui/'+script+'_screen.gd':'../../game/ui/screens/'+script+'.gd';
 const li=create('li');li.append(link(label,path),' · chưa duyệt PNG');$('auditStates').append(li);}
const run=data.run8;$('artRun8').append(run?link('Vàng Run 8 hướng',run):'Vàng Run 8 hướng: chờ gói art');
dlg.querySelectorAll('[data-photo]').forEach(input=>input.onchange=()=>{const image=$(input.dataset.photo);if(urlByImage.has(image))URL.revokeObjectURL(urlByImage.get(image));const file=input.files[0];if(!file||file.type!=='image/png'){image.hidden=true;image.removeAttribute('src');return;}const url=URL.createObjectURL(file);urlByImage.set(image,url);image.src=url;image.hidden=false;});
openIssue(location.hash.slice(1));
})();
