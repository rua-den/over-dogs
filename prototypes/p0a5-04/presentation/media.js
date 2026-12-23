/* OverDogs original sound/music & restrained local effects. Presentation only.
   Neither gameplay nor saves wait for audio, load errors or user activation. */
(() => {
  'use strict';
  const audioBase=new URL('audio/',document.currentScript.src);
  const prefKey='overdogs.presentation.v1';

  const sounds=new Set(['feed','equip','ball','hit','windup','victory','defeat']);
  let prefs={mute:false,music:true,sfx:true};
  try{const p=JSON.parse(localStorage.getItem(prefKey));for(const k of Object.keys(prefs))if(typeof p?.[k]==='boolean')prefs[k]=p[k]}catch{}
  let ctx,master,bgm,fx,theme='yard',playing=null,desired='',generation=0;
  let unlocked=false, lastHit=-Infinity,lastWindup=-Infinity,resultsUntil=0,activeSfx=new Set();
  const pending=new Map(),buffers=new Map(),motion=matchMedia('(prefers-reduced-motion: reduce)');
  function read(id){
    if(buffers.has(id))return Promise.resolve(buffers.get(id));
    if(pending.has(id))return pending.get(id);
    const p=fetch(new URL(id+'.ogg',audioBase)).then(r=>{
      if(!r.ok)throw Error('Unavailable audio');return r.arrayBuffer();
    }).then(b=>ctx.decodeAudioData(b)).then(buffer=>{buffers.set(id,buffer);return buffer})
      .catch(()=>null).finally(()=>pending.delete(id));
    pending.set(id,p);return p;
  }
  function volume(node,value,seconds=.038){
    if(!node)return;
    const p=node.gain,t=ctx.currentTime;
    if(p.cancelAndHoldAtTime)p.cancelAndHoldAtTime(t);else{p.cancelScheduledValues(t);p.setValueAtTime(p.value,t)}
    p.linearRampToValueAtTime(value,t+seconds);
  }
  function apply(){
    const audible=unlocked&&!document.hidden&&!prefs.mute;
    volume(master,audible?1:0);volume(bgm,prefs.music ? .32 : 0);volume(fx,prefs.sfx ? .50 : 0);
    const target=audible&&prefs.music?theme:'';
    if(target===desired)return;
    desired=target;const seq=++generation;
    if(playing){
      const old=playing;playing=null;volume(old.gain,0,.14);
      try{old.src.stop(ctx.currentTime+.15)}catch{}
    }
    if(!target)return;
    read(target).then(b=>{
      if(seq!==generation||!b){if(seq===generation)desired='';return}
      const src=ctx.createBufferSource(),gain=ctx.createGain();
      gain.gain.value=0;src.buffer=b;src.loop=true;
      src.connect(gain);gain.connect(bgm);src.onended=()=>{src.disconnect();gain.disconnect()};
      playing={src,gain};src.start();volume(gain,1,.18);
    });
  }
  async function activate(e){
    if(!e.isTrusted||document.hidden||e.type==='keydown'&&(e.repeat||e.altKey||e.ctrlKey||e.metaKey))return;
    try{
      if(!ctx){
        const AC=window.AudioContext||window.webkitAudioContext;if(!AC)return;
        ctx=new AC();master=ctx.createGain();bgm=ctx.createGain();fx=ctx.createGain();
        master.gain.value=0;bgm.gain.value=.32;fx.gain.value=.50;
        bgm.connect(master);fx.connect(master);master.connect(ctx.destination);
        ctx.addEventListener('statechange',()=>{if(ctx.state==='running'){unlocked=true;apply()}});
      }
      if(ctx.state!=='running')await ctx.resume();
      unlocked=ctx.state==='running';apply();
      if(unlocked&&!prefs.mute&&prefs.sfx)for(const k of sounds)void read(k);
    }catch{/* Device cannot play sound. Existing labels and outcome stay available. */}
  }
  ['pointerdown','click','keydown'].forEach(k=>window.addEventListener(k,activate,{capture:true,passive:true}));
  document.addEventListener('visibilitychange',()=>{
    if(!ctx)return;
    if(document.hidden){
      apply();for(const source of activeSfx)try{source.stop()}catch{}
      void ctx.suspend().catch(()=>{});
    }else if(unlocked){void ctx.resume().then(apply).catch(()=>{})}
  });
  function scene(name){
    // Panels reached from the map retain route music; changing tabs never stacks loops.
    const t=['battle','campaignFight'].includes(name)?'battle':
      ['map','stage','campaignBrief','campaignTrail','campaignTeam','kilnBrief'].includes(name)?'map':
      ['result','campaignReward','kilnResult','saveError'].includes(name)?'':'yard';
    if(theme!==t){theme=t;apply()}
  }
  function showDust(type,target){
    if(!target?.isConnected||target.hidden||motion.matches||document.hidden)return;
    const p=document.createElement('i');
    p.className='od-media-fx fx-'+type;p.setAttribute('aria-hidden','true');
    target.querySelector(':scope > .od-media-fx')?.remove();
    target.append(p);p.addEventListener('animationend',()=>p.remove(),{once:true});setTimeout(()=>p.remove(),600);
  }
  function cue(type,target){
    if(!sounds.has(type)||document.hidden)return false;
    const now=performance.now();
    if(type==='hit'&&(now-lastHit<190||now-lastWindup<370||now<resultsUntil))return false;
    if(type==='windup'&&now-lastWindup<380)return false;
    if(type==='victory'||type==='defeat')resultsUntil=now+850;
    if(type==='hit')lastHit=now;if(type==='windup')lastWindup=now;
    if(['hit','windup','equip','feed'].includes(type))showDust(type,target);
    if(!unlocked||!prefs.sfx||prefs.mute||ctx?.state!=='running')return true;
    const started=now;
    void read(type).then(b=>{
      // A stalled or interrupted decode must not replay queued cues seconds later.
      if(!b||prefs.mute||!prefs.sfx||document.hidden||ctx.state!=='running'||performance.now()-started>420)return;
      const s=ctx.createBufferSource();s.buffer=b;s.connect(fx);
      activeSfx.add(s);s.onended=()=>{s.disconnect();activeSfx.delete(s)};s.start();
    });
    return true;
  }
  // Feed every new source-log index exactly once; a later move in the same tick
  // cannot erase a hit/warning. Choose at most one effect per rendered batch.
  function batch(logs,after,targets){
    let best=null,priority=0;
    for(let i=after;i<logs.length;i++){
      const e=logs[i],rank=e.type==='windup'?3:e.type==='splash'?2:e.damage>0?1:0;
      if(rank>priority){priority=rank;best=e}
    }
    if(best)cue(priority===3?'windup':'hit',targets.get(priority===3?best.actor:best.target));
    return logs.length;
  }
  const labels={mute:'Tắt hết âm',music:'Nhạc nền',sfx:'Hiệu ứng âm'};
  function paint(){
    for(const b of document.querySelectorAll('[data-od-sound]')){
      const key=b.dataset.odSound||'mute';if(!(key in prefs))continue;
      const value=prefs[key];
      b.setAttribute('aria-pressed',String(value));
      b.textContent=b.classList.contains('od-media-quick')?(value?'Âm: tắt':'Âm: bật'):labels[key]+': '+(value?'bật':'tắt');
      b.setAttribute('aria-label',labels[key]+': '+(value?'bật':'tắt'));
    }
  }
  function controls(){
    return '<fieldset class="od-media-prefs"><legend>Âm thanh</legend>'+Object.keys(labels).map(k=>
      '<button type="button" data-od-sound="'+k+'" aria-pressed="'+prefs[k]+'">'+labels[k]+': '+(prefs[k]?'bật':'tắt')+'</button>').join('')+'</fieldset>';
  }
  document.addEventListener('click',e=>{
    const b=e.target.closest?.('button[data-od-sound]');if(!b)return;
    const k=b.dataset.odSound||'mute';if(!(k in prefs))return;
    prefs[k]=!prefs[k];try{localStorage.setItem(prefKey,JSON.stringify(prefs))}catch{}
    apply();paint();if(k==='sfx'&&prefs.sfx)cue('equip');
  });
  window.OverDogsSound=Object.freeze({cue,batch,scene,controls,paint});
})();
