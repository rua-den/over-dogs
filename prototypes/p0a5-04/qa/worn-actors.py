"""Wear items from inventory. Read real yard/battle canvases; no save injection, no fake input."""
import argparse,functools,json,os,threading
from pathlib import Path
from http.server import ThreadingHTTPServer,SimpleHTTPRequestHandler
from playwright.sync_api import sync_playwright
parser=argparse.ArgumentParser();parser.add_argument('pkg',type=Path);parser.add_argument('out',type=Path);a=parser.parse_args()
a.out.mkdir(parents=True,exist_ok=True)
class Quiet(SimpleHTTPRequestHandler):
 def log_message(self,*args):pass
srv=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.pkg.resolve())));threading.Thread(target=srv.serve_forever,daemon=True).start()
colors="""async ([selector,ids])=>{
 const c=document.querySelector(selector),cfg=ODBattleIdleCatalog.clips['vang-battle'],z=cfg.cell;
 const get=async url=>{const i=new Image();i.src=url;await i.decode();return i};
 const imgs=await Promise.all([get(cfg.file),...ids.map(k=>get('art/gear-vang-idle-v1/'+k+'.png'))]);
 const out=document.createElement('canvas');out.width=out.height=z;const ctx=out.getContext('2d'),f=+c.dataset.frame,r=ODBattleIdleCatalog.directions.indexOf(c.dataset.facing);
 imgs.forEach(im=>ctx.drawImage(im,f*z,r*z,z,z,0,0,z,z));
 return {matches:c.toDataURL()===out.toDataURL(),facing:c.dataset.facing,frame:f,items:c.dataset.equippedItems||''};
}"""
allchecks={};es=[]
try:
 with sync_playwright() as pw:
  br=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
  for w in (320,390,1280):
   ctx=br.new_context(viewport={'width':w,'height':800},is_mobile=w<1000,has_touch=w<1000);p=ctx.new_page();p.set_default_timeout(8000)
   p.on('pageerror',lambda e:es.append(str(e)));p.on('response',lambda r:es.append([r.status,r.url]) if r.status>=400 else None)
   act=lambda k:p.locator('[data-a="'+k+'"]:visible').first.click()
   rows={}; ids=['field-vest','soft-paws','cloth-band','red-collar'];yard='.pet[data-kind=vang] canvas.od-live-idle';fight='.od-b-token:not(.foe) canvas[data-identity=vang-battle]'
   def check(key,selector,worn):
    if worn:p.locator(selector+'[data-equipped-items*="red-collar"]').first.wait_for()
    p.wait_for_function("([s,w])=>{const c=document.querySelector(s);return c&&!c.hidden&&c.dataset.facing&&(c.dataset.equippedItems||'')===w}",arg=[selector,' '.join(worn)])
    v=p.evaluate(colors,[selector,worn]);assert v['matches'] and v['items']==' '.join(worn),(key,v)
    assert p.locator('canvas[data-equipped-items]:not([data-identity=vang-battle]),.od-b-token.foe canvas[data-equipped-items]').count()==0
    rows[key]=v
   p.goto(f'http://127.0.0.1:{srv.server_port}/?scene=ten');check('yard-initial',yard,[])
   act('bag');act('campaign:items')
   for k in ids:act('campaign:buy-'+k);act('campaign:equip-'+k)
   act('bag');act('home');check('yard-worn',yard,ids);p.screenshot(path=str(a.out/f'{w}-yard.png'))
   p.reload();check('reload-worn',yard,ids)
   act('map');act('campaign:stage-0');act('campaign:fight');check('setup-worn',fight,ids)
   p.locator('[data-action=start]').first.click();check('active-worn',fight,ids);p.screenshot(path=str(a.out/f'{w}-battle.png'))
   p.reload();act('bag');act('campaign:items')
   for k in ids:act('campaign:equip-'+k)
   act('bag');act('home');check('removed',yard,[]);ctx.close();allchecks[w]=rows
  br.close()
finally:srv.shutdown()
assert not es,es
(a.out/'proof.json').write_text(json.dumps(allchecks,indent=2)+'\n');print(json.dumps(allchecks))
