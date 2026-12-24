'use strict';
(() => {
const $=id=>document.getElementById(id), PX=520, PY=1080, X0=80, Y0=110, W=360, H=640;
const canvas=$('canvas'),world=$('world'),frames=$('frames'),edges=$('edges'),inspect=$('inspect'),layers=$('layers');
const STATUS={have:'Đã có trong bản chơi',part:'Có một phần, thiết kế lại',new:'Mới thiết kế',later:'Vẽ trước, làm sau'};
S.forEach(s=>{if(typeof s.html==='function')s.html=s.html();});
const byId=new Map(S.map(s=>[s.id,s]));
const gx=c=>X0+c*PX, gy=r=>Y0+r*PY;
for(const sec of SECTIONS)S.filter(s=>s.sec===sec.k).forEach((s,i)=>{s.c=sec.c[0]+i;s.r=sec.r;s.x=gx(s.c);s.y=gy(s.r);s.w=W;s.h=H;});
for(const b of BOARDS){b.x=gx(b.c);b.y=gy(b.r);byId.set(b.id,b);}

$('sections').innerHTML=SECTIONS.map(s=>`<div class="section" style="left:${gx(s.c[0])-34}px;top:${gy(s.r)-54}px;width:${(s.c[1]-s.c[0])*PX+W+68}px;height:${H+90}px"><b>${s.n}</b></div>`).join('');
frames.innerHTML=S.map(s=>`<div class="frame" data-id="${s.id}" style="left:${s.x}px;top:${s.y}px"><div class="cap"><i class="st ${s.status}"></i>${s.id} ${s.name}</div><div class="ph ${s.cls||''}">${s.html}</div>${s.gaps.map((g,i)=>`<span class="pin" style="left:${g[0]}px;top:${g[1]}px">${i+1}</span>`).join('')}</div>`).join('')
 +BOARDS.map(b=>`<div class="bd" data-id="${b.id}" style="left:${b.x}px;top:${b.y}px;width:${b.w}px;height:${b.h}px;padding:32px 36px">${b.html()}</div>`).join('');

/* ---- Bảng mặc đồ: đổi món, chỉ chạy hoạt ảnh khi nhìn đủ gần ---- */
const wearEl=frames.querySelector('.wear');paintWear(wearEl);
wearEl.addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;
  if(b.dataset.slot)worn[b.dataset.slot]=b.dataset.wear||null;
  else{const i=b.dataset.fashion,g=['nonla','len','tet'].includes(i)?['nonla','len','tet']:i==='kinh'?['kinh']:['ran','no'],had=fashion.includes(i);fashion=fashion.filter(x=>!g.includes(x));if(!had)fashion.push(i);}
  paintWear(wearEl);});
setInterval(()=>{const r=wearEl.getBoundingClientRect();wearEl.classList.toggle('on',r.width>500&&r.bottom>0&&r.right>0&&r.top<innerHeight&&r.left<innerWidth);},400);

