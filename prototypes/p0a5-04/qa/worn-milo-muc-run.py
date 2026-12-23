#!/usr/bin/env python3
"""Milo and Mực: fitted overlays follow the original stock distance-clock Run."""
import functools
import json
import os
import sys
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright

from yard_touch import finger

PACKAGE, OUT = map(lambda p: Path(p).resolve(), sys.argv[1:3])
OUT.mkdir(parents=True, exist_ok=True)

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

server = ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(PACKAGE)))
threading.Thread(target=server.serve_forever, daemon=True).start()
URL = f"http://127.0.0.1:{server.server_port}/"
DOGS = {
    "milo":(2,"milo",256,"../p0a5-03/milo256.png","0485a75ec89f9b274027748977eba94068c8a341535cb72060cc8196f43a71b8"),
    "collie":(5,"border-collie",128,"art/run/border-collie.webp","fcf2b1a693dba3399c2fc3909f1b6902cf8a60d3c8625e8c820e4722cee550c2"),
}
MILO=["field-vest","soft-paws","cloth-band","red-collar"]
MUC=["leather-paws","blue-band","reed-collar"]
ALL={f"{d}:{n}" for d in ("down","left","right","up") for n in range(4)}
RECEIPT={}
ERRORS=[]
def viewport(browser, w, h):
    c = browser.new_context(viewport={"width": w, "height": h}, is_mobile=w<900, has_touch=w<900,
                            reduced_motion="reduce", device_scale_factor=1)
    p = c.new_page()
    p.set_default_timeout(10000)
    p.on("pageerror", lambda e: ERRORS.append(str(e)))
    p.on("response", lambda r: ERRORS.append(f"{r.status} {r.url}") if r.status >= 400 else None)
    return c, p

def tap(p, w, selector):
    e = p.locator(selector+":visible").first
    if w >= 900:
        e.click()
    elif 'campaign:buy-' in selector or 'campaign:equip-' in selector:
        # Hit a real visible target below the sticky item preview; no synthetic clicks.
        pt = e.evaluate("""e=>{
          const sc=e.closest('.od-detail-flow'); if(!sc)return null;
          const rect=sc.getBoundingClientRect();
          for(const f of [.78,.70,.90,.56,.64,.96]){
            let a=e.getBoundingClientRect();sc.scrollTop+=(a.top+a.bottom)/2-rect.top-rect.height*f;
            a=e.getBoundingClientRect();
            for(const xx of [.5,.28,.72])for(const yy of [.5,.27,.75]){
              const x=a.left+a.width*xx,y=a.top+a.height*yy,t=document.elementFromPoint(x,y);
              if(t&&(t===e||e.contains(t)))return [x,y]
            }
          }
          return null
        }""")
        p.touchscreen.tap(*pt) if pt else finger(p, e)
    else:
        finger(p, e)


def yard(n):
    return f'.pet[data-a="dog:{n}"]'

def idle(p, owner, expected):
    p.wait_for_function("""([s,e])=>{const node=document.querySelector(s);
      const c=node?.querySelector('.od-live-idle');
      return !!(c&&!c.hidden&&(c.dataset.equippedItems||'')===e&&node.querySelector('canvas.od-stock-run-gear:not([hidden])')===null);
    }""",arg=[yard(DOGS[owner][0]),' '.join(expected)])

