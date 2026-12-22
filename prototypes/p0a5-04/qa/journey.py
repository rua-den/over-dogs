"""End-to-end P0A.5-04 home→battle smoke. Uses actual HTML controls and animation frames."""
import os,json,sys,contextlib,threading,functools
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
from pathlib import Path
from playwright.sync_api import sync_playwright
HERE=Path(__file__).resolve().parent;ROOT=HERE.parent; REPO=ROOT.parents[1]
OUT=Path(os.getenv('OVERDOGS_QA_DIR',str(HERE))); OUT.mkdir(parents=True,exist_ok=True)
class Silent(SimpleHTTPRequestHandler):
 def log_message(self,*args): pass
srv=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Silent,directory=str(REPO)))
threading.Thread(target=srv.serve_forever,daemon=True).start()
url='http://127.0.0.1:'+str(srv.server_address[1])+'/prototypes/p0a5-04/index.html'
report={'engine':'Chromium headless, touch emulation, DPR 1','cases':[]}
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
 report['browser']=browser.version
 for w,h,scenario in [(360,640,'fresh-win'),(320,568,'loss-demo')]:
  ctx=browser.new_context(viewport={'width':w,'height':h},device_scale_factor=1,has_touch=True,is_mobile=True,reduced_motion='reduce')
  p=ctx.new_page();errs=[];bad=[];p.on('pageerror',lambda e:errs.append(str(e)));p.on('requestfailed',lambda r:bad.append(r.url));p.on('response',lambda r:bad.append((r.status,r.url)) if r.status>=400 else None)
  go=lambda a:p.locator('[data-a="'+a+'"]').first.tap()
  batt=lambda a:p.locator('[data-action="'+a+'"]').first.tap()
  if scenario=='fresh-win':
   p.goto(url);p.locator('#nickname').fill('Vàng');go('adopt');go('feed:0');go('map');go('stage')
  else:p.goto(url+'?scene=loss-battle')
  go('battle');p.wait_for_selector('.od-b-board');assert p.locator('.od-b-board').is_visible()
  assert p.locator('[data-unit]').count()==10
  if scenario=='fresh-win':p.screenshot(path=str(OUT/'360x640-formation.png'),animations='disabled')
  assert p.evaluate('Array.from(document.querySelectorAll(".od-b-dog")).every(i=>i.complete&&i.naturalWidth>0)')
  batt('start');batt('speed4');p.wait_for_timeout(480);batt('pause')
  if scenario=='fresh-win':p.screenshot(path=str(OUT/'360x640-battle.png'),animations='disabled')
  batt('pause');p.wait_for_selector('#app[data-scene=result]',timeout=35000)
  if scenario=='fresh-win':
   p.screenshot(path=str(OUT/'360x640-win.png'),animations='disabled');assert p.locator('[data-a=claim]').is_visible()
   assert p.evaluate('state.rice')==0;go('claim');assert p.evaluate('state.rice')==3;p.reload();assert p.evaluate('state.rice')==3 and not p.locator('[data-a=claim]').count()
  else:
   assert p.locator('[data-a=retry]').is_visible() and not p.locator('[data-a=claim]').count();p.screenshot(path=str(OUT/'320x568-loss.png'),animations='disabled')
   go('retry');p.wait_for_selector('.od-b-board');batt('reset');batt('back');assert p.locator('#app[data-scene=map]').count()==1;go('home');assert p.evaluate('state.rice')==6
  assert not errs,errs;assert not bad,bad
  report['cases'].append({'width':w,'height':h,'scenario':scenario,'result':'PASS','requested_failed':bad,'page_errors':errs,'checks':('Adopt→feed→map→stage→formation→ATB→pause→win→receive 3→reload stays 3' if scenario=='fresh-win' else 'stage→formation→ATB→pause→loss→retry→reset→back/map→home, unchanged rice')})
  ctx.close()
 browser.close()
srv.shutdown()
(OUT/'journey-results.json').write_text(json.dumps(report,ensure_ascii=False,indent=2));print('PASS full journeys',len(report['cases']))
