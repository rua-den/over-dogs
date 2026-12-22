"""UI smoke. Usage: python qa/ui-polish.py --repo <packaged-root> --out /tmp/proof [--baseline]
Uses a fresh save and real tap/click from /. Captures public screens; no private data or injected gameplay."""
import argparse, functools, json, os, threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright
from yard_touch import finger

a=argparse.ArgumentParser();a.add_argument('--repo',type=Path,default=Path(__file__).resolve().parents[3]);a.add_argument('--out',type=Path,required=True);a.add_argument('--baseline',action='store_true');args=a.parse_args()
out=args.out;out.mkdir(parents=True,exist_ok=True);errors=[];rows=[];checks=[]
class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*args):pass

def check(name,cond):
    if not cond:raise AssertionError(name)
    checks.append(name)
def scene(p,key):p.locator('#app[data-scene="'+key+'"]').wait_for()
def fcoverage(p,sel):
    c=p.context.new_cdp_session(p)
    try:
        c.send('DOM.enable');c.send('CSS.enable');root=c.send('DOM.getDocument')['root']['nodeId']
        node=c.send('DOM.querySelector',{'nodeId':root,'selector':sel})['nodeId']
        return c.send('CSS.getPlatformFontsForNode',{'nodeId':node})['fonts']
    finally:c.detach()
def snapshot(p,w,key):
    p.screenshot(path=str(out/(f'{w}-{key}.png')),animations='disabled')
def metric(p,sel,prop):return p.locator(sel).first.evaluate('(e,prop)=>parseFloat(getComputedStyle(e)[prop])',prop)
def geom(p,w,key):
    box=p.locator('#app').bounding_box();screen=p.evaluate('innerWidth')
    check(f'{w}/{key} no page horizontal overflow',p.evaluate('document.documentElement.scrollWidth<=innerWidth') and box['x']>=-1 and box['x']+box['width']<=screen+1)
    buttons=p.locator('button, .roster-link').evaluate_all("""arr=>arr.filter(e=>e.checkVisibility()&&!e.disabled&&!e.closest('.zone')&&!e.classList.contains('od-b-tile')).map(e=>{let r=e.getBoundingClientRect();return [e.dataset.a||e.dataset.action||e.className,r.width,r.height]})""")
    small=[r for r in buttons if r[1]<43.99 or r[2]<43.99]
    if not args.baseline:check(f'{w}/{key} controls at least 44px',not small)
    return small
def focused(p):
    e=p.locator('#nickname');e.focus();p.keyboard.press('Tab')
    return p.evaluate("document.activeElement?.dataset.a==='adopt' && document.activeElement.matches(':focus-visible')")

server=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(args.repo.resolve())));threading.Thread(target=server.serve_forever,daemon=True).start()
try:
 with sync_playwright() as pl:
  browser=pl.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu'])
  for w,h in [(320,568),(360,640),(390,844),(1280,800)]:
    desk=w>=1000;ctx=browser.new_context(viewport={'width':w,'height':h},device_scale_factor=1,is_mobile=not desk,has_touch=not desk,reduced_motion='reduce',locale='vi-VN');p=ctx.new_page()
    p.on('pageerror',lambda e:errors.append(str(e)));p.on('response',lambda r:errors.append(str(r.status)+' '+r.url) if r.status>=400 else None)
    def touch(sel):
      el=p.locator(sel).first;el.click() if desk else finger(p,el)
    def act(id):touch('[data-a="'+id+'"]:visible')
    p.goto('http://127.0.0.1:%s/'%server.server_port);scene(p,'welcome');p.evaluate('document.fonts.ready')
    check(f'{w} root reaches actual welcome',p.url.endswith('/prototypes/p0a5-04/index.html'))
    fonts=fcoverage(p,'.slab h1');pfonts=fcoverage(p,'.slab p')
    if not args.baseline:
        for label,lst in [('Vietnamese heading',fonts),('Vietnamese body',pfonts)]:
            check(f'{w} {label} uses actual bundled glyphs',bool(lst) and all(f['isCustomFont'] and f['familyName']=='Yard Sans' for f in lst if f['glyphCount']>0))
        check(f'{w} accented line room',metric(p,'.slab h1','lineHeight')>=1.28*metric(p,'.slab h1','fontSize'))
    check(f'{w} keyboard focus reaches adopt',focused(p))
    row={'width':w,'headingPx':metric(p,'.slab h1','fontSize'),'lineHeightPx':metric(p,'.slab h1','lineHeight'),'actualFonts':{'heading':fonts,'body':pfonts}}
    geom(p,w,'welcome');snapshot(p,w,'welcome')
    p.locator('#nickname').fill('Đốm Nguyễn');act('adopt');scene(p,'home');p.evaluate('document.fonts.ready')
    row.update({'hudButtons':p.locator('.od-hud button').count(),'sameDestinationBagButtons':p.locator('.od-hud [data-a=bag]').count(),'dockFontPx':metric(p,'.od-dock button','fontSize'),'mealFacePx':p.locator('[data-a="feed:0"].action').evaluate("""e=>{let f=getComputedStyle(e,'::before');return e.getBoundingClientRect().height-(f.content!=='none'?(parseFloat(f.top)||0)+(parseFloat(f.bottom)||0):0)}""")})
    if not args.baseline:
        check(f'{w} one wallet entry (both balances)',row['sameDestinationBagButtons']==1 and p.locator('.od-hud .wallet').get_attribute('aria-label')=='Túi: 1 phần cơm, 0 xu')
        check(f'{w} navigation not falsely active',p.locator('.od-dock .teamtab,.od-dock [aria-current=page]').count()==0)
        check(f'{w} primary has smaller painted face',row['mealFacePx']==36)
    geom(p,w,'yard');snapshot(p,w,'yard');touch('.od-hud [data-a=bag]');scene(p,'bag')
    if not args.baseline:check(f'{w} correct active tab, retained bag',p.locator('.od-dock [aria-current=page]').get_attribute('data-a')=='bag')
    act('home');touch('[data-a="feed:0"].action');act('map');act('stage');act('battle');scene(p,'battle');p.locator('.od-b-board').wait_for();p.evaluate('document.fonts.ready')
    check(f'{w} true 5v5 formation',p.locator('[data-unit]').count()==10)
    geom(p,w,'formation');snapshot(p,w,'formation')
    if not args.baseline:
        check(f'{w} battle title has bundled typeface',any(x['isCustomFont'] and x['familyName']=='Yard Sans' and x['glyphCount'] for x in fcoverage(p,'.od-b-title h1')))
        check(f'{w} no formed piece occludes start',p.locator('[data-action=start]').evaluate("e=>{let r=e.getBoundingClientRect();return e.contains(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2))}"))
    rows.append(row);ctx.close()
  browser.close()
 check('zero JS errors or failed HTTP',not errors)
finally:
 server.shutdown()
 (out/'ui-measures.json').write_text(json.dumps({'checks':checks,'rows':rows,'errors':errors},ensure_ascii=False,indent=2))
print(len(checks),'checks;',len(rows),'viewports;',len(errors),'errors')
