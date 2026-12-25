"""Real Chromium production-entry audit. Run with packaged runtime or repo (no generated art is fabricated).
python qa/battle-idle-touch.py /path/to/served-root /tmp/overdogs-battle-evidence
Set CHROME_BIN to a Chromium executable. A report is emitted only for a completed test.
"""
import argparse, functools, http.server, json, os, threading
from pathlib import Path
from playwright.sync_api import sync_playwright
from yard_touch import finger

ap=argparse.ArgumentParser()
ap.add_argument('root',type=Path);ap.add_argument('proof',type=Path)
ap.add_argument('--existing-only',action='store_true',help='Pre-art QA: do NOT classify missing sheets as success.')
args=ap.parse_args();root=args.root.resolve();proof=args.proof.resolve();proof.mkdir(exist_ok=True,parents=True)
proto=root/'prototypes/p0a5-04'; cat=json.loads((proto/'battle/idle-catalog.json').read_text())
all_clips=cat['clips']|cat['foes'];actual={i for i,c in all_clips.items() if (proto/c['file']).is_file()}
assert (len(actual)==25 and actual==set(all_clips)) or args.existing_only
checks=[];notes=[];exceptions=[];snapshots=[]

class Quiet(http.server.SimpleHTTPRequestHandler):
 def log_message(self,*_):pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(root)))
threading.Thread(target=srv.serve_forever,daemon=True).start()
url='http://127.0.0.1:'+str(srv.server_port)+'/'

def ck(label,answer):
 if not answer:raise AssertionError(label)
 checks.append(label)
def touch(s):finger(p,p.locator(s))
def app(s):touch('[data-a="'+s+'"]:visible')
def battle(s):touch('[data-action="'+s+'"]:visible')
expected_tutorial=['vang-battle','border-collie','siberian-husky','golden-retriever','pembroke-corgi','rat','beetle','rat','crow','crow']
def collect(title,ids):
 ids=[(i,key) for i,key in enumerate(ids) if key in actual]
 # While art is loading, opponents must never reference a dog resource, even on error.
 ck(title+': every enemy fallback and visible frame belongs to monsters only',p.locator('.od-b-token.foe').evaluate_all(
    "(foes,ids)=>foes.length===5&&foes.every(e=>e.querySelector('.od-b-dog').src.endsWith('unknown-foe.svg')&&[...e.querySelectorAll('canvas')].every(c=>c.dataset.faction==='foe'&&ids.includes(c.dataset.identity)))",list(cat['foes'])))
 for i,key in ids:
  p.wait_for_selector(f'[data-unit="{i}"] canvas.od-idle-frame[data-identity="{key}"]:visible',timeout=8000)
 # Decode all actual source images and compare the canvas output at frame sample time.
 result=p.evaluate("""async (spec) => {
   const rows=[...document.querySelectorAll('[data-unit] canvas.od-idle-frame:not([hidden])')];
   const refs=new Map(), source={};
   await Promise.all(rows.map(async c=>{const id=c.dataset.identity;
     if(refs.has(id))return;let a=new Image();a.src=new URL(spec[id].file,location.href);
     refs.set(id,a);await a.decode();}));
   for(const c of rows){
      const id=c.dataset.identity,slot=c.closest('[data-unit]').dataset.unit,clip=spec[id],img=refs.get(id);
      const target=document.createElement('canvas');target.width=target.height=clip.cell;
      const ctx=target.getContext('2d'), hash=raw=>{let v=2166136261;for(const n of raw){v=Math.imul(v^n,16777619)}return v>>>0;};
      const ds=c.dataset,row=['down','left','right','up'].indexOf(ds.facing),frame=Number(ds.frame);
      ctx.drawImage(img,frame*clip.cell,row*clip.cell,clip.cell,clip.cell,0,0,clip.cell,clip.cell);
      const base=ctx.getImageData(0,0,clip.cell,clip.cell).data, observed=c.getContext('2d').getImageData(0,0,c.width,c.height).data;
      const exact=base.length===observed.length&&base.every((v,i)=>v===observed[i]);
      const box=c.getBoundingClientRect(),tile=c.closest('[data-unit]').getBoundingClientRect();
      source[slot]={id,frame,facing:ds.facing,hash:hash(observed),exact,fullyInside:box.x>=tile.x-1&&box.right<=tile.right+1&&box.top>=tile.top-1&&box.bottom<=tile.bottom+1,cssWidth:Math.round(box.width)};
   }
   return source;
 }""",all_clips)
 ck(title+': correct stock board IDs and pixel-exact authored sheet rectangles',len(result)==len(ids) and all(result[str(i)]['id']==key and result[str(i)]['exact'] for i,key in ids))
 ck(title+': all sprites stay within their grid boxes at native phone size',all(r['fullyInside'] and r['cssWidth']>=34 for r in result.values()))
 # Canvas frame commits can be observed without injecting input or game state.
 seen=p.evaluate("""(ms) => new Promise(ok=>{
   const rows=[...document.querySelectorAll('.od-idle-frame:not([hidden])')], seen={};
   function record(c){const slot=c.closest('[data-unit]').dataset.unit;(seen[slot]??=new Set).add(c.dataset.frame);}
   let timeout;const finish=()=>{ob.disconnect();clearTimeout(timeout);ok(Object.fromEntries(Object.entries(seen).map(([k,v])=>[k,[...v].sort()])));};
   const ob=new MutationObserver(list=>{list.forEach(x=>record(x.target));if(rows.every(c=>seen[c.closest('[data-unit]').dataset.unit].size===2))finish();});
   rows.forEach(c=>{record(c);ob.observe(c,{attributes:true,attributeFilter:['data-frame']});});
   timeout=setTimeout(finish,ms);
 })""",6500)
 ck(title+': every present token advances both authored frames at least once',all(seen[str(i)]==['0','1'] for i,_ in ids))
 snapshots.append({'view':title,'samples':result,'frames':seen})
