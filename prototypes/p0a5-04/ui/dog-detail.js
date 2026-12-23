/* Static try-on for the profile only. Coordinates refer to the unmodified 128px
   portrait files; these are not moving battle/equipped animation sockets. */
(() => {
  'use strict';
  const art='art/generated-dogs/';
  // Indices are the cells in art/gear-fit-v2/manifest.json. The same 128px canvas
  // is registered to the exact profile art; no fetch(), body swap or blind scaling.
  const profiles=new Set(['vang','collie','milo','golden','dachshund','pug']);
  const itemIds=['red-collar','reed-collar','tin-collar','cloth-band','blue-band','guard-band','soft-paws','leather-paws','runner-paws','field-vest'];
  const slotLabels={collar:'Vòng cổ',band:'Khăn',vest:'Áo',paws:'Bọc chân'};
  const paintOrder=['vest','paws','band','collar'];
  const dimensions={hp:'Sức khỏe',power:'Lực đánh',speed:'Tốc độ',food:'Độ no'};
  const icons={
    hp:'<path d="M8 14 2.5 8.5a3.3 3.3 0 0 1 4.6-4.6L8 5l.9-1.1a3.3 3.3 0 0 1 4.6 4.6Z" fill="currentColor"/>',
    power:'<path d="m8 1 1.8 4.7L15 8l-5.2 2.3L8 15l-1.8-4.7L1 8l5.2-2.3Z" fill="currentColor"/>',
    speed:'<path d="m9 1-6 8h4l-1 6 7-9H9Z" fill="currentColor"/>',
    food:'<path d="M2 8h12c-.4 4-2.8 6-6 6s-5.6-2-6-6Zm2-2a2 2 0 1 1 4 0Zm4 0a2 2 0 1 1 4 0Z" fill="currentColor"/>',
  };
  function layers(id,worn){
    return paintOrder.map(slot=>{
      const g=worn.find(x=>x.slot===slot), index=itemIds.indexOf(g?.id);
      if(index<0)return '';
      const x=(index%5)*25, y=Math.floor(index/5)*100;
      return '<span aria-hidden="true" class="od-fitted-tile" data-fitted-gear="'+g.id+
        '" style="background-image:url(art/gear-fit-v2/'+id+'.png);background-position:'+x+'% '+y+'%"></span>';
    }).join('');
  }
  function loadout(worn){
    return '<details class="od-kit-zoom"><summary aria-label="Đổi cỡ xem trang bị"><span>Soi đồ</span><b>Thu nhỏ</b></summary></details>'+
      '<ul class="od-worn-kit" aria-label="Bốn vị trí trang bị">'+Object.entries(slotLabels).map(([slot,label])=>{
      const g=worn.find(x=>x.slot===slot&&itemIds.includes(x.id));
      return '<li class="'+(g?'has-gear':'no-gear')+'" aria-label="'+label+': '+(g?g.name:'Trống')+'">'+
        (g?'<img width="24" height="24" src="'+art+'gear/'+g.id+'.webp" alt="">':'<i aria-hidden="true"></i>')+
        '<span>'+label+'</span></li>';
    }).join('')+'</ul>';
  }
  function hero(id,name,breed,stateLabel,worn=[],fallback=''){
    const fit=profiles.has(id);
    const main=fit?'<img class="od-detail-dog" width="128" height="128" alt="'+name+'" src="'+art+
      'portraits/'+id+'.webp">':fallback;
    return '<figure class="od-detail-hero"'+(fit?' data-profile-fit="'+id+'"':'')+'>'+
      '<div class="od-detail-stage"><div class="od-detail-drawing">'+main+
      (fit&&worn.length?'<div class="od-detail-gear-layers" aria-hidden="true">'+layers(id,worn)+'</div>':'')+
      '</div></div><figcaption>'+ (breed?'<strong>'+breed+'</strong>':'')+
      (stateLabel?'<span>'+stateLabel+'</span>':'')+'</figcaption></figure>';
  }
  function stats(food,current){
    const values=current?{hp:current.health,power:current.power,speed:current.speed,food:food+'/100'}:{food:food+'/100'};
    return '<dl class="od-detail-stats" aria-label="Chỉ số của cún">'+Object.entries(values).map(([key,val])=>
      '<div data-stat="'+key+'"><svg aria-hidden="true" viewBox="0 0 16 16">'+icons[key]+'</svg><dt>'+dimensions[key]+'</dt><dd>'+val+'</dd></div>').join('')+'</dl>';
  }
  window.ODDogDetail=Object.freeze({hero,stats,loadout});
})();
