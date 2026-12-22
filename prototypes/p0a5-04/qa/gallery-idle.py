"""Compare every roster + household gallery Idle canvas with exact live atlas pixels (Chromium).
Optional --repo points at the packaged version instead of the repository.
"""
import argparse, functools, json, os, threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from playwright.sync_api import sync_playwright

cli=argparse.ArgumentParser();cli.add_argument('--repo',type=Path,default=Path(__file__).resolve().parents[3]);cli.add_argument('--out',type=Path,required=True);a=cli.parse_args()
class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
server=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.repo.resolve())))
threading.Thread(target=server.serve_forever,daemon=True).start()
errors=[];checked=0
a.out.mkdir(parents=True,exist_ok=True)
try:
 with sync_playwright() as pw:
  browser=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
  p=browser.new_page(viewport={'width':320,'height':650},is_mobile=True,has_touch=True,reduced_motion='reduce')
  p.on('pageerror',lambda e: errors.append(str(e)))
  p.on('response', lambda r: errors.append(f'{r.status} {r.url}') if r.status>=400 else None)
  p.goto(f'http://127.0.0.1:{server.server_port}/?scene=ten')
  p.locator('[data-a="settings"]').tap()
  p.locator('.roster-link').tap()
  p.locator('#roster button').first.wait_for()
  assert p.locator('#roster button').count()==16 and p.locator('#household button').count()==2
  assert '16/16 cún có Idle' in p.locator('#numbers').inner_text()
  assert '2/2 cún của sân có Idle' in p.locator('#numbers').inner_text()
  assert p.evaluate('document.documentElement.scrollWidth === innerWidth')
  p.screenshot(path=str(a.out/'gallery-overview-320.png'),full_page=True)
  for pick in p.locator('#roster button, #household button').all():
    name=pick.get_attribute('data-dog');pick.tap()
    assert 'Idle' in p.locator('#clip option:checked').inner_text(),name
    assert p.locator('#play').is_disabled() # respects reduced motion
    first=[]
    for direction in ['down','left','right','up']:
      p.locator('[data-dir="'+direction+'"]').click()
      p.locator('#inspect[data-state=ready]').wait_for()
      for i in [0,1]:
        if i:p.locator('#next').click();p.locator('#inspect[data-state=ready]').wait_for()
        f=p.locator('#frame').evaluate("""async(el)=>{
          const a=document.querySelector('#inspect').dataset,c=ODBattleIdleCatalog.clips[a.dog==='vang-puppy'?'vang-battle':a.dog];
          const img=new Image(); img.src=new URL('../../'+c.file,location.href).href; await img.decode();
          const q=document.createElement('canvas');q.width=q.height=c.cell;
          const row=ODBattleIdleCatalog.directions.indexOf(a.direction),idx=Number(a.index),s=c.cell;
          const ctx=q.getContext('2d');ctx.drawImage(img,idx*s,row*s,s,s,0,0,s,s);
          return {ok:q.toDataURL()===el.toDataURL()&&document.querySelector('#mini').toDataURL()===el.toDataURL(),png:el.toDataURL()};
        }""")
        assert f['ok'], (name,direction,i)
        if i:assert first[-1]!=f['png'],(name,direction,'duplicate')
        else:first.append(f['png'])
        checked+=1
  p.locator('#roster button[data-dog=milo]').tap()
  values=p.locator('#clip option').evaluate_all('xs=>xs.map(e=>e.value)')
  assert {'milo-idle','milo-run','milo-walk','milo-bite','milo-mark'}<=set(values),values
  p.locator('#clip').select_option('milo-walk');p.locator('#inspect[data-state=ready][data-pose-count="4"]').wait_for()
  p.locator('#household button[data-dog=na]').tap()
  p.locator('#clip').select_option('classic-run');p.locator('#inspect[data-state=ready][data-pose-count="4"]').wait_for()
  p.locator('#household button[data-dog=vang-puppy]').tap()
  p.locator('#inspect[data-state=ready]').wait_for();p.screenshot(path=str(a.out/'gallery-vang-320.png'),full_page=True)
  p.locator('#yard-link').tap()
  p.locator('.zone .pet').first.wait_for();assert p.locator('.zone .pet').count()==10
  assert not errors,errors
  browser.close()
finally:
 server.shutdown()
 (a.out/'gallery-idle-qa.json').write_text(json.dumps({'exactFrameComparisons':checked,'errors':errors},indent=2)+'\n')
print(checked,'exact frame comparisons')
