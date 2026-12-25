"""Reach the real side stage without changing or synthesizing the real household."""
import argparse, functools, json, os, threading
from pathlib import Path
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from playwright.sync_api import sync_playwright
ap=argparse.ArgumentParser();ap.add_argument('pkg',type=Path);ap.add_argument('out',type=Path);a=ap.parse_args();a.out.mkdir(parents=True,exist_ok=True)
class Quiet(SimpleHTTPRequestHandler):
 def log_message(self,*args):pass
h=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.pkg.resolve())));threading.Thread(target=h.serve_forever,daemon=True).start()
base=f'http://127.0.0.1:{h.server_port}/';key='overdogs.p0a5.home.v004';errs=[];proof={}
try:
 with sync_playwright() as pw:
  b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
  for w in (320,390,1280):
   c=b.new_context(viewport={'width':w,'height':568 if w==320 else 844},has_touch=w<1000,is_mobile=w<1000);c.add_init_script("(() => {\n   // Isolate normal campaign heartbeat on return: an ordinary main reload checkpoints Date.now().\n   Date.now=()=>1800000000000;\n   const set=Storage.prototype.setItem, remove=Storage.prototype.removeItem, clear=Storage.prototype.clear;\n   window.kilnIllegalWrites=[];\n   const trial=new URL(location.href).searchParams.get('scene')==='kiln';\n   Storage.prototype.setItem=function(k,v){if(trial && k==='overdogs.p0a5.home.v004')window.kilnIllegalWrites.push(k);return set.call(this,k,v)};\n   Storage.prototype.removeItem=function(k){if(trial && k==='overdogs.p0a5.home.v004')window.kilnIllegalWrites.push(k);return remove.call(this,k)};\n   Storage.prototype.clear=function(){if(trial)window.kilnIllegalWrites.push('*');return clear.call(this)};\n })()");p=c.new_page();p.set_default_timeout(7000)
   p.on('pageerror',lambda e:errs.append(str(e)));p.on('response',lambda r:errs.append([r.status,r.url]) if r.status>=400 else None)
   act=lambda k:p.locator('[data-a="'+k+'"]:visible').first.click()
   ba=lambda k:p.locator('[data-action="'+k+'"]:visible').first.click()
   get=lambda k:p.evaluate('k=>localStorage.getItem(k)',k)
   ribbon=p.locator('aside[aria-label="Kịch bản thử Sân lò gốm"]');q=key+'.sandbox.kiln'
   if w==1280:
    p.goto(base+'?scene=kiln');raw=None
   else:
    p.goto(base);p.locator('#nickname').fill('Mực thật');act('adopt');act('feed:0');act('settings')
    raw=get(key);assert json.loads(raw)['name']=='Mực thật' and not json.loads(raw)['firstBattleClaimed'];assert p.locator('a[href="?scene=kiln"]').count()==1
    p.locator('a[href="?scene=kiln"]').click()
   p.locator('#app[data-scene=kilnBrief]').wait_for();assert ribbon.is_visible() and get(key)==raw
   assert json.loads(get(q))['campaign']['cleared'][-1]=='dau-lang'
   rect1=ribbon.bounding_box();rect2=p.locator('#app').bounding_box()
   assert rect1['y']+rect1['height']<=rect2['y']+1 and ribbon.locator('a').bounding_box()['height']>=44
   act('campaign:kiln-fight');p.locator('.od-mvp-battle[data-stage=san-lo-gom]').wait_for();assert p.locator('.od-idle-frame[data-identity=kiln-crab]').count()==1
   if w==390:
    ba('start');ba('speed4');p.locator('#app[data-scene=kilnResult]').wait_for(timeout=50000);assert 'Đàn rút về' in p.locator('#app').inner_text()
    act('campaign:kiln-fight')
    for i,dest in enumerate([15,16,24,20,21]):
     curr=p.locator('[data-unit="'+str(i)+'"]').evaluate("e=>{let [r,c]=e.style.gridArea.split('/').map(Number);return(r-1)*5+c-1}")
     if curr!=dest:ba('portrait'+str(i));ba('cell'+str(dest))
    ba('start');ba('speed4');p.locator('#app[data-scene=kilnResult]').wait_for(timeout=50000);assert 'Giữ lửa thành công' in p.locator('#app').inner_text() and json.loads(get(q))['kilnWatchWon']
    p.screenshot(path=str(a.out/'390-trial-win.png'))
   elif w==320:
    p.screenshot(path=str(a.out/'320-trial-setup.png'));ba('start');ba('retreat');ba('leave');p.locator('#app[data-scene=kilnBrief]').wait_for()
   assert p.evaluate("!window.kilnIllegalWrites.length") and get(key)==raw
   p.reload();p.locator('#app[data-scene=kilnBrief]').wait_for();assert (w!=390 or 'Đã nhận dấu Giữ lửa' in p.locator('#app').inner_text()) and get(key)==raw
   ribbon.get_by_role('link',name='Về lượt chính').click()
   if raw is None:p.locator('#app[data-scene=welcome]').wait_for();assert get(key) is None
   else:
    p.locator('#app[data-scene=home]').wait_for();assert get(key)==raw
    act('map');assert not p.locator('[data-a="campaign:kiln"]').count()
   assert 'scene=' not in p.url and ribbon.count()==0
   proof[w]={'realSaveUntouched':True,'exitVisible44px':True,'genuineUnlockedTrial':True,'wonAndRetained':w==390};c.close()
  b.close()
finally:h.shutdown()
assert not errs,errs;(a.out/'proof.json').write_text(json.dumps(proof,indent=2)+'\n');print(json.dumps(proof))
