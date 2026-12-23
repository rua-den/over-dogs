#!/usr/bin/env python3
"""Lạp Xưởng/Bánh Bao: real pocket-to-Idle wear journeys in the exact packed game."""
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
PREFLIGHT = "--preflight" in sys.argv[3:]
OUT.mkdir(parents=True, exist_ok=True)

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass

server = ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(PACKAGE)))
threading.Thread(target=server.serve_forever, daemon=True).start()
URL = f"http://127.0.0.1:{server.server_port}/"
ITEMS = (
    ["field-vest", "soft-paws", "cloth-band", "red-collar"],
    ["field-vest", "leather-paws", "blue-band", "reed-collar"],
    ["field-vest", "runner-paws", "guard-band", "tin-collar"],
)
DOGS = {"dachshund": (13, "dachshund"), "pug": (14, "pug")}
RECEIPT = {}
ERRORS = []
PIXELS = """async ([sel, items, bank]) => {
  const c=document.querySelector(sel), source=ODBattleIdleCatalog.clips[c.dataset.identity], z=c.width;
  const loaded=await Promise.all([source.file,...items.map(x=>'art/gear-'+bank+'-idle-v1/'+x+'.png')].map(async file=>{
    const im=new Image();im.src=file;await im.decode();return im
  }));
  if(!c.isConnected||c.hidden)return null;
  const row=ODBattleIdleCatalog.directions.indexOf(c.dataset.facing),f=+c.dataset.frame;
  const cl=document.createElement('canvas'); cl.width=cl.height=z;
  const ctx=cl.getContext('2d'), stamp=im=>ctx.drawImage(im,f*z,row*z,z,z,0,0,z,z);
  stamp(loaded[0]);
  const bare=cl.toDataURL(), value=c.toDataURL();
  loaded.slice(1).forEach(stamp);
  return {row,f,matches:value===cl.toDataURL(),sameAsBare:value===bare,
    actual:c.dataset.equippedItems||'',identity:c.dataset.identity};
}"""
def yard(n):
    return f'.pet[data-a="dog:{n}"] canvas.od-live-idle'

def battle(id):
    return f'.od-b-token:not(.foe) canvas[data-identity="{DOGS[id][1]}"]'

def inspect(p, selector, expected, bank):
    p.wait_for_function("""([s,e])=>{const c=document.querySelector(s);
      return !!(c&&!c.hidden&&c.dataset.frame&&(c.dataset.equippedItems||'')===e);
    }""", arg=[selector, " ".join(expected)])
    r = p.evaluate(PIXELS, [selector, expected, bank])
    assert r and r["matches"] and r["sameAsBare"] == (not expected) and r["actual"] == " ".join(expected), r
    return r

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

def journey(browser, w, h, idx):
    ctx, p = viewport(browser,w,h)
    act=lambda id:tap(p,w,f'[data-a="{id}"]')
    rows={}
    p.goto(URL+"?scene=ten")
    def home():
        act("bag");act("home")
        p.wait_for_selector('#app[data-scene=home]')
    def gear(owner):
        act("yardRoster");act(f"yardpick:{DOGS[owner][0]}");act("campaign:gear-for-"+owner)
        assert p.locator(".od-detail-hero").get_attribute("data-profile-fit")==owner
    def buy_or_wear(item,owner):
        if p.locator(f'[data-a="campaign:buy-{item}"]').count():
            act("campaign:buy-"+item)
            assert p.locator(f'[data-fitted-gear="{item}"]').count()==0
        act("campaign:equip-"+item)
        assert p.locator(f'[data-fitted-gear="{item}"]').count()==1
        assert p.evaluate("(id)=>state.campaign.gear[id]",item)==owner
    def check_yard(label, dachshund, pug):
        rows[label]={"dachshund":inspect(p,yard(13),dachshund,"dachshund"),"pug":inspect(p,yard(14),pug,"pug")}
    def capture(label):
        p.screenshot(path=str(OUT/f"{w}-{label}.png"))
    def assert_neutral():
        assert not p.locator('.od-b-token.foe canvas[data-equipped-items]').count()
        # This context only bought gear for the two named test dogs.
        assert not p.locator('canvas[data-equipped-items]:not([data-identity=dachshund]):not([data-identity=pug])').count()
    ckit,gkit=ITEMS[idx],ITEMS[(idx+1)%len(ITEMS)]
    check_yard("bare-yard", [], [])
    capture("yard-bare")
    gear("dachshund")
    for item in ckit: buy_or_wear(item,"dachshund")
    capture("dachshund-profile")
    home()
    gear("pug")
    for item in gkit: buy_or_wear(item,"pug")
    capture("pug-profile")
    home()
    check_yard("worn-yard",ckit[1:],gkit)
    p.reload()
    check_yard("worn-reloaded",ckit[1:],gkit)
    capture("yard-worn")
    p.emulate_media(reduced_motion="no-preference")
    for who,n,stem in (("dachshund",13,"dachshund"),("pug",14,"pug")):
        rows[f"{who}-bare-running"]=p.wait_for_function("""([s,name])=>{
          const c=document.querySelector(s);
          return !!(c?.hidden&&!c.parentElement.hasAttribute('data-live-pose')&&
            getComputedStyle(c.parentElement).backgroundImage.includes('/art/run/'+name+'.webp'))
        }""",arg=[yard(n),stem]).json_value()
    p.emulate_media(reduced_motion="reduce")
    check_yard("worn-after-reduction",ckit[1:],gkit)
    act("lineup");act("campaign:toggle-milo");act("campaign:toggle-pug")
    act("map");act("campaign:stage-0");act("campaign:fight")
    for label in ("formation","fight"):
        if label=="fight":
            tap(p,w,'[data-action="start"]')
            assert p.locator('.od-mvp-battle[data-mode=fight]').count()==1
        rows[label]={"dachshund":inspect(p,battle("dachshund"),ckit[1:],"dachshund"),
                     "pug":inspect(p,battle("pug"),gkit,"pug")}
        assert_neutral()
        capture(label)
    p.reload()
    check_yard("worn-after-interruption",ckit[1:],gkit)
    gear("dachshund")
    buy_or_wear("field-vest","dachshund")
    home()
    check_yard("vest-transferred",ckit,gkit[1:])
    gear("dachshund")
    for item in ckit: act("campaign:equip-"+item)
    home()
    check_yard("removed-dachshund-unchanged-pug",[],gkit[1:])
    assert_neutral()
    ctx.close()
    RECEIPT[str(w)]=rows
    print(f"{w}: item buy/equip, source exact, stock Run, reduced Idle, full battle, reload, transfer and removal",flush=True)

