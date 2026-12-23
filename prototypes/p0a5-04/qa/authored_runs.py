"""Real browser/game entry. Compare displayed Run pixels; do not grant new household actors."""
import argparse,functools,json,os,threading
from pathlib import Path
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from playwright.sync_api import sync_playwright

def main():
 cli=argparse.ArgumentParser(description=__doc__);cli.add_argument('package',type=Path);cli.add_argument('output',type=Path);cli.add_argument('--width',nargs='+',type=int,default=[320,390,1280]);a=cli.parse_args()
 class Quiet(SimpleHTTPRequestHandler):
  def log_message(self,*args):pass
 server=ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(a.package.resolve())));threading.Thread(target=server.serve_forever,daemon=True).start()
 a.output.mkdir(parents=True,exist_ok=True);results={}
 try:
  with sync_playwright() as pw:
   b=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage'])
   for w in a.width:
    ctx=b.new_context(viewport={'width':w,'height':844 if w<1000 else 800},is_mobile=w<1000,has_touch=w<1000)
    p=ctx.new_page();errs=[];p.on('pageerror',lambda e:errs.append(str(e)));p.on('response',lambda r:errs.append([r.status,r.url]) if r.status>=400 else None)
    p.goto(f'http://127.0.0.1:{server.server_port}/?scene=ten');p.locator('.zone .pet').first.wait_for()
    ids=p.evaluate('Object.keys(ODYardRunCatalog)')
    if 'pembroke-corgi' in ids:
     # Bông really starts in the kennel. Use the game menus, not a forged save.
     click=lambda action:p.locator(f'[data-a="{action}"]').first.click()
     for idx in (13,6):
      click('kennel');click('pick:'+str(idx));click('profile');click('swap')
      if idx==6:click('kennel');click('home')
    residents=[id for id in ids if id in ['beagle','pembroke-corgi','siberian-husky']]
    startup=p.evaluate("""async ids=>{
      const groups={}; for(const id of ids){
        const cfg=ODYardRunCatalog[id],img=new Image(); img.src=new URL(cfg.file,location.href);await img.decode();
        const ref=document.createElement('canvas');ref.width=ref.height=cfg.cell;
        groups[id]={cfg,img,ref,poses:new Set(),positions:new Set(),ok:true};
      }
      const until=performance.now()+10000;
      while(performance.now()<until&&Object.values(groups).some(x=>x.poses.size<3||x.positions.size<3)){
        await new Promise(r=>requestAnimationFrame(r));
        for(const [id,g] of Object.entries(groups)){
          const el=document.querySelector('.pet[data-authored-run="'+id+'"] canvas[data-run-id="'+id+'"]');
          if(!el||el.hidden||!el.dataset.facing)continue;
          const row=g.cfg.directions.indexOf(el.dataset.facing),i=+el.dataset.frame,s=g.cfg.cell,c=g.ref.getContext('2d');
          c.clearRect(0,0,s,s);c.drawImage(g.img,...g.cfg.rows[row][i].rect,0,0,s,s);
          g.ok&&=g.ref.toDataURL()===el.toDataURL();g.poses.add(row+':'+i);g.positions.add(el.closest('.pet').style.left+' '+el.closest('.pet').style.top);
        }
      }
      return Object.fromEntries(Object.entries(groups).map(([id,g])=>[id,[g.poses.size,g.positions.size,g.ok]]));
    }""",residents)
    assert all(r[0]>=3 and r[1]>=3 and r[2] for r in startup.values()),(w,startup)
    if residents:p.screenshot(path=str(a.output/f'yard-{w}.png'))
    p.emulate_media(reduced_motion='reduce');p.wait_for_timeout(100);assert not p.locator('.pet canvas[data-run-id]:visible').count()
    p.locator('[data-a=settings]').click();p.locator('a[href*="roster-v003/gallery.html"]').click();p.locator('#roster button').first.wait_for()
    counts={}
    for dog in ids+['vang-puppy']:
     id='vang-battle' if dog=='vang-puppy' else dog
     p.locator(f'button[data-dog="{dog}"]').click();p.locator('#clip').select_option('yard-run-authored');p.locator('#inspect[data-state=ready][data-clip=yard-run-authored]').wait_for()
     n=int(p.locator('#inspect').get_attribute('data-pose-count'));counts[id]=0;assert p.locator('#play').is_disabled()
     for face in ['down','left','right','up']:
      p.locator(f'button[data-dir="{face}"]').click()
      for i in range(n):
       p.locator(f'#inspect[data-state=ready][data-index="{i}"]').wait_for()
       exact=p.evaluate("""async([id,face,i])=>{
         const cfg=id==='vang-battle'?ODVangRun:ODYardRunCatalog[id],im=new Image();im.src=new URL('../../'+cfg.file,location.href);await im.decode();
         const q=document.createElement('canvas'),s=cfg.cell;q.width=q.height=s;
         q.getContext('2d').drawImage(im,...cfg.rows[cfg.directions.indexOf(face)][i].rect,0,0,s,s);
         return ['frame','mini'].every(k=>document.getElementById(k).toDataURL()===q.toDataURL());
       }""",[id,face,i]);assert exact,(w,id,face,i);counts[id]+=1;p.locator('#next').click()
      p.locator('#inspect[data-state=ready][data-index="0"]').wait_for()
     if dog in ('beagle','pembroke-corgi'):p.screenshot(path=str(a.output/f'gallery-{id}-{w}.png'))
    assert not errs,(w,errs);results[w]={'yard':startup,'gallery':counts,'errors':errs};ctx.close()
   b.close()
 finally:server.shutdown()
 (a.output/'authored-runs.json').write_text(json.dumps(results,indent=2)+'\n');print(json.dumps(results))
if __name__=='__main__':main()
