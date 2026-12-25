"""Actual touch, atlas decode and CSS crop at every manual frame of both four-direction runs."""
import argparse,functools,json,os,tempfile,threading
from pathlib import Path
from http.server import ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import Quiet,ROOT,KEY,finger

def run(url,out):
    cases=[]
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
        ctx=b.new_context(viewport={'width':360,'height':640},has_touch=True,is_mobile=True,reduced_motion='reduce')
        p=ctx.new_page();p.set_default_timeout(45000);p.goto(url)
        tap=lambda a:finger(p,p.locator('[data-a="'+a+'"]'))
        tap('adopt');raw=p.evaluate('(k)=>localStorage.getItem(k)',KEY)
        tap('runDemo');tap('motion')
        s=p.locator('.od-motion-preview')
        assert p.locator('[data-a=motionToggle]').is_disabled()
        for dog in ['na','milo']:
            tap('model:'+dog)
            assert ('Na' if dog=='na' else 'Milo') in p.locator('.book h1').inner_text()
            decoded=s.evaluate(r"""async e=>{const u=getComputedStyle(e).backgroundImage.match(/url\(["']?(.+?)["']?\)/)[1],im=new Image();im.src=u;await im.decode();return [u,im.naturalWidth,im.naturalHeight]}""")
            assert decoded[0].endswith('/na256.png' if dog=='na' else '/art/run/milo.webp') and decoded[1]==decoded[2] and decoded[1]%4==0,decoded
            for direction in range(4):
                tap('dir:'+str(direction))
                for idx in range(4):
                    assert s.get_attribute('data-pose')==str(idx) and s.get_attribute('data-direction')==str(direction)
                    x,y=s.evaluate("e=>getComputedStyle(e).backgroundPosition.split(' ').map(parseFloat)")
                    assert abs(x-100*idx/3)<.001 and abs(y-100*direction/3)<.001,(x,y)
                    if idx==1 and direction==2:
                        p.screenshot(path=str(out/(dog+'-pose.png')),animations='disabled')
                    tap('motionStep')
                assert s.get_attribute('data-pose')=='0'
                cases.append([dog,direction,[0,1,2,3,0]])
        tap('home');assert p.evaluate('(k)=>localStorage.getItem(k)',KEY)==raw
        p.emulate_media(reduced_motion='no-preference');tap('runDemo');tap('motion');start=s.get_attribute('data-pose')
        p.wait_for_function('(start)=>document.querySelector(".od-motion-preview").dataset.pose!==start',arg=start)
        tap('motionToggle');before=s.get_attribute('data-pose');p.wait_for_timeout(450);assert s.get_attribute('data-pose')==before
        tap('motionStep');assert int(s.get_attribute('data-pose'))==(int(before)+1)%4
        tap('home');assert not s.count()
        report={'result':'PASS','browser':b.version,'manual':cases,'automatic_then_pause_and_step':True,'no_save_mutation':True}
        (out/'motion-touch.json').write_text(json.dumps(report,indent=2))
        ctx.close();b.close();print('PASS: both decoded images, 32 CSS crops; all 8 wraps, reduced motion + playback/pause/step, unchanged saved game.',out)

if __name__=='__main__':
    pp=argparse.ArgumentParser();pp.add_argument('--output',type=Path);pp.add_argument('--base');a=pp.parse_args()
    out=a.output or Path(tempfile.mkdtemp(prefix='overdogs-motion-'));out.mkdir(parents=True,exist_ok=True)
    if a.base:run(a.base,out)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:run(f'http://127.0.0.1:{srv.server_port}/prototypes/p0a5-04/index.html',out)
            finally:srv.shutdown()
