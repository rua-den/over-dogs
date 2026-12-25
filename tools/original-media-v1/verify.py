"""Music/cue verification on a served packaged build; never writes game state outside a fresh browser profile.
Usage: python tools/original-media-v1/verify.py [--browser /path/to/chromium] [--report /tmp/media.json]
Requires ffmpeg, numpy, playwright, Chromium; runs offline using localhost.
"""
import argparse, functools, hashlib, http.server, json, os, pathlib, subprocess, tempfile, threading
from playwright.sync_api import sync_playwright
import numpy as np
ROOT=pathlib.Path(__file__).resolve().parents[2];BASE=ROOT/'prototypes/p0a5-04'
ap=argparse.ArgumentParser();ap.add_argument('--browser',default=os.environ.get('CHROME_BIN','/usr/bin/chromium'));ap.add_argument('--report',type=pathlib.Path)
args=ap.parse_args();bank=json.loads((BASE/'presentation/audio/manifest.json').read_text());checks=[];tele={};clips={}
def ck(label,test):
    if not test:raise AssertionError(label)
    checks.append(label);print('PASS:',label,flush=True)
for k,d in bank.items():
    asset=BASE/'presentation/audio'/d['file']
    assert hashlib.sha256(asset.read_bytes()).hexdigest()==d['sha256']
    a=np.frombuffer(subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(asset),'-ar','24000','-ac','1','-f','f32le','-']),dtype='<f4')
    rms=float(np.sqrt(np.mean(a*a)));peak=float(max(abs(a)));seam=float(abs(a[-1]-a[0]))
    ck(k+': decoded non-silent and headroom',.04<rms<.28 and .3<peak<.88)
    if d['loop']:ck(k+': exact loop length and bounded wrap',len(a)==d['frames'] and seam<.020 and seam<np.percentile(abs(np.diff(a)),90))
    clips[k]={'decoded_frames':len(a),'rms':round(rms,4),'peak':round(peak,4),'join_step':round(seam,5)}