/* ---- Đường nối, đo từ vị trí nút thật ---- */
const isCore=(a,b)=>CORE.some(e=>e[0]===a&&e[1]===b), links=[];
frames.querySelectorAll('.frame').forEach(f=>{
  const from=f.dataset.id,seen=new Set(),o=f.getBoundingClientRect();
  f.querySelectorAll('[data-to]').forEach(h=>{
    const to=h.dataset.to,quiet=h.hasAttribute('data-quiet');if(to===from)return;
    const r=h.getBoundingClientRect(),s=byId.get(from);
    const l={from,to,label:h.dataset.label,quiet,x:s.x+r.left-o.left+r.width/2,y:s.y+r.top-o.top+r.height/2,right:s.x+r.right-o.left};
    if(!quiet&&!seen.has(to)){seen.add(to);l.draw=true;l.core=isCore(from,to);}
    links.push(l);
  });
});
for(const [a,b,label,like] of EXTRA){const l=links.find(x=>x.from===a&&x.to===like);links.push({...l,to:b,label,draw:true,core:false});}
function round(pts,r=26){
  let d=`M${pts[0]}`;
  for(let i=1;i<pts.length-1;i++){const [a,b,c]=[pts[i-1],pts[i],pts[i+1]],k=(p,q)=>{const L=Math.hypot(q[0]-p[0],q[1]-p[1])||1,m=Math.min(r,L/2)/L;return [p[0]+(q[0]-p[0])*m,p[1]+(q[1]-p[1])*m];};d+=`L${k(b,a)}Q${b} ${k(b,c)}`;}
  return d+`L${pts[pts.length-1]}`;
}
const lane={};const slot=(k,n)=>{lane[k]=(lane[k]??-1)+1;return lane[k]%n;};
let svg='<defs>'+[['a','#0a7be0',22],['ac','#e8482f',34]].map(m=>`<marker id="${m[0]}" viewBox="0 0 10 10" refX="9" refY="5" markerUnits="userSpaceOnUse" markerWidth="${m[2]}" markerHeight="${m[2]}" orient="auto"><path d="M0 0 10 5 0 10z" fill="${m[1]}"/></marker>`).join('')+'</defs>';
links.filter(l=>l.draw).forEach(l=>{
  const a=byId.get(l.from),b=byId.get(l.to);let pts;
  if(a.r===b.r&&b.c===a.c+1){pts=null;const tx=b.x-4,ty=Math.min(b.y+H-60,Math.max(b.y+60,l.y)),m=(l.right+tx)/2;l.d=`M${l.right} ${l.y}C${Math.max(m,a.x+W+40)} ${l.y} ${b.x-70} ${ty} ${tx} ${ty}`;}
  else{
    const side=a.x+W+42+slot('v'+a.c+a.r,9)*11, down=b.r>a.r||b.r===a.r;
    // Cùng hàng: vòng dưới. Khác hàng: đi trong rãnh sát hàng đích.
    const gy2=b.r===a.r?a.y+H+62+slot('u'+a.r,12)*13:b.r>a.r?b.y-250+slot('d'+b.r,10)*13:b.y+H+62+slot('u'+b.r,12)*13;
    const tx=b.x+W*(.3+.5*((slot('t'+b.id,5)+.5)/5)), ty=b.r===a.r?b.y+H+4:b.r>a.r?b.y-4:b.y+H+4;
    pts=[[l.right,l.y],[side,l.y],[side,gy2],[tx,gy2],[tx,ty]];l.d=round(pts);
  }
  const c=l.core?' core':'',dt=`data-f="${l.from}" data-t="${l.to}"`;
  l.svg=`<path class="edge${c}" ${dt} d="${l.d}" marker-end="url(#${l.core?'ac':'a'})"/><circle class="dot${c}" ${dt} cx="${l.right}" cy="${l.y}" r="${l.core?9:6}"/>`;
});
edges.innerHTML=svg+links.filter(l=>l.svg).sort((a,b)=>(a.core?1:0)-(b.core?1:0)).map(l=>l.svg).join('');

/* ---- Danh sách màn ---- */
layers.innerHTML='<h2>Tổng kết</h2>'+BOARDS.map(b=>`<button data-go="${b.id}"><span>${b.name}</span></button>`).join('')+
 ['A','B','C','D','E','F','P','W','K','G'].map(k=>{const s=SECTIONS.find(x=>x.k===k);return `<h2>${s.n}</h2>`+S.filter(f=>f.sec===k).map(f=>`<button data-go="${f.id}" title="${STATUS[f.status]}"><i class="st ${f.status}"></i><span>${f.name}</span></button>`).join('');}).join('');

