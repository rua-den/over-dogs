"""Real production entry; verify that on-screen living actors use genuine Idle crops.
CHROME_BIN=/path/to/chromium python live-actors-touch.py SITE_OR_REPO PROOF_DIR
No save or input injection. Larger yards explicitly use the shipped QA sandbox.
"""
from pathlib import Path
import sys, os, functools, http.server, json, threading
from playwright.sync_api import sync_playwright
from yard_touch import finger

root=Path(sys.argv[1]).resolve(); proof=Path(sys.argv[2]).resolve();proof.mkdir(exist_ok=True,parents=True)
class Quiet(http.server.SimpleHTTPRequestHandler):
 def log_message(self,*_):pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(root)))
threading.Thread(target=server.serve_forever,daemon=True).start()
base='http://127.0.0.1:%d/'%server.server_port
checks=[];errors=[];measurements=[]
def ck(label,predicate):
 if not predicate:raise AssertionError(label)
 checks.append(label)
def tap(p,selector):finger(p,p.locator(selector+':visible'))
def dog(p,sel): return p.locator(sel+' .od-live-idle:not([hidden])')
def record(p,sel,key):
 actor=dog(p,sel);actor.wait_for(state='visible',timeout=10000)
 data=actor.evaluate("""async c=>{
    const id=c.dataset.identity,clip=ODBattleIdleCatalog.clips[id],tile=c.parentElement;
    const img=new Image();img.src=new URL(clip.file,location.href);await img.decode();
    const frames={};let settle;
    await new Promise((ok,fail)=>{
      const timeout=setTimeout(()=>{ob.disconnect();fail(Error('both source poses not seen: '+id));},9000);
      const ob=new MutationObserver(sample);
      function sample(){
        const f=Number(c.dataset.frame),row=ODBattleIdleCatalog.directions.indexOf(c.dataset.facing);
        const cc=document.createElement('canvas');cc.width=cc.height=clip.cell;
        const ctx=cc.getContext('2d');ctx.drawImage(img,f*clip.cell,row*clip.cell,clip.cell,clip.cell,0,0,clip.cell,clip.cell);
        const pixels=ctx.getImageData(0,0,clip.cell,clip.cell).data,drawn=c.getContext('2d').getImageData(0,0,c.width,c.height).data;
        let h=2166136261,box=[clip.cell,clip.cell,0,0];
        for(let j=0;j<drawn.length;j++){h=Math.imul(h^drawn[j],16777619);if(j%4===3 && drawn[j]>=96){const k=j>>2,x=k%clip.cell,y=Math.floor(k/clip.cell);box=[Math.min(box[0],x),Math.min(box[1],y),Math.max(box[2],x+1),Math.max(box[3],y+1)];}}
        const rect=c.getBoundingClientRect(),r=tile.getBoundingClientRect();
        frames[f]={hash:h>>>0,exact:pixels.length===drawn.length&&pixels.every((v,i)=>v===drawn[i]),face:c.dataset.facing,
        ground:[rect.x+rect.width*clip.pivot[0]/clip.cell,rect.y+rect.height*clip.pivot[1]/clip.cell],
        bounds:box.map((n,i)=>i%2===0?rect.x+rect.width*n/clip.cell:rect.y+rect.height*n/clip.cell),
        slot:[r.x,r.y,r.width,r.height],frame:[rect.x,rect.y,rect.width,rect.height]};
        if(Object.keys(frames).length===2){clearTimeout(timeout);ob.disconnect();ok();}
      }
      ob.observe(c,{attributes:true,attributeFilter:['data-frame']});sample();
    });
    return {id,frames};
 }""")
 fs=list(data['frames'].values());a,b=fs
 ck(key+' truly samples two different source poses',a['exact'] and b['exact'] and a['hash']!=b['hash'] and a['face']==b['face']=='down')
 ck(key+' keeps registered floor pivot & original hit box still',abs(a['ground'][0]-b['ground'][0])<.08 and abs(a['ground'][1]-b['ground'][1])<.08 and a['slot']==b['slot'])
 width,height=p.viewport_size['width'],p.viewport_size['height']
 ck(key+' complete opaque body on screen at an identifiable size',all(0<=r['bounds'][0]<r['bounds'][2]<=width and 0<=r['bounds'][1]<r['bounds'][3]<=height and r['bounds'][3]-r['bounds'][1]>=36 for r in fs))
 measurements.append({'view':key,**data})
 return data
def media(p,sel):
 p.emulate_media(reduced_motion='reduce')
 p.wait_for_function("s=>document.querySelector(s+' .od-live-idle')?.dataset.frame==='0'",arg=sel)
 c=dog(p,sel); s=c.evaluate("c=>[c.dataset.frame,c.getBoundingClientRect().y]");p.wait_for_timeout(1550)
 ck('reduced holds first authentic frame without translation',c.evaluate("c=>[c.dataset.frame,c.getBoundingClientRect().y]")==s)
 p.emulate_media(reduced_motion='no-preference')
 p.evaluate("Object.defineProperty(document,'hidden',{configurable:true,value:true});document.dispatchEvent(new Event('visibilitychange'))")
 s=c.get_attribute('data-frame'); p.wait_for_timeout(1450)
 ck('hidden stops actor pose timer',c.get_attribute('data-frame')==s)
 p.evaluate("delete document.hidden;document.dispatchEvent(new Event('visibilitychange'))")
