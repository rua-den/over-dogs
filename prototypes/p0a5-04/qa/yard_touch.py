"""Exercise the actual mobile entry and public controls; no state injection or synthetic click events.

CHROME_BIN=/path/to/chromium python qa/yard_touch.py --output /tmp/overdogs-yard-proof
The optional --base URL must be the classic prototype index.html being reviewed.
"""
import argparse
import functools
import json
import os
import tempfile
import threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[3]
KEY = "overdogs.p0a5.home.v004"

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass

def finger(page,locator):
    """CDP touch at a verified visible point, not a JS-dispatched event or forced click."""
    button=locator.first
    button.wait_for(state='visible',timeout=45000)
    point=button.evaluate("""e=>{
      e.scrollIntoView({block:'nearest',inline:'nearest',behavior:'instant'});
      const r=e.getBoundingClientRect();
      for(const fy of [.5,.35,.65])for(const fx of [.5,.3,.7]){
        const x=r.left+r.width*fx,y=r.top+r.height*fy,top=document.elementFromPoint(x,y);
        if(top && (e===top || e.contains(top)))return [x,y];
      }
      return null;
    }""")
    assert point is not None,('button entirely occluded/missed',button.get_attribute('data-a'),button.get_attribute('data-action'))
    page.touchscreen.tap(*point)

