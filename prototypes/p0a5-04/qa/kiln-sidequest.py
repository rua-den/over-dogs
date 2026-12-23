"""Actual browser clicks on packed entry. Inject only explicit old-format save fixtures, never simulation results.
Run: CHROME_BIN=/path/to/chrome python qa/kiln-sidequest.py /path/to/packed/root /tmp/evidence
"""
import os, sys, json, time, functools, threading, http.server
from pathlib import Path
from playwright.sync_api import sync_playwright

package, proof = map(lambda x:Path(x).resolve(),sys.argv[1:3])
proof.mkdir(parents=True,exist_ok=True)
class Quiet(http.server.SimpleHTTPRequestHandler):
 def log_message(self,*args):pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=package))
threading.Thread(target=server.serve_forever,daemon=True).start()
base='http://127.0.0.1:'+str(server.server_port)+'/'
key='overdogs.p0a5.home.v004'
ids=['vang','collie','milo','golden','dachshund'];numbers=[0,5,2,10,13]
stages=['ngo-tre','san-phoi-giu-co','bo-muong','ben-nuoc','dau-lang']
def fixture(n):
 t=int(time.time()*1000);dogs={i:{'food':65,'training':0} for i in ids}
 c=dict(version=1,adopted=True,fed=True,name='Vàng',tutorialSeen=True,prologue='claimed',owned=ids,team=ids,dogs=dogs,gear={},
        wallet={'rice':0,'coins':27},cleared=stages[:n],pendingStage=None,land={'stageId':'ngo-tre','nextIncomeAt':t+300000,'nextFoodAt':t+1800000},
        away=dict(rice=0,spent=0,unpaid=0,produced=0,elapsedMs=0,clampedMs=0,clockRollback=False),activeRun=None,nextRun=6,tickAt=t,lastGatherAt=None)
 return dict(v=1,adopted=True,name='Vàng',rice=0,coins=27,food={str(i):65 for i in numbers},owned=numbers,yard=numbers,fed=True,mature=True,
   previousBattleWon=True,award=False,away=None,firstBattleClaimed=True,campaign=c)
def same_ledger(a,b):
 fields=('rice','coins','owned','yard','food');cf=('team','owned','gear','dogs','wallet','cleared','pendingStage','activeRun','nextRun','land')
 return all(a[k]==b[k] for k in fields) and all(a['campaign'][k]==b['campaign'][k] for k in cf)
results=[]
with sync_playwright() as pl:
 browser=pl.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--disable-gpu','--disable-dev-shm-usage'])
 for width,height,n,scheme in ((320,568,4,'http'),(320,568,5,'http'),(390,844,5,'http'),(1280,800,5,'file')):
  name=f'{width}-{n}-{scheme}';ctx=browser.new_context(viewport={'width':width,'height':height},has_touch=width<1000)
  p=ctx.new_page();p.set_default_timeout(30000);errors=[]
  p.on('pageerror',lambda e:errors.append(str(e)))
  p.on('response',lambda r:errors.append(f'{r.status} {r.url}') if r.status>=400 else None)
  p.goto(base if scheme=='http' else (package/'index.html').as_uri())
  p.wait_for_selector('#app[data-scene=welcome]')
  f=fixture(n);p.evaluate('([k,v])=>localStorage.setItem(k,JSON.stringify(v))',[key,f]);p.reload()
  def read():return p.evaluate('(k)=>JSON.parse(localStorage.getItem(k))',key)
  def action(a):p.locator('[data-a="'+a+'"]:visible').first.click()
  def b(a):p.locator('[data-action="'+a+'"]:visible').first.click()
  def visible(sel):p.wait_for_selector(sel,state='visible')
  def snap(s):p.screenshot(path=proof/(name+'-'+s+'.png'))
  p.wait_for_selector('#app[data-scene=home]'); action('map')
  record={'viewport':[width,height],'priorStages':n,'transport':scheme}
  if n==4:
   action('campaign:trail');row=p.locator('.od-map-stop[data-stage="san-lo-gom"]');assert 'Khóa' in row.inner_text() and row.locator('button').count()==0
   p.evaluate("CampaignUI.action('kiln-fight')");assert p.locator('[data-stage="san-lo-gom"].od-mvp-battle').count()==0
   assert same_ledger(f,read());record['locked']=True
  else:
   assert p.locator('.od-map-count').inner_text()=='5/5 chặng'
   action('campaign:kiln');visible('#app[data-scene=kilnBrief]');assert 'Không có thưởng' in p.locator('#app').inner_text();action('campaign:kiln-fight')
   visible('.od-mvp-battle[data-stage=san-lo-gom]');visible('.od-idle-frame[data-identity=kiln-crab]')
   assert p.locator('.od-b-tile').count()==30 and p.locator('.od-b-token.foe').count()==5
   assert 'san-lo-gom.webp' in p.locator('.od-b-scene').evaluate('e=>getComputedStyle(e).backgroundImage')
   assert p.locator('.od-b-scene').evaluate("""async ()=>{let i=new Image();i.src='art/generated-yard/san-lo-gom.webp';await i.decode();return i.naturalWidth===640}""")
   assert p.locator('.od-b-token.foe').first.locator('img').evaluate('async i=>{await i.decode();return i.naturalWidth===128}')
   assert p.evaluate('document.documentElement.scrollWidth<=innerWidth+1')
   snap('setup');record['boardAndCrab']=True
   if width==390:
    b('start');b('speed4');visible('#app[data-scene=kilnResult]');assert 'Đàn rút về' in p.locator('#app').inner_text()
    assert not read().get('kilnWatchWon') and same_ledger(f,read());snap('defeat')
    action('campaign:kiln-fight')
    # Normal five button+tile changes using the same untrained squad; no battle-state mutation.
    for i,dest in enumerate((15,16,24,20,21)):
     current=p.locator('[data-unit="'+str(i)+'"]').evaluate("el=>{const [r,c]=el.style.gridArea.split('/').map(Number);return (r-1)*5+c-1}")
     if current!=dest:b('portrait'+str(i)); b('cell'+str(dest))
    b('start');b('speed4');visible('#app[data-scene=kilnResult]');assert 'Giữ lửa thành công' in p.locator('#app').inner_text()
    assert read().get('kilnWatchWon') and same_ledger(f,read());snap('win')
    p.reload();action('map');action('campaign:kiln');assert 'Đã nhận dấu Giữ lửa' in p.locator('#app').inner_text();record['lossRetryWinPersisted']=True
   else:
    b('start');b('retreat');b('leave');visible('#app[data-scene=kilnBrief]');assert same_ledger(f,read()) and not read().get('kilnWatchWon');record['retreat']=True
  assert not errors,errors;record['errors']=errors;results.append(record);print(json.dumps(record,ensure_ascii=False),flush=True);ctx.close()
 print(json.dumps({'browser':browser.version,'cases':results},ensure_ascii=False));(proof/'checks.json').write_text(json.dumps(results,ensure_ascii=False,indent=2));browser.close()
server.shutdown()
