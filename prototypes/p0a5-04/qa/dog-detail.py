"""Dog hero/profile and real equip/unequip/redress on touch.
Uses only the built-in Sân 6 cún sandbox, browser navigation and actual buttons.
"""
import argparse, functools, hashlib, json, os, threading
from pathlib import Path
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import finger

args=argparse.ArgumentParser()
args.add_argument('output',type=Path);args.add_argument('--repo',type=Path,default=Path(__file__).resolve().parents[3]);args.add_argument('--before',action='store_true')
a=args.parse_args();a.output.mkdir(parents=True,exist_ok=True)
class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*a):pass
srv=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.repo.resolve())))
threading.Thread(target=srv.serve_forever,daemon=True).start()
url=f'http://127.0.0.1:{srv.server_port}/?scene=home'
checks=[];errors=[]
def check(s,cond):
    assert cond,s
    checks.append(s)
def main():
 with sync_playwright() as he:
  br=he.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
  for w,h in [(320,568),(390,844),(632,945),(1280,800)]:
    ctx=br.new_context(viewport={'width':w,'height':h},is_mobile=w<1000,has_touch=w<1000,reduced_motion='reduce')
    p=ctx.new_page()
    p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda r: errors.append(f'{r.status} {r.url}') if r.status>=400 else None)
    def tap(selector):
        elt=p.locator(selector).first
        if w>=1000:elt.click()
        else:finger(p,elt)
    def act(key):tap(f'[data-a="{key}"]:visible')
    def shot(key):p.screenshot(path=str(a.output/f'{w}-{key}.png'),animations='disabled')
    def scene(expected):p.locator(f'#app[data-scene="{expected}"]').wait_for()
    def milo():
        scene('home');act('yardRoster');act('yardpick:2');scene('profile')
    p.goto(url);milo();check(f'{w} the actual named profile reachable',p.locator('.bookhead h1').inner_text()=='Milo')
    if a.before:
        shot('profile');act('campaign:care-milo');scene('campaignCare');shot('care');ctx.close();continue
    im=p.locator('.od-detail-dog')
    im.evaluate('e=>e.decode()')
    above=im.bounding_box();stats=p.locator('.od-detail-stats').bounding_box();action=p.locator('[data-a="feed:2"]').bounding_box()
    check(f'{w} visible hero first with stats/action below',above['y']>0 and
          above['y']+above['height']<stats['y']<action['y']<h and above['height']>=90)
    check(f'{w} actual identified sprite resolves',im.get_attribute('alt')=='Milo' and im.get_attribute('src').endswith('/milo.webp'))
    check(f'{w} labels visible',p.locator('.od-detail-stats dt').all_text_contents()==['Sức khỏe','Lực đánh','Tốc độ','Độ no'])
    check(f'{w} main button >=44px',action['height']>=44)
    check(f'{w} no horizontal overscroll',p.evaluate('document.documentElement.scrollWidth <= innerWidth'))
    shot('profile')
    act('campaign:care-milo');scene('campaignCare');check(f'{w} dog visible at top of care',p.locator('.od-detail-dog').bounding_box()['y']<p.locator('.od-detail-stats').bounding_box()['y'])
    shot('care');act('campaign:gear');scene('campaignGear')
    def hero_hash():
        q=p.locator('.od-detail-drawing')
        p.locator('.od-detail-dog').evaluate('e=>e.decode()')
        return hashlib.sha256(q.screenshot(animations='disabled')).hexdigest()
    empty=hero_hash()
    count=p.locator('.od-detail-hero [data-fitted-gear]')
    check(f'{w} correct starting empty preview',count.count()==0)
    for gear,slot in [('red-collar','collar'),('cloth-band','band'),('soft-paws','paws'),('field-vest','vest')]:
        if w in [320,1280] and slot!='collar':continue
        pre=hero_hash()
        act('campaign:buy-'+gear)
        check(f'{w}/{slot}: buying alone does not wear',not p.locator(f'[data-fitted-gear="{gear}"]').count())
        act('campaign:equip-'+gear)
        check(f'{w}/{slot}: equipped via actual UI',p.locator(f'[data-fitted-gear="{gear}"]').count()==1 and p.evaluate('(id)=>state.campaign.gear[id]',gear)=='milo')
        check(f'{w}/{slot}: physical hero pixels changed',pre!=hero_hash())
    p.locator('.od-detail-flow').evaluate('e=>e.scrollTop=0')
    shot('fitted')
    if w in [390,632]:
        p.reload();milo()
        check(f'{w}: all four layers after reload',count.count()==4)
        shot('fitted-profile')
        act('campaign:gear-for-milo');scene('campaignGear')
    act('campaign:equip-red-collar')
    check(f'{w}: collar removed, exact save owner cleared',not p.locator('[data-fitted-gear="red-collar"]').count() and p.evaluate('state.campaign.gear["red-collar"]') is None)
    if w in [320,1280]:
        check(f'{w}: removing collar restores same bare sprite pixels',hero_hash()==empty)
    ctx.close()
  br.close()
 main_errors=len(errors)
 check('no JS/HTTP errors',not errors)
try:main()
finally:
 srv.shutdown()
 (a.output/'dog-detail.json').write_text(json.dumps({'checks':checks,'errors':errors},ensure_ascii=False,indent=2)+'\n')
print(len(checks),'dog detail checks')