/* ---- Bảng chi tiết ---- */
let sel=null;
const count=k=>S.filter(s=>s.status===k).length, gapN=k=>S.reduce((n,s)=>n+s.gaps.filter(g=>g[2]===k).length,0);
function overview(){return `<h1>Toàn bộ game trên một canvas</h1><p>${S.length} màn. Bấm một màn để xem mục đích, đường đi và chỗ thiếu.</p>
 <ul class="legend"><li><i class="st have"></i>${count('have')} màn đã có trong bản chơi</li><li><i class="st part"></i>${count('part')} màn có một phần, thiết kế lại</li><li><i class="st new"></i>${count('new')} màn mới</li><li><i class="st later"></i>${count('later')} màn vẽ trước, làm sau</li></ul>
 <h2>Đọc đường nối</h2><ul class="legend"><li><i class="sw core"></i>Core loop, vòng lặp chính</li><li><i class="sw flow"></i>Đường đi khác</li><li><i class="sw gap"></i>Chỗ thiếu: ${gapN('Loop')} về core loop, ${gapN('Tranh')} về tranh</li></ul>
 <h2>Nên xem trước</h2><ul>${[['H','Game khác gì người ta'],['DO','Đứng, chạy, 4 hướng'],['T','Dùng gì, khi nào'],['L','8 lỗ hổng của core loop'],['W1','Đích đến: vũ trụ'],['D3','Mắt xích đang gãy'],['M','Tranh nào vẽ trước']].map(a=>`<li><button class="go" data-go="${a[0]}"><span>${byId.get(a[0]).name}</span><small>${a[1]}</small></button></li>`).join('')}</ul>
 <h2>Di chuyển</h2><p>Kéo để di chuyển, Ctrl + lăn chuột để phóng to, phím 0 để xem tất cả, Esc để bỏ chọn.</p><p>Số liệu trên màn là dữ liệu mẫu, chưa cân bằng.</p>`;}
const nativeCards={
 P4:['NATIVE-CANDIDATE-078','Tủ đồ: chọn đúng cún'], W7:['NATIVE-CANDIDATE-078','Kết 78 và về sân'],
 C1:['NATIVE-MAP-060','Map 60'], C2:['NATIVE-MAP-060','Map 60'], C3:['NATIVE-BATTLE-060','Battle 60'],
 C4:['NATIVE-BATTLE-060','Battle 60'], C5:['NATIVE-EPILOGUE-060','Epilogue 60'], C6:['NATIVE-BATTLE-060','Battle 60'],
 E1:['NATIVE-TOWER-030','Tháp 30'], E2:['NATIVE-WEEKLY-001','Trùm tuần'],
 B1:['NATIVE-DAILY-001','Nhiệm vụ ngày'], B2:['NATIVE-DAILY-001','Rương/ngày'], B3:['NATIVE-DAILY-001','Nhiệm vụ ngày'],
 D5:['NATIVE-GEAR-BAP','Bắp Run'], D6:['NATIVE-GEAR-BAP','Bắp Run'], G1:['NATIVE-LOCALE-001','Việt / English'], F1:['NATIVE-SHOP-001','Đổi vật phẩm']
};
function detail(s){
  if(!s.html||!s.status)return `<h1>${s.name}</h1><p>${s.why}</p><button class="go" data-go=""><span>Về tổng quan</span></button>`;
  const out=[...new Map(links.filter(l=>l.from===s.id).map(l=>[l.to,l])).values()], inn=[...new Set(links.filter(l=>l.to===s.id).map(l=>l.from))];
  const item=(id,lab)=>`<li><button class="go" data-go="${id}"><span>${byId.get(id).name}</span><small>${lab||id}</small></button></li>`;
  return `<h1>${s.name}</h1><div class="stl"><i class="st ${s.status}"></i>${s.id} · ${STATUS[s.status]}</div><p>${s.why}</p>
  ${['D1','C3'].includes(s.id)?'<p><button type="button" data-audit-issue="UX-003">Audit Godot · UX-003</button></p>':''}${['B1','B2'].includes(s.id)?'<p><button type="button" data-audit-issue="UX-004">Audit Godot · UX-004</button></p>':''}${['C5','C6'].includes(s.id)?'<p><button type="button" data-audit-issue="UX-005">Audit Godot · UX-005</button></p>':''}${['C4','C6'].includes(s.id)?'<p><button type="button" data-audit-issue="UX-BATTLE-018">Audit Godot · UX-BATTLE-018</button></p>':''}${s.id==='D2'?'<p><button type="button" data-audit-issue="UX-002">Audit Godot · UX-002</button></p>':''}${['D5','D6','P4'].includes(s.id)?'<p><button type="button" data-audit-issue="UX-001">Audit Godot · UX-001 / ART-001</button></p>':''} ${nativeCards[s.id]?`<p><button type="button" data-audit-issue="${nativeCards[s.id][0]}">Native audit · ${nativeCards[s.id][1]}</button></p>`:''}<h2>Còn thiếu</h2>${s.gaps.length?`<ul>${s.gaps.map((g,i)=>`<li class="gp"><i>${i+1}</i><div><b>${g[2]==='Loop'?'Core loop':'Tranh'}: ${g[3]}</b>${g[4]}</div></li>`).join('')}</ul>`:'<p>Đủ để dựng với tranh và luật đang có.</p>'}
  <h2>Đi tới</h2><ul>${out.map(l=>item(l.to,l.label)).join('')||'<li>Không có</li>'}</ul><h2>Đến từ</h2><ul>${inn.map(i=>item(i)).join('')||'<li>Mở game lần đầu</li>'}</ul>`;
}
function select(id,fly,updateHash=true){
  sel=id?byId.get(id):null;
  document.querySelectorAll('.frame').forEach(f=>f.classList.toggle('sel',f.dataset.id===id));
  layers.querySelectorAll('button').forEach(b=>b.setAttribute('aria-current',b.dataset.go===id));
  const touched=sel&&sel.status;world.classList.toggle('hassel',!!touched);
  edges.querySelectorAll('.edge,.dot').forEach(e=>e.classList.toggle('on',!!touched&&(e.dataset.f===id||e.dataset.t===id)));
  inspect.innerHTML=sel?detail(sel):overview();inspect.scrollTop=0;
  if(updateHash)history.replaceState(null,'',id?'#'+id:location.pathname+location.search);
  if(fly&&sel)fit(sel,true);
}

