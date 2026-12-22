/* Static try-on for the profile only. Coordinates refer to the unmodified 128px
   portrait files; these are not moving battle/equipped animation sockets. */
(() => {
  'use strict';
  const art='art/generated-dogs/';
  const slots={
    vang:{neck:[85,78,14],body:[35,71,31,26],feet:[[27,111],[78,112]]},
    collie:{neck:[91,56,12],body:[36,54,39,31],feet:[[37,104],[86,106]]},
    milo:{neck:[85,88,12],body:[34,76,44,19],feet:[[25,105],[79,108]]},
    golden:{neck:[92,64,13],body:[39,57,39,27],feet:[[35,104],[85,105]]},
    dachshund:{neck:[89,66,10],body:[33,66,44,28],feet:[[25,106],[82,106]]},
    pug:{neck:[92,79,12],body:[43,73,39,27],feet:[[34,109],[85,111]]},
  };
  const palette={
    'red-collar':['#b93f32','#f3b661'],'reed-collar':['#ac711d','#f2cb77'],'tin-collar':['#7b8180','#f3e1b2'],
    'cloth-band':['#dfc68a','#fff4c3'],'blue-band':['#266398','#addfea'],'guard-band':['#a73b42','#f6ba59'],
    'soft-paws':['#6b8034','#d2d588'],'leather-paws':['#86451d','#efb169'],'runner-paws':['#166a7a','#abdee1'],
    'field-vest':['#526736','#ece1a0'],
  };
  const dimensions={hp:'Sức khỏe',power:'Lực đánh',speed:'Tốc độ',food:'Độ no'};
  const icons={
    hp:'<path d="M8 14 2.5 8.5a3.3 3.3 0 0 1 4.6-4.6L8 5l.9-1.1a3.3 3.3 0 0 1 4.6 4.6Z" fill="currentColor"/>',
    power:'<path d="m8 1 1.8 4.7L15 8l-5.2 2.3L8 15l-1.8-4.7L1 8l5.2-2.3Z" fill="currentColor"/>',
    speed:'<path d="m9 1-6 8h4l-1 6 7-9H9Z" fill="currentColor"/>',
    food:'<path d="M2 8h12c-.4 4-2.8 6-6 6s-5.6-2-6-6Zm2-2a2 2 0 1 1 4 0Zm4 0a2 2 0 1 1 4 0Z" fill="currentColor"/>',
  };
  function layers(id,worn){
    const a=slots[id];
    const order=['vest','paws','collar','band'];
    return order.map(slot=>{
      const g=worn.find(x=>x.slot===slot), colors=palette[g?.id];
      if(!g||!colors)return '';
      // Model the front surface against anatomical anchors. Blue cloth is a
      // triangle, boots wrap paws, a vest covers torso, and a ring hugs neck.
      const [fill,trim]=colors,[x,y,w]=a.neck;
      let shape='';
      if(slot==='collar'){
        if(g.id==='red-collar'&&(id==='milo'||id==='collie'))return '';
        shape='<path d="M'+(x-w)+' '+(y-4)+' Q'+(x-4)+' '+(y+7)+' '+(x+w)+' '+y+' l-1 -5 q-'+w+' 7 -'+(w*2-1)+' -5Z" fill="'+fill+'" stroke="#33291c" stroke-width="1.2"/>'+
            '<circle cx="'+(x+5)+'" cy="'+(y+4)+'" r="3.5" fill="'+trim+'" stroke="#684827"/>';
      }else if(slot==='band'){
        shape='<path d="M'+(x-w+1)+' '+(y-1)+' Q'+x+' '+(y+8)+' '+(x+w-1)+' '+(y+1)+' L'+(x+9)+' '+(y+4)+' Q'+(x+8)+' '+(y+12)+' '+(x+3)+' '+(y+15)+'Z" fill="'+fill+'" stroke="#47372a" stroke-width="1.2"/>'+
            '<path d="M'+(x-7)+' '+(y+3)+' L'+(x+3)+' '+(y+12)+' l4 -4" fill="none" stroke="'+trim+'" stroke-width="1.5"/>';
      }else if(slot==='paws'){
        shape=a.feet.map(([fx,fy])=>'<path d="M'+(fx-4)+' '+(fy-5)+'q5 2 9 0l2 8q-6 4 -14 1Z" fill="'+fill+'" stroke="#36291b" stroke-width="1.2"/><path d="M'+(fx-4)+' '+(fy-3)+' q5 2 9 0" stroke="'+trim+'" fill="none" stroke-width="1.5"/>').join('');
      }else {
        const [bx,by,bw,bh]=a.body;
        shape='<path d="M'+bx+' '+(by+5)+' Q'+(bx+17)+' '+(by-2)+' '+(bx+bw)+' '+(by+4)+' L'+(bx+bw-3)+' '+(by+bh)+' Q'+(bx+15)+' '+(by+bh+3)+' '+(bx+1)+' '+(by+bh-4)+'Z" fill="'+fill+'" stroke="#303725" stroke-width="1.5"/>'+
            '<path d="M'+(bx+8)+' '+(by+5)+' v'+(bh-8)+' M'+(bx+bw-6)+' '+(by+5)+' l-2 '+(bh-7)+'" stroke="'+trim+'" fill="none" stroke-width="1.4"/><circle cx="'+(bx+17)+'" cy="'+(by+11)+'" r="2.4" fill="'+trim+'"/>';
      }
      return '<g data-fitted-gear="'+g.id+'">'+shape+'</g>';
    }).join('');
  }
  function hero(id,name,breed,stateLabel,worn=[],fallback=''){
    const fit=slots[id], baked=fit&&(id==='milo'||id==='collie')&&worn.some(g=>g.id==='red-collar');
    const main=fit?'<img class="od-detail-dog" width="128" height="128" alt="'+name+'" src="'+art+
      (baked?'pose/'+id+'-red-collar-fit.webp':'portraits/'+id+'.webp')+'"'+(baked?' data-fitted-gear="red-collar"':'')+'>':fallback;
    return '<figure class="od-detail-hero"'+(fit?' data-profile-fit="'+id+'"':'')+'>'+
      '<div class="od-detail-stage"><div class="od-detail-drawing">'+main+
      (fit&&worn.length?'<svg class="od-detail-gear-layers" aria-hidden="true" viewBox="0 0 128 128">'+layers(id,worn)+'</svg>':'')+
      '</div></div><figcaption>'+ (breed?'<strong>'+breed+'</strong>':'')+
      (stateLabel?'<span>'+stateLabel+'</span>':'')+'</figcaption></figure>';
  }
  function stats(food,current){
    const values=current?{hp:current.health,power:current.power,speed:current.speed,food:food+'/100'}:{food:food+'/100'};
    return '<dl class="od-detail-stats" aria-label="Chỉ số của cún">'+Object.entries(values).map(([key,val])=>
      '<div data-stat="'+key+'"><svg aria-hidden="true" viewBox="0 0 16 16">'+icons[key]+'</svg><dt>'+dimensions[key]+'</dt><dd>'+val+'</dd></div>').join('')+'</dl>';
  }
  window.ODDogDetail=Object.freeze({hero,stats});
})();
