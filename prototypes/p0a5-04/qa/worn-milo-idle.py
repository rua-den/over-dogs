#!/usr/bin/env python3
"""Audit named Milo in Classic household UI, with no manufactured save or input."""
import functools
import hashlib
import json
import os
import sys
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright

from yard_touch import finger

OUT=Path(sys.argv[1]).resolve()
PROTO=(Path(os.environ["OVERDOGS_PACKAGE"]).resolve()/"prototypes"/"p0a5-04" if os.getenv("OVERDOGS_PACKAGE") else Path(__file__).resolve().parents[1])
OUT.mkdir(parents=True,exist_ok=True)

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*args):pass

server=ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Quiet,directory=str(PROTO.parents[1])))
threading.Thread(target=server.serve_forever,daemon=True).start()
URL=f"http://127.0.0.1:{server.server_port}/" if os.getenv("OVERDOGS_PACKAGE") else f"http://127.0.0.1:{server.server_port}/prototypes/p0a5-04/"
CANONS=PROTO/"art"
BASE_HASH="3cde1b5cee9eacb7e53a74ae522d117c52a6f1777fd43e4c23d478d69106934d"
YA='.pet[data-kind=milo] canvas.od-live-idle'
YV='.pet[data-kind=vang] canvas.od-live-idle'
BM='.od-b-token:not(.foe) canvas[data-identity=milo]'
BV='.od-b-token:not(.foe) canvas[data-identity=vang-battle]'
KITS=(
    ["field-vest","soft-paws","cloth-band","red-collar"],
    ["field-vest","leather-paws","blue-band","reed-collar"],
    ["field-vest","runner-paws","guard-band","tin-collar"],
)
PIXELS="""async ([locator,expected])=>{
    const c=document.querySelector(locator),id=c.dataset.identity,z=c.width;
    const source=ODBattleIdleCatalog.clips[id], fits={'milo':'gear-milo-idle-v1','vang-battle':'gear-vang-idle-v1'};
    const loaded=await Promise.all([source.file,...expected.map(k=>'art/'+fits[id]+'/'+k+'.png')].map(async url=>{
       const im=new Image();im.src=url;await im.decode();return im;
    }));
    const refreshed=document.querySelector(locator);
    if(refreshed!==c||c.hidden)return null;
    const row=ODBattleIdleCatalog.directions.indexOf(c.dataset.facing),f=Number(c.dataset.frame);
    const canvas=document.createElement('canvas');canvas.width=canvas.height=z;
    const ctx=canvas.getContext('2d');ctx.imageSmoothingEnabled=false;
    ctx.drawImage(loaded[0],f*z,row*z,z,z,0,0,z,z);
    const base=canvas.toDataURL();
    for(const layer of loaded.slice(1))ctx.drawImage(layer,f*z,row*z,z,z,0,0,z,z);
    const value=c.toDataURL();
    return {matches:value===canvas.toDataURL(),sameAsBare:value===base,items:c.dataset.equippedItems||'',
            face:c.dataset.facing,frame:f,width:z,scale:c.style.getPropertyValue('--idle-facing-scale')};
}"""

checks={}
errors=[]
def open_page(browser,w,h,reduced="reduce"):
    ctx=browser.new_context(viewport={"width":w,"height":h},is_mobile=w<900,has_touch=w<900,
                            device_scale_factor=1,reduced_motion=reduced)
    p=ctx.new_page()
    p.set_default_timeout(9000)
    p.on("pageerror",lambda exc:errors.append(str(exc)))
    p.on("response",lambda r:errors.append(f"{r.status} {r.url}") if r.status>=400 else None)
    return ctx,p

def read_exact(p,locator,items):
    p.wait_for_function("([s,items])=>{const c=document.querySelector(s);return !!(c&&!c.hidden&&c.dataset.facing&&(c.dataset.equippedItems||'')===items)}",
                        arg=[locator," ".join(items)])
    data=p.evaluate(PIXELS,[locator,items])
    assert data and data["matches"] and data["sameAsBare"]==(not items),data
    assert data["items"]==" ".join(items),data
    if "milo" in locator:
        assert data["width"]==256
        if data["face"]=="down":assert data["scale"]=="0.82",data
    return data