/* ---- Kéo và phóng ---- */
let z=.2,tx=0,ty=0;
function paint(){
  world.style.transform=`translate(${tx}px,${ty}px) scale(${z})`;
  world.style.setProperty('--k',Math.min(6,1/z));world.style.setProperty('--kc',Math.min(3.6,Math.max(1,1/z)));
  $('zFit').textContent=Math.round(z*100)+'%';
}
function fit(b,smooth){
  const r=canvas.getBoundingClientRect(),all=!b,box=b||{x:20,y:-20,w:8310,h:8150},p=all?14:50;
  z=Math.min((r.width-p*2)/box.w,(r.height-p*2)/box.h,1.4);tx=(r.width-box.w*z)/2-box.x*z;ty=(r.height-box.h*z)/2-box.y*z;
  if(smooth&&!matchMedia('(prefers-reduced-motion:reduce)').matches){world.style.transition='transform .35s ease-out';setTimeout(()=>world.style.transition='',380);}
  paint();
}
function zoomAt(f,cx,cy){const n=Math.min(3,Math.max(.06,z*f));tx=cx-(cx-tx)*n/z;ty=cy-(cy-ty)*n/z;z=n;paint();}
const mid=f=>{const r=canvas.getBoundingClientRect();zoomAt(f,r.width/2,r.height/2);};
canvas.addEventListener('wheel',e=>{e.preventDefault();const r=canvas.getBoundingClientRect();if(e.ctrlKey||e.metaKey)zoomAt(Math.exp(-e.deltaY*(Math.abs(e.deltaY)<40?.01:.0025)),e.clientX-r.left,e.clientY-r.top);else{tx-=e.shiftKey?e.deltaY:e.deltaX;ty-=e.shiftKey?0:e.deltaY;paint();}},{passive:false});
const ptr=new Map();let moved=0,down=null;
canvas.addEventListener('pointerdown',e=>{ptr.set(e.pointerId,[e.clientX,e.clientY]);if(ptr.size===1){moved=0;down=e.target;}});
window.addEventListener('pointermove',e=>{
  const p=ptr.get(e.pointerId);if(!p)return;const before=[...ptr.values()].map(v=>[...v]);
  const dx=e.clientX-p[0],dy=e.clientY-p[1];moved+=Math.abs(dx)+Math.abs(dy);ptr.set(e.pointerId,[e.clientX,e.clientY]);
  if(moved>5)canvas.classList.add('drag');
  if(ptr.size===2){const now=[...ptr.values()],d=v=>Math.hypot(v[0][0]-v[1][0],v[0][1]-v[1][1])||1,r=canvas.getBoundingClientRect();tx+=dx/2;ty+=dy/2;zoomAt(d(now)/d(before),(now[0][0]+now[1][0])/2-r.left,(now[0][1]+now[1][1])/2-r.top);}
  else{tx+=dx;ty+=dy;paint();}
});
const release=e=>{if(!ptr.delete(e.pointerId))return;if(ptr.size)return;canvas.classList.remove('drag');
  if(e.type==='pointerup'&&moved<=5&&down){const j=down.closest('[data-jump]');if(j)return select(j.dataset.jump,true);const f=down.closest('[data-id]');select(f?f.dataset.id:null);}down=null;};
