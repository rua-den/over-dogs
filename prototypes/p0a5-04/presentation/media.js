/* OverDogs original sound/music & restrained local effects. Presentation only.
   Neither gameplay nor saves wait for audio, load errors or user activation. */
(() => {
  'use strict';
  const audioBase=new URL('audio/',document.currentScript.src);
  const prefKey='overdogs.presentation.v1';
  const local=location.protocol==='file:'&&audioBase.protocol==='file:';
  const toggleKeys=['mute','music','sfx'];
  const channelKeys=['music','sfx'];
  const levelKey=k=>k+'Level';
  const snap=n=>Number.isFinite(n)?Math.max(0,Math.min(100,Math.round(n/5)*5)):100;
  const sounds=new Set(['feed','equip','ball','hit','windup','victory','defeat']);
  const prefs={mute:false,music:true,sfx:true,musicLevel:100,sfxLevel:100};
  try{
    const p=JSON.parse(localStorage.getItem(prefKey));
    for(const k of toggleKeys)if(typeof p?.[k]==='boolean')prefs[k]=p[k];
    for(const k of channelKeys) prefs[levelKey(k)]=snap(p?.[levelKey(k)]);
  }catch{}
  const save=()=>{try{localStorage.setItem(prefKey,JSON.stringify(prefs))}catch{}};
  const gain=k=>prefs[k]?({music:.32,sfx:.50}[k])*prefs[levelKey(k)]/100:0;

  let ctx,master,bgm,fx,theme='yard',playing=null,desired='',generation=0;
  let unlocked=false, lastHit=-Infinity,lastWindup=-Infinity,resultsUntil=0,activeSfx=new Set();
  const pending=new Map(),buffers=new Map(),motion=matchMedia('(prefers-reduced-motion: reduce)');
  let localTrack=null,localTheme='',localStarting=null;
  const localEffects=new Set();
  const makeLocal=(key,loop=false)=>{
    // Never fetch file: assets or disable origin rules. Let the browser's
    // native media element load this known bundled filename under its policy.
    const a=new Audio(new URL(key+'.ogg',audioBase).href);a.loop=loop;return a;
  };
  function discard(a){
    a.pause();a.removeAttribute('src');a.load();
  }
  function localVolume(a,v){
    a.volume=v;
    return Math.abs(a.volume-v)<.001; // safe silence if per-element volume is unsupported.
  }
  function dropEffect(a){if(localEffects.delete(a))discard(a)}
  function applyLocal(target,audible){
    if(!target||target!==localTheme){
      if(localTrack)discard(localTrack);
      localTrack=null;localTheme='';localStarting=null;
      if(target){
        localTrack=makeLocal(target,true);
        localTheme=target;
      }
    }
    if(localTrack){
      if(!localVolume(localTrack,gain('music'))){discard(localTrack);localTrack=null;localTheme='';localStarting=null}
      else if(localTrack.paused&&!localStarting){
        const a=localTrack;
        localStarting=a;
        // File audio policies differ: keep the app usable on rejection and
        // retry only if another scene or gesture applies the current settings.
        void a.play().catch(()=>{}).finally(()=>{if(localStarting===a)localStarting=null});
      }
    }
    const v=audible?gain('sfx'):0;
    for(const a of localEffects)if(!v||!localVolume(a,v))dropEffect(a);
  }
  function playLocalEffect(type){
    if(localEffects.size>=4)dropEffect(localEffects.values().next().value);
    const a=makeLocal(type);
    if(!localVolume(a,gain('sfx'))){discard(a);return}
    localEffects.add(a);a.addEventListener('ended',()=>dropEffect(a),{once:true});
    a.addEventListener('error',()=>dropEffect(a),{once:true});
    void a.play().catch(()=>dropEffect(a));
  }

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
    const target=audible&&gain('music')>0?theme:'';
    if(local){applyLocal(target,audible);return}
    volume(master,audible?1:0);volume(bgm,gain('music'));volume(fx,gain('sfx'));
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
    if(!e.isTrusted||document.hidden||e.type==='keydown'&&(e.repeat||e.altKey||e.ctrlKey||e.metaKey||!['Enter',' ','Spacebar'].includes(e.key)))return;
    try{
      if(local){unlocked=true;apply();return}
      if(!ctx){
        const AC=window.AudioContext||window.webkitAudioContext;if(!AC)return;
        ctx=new AC();master=ctx.createGain();bgm=ctx.createGain();fx=ctx.createGain();
        master.gain.value=0;bgm.gain.value=gain('music');fx.gain.value=gain('sfx');
        bgm.connect(master);fx.connect(master);master.connect(ctx.destination);
        ctx.addEventListener('statechange',()=>{if(ctx.state==='running'){unlocked=true;apply()}});
      }
      if(ctx.state!=='running')await ctx.resume();
      unlocked=ctx.state==='running';apply();
      if(unlocked&&!prefs.mute&&gain('sfx')>0)for(const k of sounds)void read(k);
    }catch{/* Device cannot play sound. Existing labels and outcome stay available. */}
  }
  ['pointerdown','click','keydown'].forEach(k=>window.addEventListener(k,activate,{capture:true,passive:true}));
  document.addEventListener('visibilitychange',()=>{
    if(local){apply();return}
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
    if(!unlocked||gain('sfx')===0||prefs.mute)return true;
    if(local){playLocalEffect(type);return true}
    if(ctx?.state!=='running')return true;
    const started=now;
    void read(type).then(b=>{
      // A stalled or interrupted decode must not replay queued cues seconds later.
      if(!b||prefs.mute||gain('sfx')===0||document.hidden||ctx.state!=='running'||performance.now()-started>420)return;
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
  const labels={mute:'Tắt mọi âm thanh',music:'Nhạc nền',sfx:'Hiệu ứng âm'};
  const labelFor=k=>k==='mute'?(prefs.mute?'Đang tắt mọi âm':'Tắt mọi âm'):labels[k]+': '+(prefs[k]?'bật':'tắt');
  function paint(){
    for(const b of document.querySelectorAll('[data-od-sound]')){
      const key=b.dataset.odSound||'mute';if(!toggleKeys.includes(key))continue;
      const value=prefs[key];
      b.setAttribute('aria-pressed',String(value));
      b.textContent=b.classList.contains('od-media-quick')?(value?'Âm: tắt':'Âm: bật'):labelFor(key);
      b.setAttribute('aria-label',labels[key]);
    }
  }
  function paintLevel(input,key){
    const value=String(prefs[levelKey(key)]);
    input.value=value;
    input.setAttribute('aria-valuetext',value+' phần trăm');
    const out=input.closest('.od-media-level')?.querySelector('span');
    if(out)out.textContent=value+'%';
  }
  function controls(){
    const button=k=>'<button type="button" data-od-sound="'+k+'" aria-pressed="'+prefs[k]+'" aria-label="'+labels[k]+'">'+
      labelFor(k)+'</button>';
    const slider=k=>{
      const value=prefs[levelKey(k)];
      return '<div class="od-media-channel">'+button(k)+'<label class="od-media-level">'+
        '<span aria-hidden="true">'+value+'%</span>'+
        '<input type="range" min="0" max="100" step="5" value="'+value+'" data-od-level="'+k+'" '+
        'aria-label="Âm lượng '+(k==='music'?'nhạc nền':'hiệu ứng')+'" aria-valuetext="'+value+' phần trăm"></label></div>';
    };
    return '<fieldset class="od-media-prefs"><legend>Âm thanh</legend>'+
      '<div class="od-media-master">'+button('mute')+'</div>'+channelKeys.map(slider).join('')+'</fieldset>';
  }
  document.addEventListener('input',e=>{
    const input=e.target.closest?.('input[data-od-level]');
    const k=input?.dataset.odLevel;if(!channelKeys.includes(k))return;
    prefs[levelKey(k)]=snap(input.valueAsNumber);apply();paintLevel(input,k);
  });
  document.addEventListener('change',e=>{
    if(channelKeys.includes(e.target?.dataset?.odLevel))save();
  });
  document.addEventListener('click',e=>{
    const b=e.target.closest?.('button[data-od-sound]');if(!b)return;
    const k=b.dataset.odSound||'mute';if(!toggleKeys.includes(k))return;
    prefs[k]=!prefs[k];save();
    apply();paint();if(k==='sfx'&&prefs.sfx)cue('equip');
  });
  window.OverDogsSound=Object.freeze({cue,batch,scene,controls,paint});
})();
