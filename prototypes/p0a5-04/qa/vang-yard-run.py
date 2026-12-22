"""Earned Vàng transitions and exact atlas crops through real mobile browser touch."""
import argparse
import functools
import hashlib
import json
import math
import os
import threading
from pathlib import Path
from http.server import ThreadingHTTPServer

from playwright.sync_api import sync_playwright

from yard_touch import Quiet, ROOT, KEY, finger

RUN='art/run-v2/vang-battle.png'
SAMPLE=r"""async () => {
  const cfg=window.ODVangRun, im=new Image();
  im.src=new URL(cfg.file,location.href);
  await im.decode();
  const expected=document.createElement('canvas');
  expected.width=expected.height=cfg.cell;
  const ctx=expected.getContext('2d',{willReadFrequently:true});
  const p=document.querySelector('.pet[data-kind=vang]');
  const canvas=p.querySelector('.od-vang-run'), idle=p.querySelector('.od-live-idle');
  const hashes=new Map(),rows=[];
  const deadline=performance.now()+4200;
  let rollStarted=null;
  do {
    await new Promise(resolve=>requestAnimationFrame(resolve));
    const face=canvas.dataset.facing, frame=Number(canvas.dataset.frame);
    const active=!canvas.hidden;
    let exact=null;
    if(active) {
      const key=face+':'+frame;
      if(!hashes.has(key)) {
        const f=cfg.rows[cfg.directions.indexOf(face)][frame];
        ctx.clearRect(0,0,cfg.cell,cfg.cell);
        ctx.drawImage(im,...f.rect,0,0,cfg.cell,cfg.cell);
        const actual=canvas.getContext('2d').getImageData(0,0,cfg.cell,cfg.cell).data;
        const ref=ctx.getImageData(0,0,cfg.cell,cfg.cell).data;
        hashes.set(key,actual.every((b,i)=>b===ref[i]));
      }
      exact=hashes.get(key);
    }
    const ball=document.querySelector('.od-ball');
    if(ball&&!rollStarted)rollStarted=performance.now();
    rows.push({t:performance.now(),face,frame,active,exact,idle:!idle.hidden,
      x:parseFloat(p.style.left),y:parseFloat(p.style.top),ball:ball?.dataset.motion,
      bx:parseFloat(ball?.style.left),by:parseFloat(ball?.style.top),
      fallback:getComputedStyle(p.querySelector('.pup')).backgroundImage});
  } while(performance.now()<Math.min(deadline,(rollStarted??deadline)+2450));
  return rows;
}"""
TARGET="""(e,goal)=>{
 const r=e.getBoundingClientRect(),arr=[];
 for(let u=15;u<=85;u+=2) for(let v=32;v<=82;v+=2){
   const x=Math.round(r.left+r.width*u/100),y=Math.round(r.top+r.height*v/100);
   if(document.elementFromPoint(x,y)!==e)continue;
   arr.push([x,y,Math.hypot(u-goal[0],v-goal[1])]);
 }
 arr.sort((a,b)=>a[2]-b[2]);return arr[0]?.slice(0,2)??null;
}"""