def homeSave(p):return p.evaluate("JSON.parse(localStorage.getItem('overdogs.p0a5.home.v004'))")
with sync_playwright() as pw:
 browser=pw.chromium.launch(headless=True,executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
 try:
  for width,height in [(390,844),(320,568)]:
   ctx=browser.new_context(viewport={'width':width,'height':height},is_mobile=True,has_touch=True,device_scale_factor=1)
   p=ctx.new_page();p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda r:errors.append(str(r.status)+' '+r.url) if r.status>=400 else None)
   p.goto(base);p.wait_for_selector('#nickname');gate='.coverHero';pup='.zone .pet[data-kind="vang"]'
   record(p,gate,str(width)+' owner entry at gate');media(p,gate);p.screenshot(path=str(proof/('gate-'+str(width)+'.png')))
   p.locator('#nickname').fill('Vàng nhà');tap(p,'[data-a=adopt]')
   record(p,pup,str(width)+' after adoption, before first feed');h=homeSave(p);ck('fresh yard has exactly its chosen puppy before feeding',p.locator('.zone .pet').count()==1 and h['name']=='Vàng nhà' and h['rice']==1 and not h['fed'])
   p.screenshot(path=str(proof/('first-meal-'+str(width)+'.png')))
   # Choose the original icon, then keyboard-free return without changing the food.
   tap(p,pup);p.wait_for_selector('#app[data-scene=profile]');ck('profile remains a static portrait, not an actor',not p.locator('.od-live-idle').count())
   tap(p,'[data-a=home]');tap(p,'[data-a="feed:0"]')
   record(p,pup,str(width)+' after first meal');h=homeSave(p)
   ck('real first feeding applied once, keeps nickname, does not allow free recruits',h['rice']==0 and h['fed'] and h['owned']==[0] and h['name']=='Vàng nhà')
   tap(p,'[data-a=ball]');ck('young dog never slides or chases without a real run sheet',p.locator('.zone .pet[data-chasing]').count()==0 and p.locator(pup).get_attribute('data-atlas') is None)
   p.reload();p.wait_for_selector('#app[data-scene=home]');record(p,pup,str(width)+' live after reload')
   ck('normal saves unchanged by replaying idle',homeSave(p)['food']==h['food'] and homeSave(p)['fed'] and homeSave(p)['name']==h['name'])
   # 10-dog fixture: real ownership sandbox, no real-save manipulation.
   p.goto(base+'prototypes/p0a5-04/?scene=ten');p.wait_for_selector('.zone .pet')
   p.wait_for_function("[...document.querySelectorAll('.zone .pet')].length===10 && [...document.querySelectorAll('.zone .pet')].every(e=>e.querySelector('.pup[data-actor-identity] canvas'))")
   ck('ten active household actors all mount their canonical art',p.locator('.zone .pet .pup[data-actor-identity]').count()==10)
   trace=p.evaluate("""()=>new Promise(ok=>{
    const rows=[...document.querySelectorAll('.zone .pet')],seen=new Map(rows.map(e=>[e,new Set])); const end=performance.now()+5500;
    function loop(){ for(const e of rows){const c=e.querySelector('canvas');if(!c.hidden&&c.parentElement.hasAttribute('data-live-pose'))seen.get(e).add('idle-'+c.dataset.frame);
      if(c.hidden && e.dataset.atlas)seen.get(e).add('run-'+e.dataset.frame);}
      if(performance.now()<end)requestAnimationFrame(loop);else ok(Object.fromEntries([...seen].map(([e,s])=>[e.dataset.a,{kind:e.dataset.kind,realRun:!!e.dataset.atlas,identity:e.querySelector('canvas').dataset.identity,poses:[...s]}])));}
    loop();})""")
   ck('no-run actors are grounded, genuinely blink, never claim Run',all('idle-0' in v['poses'] and 'idle-1' in v['poses'] and all(s.startswith('idle-') for s in v['poses']) for v in trace.values() if not v['realRun']))
   ck('original moving actors show their run, not the idle slid around',any(len([s for s in v['poses'] if s.startswith('run-')])>1 for v in trace.values() if v['realRun']))
   measurements.append({'view':str(width)+'10-dog roster', 'actors':trace})
   ctx.close()
  # Broken media should not erase opening art or block naming / adoption / feed.
  ctx=browser.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True);p=ctx.new_page();p.route('**/vang-battle.png',lambda r:r.fulfill(status=200,content_type='image/png',body=b'broken'))
  p.goto(base);p.wait_for_selector('#nickname');p.wait_for_function("()=>{const a=document.querySelector('.coverHero .pup');return a?.dataset.actorIdentity&&!a.querySelector('canvas')&&!a.hasAttribute('data-live-pose')}");ck('unavailable sprite retains original Vàng illustration','dogs.png' in p.locator('.coverHero .pup').evaluate("n=>getComputedStyle(n).backgroundImage"))
  tap(p,'[data-a=adopt]');tap(p,'[data-a="feed:0"]');ck('unavailable media cannot gate new game or feed',homeSave(p)['fed']);ctx.close()
  ck('all valid-art routes have no HTTP/JS errors',not errors)
  (proof/'live-actors.json').write_text(json.dumps({'status':'PASS','browser':browser.version,'checks':checks,'measurements':measurements,'errors':errors},ensure_ascii=False,indent=2)+'\n');print(len(checks),'checks PASS; exact actor source rectangles & native touch route',flush=True)
 finally:browser.close();server.shutdown()