ck('complete original mono bank under 220 KiB',len(bank)==10 and sum(x['bytes'] for x in bank.values())<220*1024)
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a):pass
# Instrument native decode + source.start and analyse the actual mixed destination.
inst="""(() => {
 const ids=IDS, names=new WeakMap();window.proof={events:[],meters:[],fx:[],decoded:[]};
 const proto=BaseAudioContext.prototype, dec=proto.decodeAudioData;
 proto.decodeAudioData=function(ab,...args){const n=ids[ab.byteLength];return dec.call(this,ab,...args).then(b=>{names.set(b,n);proof.decoded.push(n);return b})};
 const nativeStart=AudioBufferSourceNode.prototype.start,conn=AudioNode.prototype.connect;
 AudioBufferSourceNode.prototype.start=function(...args){const e={id:names.get(this.buffer),t:performance.now(),loop:this.loop,ended:null};
 proof.events.push(e);this.addEventListener('ended',()=>e.ended=performance.now());return nativeStart.apply(this,args)};
 AudioNode.prototype.connect=function(target,...args){if(target instanceof AudioDestinationNode&&this instanceof GainNode){
 const a=this.context.createAnalyser();a.fftSize=512;const v=new Float32Array(a.fftSize);conn.call(this,a);
 window.readLevel=()=>{a.getFloatTimeDomainData(v);return Math.sqrt(v.reduce((s,x)=>s+x*x,0)/v.length)};
 }return conn.call(this,target,...args)};
 addEventListener('DOMContentLoaded',()=>new MutationObserver(records=>{for(const r of records)for(const el of r.addedNodes)if(el.classList?.contains('od-media-fx'))proof.fx.push({type:el.className,unit:el.parentElement?.dataset.unit});}).observe(document.body,{childList:true,subtree:true}));
})();""".replace('IDS',json.dumps({v['bytes']:k for k,v in bank.items()}))
with tempfile.TemporaryDirectory() as tmp:
    pkg=pathlib.Path(tmp)/'public';subprocess.run(['python3',str(ROOT/'tools/package-xom-nho.py'),str(pkg)],check=True)
    srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(pkg)));threading.Thread(target=srv.serve_forever,daemon=True).start()
    url='http://127.0.0.1:'+str(srv.server_port)+'/'
    with sync_playwright() as pl:
      b=pl.chromium.launch(executable_path=args.browser,headless=True,ignore_default_args=['--mute-audio'],args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--autoplay-policy=user-gesture-required'])
      ctx=b.new_context(viewport={'width':390,'height':844},has_touch=True,is_mobile=True);ctx.add_init_script(inst)
      p=ctx.new_page();p.set_default_timeout(16000);errors=[]
      p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda r:errors.append(str(r.status)+' '+r.url) if r.status>=400 else None)
      def act(k):p.locator('[data-a="'+k+'"]:visible').first.tap()
      def ba(k):p.locator('[data-action="'+k+'"]:visible').first.tap()
      def heard(k):p.wait_for_function('key=>proof.events.some(x=>x.id===key)',arg=k,timeout=25000)
      def labels():return p.evaluate('proof.events.map(x=>x.id)')
      def level():return p.evaluate('''async()=>{let peak=0;for(let i=0;i<8;i++){peak=Math.max(peak,readLevel());await new Promise(ok=>setTimeout(ok,30))}return peak}''')
      p.goto(url);p.wait_for_selector('#nickname');p.wait_for_timeout(250)
      ck('public entry silent before input',not labels() and not p.evaluate('proof.decoded.length'))
      act('adopt');heard('yard');p.wait_for_timeout(500);ck('real yard master has nonzero PCM',level()>.004)
      act('feed:0');heard('feed');ck('positive first feeding linked to feed cue',True)
      act('ball');heard('ball');ck('actual ball throw plays once',labels().count('ball')==1)
      act('map');heard('map');act('stage');act('battle');heard('battle');ba('start');ba('speed4')
      heard('hit');p.wait_for_selector('[data-a="claim"]:visible',timeout=35000);heard('victory')
      ck('classic tutorial at ×4 has hit and one win cue',labels().count('victory')==1)
      ck('classic VFX attached to actual token',p.evaluate('proof.fx.some(x=>x.type.includes("fx-hit")&&x.unit!=null)'))
      hits=p.evaluate('proof.events.filter(x=>x.id==="hit").map(x=>x.t)')
      ck('accelerated hits rate-limited',len(hits)>=2 and min(b-a for a,b in zip(hits,hits[1:]))>=162)
      ck('first award remains pending until claimed',p.evaluate('state.award&&state.rice===0'))
      act('claim');act('lineup')
      for n in ['collie','milo','golden','dachshund']:act('campaign:recruit-'+n)
      p.reload();p.wait_for_selector('[data-a="map"]:visible');act('map');act('campaign:trail');act('campaign:stage-0');act('campaign:fight');ba('start');ba('speed4')
      heard('hit');p.wait_for_selector('[data-a="campaign:claim"]:visible',timeout=35000);heard('victory')
      ck('actual campaign first stage ends with one win cue',labels().count('victory')==1)
      act('campaign:claim');act('lineup');act('campaign:care-vang');act('campaign:gear');act('campaign:equip-red-collar');heard('equip')
      ck('equip cue after real gear transaction',p.evaluate('state.campaign.gear["red-collar"]==="vang"'))
      act('campaign:equip-red-collar');p.wait_for_timeout(180);ck('unequip also acknowledged once',labels().count('equip')==2)
      # Test rare windup priority without changing progress: real campaign boss renderer,
      # real typed simulation events, but non-persistent DOM-only fixture and default squad.
      p.evaluate("""()=>{const h=document.createElement('section');h.id='qa-boss';document.body.replaceChildren(h);
        OverDogsSound.scene('campaignFight');window.boss=ODMVPBattle.mount(h,{stageId:'dau-lang',squad:OverDogsMVP.ROSTER.slice(0,5),onResult:r=>window.bossDone=r.outcome})}""")
      ba('start');ba('speed4');heard('windup')
      ck('actual boss windup anchored to caster',p.evaluate('proof.fx.some(x=>x.type.includes("fx-windup")&&x.unit==="5")'))
      p.wait_for_function('!!window.bossDone',timeout=35000);result=p.evaluate('bossDone')
      ck('boss produces accurate terminal cue',({'won':'victory','lost':'defeat'}[result]) in labels())
      tele['campaign_and_boss_events']=p.evaluate('proof.events');tele['boss_outcome']=result
      p.reload();act('settings');p.locator('[data-od-sound=music]').tap();p.wait_for_timeout(260)
      ck('music off silences the master without touching SFX',level()<.0001 and p.locator('[data-od-sound=sfx]').get_attribute('aria-pressed')=='true')
      p.locator('[data-od-sound=sfx]').tap();p.locator('[data-od-sound=mute]').tap()
      p.reload();act('settings');ck('separate user preferences persist',p.evaluate('JSON.parse(localStorage.getItem("overdogs.presentation.v1"))')=={'mute':True,'music':False,'sfx':False,'musicLevel':100,'sfxLevel':100})
      ck('muted after reload and user gesture',not labels())
      p.locator('[data-od-sound=mute]').tap();p.locator('[data-od-sound=music]').tap();heard('yard')
      p.wait_for_timeout(250);ck('unmute restores normal master decoded PCM',level()>.004)
      for name in ['battle','map','home','stage','home']:p.evaluate('k=>OverDogsSound.scene(k)',name)
      p.wait_for_timeout(500);ck('rapid navigation leaves exactly one yard loop',p.evaluate('proof.events.filter(s=>s.loop&&!s.ended).map(s=>s.id)')==['yard'])
      p.emulate_media(reduced_motion='reduce')
      ck('reduced motion never inserts impact particles',p.evaluate("""()=>{let t=document.querySelector('legend');OverDogsSound.cue('feed',t);return !t.querySelector('.od-media-fx')}"""))
      ck('no runtime errors or missing assets',not errors)
      tele['browser']=b.version;ctx.close();b.close()
    srv.shutdown()
if args.report:args.report.write_text(json.dumps(dict(checks=checks,clips=clips,measurement=tele),indent=2)+'\n')
print('PASS: '+str(len(checks))+' checks, Chromium '+tele['browser'])