def run(base,out,w,h):
    checks=[]
    def check(label,answer):
        assert answer,(w,h,label)
        checks.append(label)
    def action(p,a):
        finger(p,p.locator('[data-a="'+a+'"]'))
    def scene(p,s):
        p.locator('#app[data-scene="'+s+'"]').wait_for()
    def snapshot(p):
        return p.evaluate('(k)=>localStorage.getItem(k)',KEY)
    def point(p,goal):
        xy=p.locator('.zone').evaluate(TARGET,goal)
        assert xy is not None
        p.touchscreen.tap(*xy)
    def create(ctx):
        p=ctx.new_page()
        p.errors=[];p.status=[]
        p.on('pageerror',lambda e:p.errors.append(str(e)))
        p.on('response',lambda r:p.status.append((r.status,r.url)) if r.status>=400 else None)
        return p
    out.mkdir(parents=True,exist_ok=True)
    traces=[]
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
            args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--no-zygote'])
        opts={'viewport':{'width':w,'height':h},'device_scale_factor':1,'is_mobile':True,'has_touch':True}
        ctx=b.new_context(**opts)
        p=create(ctx);p.goto(base);scene(p,'welcome')
        p.locator('.coverHero canvas.od-live-idle:visible').wait_for()
        check('Gate has existing juvenile Idle only',not p.locator('.od-vang-run').count())
        action(p,'adopt');scene(p,'home')
        puppy=p.locator('.pet[data-kind=vang]')
        puppy.locator('.od-live-idle:visible').wait_for()
        before=puppy.get_attribute('style');save0=snapshot(p)
        point(p,[33,78])
        p.locator('.od-ball').wait_for(state='visible')
        p.wait_for_timeout(325)
        check('Before food, toss moves only ball and never enables Run',puppy.get_attribute('style')==before
              and not puppy.locator('.od-vang-run').count() and puppy.get_attribute('data-chasing') is None and snapshot(p)==save0)
        p.screenshot(path=out/'before-food.png')
        action(p,'feed:0');scene(p,'home')
        puppy.locator('.od-live-idle:visible').wait_for()
        puppy.locator('.od-vang-run').wait_for(state='attached')
        fed=snapshot(p);fed_state=json.loads(fed)
        check('Actual feeding transaction unlocked one Run without changing save schema',
            fed_state['fed'] is True and fed_state['rice']==0 and fed_state['food']['0']==70)
        base_place=puppy.get_attribute('style')
        p.wait_for_timeout(650)
        check('Fed puppy does not wander without ball, and still shows exact juvenile Idle',
            puppy.get_attribute('style')==base_place and puppy.locator('.od-live-idle:visible').count()==1
            and not puppy.locator('.od-vang-run:visible').count() and snapshot(p)==fed)
        p.screenshot(path=out/'fed-idle.png')
        for i,goal in enumerate(([19,61],[76,64],[53,34],[45,80])):
            # Arm before touch and screenshot so no first-stride frames are missed.
            p.evaluate('()=>{window.vangChord=('+SAMPLE+')()}')
            point(p,goal)
            puppy.locator('.od-vang-run:visible').wait_for()
            if i in (0,2):p.screenshot(path=out/f'active-{i}.png')
            rows=p.evaluate('()=>window.vangChord')
            traces.append(rows)
            active=[r for r in rows if r['active']]
            check('Throw '+str(i+1)+': distinct world motion and true visible Run frames',
                len({(r['x'],r['y']) for r in active})>=5 and len({r['frame'] for r in active})==4)
            check('Throw '+str(i+1)+': every sampled Run frame is pixel-identical to canonical PNG crop',
                active and all(r['exact'] and not r['idle'] and r['fallback']=='none' for r in active))
            check('Throw '+str(i+1)+': approaches resting ball without awarding/inventory changes',
                any(r['ball']=='resting' and math.hypot(r['bx']-r['x'],r['by']-r['y'])<9 for r in rows)
                and snapshot(p)==fed)
            p.locator('.od-ball').wait_for(state='detached')
            puppy.locator('.od-live-idle:visible').wait_for()
            place=puppy.get_attribute('style');p.wait_for_timeout(180)
            check('Throw '+str(i+1)+': returns to Idle in place after ball self-clears',
                not puppy.locator('.od-vang-run:visible').count() and puppy.get_attribute('style')==place
                and 'data-live-run' not in puppy.locator('.pup').evaluate('e=>e.getAttributeNames()'))
        p.screenshot(path=out/'returned-idle.png')
        dirs=sorted({r['face'] for rows in traces for r in rows if r['active']})
        check('World turns sample at least one vertical and both horizontal authored rows',
            {'left','right'}<=set(dirs) and bool({'up','down'}&set(dirs)))
        old=puppy.get_attribute('style')
        point(p,[75,42]);puppy.locator('.od-vang-run:visible').wait_for()
        p.emulate_media(reduced_motion='reduce')
        p.locator('.od-ball[data-motion=resting]').wait_for()
        puppy.locator('.od-live-idle:visible').wait_for()
        stopped=puppy.get_attribute('style');p.wait_for_timeout(380)
        check('Reduced motion stops in-flight chase immediately and retains Idle crop without moving',
              stopped==puppy.get_attribute('style') and puppy.get_attribute('data-chasing') is None
              and not puppy.locator('.od-vang-run:visible').count() and snapshot(p)==fed)
        check('No JS/HTTP errors on earned journey',not p.errors and not p.status)
        # Negative real decode fixture: keep HTTP 200; supply a PNG with the wrong 256x512 grid.
        neg=b.new_context(**opts)
        q=create(neg)
        wrong=(ROOT/'prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png').read_bytes()
        q.route('**/'+RUN,lambda route:route.fulfill(status=200,body=wrong,content_type='image/png'))
        q.goto(base);scene(q,'welcome');action(q,'adopt');scene(q,'home');action(q,'feed:0')
        qp=q.locator('.pet[data-kind=vang]');qp.locator('.od-live-idle:visible').wait_for()
        prior=qp.get_attribute('style');negative_save=snapshot(q)
        point(q,[20,63]);q.locator('.od-ball').wait_for();q.wait_for_timeout(600)
        check('Wrong-grid decode fails safe: exact juvenile Idle, unchanged place/save, no old adult fallback',
              prior==qp.get_attribute('style') and not qp.locator('.od-vang-run').count()
              and qp.locator('.od-live-idle').get_attribute('data-identity')=='vang-battle'
              and qp.get_attribute('data-chasing') is None and snapshot(q)==negative_save and not q.errors)
        report={'browser':b.version,'viewport':[w,h],'checks':checks,'directionsObserved':dirs,
                'testedSheetSha256':hashlib.sha256((ROOT/'prototypes/p0a5-04'/RUN).read_bytes()).hexdigest(),
                'sampledFrames':traces}
        (out/'vang-yard-trace.json').write_text(json.dumps(report,indent=2)+'\n')
        print(f'PASS {w}x{h} {len(checks)}/{len(checks)} {dirs}',flush=True)
        neg.close();ctx.close();b.close()


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--output',type=Path,required=True)
    cli.add_argument('--width',type=int,default=390)
    cli.add_argument('--height',type=int,default=844)
    cli.add_argument('--base')
    a=cli.parse_args()
    if a.base:
        run(a.base,a.output,a.width,a.height)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:run(f'http://127.0.0.1:{srv.server_port}/',a.output,a.width,a.height)
            finally:srv.shutdown()
