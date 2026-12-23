"""Real Vàng equipment and play paths. UI controls and pointer/touch only; no forged saves."""
import argparse,functools,json,os,threading,sys
from pathlib import Path
from http.server import ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import Quiet
p=argparse.ArgumentParser();p.add_argument('package',type=Path);p.add_argument('out',type=Path);p.add_argument('width',type=int);a=p.parse_args()
a.out.mkdir(exist_ok=True,parents=True)
h={320:568,390:844,1280:800}[a.width];mobile=a.width<1000
srv=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.package)));threading.Thread(target=srv.serve_forever,daemon=True).start()
URL=f'http://127.0.0.1:{srv.server_port}/?scene=ten'
checks=[];errors=[];coverage=set();proof=[]
ID='.pet[data-kind=vang]'
KIT=['field-vest','soft-paws','cloth-band','red-collar']
target="""(e,goal)=>{const r=e.getBoundingClientRect(),free=[];
for(let x=15;x<=85;x+=1)for(let y=32;y<=82;y+=1){
 const px=Math.round(r.left+r.width*x/100),py=Math.round(r.top+r.height*y/100);
 if(document.elementFromPoint(px,py)===e)free.push([px,py,Math.hypot(x-goal[0],y-goal[1])]);}
free.sort((a,b)=>a[2]-b[2]);return free[0]?.slice(0,2)??null;}"""
setup="""async worn=>{
 const cfg=ODVangRun, get=async src=>{const i=new Image();i.src=src;await i.decode();return i;};
 const layers=await Promise.all([get(cfg.file),...worn.map(id=>get('art/gear-vang-run-v1/'+id+'.png'))]);const sheet=document.createElement('canvas');sheet.width=sheet.height=cfg.cell;
 const ctx=sheet.getContext('2d',{willReadFrequently:true});const refs={};
 for(let row=0;row<cfg.rows.length;row++)for(let f=0;f<cfg.rows[row].length;f++){
  ctx.clearRect(0,0,cfg.cell,cfg.cell);const rect=cfg.rows[row][f].rect;
  for(const i of layers)ctx.drawImage(i,...rect,0,0,cfg.cell,cfg.cell);
  refs[cfg.directions[row]+':'+f]=ctx.getImageData(0,0,cfg.cell,cfg.cell).data;
 }
 window.inspectRun=()=>{
  const c=document.querySelector('.pet[data-kind=vang] canvas.od-vang-run');
  if(!c||c.hidden)return null;
  const k=c.dataset.facing+':'+c.dataset.frame,expected=refs[k],seen=c.getContext('2d').getImageData(0,0,cfg.cell,cfg.cell).data;
  return {k,equip:c.dataset.equippedItems||'',claim:c.dataset.equippedFrames||'',exact:!!expected&&seen.every((x,i)=>x===expected[i]),
  occludesIdle:c.parentElement.querySelector('canvas.od-live-idle').hidden,x:c.parentElement.parentElement.style.left,y:c.parentElement.parentElement.style.top};
 };
 window.recordRun=()=>{window.runFrames=[];const started=performance.now();function next(){
  const f=inspectRun();if(f)runFrames.push(f);
  if(performance.now()-started<2200)requestAnimationFrame(next);
 }requestAnimationFrame(next);};
}"""
def ck(key,expression):
    if not expression:raise AssertionError((a.width,key,proof[-1:] if proof else []))
    checks.append(key)
