/* The two existing courtyard run sheets. Switching/studying poses is preview-only. */
'use strict';
(() => {
  const scripts = document.currentScript.src;
  const clips = Object.freeze({
    na: {name:'Na', breed:'Chó cỏ Việt', src:new URL('../p0a5-03/na256.png',scripts).href},
    milo: {name:'Milo', breed:'Welsh Corgi Cardigan', src:new URL('art/run/milo.webp',scripts).href}
  });
  const dirs = ['Xuống','Trái','Phải','Lên'], frames=4, frameMs=100;
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  let dog='milo',direction=0,frame=0,paused=false,sprite=null,count=null,timer=0;
  function view(){return {...clips[dog],dog,direction,frame,dirs,frames,paused:paused||reduced.matches,reduced:reduced.matches}}
  function paint(){
    if(!sprite)return;
    sprite.style.backgroundImage='url('+JSON.stringify(clips[dog].src)+')';
    sprite.style.backgroundPosition=(frame*100/(frames-1))+'% '+(direction*100/(dirs.length-1))+'%';
    sprite.dataset.pose=String(frame);sprite.dataset.direction=String(direction);
    count.textContent='Khung '+(frame+1)+' / '+frames;
  }
  function stop(){clearTimeout(timer);timer=0}
  function schedule(){
    stop();if(!sprite||paused||reduced.matches||document.hidden)return;
    timer=setTimeout(()=>{timer=0;frame=(frame+1)%frames;paint();schedule()},frameMs);
  }
  function unmount(){stop();sprite=null;count=null}
  function reset(){unmount();dog='milo';direction=0;frame=0;paused=false}
  function setDog(id){if(!Object.hasOwn(clips,id))return;dog=id;frame=0;paint();schedule()}
  function setDir(index){if(!Number.isInteger(index)||index<0||index>=dirs.length)return;direction=index;frame=0;paint();schedule()}
  function step(){paused=true;stop();frame=(frame+1)%frames;paint()}
  function toggle(){if(reduced.matches)return;paused=!paused;schedule()}
  // Re-render controls when a system preference changes while the sheet is open.
  reduced.addEventListener('change',()=>{if(sprite)window.dispatchEvent(new Event('od-motion-preference'))});
  document.addEventListener('visibilitychange',schedule);
  window.ODMotionPreview=Object.freeze({view,reset,setDog,setDir,step,toggle,unmount,
    mount(el,label){unmount();sprite=el;count=label;paint();schedule()}});
})();