PREP="""async ([dogs,kits])=>{
 const source=async file=>{const im=new Image();im.src=file;await im.decode();return im};
 const headings=['down','left','right','up'], records={}, errors=[];
 for(const [owner,[number,identity,z,body,hash]] of Object.entries(dogs)){
  const kit=kits[owner], selector='.pet[data-a="dog:'+number+'"]';
  const layers=await Promise.all(kit.map(item=>source('art/gear-'+owner+'-run-v1/'+item+'.png')));
  const png=await (await fetch(body)).arrayBuffer();
  const digest=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',png)),n=>n.toString(16).padStart(2,'0')).join('');
  if(digest!==hash)throw Error(owner+' wrong actual stock body bytes');
  const expected={}, c=document.createElement('canvas');c.width=c.height=z;
  const ctx=c.getContext('2d',{willReadFrequently:true});ctx.imageSmoothingEnabled=false;
  for(let dir=0;dir<4;dir++)for(let col=0;col<4;col++){
     ctx.clearRect(0,0,z,z);
     for(const img of layers)ctx.drawImage(img,col*z,dir*z,z,z,0,0,z,z);
     const data=ctx.getImageData(0,0,z,z).data;
     if(layers.length&&!data.some((n,k)=>k%4===3&&n>0))throw Error(owner+' invisible frame');
     expected[headings[dir]+':'+col]=data;
  }
  records[owner]={selector,kit:kit.join(' '),identity,z,body,hash,expected,seen:{},positions:new Set()};
 }
 window.stopObservation?.();
 let on=true,render;
 window.stopObservation=()=>{on=false;cancelAnimationFrame(render)};
 window.wearReceipt=()=>({errors:[...errors],dogs:Object.fromEntries(Object.entries(records).map(([owner,r])=>[owner,{seen:r.seen,positions:r.positions.size,bodyHash:r.hash}]))});
 function noteFrames(){
   if(!on)return;
   for(const [owner,r] of Object.entries(records)){
      const dog=document.querySelector(r.selector);if(!dog)continue;
      const c=dog.querySelector('canvas.od-stock-run-gear:not([hidden])');if(!c)continue;
      const k=c.dataset.facing+':'+c.dataset.frame,base=c.parentElement;
      const key=headings[+dog.dataset.dir]+':'+dog.dataset.frame;
      const style=getComputedStyle(base), transform=style.transform==='none'?1:new DOMMatrixReadOnly(style.transform).a;
      const scale=owner==='milo'&&+dog.dataset.dir===0?.82:1;
      const pixel=c.getContext('2d').getImageData(0,0,r.z,r.z).data;
      const err=r.kit!==c.dataset.equippedItems||r.identity!==c.dataset.runId||
        c.dataset.equippedFrames!=='run:'+k||key!==k||
        !style.backgroundImage.includes(r.body.split('/').at(-1))||
        Math.abs(transform-scale)>.001||getComputedStyle(c).transform!=='none'||
        base.querySelector('.od-live-idle:not([hidden])')||
        !r.expected[k]||!pixel.every((n,i)=>n===r.expected[k][i]);
      if(err&&errors.length<6)errors.push({owner,k,key,items:c.dataset.equippedItems,body:style.backgroundImage,transform});
      if(!err)r.seen[k]=(r.seen[k]??0)+1;
      r.positions.add(dog.style.left+':'+dog.style.top);
   }
   render=requestAnimationFrame(noteFrames);
 }
 render=requestAnimationFrame(noteFrames);
}"""