window.addEventListener('pointerup',release);window.addEventListener('pointercancel',release);
canvas.addEventListener('dblclick',e=>{const f=e.target.closest('[data-id]');if(f)select(f.dataset.id,true);});
/* Nút trong bảng core loop vẫn dùng được bằng bàn phím (detail 0). */
canvas.addEventListener('click',e=>{const j=e.target.closest('[data-jump]');if(j&&e.detail===0)select(j.dataset.jump,true);});
$('zIn').onclick=()=>mid(1.3);$('zOut').onclick=()=>mid(1/1.3);$('zFit').onclick=()=>fit(null,true);
document.addEventListener('click',e=>{const b=e.target.closest('[data-go]');if(!b)return;layers.classList.remove('open');$('toggleLayers').setAttribute('aria-expanded',false);if(b.dataset.go)select(b.dataset.go,true);else{select(null);fit(null,true);}});
for(const [id,cls] of [['tCore','nocore'],['tFlow','noflow'],['tGap','nogap']])$(id).onclick=()=>{const on=$(id).getAttribute('aria-pressed')!=='true';$(id).setAttribute('aria-pressed',on);world.classList.toggle(cls,!on);};
$('toggleLayers').onclick=()=>$('toggleLayers').setAttribute('aria-expanded',layers.classList.toggle('open'));

/* ---- Bấm thử ---- */
const player=$('player');let trail=[];
function show(id){const s=byId.get(id);$('pName').textContent=s.id+' · '+s.name;$('pHost').innerHTML=`<div class="ph ${s.cls||''}">${s.html}</div>`;$('pBack').disabled=trail.length<2;scalePlayer();}
function scalePlayer(){const k=Math.min((innerHeight-72)/H,(innerWidth-16)/W,1.5);$('pHost').style.transform=`scale(${k})`;}
function openPlayer(){trail=[sel&&sel.status?sel.id:'A1'];player.hidden=false;show(trail[0]);$('pClose').focus();}
function closePlayer(){player.hidden=true;select(trail[trail.length-1],true);$('play').focus();}
$('play').onclick=openPlayer;$('pClose').onclick=closePlayer;$('pBack').onclick=()=>{if(trail.length>1){trail.pop();show(trail[trail.length-1]);}};
$('pHost').onclick=e=>{const h=e.target.closest('[data-to]');if(h){let to=h.dataset.to;if(to==='C5'){const m=[...trail].reverse().find(i=>['C2','A2','E1','E2','P3'].includes(i));to=m==='E1'?'E3':m==='E2'?'E4':to;}else if(to==='C2'&&h.hasAttribute('data-quiet')){const m=[...trail].reverse().find(i=>['C2','E1','E2','P3'].includes(i));if(m)to=m;}trail.push(to);show(to);}};
addEventListener('keydown',e=>{
  if(document.getElementById('nativeAudit')?.open)return;
  if(!player.hidden){if(e.key==='Escape')closePlayer();return;}
  if(e.ctrlKey||e.metaKey||e.altKey)return;
  if(e.key==='0')fit(null,true);else if(e.key==='+'||e.key==='=')mid(1.3);else if(e.key==='-')mid(1/1.3);else if(e.key==='Escape')select(null);
  else if(document.activeElement===canvas&&e.key.startsWith('Arrow')){const d={ArrowLeft:[80,0],ArrowRight:[-80,0],ArrowUp:[0,80],ArrowDown:[0,-80]}[e.key];tx+=d[0];ty+=d[1];paint();}
});
addEventListener('resize',()=>{if(!player.hidden)scalePlayer();else if(sel)fit(sel);else fit();});
const start=location.hash.slice(1);select(byId.has(start)?start:null,false,!document.getElementById(start)?.matches('#nativeAudit details'));sel?fit(sel):fit();
window.__map={links,screens:S};
})();