def assert_owners(p):
    bad='canvas[data-equipped-items]:not([data-identity=milo]):not([data-identity=vang-battle]),.od-b-token.foe canvas[data-equipped-items]'
    assert p.locator(bad).count()==0

def fresh(browser):
    ctx,p=open_page(browser,390,844)
    tap=lambda q:finger(p,p.locator(q+':visible'))
    act=lambda k:tap(f'[data-a="{k}"]')
    p.goto(URL)
    act("adopt");act("feed:0");act("map");act("stage");act("battle")
    tutorial=read_exact(p,BV,[])
    assert p.locator(BM).count()==0,"tutorial must keep its fixed neighbors"
    tap('[data-action="start"]');tap('[data-action="speed4"]')
    act("claim");act("lineup");act("campaign:recruit-milo")
    p.reload()
    bare=read_exact(p,YA,[])
    p.screenshot(path=str(OUT/"fresh-adopted-milo.png"))
    checks["fresh"]={"tutorialOriginalVang":tutorial,"tutorialMiloCount":0,"recruitedMilo":bare,"afterRealPrologue":True}
    ctx.close()
    print("fresh recruit verified",flush=True)

def journey(browser,w,h,kit):
    ctx,p=open_page(browser,w,h)
    def tap(q):
        l=p.locator(q+':visible')
        if w>=900:
            l.first.click()
            return
        # Keep a real touch target below the sticky try-on preview. There is
        # intentionally no synthetic button action or forced event dispatch.
        if '[data-a="campaign:buy-' in q or '[data-a="campaign:equip-' in q:
            point=l.first.evaluate("""e=>{
                const sc=e.closest('.od-detail-flow');
                if(!sc)return null;
                const rect=sc.getBoundingClientRect();
                for(const f of [.78,.70,.90,.56,.64,.96]){
                    let a=e.getBoundingClientRect();sc.scrollTop+=((a.top+a.bottom)/2-rect.top-rect.height*f);
                    a=e.getBoundingClientRect();
                    for(const xx of [.5,.28,.72])for(const yy of [.5,.27,.75]){
                        const x=a.left+a.width*xx,y=a.top+a.height*yy,t=document.elementFromPoint(x,y);
                        if(t&&(t===e||e.contains(t)))return [x,y];
                    }
                }
                return null;
            }""")
            if point is not None:
                p.touchscreen.tap(*point)
                return
        finger(p,l)
    def act(id):tap(f'[data-a="{id}"]')
    def gear():
        act("yardRoster");act("yardpick:2");act("campaign:gear-for-milo")
        assert p.locator('.od-detail-hero').get_attribute('data-profile-fit')=="milo"
    def home():
        act("bag");act("home")
        p.wait_for_selector('#app[data-scene=home]')
    def snapshot(tag):
        p.screenshot(path=str(OUT/f"{w}-{tag}.png"))
    p.goto(URL+'?scene=ten')
    rows={"yardBare":read_exact(p,YA,[]),"juvenileBare":read_exact(p,YV,[])}
    snapshot("yard-bare")
    gear()
    for item in kit:
        act("campaign:buy-"+item)
        assert p.locator(f'[data-fitted-gear="{item}"]').count()==0,item
        act("campaign:equip-"+item)
        assert p.evaluate('(id)=>state.campaign.gear[id]',item)=="milo"
        assert p.locator(f'[data-fitted-gear="{item}"]').count()==1,item
    snapshot("profile-worn")
    home()
    rows["yardWorn"]=read_exact(p,YA,kit)
    rows["vangUnaffected"]=read_exact(p,YV,[])
    assert_owners(p)
    snapshot("yard-worn")
    p.reload()
    rows["yardReload"]=read_exact(p,YA,kit)
    # The body layer hidden by authentic old run imagery is not re-used as a new Run skin.
    p.emulate_media(reduced_motion="no-preference")
    rows["unmodifiedRun"]=p.wait_for_function(r"""s=>{
       const c=document.querySelector(s),el=c.closest('.pet'),icon=c.parentElement;
       return c.hidden&&!icon.hasAttribute('data-live-pose')&&el.dataset.atlas==='milo'
           &&/milo256\.png/.test(getComputedStyle(icon).backgroundImage) ?
           {hiddenIdle:c.hidden,legacySource:getComputedStyle(icon).backgroundImage,atlas:el.dataset.atlas}:false;
    }""",arg=YA).json_value()
    run=p.evaluate("""async source=>{
        const url=source.slice(5,-2),i=new Image();i.src=url;await i.decode();
        const data=await (await fetch(url)).arrayBuffer();
        const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',data)),b=>b.toString(16).padStart(2,'0')).join('');
        return {width:i.naturalWidth,height:i.naturalHeight,hash};
    }""",rows["unmodifiedRun"]["legacySource"])
    assert (run["width"],run["height"])==(1024,1024) and run["hash"]==hashlib.sha256((PROTO.parent/"p0a5-03/milo256.png").read_bytes()).hexdigest()
    rows["unmodifiedRun"]["decodedStockAtlas"]=run
    p.emulate_media(reduced_motion="reduce")
    rows["sameGearAfterRun"]=read_exact(p,YA,kit)
    act("map");act("campaign:stage-0");act("campaign:fight")
    rows["battleSetupWorn"]=read_exact(p,BM,kit);rows["battleVangBare"]=read_exact(p,BV,[])
    assert_owners(p)
    snapshot("battle-setup")
    tap('[data-action="start"]')
    assert p.locator('.od-mvp-battle[data-mode=fight]').count()==1
    rows["battleFightWorn"]=read_exact(p,BM,kit)
    assert_owners(p)
    snapshot("battle-fight")
    p.reload()
    rows["afterInterruptedBattle"]=read_exact(p,YA,kit)
    # Transfer collar via Vàng’s own UI. Mayo/Milo shares no wardrobe state by species.
    act("bag");act("campaign:items")
    assert p.locator('.od-detail-hero').get_attribute('data-profile-fit')=="vang"
    collar=kit[-1];act("campaign:equip-"+collar)
    assert p.evaluate('(id)=>state.campaign.gear[id]',collar)=="vang"
    home()
    rows["miloTailoredAfterTransfer"]=read_exact(p,YA,kit[:-1])
    rows["vangRealTransfer"]=read_exact(p,YV,[collar])
    assert_owners(p)
    gear()
    for item in kit[:-1]:
        act("campaign:equip-"+item)
        assert p.evaluate('(id)=>state.campaign.gear[id]',item) is None
    home()
    rows["removedBare"]=read_exact(p,YA,[])
    rows["sameTicksVangE2E"]=read_exact(p,YV,[collar])
    if w==1280:
        # Test the exact renderer with deliberate input from a visually distinct generic Cardigan.
        # No game state or public roster is modified.
        rows["genericCardigan"]=p.evaluate("""async kit=>{
          const idle=ODBattleIdle.create(),host=document.createElement('div');
          document.body.append(host);idle.actor(host,901,'cardigan','left',kit);
          const canvas=host.querySelector('canvas');
          for(let i=0;i<60&&canvas.hidden;i++) await new Promise(r=>setTimeout(r,20));
          const out={identity:canvas.dataset.identity,visible:!canvas.hidden,fitted:canvas.dataset.equippedItems||''};
          idle.destroy();host.remove();return out;
        }""",kit)
        assert rows["genericCardigan"]=={"identity":"cardigan","visible":True,"fitted":""}
    assert_owners(p)
    checks[str(w)]=rows
    ctx.close()
    print(f"{w}px journey verified",flush=True)

try:
    assert hashlib.sha256((CANONS/"roster-v003/atlas/milo/idle.png").read_bytes()).hexdigest()==BASE_HASH
    with sync_playwright() as pw:
        with pw.chromium.launch(executable_path=os.getenv("CHROME_BIN","/usr/bin/chromium"),args=["--no-sandbox","--disable-dev-shm-usage"]) as browser:
            fresh(browser)
            for (w,h),kit in zip(((320,568),(390,844),(1280,800)),KITS,strict=True):
                journey(browser,w,h,kit)
finally:
    server.shutdown()
    (OUT/"checks.json").write_text(json.dumps({"checks":checks,"errors":errors},indent=2,ensure_ascii=False)+"\n")
assert not errors,errors
print("real fresh tutorial and Milo recruit + 3 full equip/run/battle/transfer/unequip journeys;",len({x for kit in KITS for x in kit}),"unique items")
