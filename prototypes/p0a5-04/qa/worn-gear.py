"""Six real player-visible dog equip/unequip/save journeys. Uses the built-in
six-neighbour sandbox and 120 coins; no state injection, forged clicks or mock server."""
from pathlib import Path
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
import argparse, json, hashlib, os, functools, threading, sys
from playwright.sync_api import sync_playwright
from yard_touch import finger
parser=argparse.ArgumentParser();parser.add_argument('out',type=Path);parser.add_argument('--repo',type=Path,default=Path(__file__).resolve().parents[3]);parser.add_argument('--baseline',action='store_true')
a=parser.parse_args();a.out.mkdir(exist_ok=True,parents=True)
class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*args):pass
srv=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.repo.resolve())));threading.Thread(target=srv.serve_forever,daemon=True).start()
checks=[];errors=[];url='http://127.0.0.1:'+str(srv.server_port)+'/?scene=home'
def check(label,expr):
    if not expr:raise AssertionError(label)
    checks.append(label)
themes=[
 ['red-collar','cloth-band','soft-paws','field-vest'],
 ['reed-collar','blue-band','leather-paws','field-vest'],
 ['tin-collar','guard-band','runner-paws','field-vest']]
dogs=[('vang',0,390,844),('milo',2,320,568),('golden',10,1280,800),('pug',14,390,844),('dachshund',13,390,844),('collie',5,1280,800)]
def run():
 with sync_playwright() as h:
    br=h.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
    for j,(dog,num,w,y) in enumerate(dogs):
        kit=themes[j%3];ctx=br.new_context(viewport={'width':w,'height':y},has_touch=w<900,is_mobile=w<900,reduced_motion='reduce');p=ctx.new_page();p.set_default_timeout(8000)
        p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda k:errors.append(f'{k.status}:{k.url}') if k.status>=400 else None)
        def tap(q):
            loc=p.locator(q+':visible').first
            if w<900:finger(p,loc)
            else:loc.click()
        def act(k):tap('[data-a="'+k+'"]')
        def gear():
            if dog=='vang':act('bag');act('campaign:items')
            else:act('yardRoster');act('yardpick:'+str(num));act('campaign:gear-for-'+dog)
            p.wait_for_selector('#app[data-scene=campaignGear] .od-detail-drawing')
            check(dog+' correct subject',p.locator('.od-detail-hero').get_attribute('data-profile-fit')==dog)
        def reset_scroll():p.locator('.od-detail-flow').evaluate('e=>e.scrollTop=0')
        def screen(tag):
            reset_scroll();p.locator('.od-detail-drawing img').first.evaluate('e=>e.decode()')
            p.screenshot(path=str(a.out/f'{dog}-{tag}.png'),animations='disabled')
            return hashlib.sha256(p.locator('.od-detail-drawing').screenshot(animations='disabled')).hexdigest()
        p.goto(url);gear()
        bare=screen('bare');n=p.locator('.od-detail-hero [data-fitted-gear]')
        for item in kit:
            act('campaign:buy-'+item);check(dog+'/'+item+' buy is not equip',p.locator('[data-fitted-gear="'+item+'"]').count()==0)
            act('campaign:equip-'+item);check(dog+'/'+item+' equipped, correct save owner',p.evaluate('(id)=>state.campaign.gear[id]',item)==dog and p.locator('[data-fitted-gear="'+item+'"]').count()==1)
        check(dog+' all four layers visible',n.count()==4)
        fitted=screen('outfit');check(dog+' visible pixels changed',fitted!=bare)
        if not a.baseline:
            check(dog+' four equipped visible slot images',p.locator('.od-worn-kit .has-gear img').count()==4)
            old=p.locator('.od-detail-drawing').bounding_box()['height'];tap('.od-kit-zoom summary')
            check(dog+' expands physical model',p.locator('.od-detail-drawing').bounding_box()['height']>old+12)
            screen('close');tap('.od-kit-zoom summary')
        p.reload();gear();check(dog+' kit restored after reload',n.count()==4 and sorted(n.evaluate_all('es=>es.map(e=>e.dataset.fittedGear)'))==sorted(kit))
        for item in kit:act('campaign:equip-'+item)
        check(dog+' exact no-gear visual restored',screen('removed')==bare)
        check(dog+' no page overflow',p.evaluate('document.documentElement.scrollWidth<=innerWidth'))
        ctx.close()
    br.close();check('no browser or HTTP errors',not errors)
try:run()
finally:
 srv.shutdown();(a.out/'checks.json').write_text(json.dumps({'checks':checks,'errors':errors},indent=2,ensure_ascii=False)+'\n')
print(f'{len(checks)} real equipped-profile checks')