def fresh(browser):
    """Pug really joins after the first actual campaign win and reward, never from gallery."""
    ctx,p=viewport(browser,390,844)
    act=lambda id:tap(p,390,f'[data-a="{id}"]')
    speed=lambda:tap(p,390,'[data-action="speed4"]')
    start=lambda:tap(p,390,'[data-action="start"]')
    p.goto(URL)
    act("adopt");act("feed:0");act("map");act("stage");act("battle")
    assert p.locator('canvas[data-equipped-items]').count()==0
    start();speed()
    p.wait_for_selector('[data-a="claim"]:visible',timeout=30000)
    act("claim");act("lineup")
    for owner in ("collie","milo","golden","dachshund"):
        act("campaign:recruit-"+owner)
    assert not p.locator('[data-a="campaign:recruit-pug"]').count()
    act("map");act("campaign:stage-0");act("campaign:fight")
    assert not p.locator(battle("pug")).count()
    start();speed()
    p.wait_for_selector('[data-a="campaign:claim"]:visible',timeout=40000)
    act("campaign:claim")
    act("lineup");act("campaign:recruit-pug")
    assert p.evaluate('state.campaign.owned.includes("pug")')
    assert p.evaluate('state.coins')==2
    act("campaign:toggle-milo");act("campaign:toggle-pug")
    act("bag");act("home");act("yardRoster");act("yardpick:14");act("campaign:gear-for-pug")
    act("campaign:equip-red-collar")
    assert p.evaluate('state.campaign.gear["red-collar"]')=="pug"
    act("bag");act("home")
    items=[] if PREFLIGHT else ["red-collar"]
    actual=inspect(p,yard(14),items,"pug")
    assert actual["identity"]=="pug"
    p.reload()
    assert inspect(p,yard(14),items,"pug")["matches"]
    act("map");act("campaign:stage-1");act("campaign:fight")
    assert inspect(p,battle("pug"),items,"pug")["matches"]
    start()
    p.wait_for_selector('.od-mvp-battle[data-mode=fight]')
    assert inspect(p,battle("pug"),items,"pug")["matches"]
    assert not p.locator('.od-b-token.foe canvas[data-equipped-items]').count()
    p.screenshot(path=str(OUT/'fresh-pug-campaign.png'))
    ctx.close()
    RECEIPT["freshActualRecruit"]={"selectedKit":items,"genuineTutorial":True,"genuineFirstCampaignWin":True,
      "coinsAfterCorrectRecruitPrice":2,"correctYardAndCampaign":True,"oldRuntimePreflight":PREFLIGHT}
    print("actual tutorial → earned Ngõ tre reward → recruited/equipped Pug",flush=True)

try:
    with sync_playwright() as pw:
        with pw.chromium.launch(executable_path=os.environ["CHROME_BIN"],args=["--no-sandbox","--disable-dev-shm-usage"]) as browser:
            fresh(browser)
            if not PREFLIGHT:
                for i,(w,h) in enumerate(((320,568),(390,844),(1280,800))):
                    journey(browser,w,h,i)
finally:
    server.shutdown()
    (OUT/"checks.json").write_text(json.dumps({"checks":RECEIPT,"errors":ERRORS},indent=2,ensure_ascii=False)+"\n")
assert not ERRORS, ERRORS
