#!/usr/bin/env python3
from pathlib import Path
from playwright.sync_api import sync_playwright
import threading,json,contextlib,os
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
from functools import partial
ROOT=Path(__file__).resolve().parents[2]; OUT=ROOT/'docs/qa/milo-v002'
class H(SimpleHTTPRequestHandler):
 def log_message(self,*a):pass
@contextlib.contextmanager
def serve(root):
 h=ThreadingHTTPServer(('127.0.0.1',0),partial(H,directory=str(root)));th=threading.Thread(target=h.serve_forever,daemon=True);th.start()
 try:yield 'http://127.0.0.1:'+str(h.server_port)
 finally:h.shutdown()
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=os.environ.get('CHROMIUM','/usr/bin/chromium'),headless=True,args=['--no-sandbox']);g=b.new_page(viewport={'width':390,'height':844})
 errors=[];failed=[];g.on('pageerror',lambda e:errors.append(str(e)));g.on('response',lambda r: failed.append(str(r.url)) if r.status>=400 and 'favicon' not in r.url else None)
 with serve(ROOT) as url:
  g.goto(url+'/docs/qa/milo-v002/index.html');g.wait_for_selector('.frame[data-frame]');assert g.locator('.frame').count()==20
  assets=set(g.locator('.frame').evaluate_all("(els)=>els.map(e=>getComputedStyle(e).backgroundImage)"));assert len(assets)==5
  sizes=g.evaluate("""async()=>Promise.all(['idle','walk','run','bite','mark'].map(async k=>{const im=new Image();im.src='../../../assets/milo/v002/'+k+'.png';await im.decode();return [k,im.naturalWidth,im.naturalHeight]}))""")
  assert all(h==1024 and w==(512 if k=='idle'else 1024) for k,w,h in sizes)
  sampled=[]
  for _ in range(15):
   sampled.append(g.locator('.frame').evaluate_all("(es)=>es.map(e=>+e.dataset.frame)"));g.wait_for_timeout(74)
  seen_counts=[len(set(t[j] for t in sampled)) for j in range(20)];assert all(n==(2 if j%5==0 else 4) for j,n in enumerate(seen_counts))
  g.locator('#bg').select_option('light');g.locator('#play').click();assert g.locator('.frame.light').count()==20
  exact_step=[]
  for _ in range(5):
   before=g.locator('.frame').evaluate_all("(es)=>es.map(e=>+e.dataset.frame)");g.locator('#step').click();after=g.locator('.frame').evaluate_all("(es)=>es.map(e=>+e.dataset.frame)");assert all(after[j]==(before[j]+1)%(2 if j%5==0 else 4) for j in range(20));exact_step.append(after)
 with serve(ROOT/'prototypes/p0a5-03') as url:
  g.goto(url);g.wait_for_selector('.pup.milo4',timeout=10000)
  # Force stop by selecting Milo through the actual UI: selected dog's profile pauses movement.
  g.locator('.runner').filter(has=g.locator('.milo4')).click(force=True)
  g.wait_for_selector('.miloIdle',timeout=3000)
  cs=g.locator('.miloIdle').first.evaluate("e=>[getComputedStyle(e).backgroundImage,getComputedStyle(e).backgroundSize]");assert 'milo-idle256' in cs[0] and '200%' in cs[1];g.locator('[data-act="hideCard"]').first.click()
  btn=g.get_by_role('button',name='4 hướng',exact=False)
  if btn.count()==0: raise ValueError('Four-direction demo control missing')
  btn.first.click();g.wait_for_selector('.runMenu');heads=[]
  for k in range(4):
   g.locator('[data-act="goDir'+str(k)+'"]').click();g.wait_for_timeout(100)
   st=g.locator('.milo4').first.evaluate("e=>[getComputedStyle(e).backgroundImage,getComputedStyle(e).backgroundSize,e.style.backgroundPosition]")
   assert 'milo256' in st[0] and '400%' in st[1];row=float(st[2].split()[-1].rstrip('%'));assert abs(row-k*100/3)<.1,(k,st);heads.append(k)
  assert 'na256.png' in g.locator('.na4').first.evaluate('e=>getComputedStyle(e).backgroundImage')
  g.screenshot(path=str(OUT/'yard-browser.png'))
 assert not errors and not failed,(errors,failed)
 (OUT/'browser.json').write_text(json.dumps({'engine':b.version,'platform':'headless Linux Chromium','viewport':[390,844],'served_repo_root_gallery':True,'served_independent_prototype_root':True,'five_atlas_sizes':sizes,'all_frames_seen_in_browser_gallery':seen_counts,'single_step_events_checked':len(exact_step)*20,'actual_demo_headings':heads,'milo_idle_atlas':True,'na_unchanged_atlas':True,'page_errors':errors,'http_failures':failed,'physical_phone_performance':'NOT RUN'},indent=2)+'\n')
 b.close()