def frames():
 return p.locator('.od-idle-frame:not([hidden])').evaluate_all("(a)=>a.map(c=>[c.closest('[data-unit]').dataset.unit,c.dataset.frame,c.dataset.facing])")
def play_campaign():
 # Uses the real entry then menus only. Earn 6 companions, deliberately bench and restore one to see Pug in setup.
 def home():
  if p.locator('#app[data-scene=home]').count(): return
  if p.locator('[data-a="home"]:visible').count(): app('home')
  else:p.reload()
  p.wait_for_selector('#app[data-scene=home]')
 def cp(cmd):app('campaign:'+cmd)
 def team():
  if p.locator('#app[data-scene=campaignTeam]').count():return
  if not p.locator('[data-a="lineup"]:visible').count():home()
  app('lineup');p.wait_for_selector('#app[data-scene=campaignTeam]')
 def setup(i):
  home();app('map');cp('trail');cp('stage-'+str(i));cp('fight');p.wait_for_selector('.od-mvp-battle[data-mode=setup]')
 def gear(who,item):
  team();cp('care-'+who);cp('gear');cp('equip-'+item)
 def allies():
  return [({'vang':'vang-battle','collie':'border-collie','golden':'golden-retriever'}).get(k,k) for k in p.evaluate('state.campaign.team')]
 rivals=[
   ['rat','beetle','rat','crow','rat'],
   ['beetle','beetle','rat','crow','rat'],
   ['bog-toad','beetle','crow','crow','bog-toad'],
   ['bog-toad','bog-toad','wisp','beetle','wisp'],
   ['root-guardian','bog-toad','beetle','wisp','wisp']]
 p.goto(url);app('adopt');app('feed:0');app('map');app('stage');app('battle');battle('start');battle('speed4');app('claim');team()
 for pet in ['collie','milo','golden','dachshund']:cp('recruit-'+pet)
 for i,r in enumerate(rivals):
  setup(i);collect('campaign stage '+str(i+1),allies()+r)
  if i==4:report_shot('boss-formation')
  battle('start');p.wait_for_selector('canvas.od-idle-frame:not([hidden])',timeout=8000)
  if i==4:report_shot('boss-fight')
  battle('speed4');p.wait_for_selector('[data-a="campaign:claim"]',timeout=45000);cp('claim')
  ck('natural campaign stage '+str(i+1)+' awarded once',len(p.evaluate('state.campaign.cleared'))==i+1)
  if i==0:
   team();cp('recruit-pug');cp('toggle-dachshund');cp('toggle-pug')
   setup(1);collect('Pug earned, consciously fielded',allies()+rivals[1]);battle('back')
   team();cp('toggle-pug');cp('toggle-dachshund')
  eq={0:('vang','red-collar'),1:('golden','cloth-band'),2:('milo','soft-paws'),3:('vang','guard-band')}
  if i in eq:gear(*eq[i])
  if 0<i<4:
   for dog in p.evaluate('state.campaign.team'):
    team();cp('care-'+dog)
    if i==3 and p.locator('[data-a="campaign:meal"]').is_enabled():cp('meal')
    if p.locator('[data-a="campaign:train"]').is_enabled():cp('train')
