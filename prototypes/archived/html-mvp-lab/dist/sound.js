"use strict";
(() => {
  const key=window.OverDogsLane.storage.sound;
  let enabled=true;
  try {enabled=localStorage.getItem(key)!=="off";}catch{}
  let ctx=null,out=null,unlocked=false;
  const active=new Set();
  let opening=false,lastBattle=-Infinity;
  const Audio=window.AudioContext||window.webkitAudioContext;
  const cues={
    opening:[[0,392,.22,.060],[.12,493.88,.22,.040],[.27,587.33,.29,.033],[.40,783.99,.32,.019]],
    adopt:[[0,523.25,.26,.048],[.08,659.25,.30,.028],[.17,783.99,.22,.023]],
    feed:[[0,440,.09,.061],[.087,659.25,.27,.038],[.19,880,.18,.020]],
    start:[[0,293.66,.17,.051],[.12,440,.19,.044],[.25,587.33,.21,.032]],
    battle:[[0,329.63,.08,.029],[.067,440,.10,.016]],
    win:[[0,392,.25,.053],[.12,523.25,.25,.047],[.25,659.25,.31,.039],[.43,783.99,.40,.034],[.43,523.25,.41,.023]],
    toggle:[[0,587.33,.14,.033],[.09,783.99,.17,.024]]
  };
  function paint() {
    for (const button of document.querySelectorAll("[data-od-sound]")) {
      button.setAttribute("aria-pressed",String(enabled));
      button.setAttribute("aria-label",enabled?"Tắt âm thanh":"Bật âm thanh");
      button.title=enabled?"Tắt âm thanh":"Bật âm thanh";
      button.textContent=enabled?"♪":"♪×";
    }
  }
  function resume() {
    if (!Audio || !enabled) return;
    try {
      if (!ctx) {
        ctx=new Audio();
        out=ctx.createGain();
        out.gain.value=.40;
        out.connect(ctx.destination);
      }
      if (ctx.state==="suspended") ctx.resume().catch(()=>{});
      unlocked=true;
    } catch {}
  }
  function cue(name) {
    if (!enabled||!unlocked||!ctx||ctx.state!=="running"||!cues[name]||document.hidden) return false;
    const t=ctx.currentTime;
    if (name==="battle"&&t-lastBattle<4.8) return false;
    if (name==="battle") lastBattle=t;
    if (name==="start") lastBattle=t;
    for (const [at,hz,duration,volume] of cues[name]) {
      try {
        const o=ctx.createOscillator(), g=ctx.createGain(), begin=t+at+.008;
        o.type=name==="battle"?"sine":"triangle";
        o.frequency.value=hz;
        g.gain.setValueAtTime(.0001,begin);
        g.gain.exponentialRampToValueAtTime(volume,begin+.014);
        g.gain.exponentialRampToValueAtTime(.0001,begin+duration);
        o.connect(g);g.connect(out);
        active.add(o);
        o.addEventListener("ended",()=>{active.delete(o);o.disconnect();g.disconnect();},{once:true});
        o.start(begin);o.stop(begin+duration+.025);
      } catch {}
    }
    return true;
  }
  document.addEventListener("click",e=>{
    if(!e.isTrusted||e.defaultPrevented)return;
    const hit=e.target instanceof Element?e.target.closest("button,a[href],input"):null;
    if(!hit)return;
    if(hit.hasAttribute("data-od-sound")){
      enabled=!enabled;
      try{localStorage.setItem(key,enabled?"on":"off");}catch{}
      if(!enabled){
        for(const o of active){try{o.stop();}catch{}}
        if(out)out.gain.value=0;
      } else {
        if(out)out.gain.value=.40;
        resume();
        if(!cue("toggle") && ctx?.state==="suspended")ctx.resume().then(()=>cue("toggle")).catch(()=>{});
        opening=true;
      }
      paint();return;
    }
    if(enabled&&!unlocked) {
      resume();
      if(!opening){
        opening=true;
        if(!cue("opening")&&ctx?.state==="suspended")ctx.resume().then(()=>cue("opening")).catch(()=>{});
      }
    }
  },true);
  function buttonHTML() {
    return '<button class="od-sound" type="button" data-od-sound aria-pressed="'+enabled+'" aria-label="'+(enabled?'Tắt âm thanh':'Bật âm thanh')+'">'+(enabled?'♪':'♪×')+'</button>';
  }
  window.OverDogsSound=Object.freeze({buttonHTML,paint,cue});
})();