def journey(browser,w,h,full=False):
    ctx,p=viewport(browser,w,h)
    act=lambda id:tap(p,w,f'[data-a="{id}"]')
    def home():
        act("bag");act("home")
        p.wait_for_selector('#app[data-scene=home]')
    def select(owner):
        n=DOGS[owner][0]
        act("yardRoster");act(f"yardpick:{n}");act("campaign:gear-for-"+owner)
    def wear(owner, kit, buy=True):
        select(owner)
        for item in kit:
            if buy and p.locator(f'[data-a="campaign:buy-{item}"]').count():
                act("campaign:buy-"+item)
            act("campaign:equip-"+item)
            assert p.evaluate('(id)=>state.campaign.gear[id]',item)==owner
        home()
    def throw(x,y):
        xy=p.locator('.zone').evaluate("""(e,[x,y])=>{
          const r=e.getBoundingClientRect(),free=[];
          for(let a=15;a<=85;a++)for(let b=33;b<=81;b++){
            const px=Math.round(r.left+r.width*a/100),py=Math.round(r.top+r.height*b/100);
            if(document.elementFromPoint(px,py)===e)free.push([px,py,(a-x)**2+(b-y)**2]);
          }
          return free.sort((a,b)=>a[2]-b[2])[0]?.slice(0,2);
        }""",[x,y])
        assert xy
        p.touchscreen.tap(*xy) if w<900 else p.mouse.click(*xy)
        p.wait_for_selector('.od-ball')
    def good_receipt():
        data=p.evaluate('wearReceipt()')
        assert not data['errors'],data['errors']
        return data
    p.goto(URL+'?scene=ten')
    # A stocked preview supplies coins only; kennel/gear/ball/state writes are
    # produced by actual touch and button actions.
    wear('milo',MILO)
    wear('collie',MUC)
    idle(p,'milo',MILO);idle(p,'collie',MUC)
    assert p.locator('.pet:not([data-a="dog:2"]):not([data-a="dog:5"]) .od-stock-run-gear').count()==0
    others=p.locator('.pet:not([data-a="dog:2"]):not([data-a="dog:5"])').evaluate_all('ds=>ds.map(e=>e.dataset.a.split(":")[1])')
    for n in others:
        act('yardRoster');act('yardpick:'+n);act('swap')
        act('yardRoster');act('home')
    assert p.locator('.pet').count()==2
    p.evaluate(PREP,[DOGS,{'milo':MILO,'collie':MUC}])
    p.emulate_media(reduced_motion="no-preference")
    for j,(x,y) in enumerate([(84,56),(16,56),(16,34),(17,80),(84,80),(81,34),(34,35),(72,77)]):
        throw(x,y)
        p.locator('.od-ball').wait_for(state="detached")
        data=good_receipt()
        if all(set(v['seen'])==ALL for v in data['dogs'].values()):
            break
        if not full and j>=2:
            break
    taken=good_receipt()
    assert all(v['positions']>=8 and len(v['seen'])>=4 for v in taken['dogs'].values()),taken
    if full:
        assert all(set(v['seen'])==ALL for v in taken['dogs'].values()),taken
    # Capture an actual worn moving state, then switch preferences while it moves.
    throw(84,71)
    p.wait_for_selector(yard(2)+' canvas.od-stock-run-gear:visible')
    p.screenshot(path=str(OUT/f'{w}-live-run.png'),animations='allow')
    p.emulate_media(reduced_motion='reduce')
    idle(p,'milo',MILO);idle(p,'collie',MUC)
    assert not p.locator('.od-stock-run-gear:visible').count()
    p.reload()
    idle(p,'milo',MILO);idle(p,'collie',MUC)
    wear('collie',['field-vest'],buy=False)
    idle(p,'milo',MILO[1:]);idle(p,'collie',['field-vest',*MUC])
    p.evaluate(PREP,[DOGS,{'milo':MILO[1:],'collie':['field-vest',*MUC]}])
    p.emulate_media(reduced_motion='no-preference')
    throw(82,57);p.locator('.od-ball').wait_for(state='detached')
    after=good_receipt()
    assert all(v['positions']>2 for v in after['dogs'].values()),after
    p.emulate_media(reduced_motion='reduce')
    act('runDemo')
    assert p.locator('.od-run-zone .od-stock-run-gear').count()==0
    assert p.locator('.od-run-zone [data-kind=milo]').count()==1
    act('home');select('milo')
    for item in MILO[1:]:
        act('campaign:equip-'+item)
        assert p.evaluate('(id)=>state.campaign.gear[id]',item) is None
    home();p.reload()
    idle(p,'milo',[]);idle(p,'collie',['field-vest',*MUC])
    assert not p.locator(yard(2)+' .od-stock-run-gear').count()
    p.emulate_media(reduced_motion='no-preference')
    throw(81,73)
    p.wait_for_function('''s=>{const t=document.querySelector(s);return t?.querySelector('.od-live-idle').hidden &&
      getComputedStyle(t.querySelector('.pup')).backgroundImage.includes('milo256.png') &&
      !t.querySelector('.od-stock-run-gear')}''',arg=yard(2))
    RECEIPT[str(w)]={'original':taken,'afterTransfer':after,'prefersReduceIdle':True,
                     'noGearInCompareRoute':True,'removedGearPersistAndBodyStillRuns':True}
    ctx.close()
    print(f"{w}px: original CSS body, exact independently painted moving layers, transfer, reduced Idle",flush=True)

try:
    with sync_playwright() as pw:
        with pw.chromium.launch(executable_path=os.environ["CHROME_BIN"],args=["--no-sandbox","--disable-dev-shm-usage"]) as browser:
            for w,h in ((390,844),(320,568),(1280,800)):
                journey(browser,w,h,w==390)
finally:
    server.shutdown()
    (OUT/"checks.json").write_text(json.dumps({"checks":RECEIPT,"errors":ERRORS},indent=2,ensure_ascii=False)+"\n")
assert not ERRORS,ERRORS