def run():
 with sync_playwright() as pw:
  b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
  def page():
   cx=b.new_context(viewport={'width':a.width,'height':h},is_mobile=mobile,has_touch=mobile);pg=cx.new_page();pg.set_default_timeout(7000);pg.on('pageerror',lambda e:errors.append(str(e)))
   pg.on('response',lambda r:errors.append(str(r.status)+':'+r.url) if r.status>=400 and 'soft-paws.png' not in r.url else None)
   return cx,pg
  cx,pg=page()
  def action(k):
   q=pg.locator(f'[data-a="{k}"]:visible').first
   if mobile:q.tap()
   else:q.click()
  def check_idle(ids):
   pg.wait_for_function("""([selector,ids])=>{const c=document.querySelector(selector+' canvas.od-live-idle');return c&&!c.hidden&&(c.dataset.equippedItems||'')===ids}""",arg=[ID,' '.join(ids)])
   ck('idle '+('outfit' if ids else 'bare'),pg.locator(ID+' .od-vang-run:visible').count()==0)
  def wear(buy):
   action('bag');action('campaign:items')
   for id in reversed(KIT):
    if buy:action('campaign:buy-'+id)
    action('campaign:equip-'+id)
   action('bag');action('home')
  def throw(pos):
   xy=pg.locator('.zone').evaluate(target,pos)
   assert xy is not None
   if mobile:pg.touchscreen.tap(*xy)
   else:pg.mouse.click(*xy)
  def chase(pos,worn,number=None):
   pg.evaluate('()=>recordRun()');throw(pos)
   pg.locator(ID+' .od-vang-run:visible').wait_for()
   if number is not None:pg.screenshot(path=str(a.out/f'{number}.png'),animations='allow')
   pg.wait_for_timeout(520)
   sample=pg.evaluate('()=>runFrames')
   items=' '.join(worn)
   proof.append({'target':pos,'drawn':sorted(set(x['k'] for x in sample)),'samples':len(sample),'exact':all(x['exact'] for x in sample),'layers':sorted(set(x['equip'] for x in sample))})
   ck('real chase frames match exact independent compositor '+str(pos),len(sample)>=5 and len({(x['x'],x['y']) for x in sample})>=3 and all(
    x['exact'] and x['occludesIdle'] and x['equip']==items and (x['claim']==('run:'+x['k'] if worn else '')) for x in sample))
   if worn==KIT:coverage.update(x['k'] for x in sample)
   pg.locator('.od-ball').wait_for(state='detached')
  pg.goto(URL)
  check_idle([])
  wear(True);check_idle(KIT)
  ck('equips persisted on correct selected Vàng',pg.evaluate('(ids)=>ids.every(id=>state.campaign.gear[id]==="vang")',KIT))
  # Verify other visible authored dogs exist in the ten-pet scenario but have no
  # puppy gear. Then the player puts others into kennel for predictable coverage.
  ck('no other authored yard actors draw juvenile gear',pg.locator('.pet:not([data-kind=vang])').count()==9 and not pg.locator('.pet:not([data-kind=vang]) canvas[data-equipped-items]').count())
  beagle=pg.locator('.pet:not([data-kind=vang]) canvas[data-run-id=beagle]:visible')
  beagle.wait_for()
  ck('another actually running authored pet has no puppy overlays',beagle.get_attribute('data-equipped-items') is None)
  other=pg.locator('.pet:not([data-kind=vang])').evaluate_all('es=>es.map(e=>e.dataset.a.split(":")[1])')
  for id in other:
   action('yardRoster');action('yardpick:'+id);action('swap')
   action('yardRoster');action('home')
  check_idle(KIT);ck('real kennel UI leaves only puppy in yard',pg.locator('.pet').count()==1)
  pg.evaluate(setup,KIT)
  for n,pos in enumerate(([82,62],[16,62],[16,34],[16,80],[71,80])):
   chase(pos,KIT,n)
   check_idle(KIT)
  ck('all 16 poses sampled from normal yard input',coverage=={f'{d}:{i}' for i in range(4) for d in ('left','right','up','down')})
  pg.screenshot(path=str(a.out/'returned-idle.png'))
  pg.reload();check_idle(KIT);pg.evaluate(setup,KIT);chase([82,62],KIT);check_idle(KIT)
  pg.emulate_media(reduced_motion='reduce');check_idle(KIT);throw([82,73]);pg.locator('.od-ball[data-motion=resting]').wait_for();check_idle(KIT)
  ck('reduced motion no run',not pg.locator(ID+' .od-vang-run:visible').count())
  pg.emulate_media(reduced_motion='no-preference')
  # Independently fail one run attachment request. Its exact Idle garment is not
  # affected, other three are still worn while in motion, and no portrait swaps.
  pg.route('**/gear-vang-run-v1/soft-paws.png',lambda route:route.fulfill(status=404,body='fixture: missing overlay'))
  pg.reload();check_idle(KIT)
  partial=[x for x in KIT if x!='soft-paws'];pg.evaluate(setup,partial);chase([82,62],partial);check_idle(KIT)
  pg.unroute('**/gear-vang-run-v1/soft-paws.png')
  wear(False);check_idle([]);pg.evaluate(setup,[]);chase([82,62],[]);check_idle([])
  pg.reload();check_idle([]);ck('removed gear remains absent in save',pg.evaluate('(ids)=>ids.every(id=>state.campaign.gear[id]===null)',KIT))
  ck('no unexpected JS/HTTP errors',not errors)
  (a.out/'proof.json').write_text(json.dumps({'browser':b.version,'viewport':[a.width,h],'checks':checks,'coverage':sorted(coverage),'traces':proof,'errors':errors},indent=2)+'\n')
  cx.close();b.close()
try:
 run();print(f'{len(checks)} checks, all {len(coverage)} exact equipped Run poses at {a.width}x{h}.')
finally:
 srv.shutdown()
 (a.out/'raw.json').write_text(json.dumps({'checks':checks,'traces':proof,'errors':errors},indent=2)+'\n')