def report_shot(name):p.screenshot(path=str(proof/(name+'.png')))
with sync_playwright() as pw:
 browser=pw.chromium.launch(headless=True,executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
 try:
  for width,height in [(390,844),(320,568)]:
   ctx=browser.new_context(viewport={'width':width,'height':height},is_mobile=True,has_touch=True,device_scale_factor=1)
   p=ctx.new_page();p.on('pageerror',lambda exc:exceptions.append(str(exc)))
   p.on('response',lambda r:exceptions.append(str(r.status)+' '+r.url) if r.status>=400 else None)
   p.goto(url);p.wait_for_selector('#nickname');app('adopt');app('feed:0');app('map');app('stage');app('battle')
   collect(f'{width} tutorial setup',expected_tutorial)
   report_shot(f'setup-{width}')
   p.evaluate("window.dispatchEvent(new Event('blur'))")
   s=frames();p.wait_for_timeout(1600);ck(f'{width} focus-loss stops all pose commits',frames()==s)
   p.evaluate("window.dispatchEvent(new Event('focus'))")
   p.evaluate("Object.defineProperty(document, 'hidden', {configurable:true, value:true}); document.dispatchEvent(new Event('visibilitychange'));")
   s=frames();p.wait_for_timeout(1600);ck(f'{width} hidden document stops all pose commits',frames()==s)
   p.evaluate("delete document.hidden; document.dispatchEvent(new Event('visibilitychange'))")

   # First 300ms gameplay is deterministic and no units have attacked before first ATB fills.
   battle('start');p.wait_for_selector('.od-idle-frame:not([hidden])')
   changing=p.evaluate("""() => new Promise(ok=>{
     const wraps=[...document.querySelectorAll('.od-b-wrap[data-mode=fight] canvas:not([hidden])')];
     let timer;const ob=new MutationObserver(ls=>{if(ls.some(e=>e.attributeName==='data-frame'&&e.oldValue!==e.target.dataset.frame)){clearTimeout(timer);ob.disconnect();ok(true);}});
     for(const c of wraps)ob.observe(c,{attributes:true,attributeFilter:['data-frame'],attributeOldValue:true});
     timer=setTimeout(()=>{ob.disconnect();ok(false);},4000);
   })""")
   ck(f'{width} battle mode actually advances a source Idle pose',changing);battle('pause')
   s=frames();clock=p.locator('.od-b-clock').inner_text();p.wait_for_timeout(1600)
   ck(f'{width} explicit pause holds ATB and all drawn frames',frames()==s and p.locator('.od-b-clock').inner_text()==clock)
   p.emulate_media(reduced_motion='reduce')
   ck(f'{width} prefers-reduced-motion sets neutral first pose',all(z[1]=='0' for z in frames()))
   battle('pause');s=frames();p.wait_for_timeout(700)
   ck(f'{width} reduced motion does not stop game clock',p.locator('.od-b-clock').inner_text()!=clock and all(z[1]=='0' for z in frames()))
   p.emulate_media(reduced_motion='no-preference');battle('pause');battle('retreat');battle('stay')
   ck(f'{width} cancel retreat preserves explicit pause',p.locator('[data-action=pause]').inner_text()=='Tiếp tục')
   before=len(frames());battle('retreat');battle('leave')
   ck(f'{width} exiting fully removes battle canvases',before>0 and p.locator('.od-idle-frame').count()==0)
   ctx.close()
  ctx=browser.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True,device_scale_factor=1)
  p=ctx.new_page();p.on('pageerror',lambda exc:exceptions.append(str(exc)))
  p.on('response',lambda r:exceptions.append(str(r.status)+' '+r.url) if r.status>=400 else None)
  play_campaign();ctx.close()
  if args.existing_only:
   # Partial test runs preserve failures outside the exact list of not-yet-landed lane assets.
   missing=[all_clips[k]['file'] for k in all_clips.keys()-actual]
   unexpected=[s for s in exceptions if not any(s.endswith(f) and s.startswith('404 ') for f in missing)]
   ck('pre-art no unexpected JS or HTTP failures',not unexpected)
   notes.append(f'Pre-art test only; {len(actual)} / {len(all_clips)} sheets present')
  else:
   ck('no JS/HTTP errors',not exceptions)
   # Force an individual monster decode failure; under no condition may a dog appear as its fallback.
   ctx=browser.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True)
   p=ctx.new_page();p.route('**/art/battle-idle-v1/rat.png',lambda route:route.fulfill(status=200,content_type='image/png',body=b'not an image'))
   p.goto(url);app('adopt');app('feed:0');app('map');app('stage');app('battle')
   p.wait_for_selector('[data-unit="6"] canvas.od-idle-frame[data-identity="beetle"]:visible')
   p.wait_for_function("""() => [5,7].every(i=>{const e=document.querySelector('[data-unit="'+i+'"]');return e&&!e.querySelector('canvas') &&
     !e.querySelector('img').hidden&&e.querySelector('img').src.endsWith('unknown-foe.svg');})""")
   ck('invalid monster bytes keep both rats non-canine while unaffected foe still animates',True)
   ctx.close()

  (proof/'idle-browser.json').write_text(json.dumps(dict(status='PRE_ART_ONLY' if args.existing_only else 'PASS',browser=browser.version,checks=checks,notes=notes,exceptions=exceptions,samples=snapshots),ensure_ascii=False,indent=2)+'\n')
  print(str(len(checks))+' checks: '+('pre-art, not full coverage' if args.existing_only else 'PASS'),flush=True)
 finally:browser.close();srv.shutdown()
