'use strict';
/* Preloads the actual first-screen assets. Battle, album and less common states load on demand. */
(() => {
  const assets = [
    'assets/scenes.webp','assets/yard.webp','assets/dogs/vang-down.webp',
    'assets/ui/od-button-cta-normal_v001.png','assets/ui/od-button-sand-normal_v001.png',
    'assets/ui/od-box-slab_v001.png','assets/ui/od-box-brand_v001.png',
    'assets/ui/od-icon-paw_v001.png','assets/ui/od-icon-rice_v001.png','assets/ui/od-prop-feed-bowl_v001.png',
  ];
  const boot=document.querySelector('#boot'),app=document.querySelector('#app');
  const p=document.querySelector('#boot-progress'),note=document.querySelector('#boot-note'),retry=document.querySelector('#boot-retry');
  p.max=assets.length;
  let resolve, attempt=0;
  window.OverDogsBootReady=new Promise(r=>{resolve=r});
  async function preload(){
    const current=++attempt;
    const start=performance.now();
    p.value=0; retry.hidden=true; note.textContent='Đang mở cổng tre…';
    const counts=await Promise.all(assets.map(path=>new Promise(done=>{
      const image=new Image();let ended=false;
      const finish=ok=>{if(ended)return;ended=true;clearTimeout(timer);if(current===attempt&&ok)p.value+=1;done(ok)};
      const timer=setTimeout(()=>finish(false),8000);
      image.onload=()=>finish(true);
      image.onerror=()=>finish(false);
      image.src=attempt===1?path:path+'?retry='+attempt;
    })));
    if(current!==attempt)return;
    const elapsed=performance.now()-start;
    if(elapsed<520&&!matchMedia('(prefers-reduced-motion: reduce)').matches)await new Promise(r=>setTimeout(r,520-elapsed));
    if(counts.some(ok=>!ok)){
      note.textContent='Chưa tải được hết hình. Kiểm tra mạng rồi thử lại.';retry.hidden=false;retry.focus();return;
    }
    if(!window.OverDogsArtSet||!window.OverDogsBattle){
      note.textContent='Chưa tải được trò chơi. Thử mở lại.';retry.hidden=false;retry.onclick=()=>location.reload();return;
    }
    app.inert=false;boot.hidden=true;resolve();
  }
  retry.onclick=preload;
  preload();
})();