def run(base, out):
    checks, seen = [], []
    def check(label, condition):
        assert condition, label
        checks.append(label)

    def action(p, a):
        finger(p,p.locator('[data-a="'+a+'"]'))

    def scene(p, name):
        p.locator('#app[data-scene="'+name+'"]').wait_for()

    def snap(p, name):
        p.screenshot(path=str(out/(name+'.png')), animations='disabled', timeout=90000)

    def read(p):
        return p.evaluate('(k)=>JSON.parse(localStorage.getItem(k))', KEY)

    def surface_point(p, a):
        return p.locator('[data-a="'+a+'"]').evaluate("""e=>{
          const r=e.getBoundingClientRect();
          for(const x of [.5,.4,.6,.3,.7])for(const y of [.58,.66,.47,.74]){
            let px=r.x+r.width*x,py=r.y+r.height*y;
            if(document.elementFromPoint(px,py)?.closest('.pet')===e) return [px,py];
          }
          return null;
        }""")

    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
            args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
        for w,h in [(360,640),(320,568),(390,844)]:
            ctx=browser.new_context(viewport={'width':w,'height':h},device_scale_factor=1,
                is_mobile=True,has_touch=True,reduced_motion='reduce')
            p=ctx.new_page()
            p.set_default_timeout(45000)
            errors=[];failed=[]
            p.on('pageerror',lambda ex:errors.append(str(ex)))
            p.on('requestfailed',lambda r:failed.append(r.url))
            p.on('response',lambda r:failed.append([r.status,r.url]) if r.status>=400 else None)
            p.goto(base)
            scene(p,'welcome')
            p.locator('#nickname').fill('Vàng Mơ')
            p.locator('#nickname').press('Enter') if w==320 else action(p,'adopt');scene(p,'home')
            check(f'{w}: earned first visit has one named puppy and one rice',
                p.locator('.pet').count()==1 and read(p)['owned']==[0] and read(p)['rice']==1)
            if w==360:snap(p,'first-yard')
            action(p,'dog:0');scene(p,'profile')
            check(f'{w}: the only puppy opens its own profile before the first bowl',
                p.locator('.book h1').inner_text()=='Vàng Mơ')
            action(p,'home');scene(p,'home')
            normal_before=read(p)
            for flag,n in [('one',1),('five',5),('ten',10)]:
                action(p,'settings');action(p,'example:'+flag);scene(p,'home')
                p.reload();scene(p,'home') # saved fixtures keep their real visible density
                pets=p.locator('.zone .pet').evaluate_all("xs=>xs.map(x=>[x.dataset.a,x.getAttribute('aria-label').slice(5)])")
                check(f'{w}/{n}: saved fixture == {n} live, uniquely identified body buttons',
                    len(pets)==n and len({x[0] for x in pets})==n)
                check(f'{w}/{n}: HUD reports actual yard population; visual and hit areas retained',
                    p.locator('.od-hud .count').inner_text().strip()==f'{n} cún'
                    and p.locator('.pet').evaluate_all('xs=>xs.every(e=>e.offsetWidth>=44 && e.offsetHeight>=44)'))
                if w==360:snap(p,f'yard-{n}')
                accessible=0
                for a,name in (pets if w==360 else pets[:1]+pets[-1:] if n>1 else pets):
                    pt=surface_point(p,a)
                    if not pt:continue
                    p.touchscreen.tap(*pt);scene(p,'profile')
                    check(f'{w}/{n}: body touch opens {name}',p.locator('.book h1').inner_text()==name)
                    action(p,'home');scene(p,'home')
                    accessible+=1
                check(f'{w}/{n}: at least one body opens its own profile',accessible>0)
                if n==10:
                    sides=p.locator('.zone').evaluate("""e=>{
                      const [a,b]=[...e.querySelectorAll('.pet')].slice(-2),r=a.getBoundingClientRect(),s=b.getBoundingClientRect();
                      const x=(Math.max(r.left,s.left)+Math.min(r.right,s.right))/2,y=(Math.max(r.top,s.top)+Math.min(r.bottom,s.bottom))/2;
                      const ids=document.elementsFromPoint(x,y).filter(n=>n.matches('.pet')).map(v=>v.dataset.a);
                      return {ids,x,y};
                    }""")
                    check(f'{w}: two real pet targets physically overlap',len(sides['ids'])>=2)
                    p.touchscreen.tap(sides['x'],sides['y']);scene(p,'profile')
                    check(f'{w}: overlap touch resolves frontmost real dog',
                        p.locator('.book h1').inner_text()==dict(pets)[sides['ids'][0]])
                    action(p,'home')
                action(p,'yardRoster');scene(p,'yardRoster')
                if w==360 and n==10:snap(p,'crowded-roster')
                check(f'{w}/{n}: visible roster has exactly the yard dogs',
                    p.locator('.yard-row').count()==n and p.locator('.yard-row').evaluate_all('xs=>xs.every(e=>e.offsetHeight>=44)'))
                for a,name in (pets if w==360 else pets[:1]+pets[-1:] if n>1 else pets):
                    action(p,'yardpick:'+a.split(':')[1]);scene(p,'profile')
                    check(f'{w}/{n}: roster finds {name}, even behind another dog',
                        p.locator('.book h1').inner_text()==name)
                    action(p,'yardRoster');scene(p,'yardRoster')
                if n==10:
                    action(p,'yardpick:2');before=p.locator('.bars b').inner_text()
                    action(p,'feed:2');after=p.locator('.bars b').inner_text()
                    check(f'{w}: targeted feeding works on Milo in crowd sandbox',before=='30/100' and after=='60/100')
                    action(p,'yardRoster');action(p,'home');action(p,'kennel')
                    p.locator('#search').fill('Bánh Bao');action(p,'profile');scene(p,'profile')
                    check(f'{w}: filtered kennel opens sole visible match rather than stale selection',
                        p.locator('.book h1').inner_text()=='Bánh Bao')
                    action(p,'kennel');p.locator('#search').fill('zzzzzz')
                    check(f'{w}: empty search has a message, no stale profile action',
                        p.locator('.empty-match').is_visible() and not p.locator('[data-a=profile]').count())
            action(p,'settings');action(p,'example:return');scene(p,'home')
            original_rice=p.locator('.od-hud .stock').inner_text()
            action(p,'hideAway');action(p,'yardRoster');scene(p,'yardRoster')
            action(p,'home');action(p,'showAway');action(p,'collectAway')
            once=int(p.locator('.od-hud .stock').inner_text());p.reload()
            check(f'{w}: return receipt can be put aside, claimed once and reloaded',
                once==int(original_rice)+3 and int(p.locator('.od-hud .stock').inner_text())==once
                and not p.locator('[data-a=collectAway]').count())
            action(p,'settings');action(p,'goOriginal');scene(p,'home')
            check(f'{w}: every demo leaves original household unchanged',
                read(p)==normal_before and p.locator('[aria-label="Chọn Vàng Mơ"]').is_visible())
            action(p,'feed:0');p.reload();scene(p,'home')
            check(f'{w}: real first bowl persists once; map is next',
                read(p)['rice']==0 and read(p)['food']['0']==70 and p.get_by_role('button',name='Xem bản đồ xóm').is_visible())
            check(f'{w}: no JavaScript or HTTP errors',not errors and not failed)
            seen.append({'viewport':[w,h],'errors':errors,'failed':failed})
            print(f'PASS {w}x{h} earned/sandbox and return tests',flush=True)
            ctx.close()
        # Moving dog: use real (x,y) touch, without freezing the simulation.
        ctx=browser.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True)
        p=ctx.new_page();p.goto(base+'?scene=five');scene(p,'home');live=p.locator('[data-a="dog:2"]')
        start=live.get_attribute('style')
        p.wait_for_function("""s=>document.querySelector('[data-a="dog:2"]').getAttribute('style')!==s""",arg=start)
        pt=surface_point(p,'dog:2');check('normal motion: visible Milo target available',bool(pt))
        p.touchscreen.tap(*pt);scene(p,'profile')
        check('normal motion: finger position opens moving Cardigan Milo',p.locator('.book h1').inner_text()=='Milo' and 'Cardigan' in p.locator('.book').inner_text())
        ctx.close()
        version=browser.version;browser.close()
    result={'checks':len(checks),'result':'PASS','browser':version,'runs':seen,'detail':checks,
      'not_measured':['physical phone touch/reach','mobile GPU FPS','human pacing','owner art approval']}
    (out/'yard-touch.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
    print('PASS',len(checks),'checks across 320×568, 360×640, 390×844 + moving real hit targets; simulated touch only.',out)

if __name__=='__main__':
    arg=argparse.ArgumentParser();arg.add_argument('--base');arg.add_argument('--output',type=Path)
    a=arg.parse_args();out=a.output or Path(tempfile.mkdtemp(prefix='overdogs-yard-'));out.mkdir(parents=True,exist_ok=True)
    if a.base:run(a.base,out)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as server:
            threading.Thread(target=server.serve_forever,daemon=True).start()
            try: run(f'http://127.0.0.1:{server.server_port}/prototypes/p0a5-04/index.html',out)
            finally: server.shutdown()
