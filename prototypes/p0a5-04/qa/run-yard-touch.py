"""Natural RAF, mouse/keyboard and simulated touch on the shipped Xóm nhỏ route, not a frame-only demo."""
import argparse
import functools
import json
import math
import os
import tempfile
import threading
from pathlib import Path
from http.server import ThreadingHTTPServer
from playwright.sync_api import sync_playwright
from yard_touch import Quiet, ROOT, KEY, finger

FRAMES = """async n=>{
  const each=()=>[...document.querySelectorAll('.od-run-zone .pet')].map(e=>{
    const p=getComputedStyle(e.querySelector('.pup'));
    return {id:e.dataset.kind,x:parseFloat(e.style.left),y:parseFloat(e.style.top),
      dir:Number(e.dataset.dir),f:Number(e.dataset.frame),crop:p.backgroundPosition.split(' ').map(parseFloat),
      bg:p.backgroundImage,size:p.backgroundSize};
  });
  const r=[];
  while(r.length<n)await new Promise(resolve=>requestAnimationFrame(t=>{r.push({t,dogs:each()});resolve()}));
  return r;
}"""
POINT = """(e,edge)=>{
  const r=e.getBoundingClientRect();
  const xs=edge?[.055,.95,.03]:[.55,.46,.65,.39,.32,.26,.72,.83,.18];
  const ys=edge?[.23,.26,.9,.97]:[.57,.65,.48,.73,.78,.38,.79,.34];
  const subjects=[...e.querySelectorAll('.pet,.foodBowl')].map(d=>d.getBoundingClientRect());
  let best=null,margin=-1;
  for(const a of xs)for(const b of ys){
    const x=Math.round(r.left+r.width*a),y=Math.round(r.top+r.height*b);
    if(document.elementFromPoint(x,y)!==e)continue;
    const distance=Math.min(999,...subjects.map(d=>Math.hypot(Math.max(0,d.left-x,x-d.right),Math.max(0,d.top-y,y-d.bottom))));
    if(distance>margin){margin=distance;best=[x,y]}
  }
  return best;
}"""
OBSERVE = """()=>{
  window.yardClicks=[];window.lastYardInput=[];
  for(const ev of ['touchstart','pointerdown','pointerup','click'])document.addEventListener(ev,e=>{
    window.lastYardInput.push([ev,e.target.className,e.target.dataset.a,e.clientX,e.clientY]);
  },true);
  document.addEventListener('click',e=>{
    if(!e.target.matches('.zone')||e.target.classList.contains('od-run-zone'))return;
    const z=e.target,r=z.getBoundingClientRect(),ratio=Math.max(.6,Math.min(3,z.clientHeight/z.clientWidth));
    const clamp=(n,a,b)=>Math.min(b,Math.max(a,n));
    const raw=[(e.clientX-r.left)*100/r.width,(e.clientY-r.top)*100/r.height];
    const x=clamp(raw[0],14,86),y=clamp(raw[1],32,82);
    const nearest=[...z.querySelectorAll('.pet:is([data-atlas],[data-vang-run=ready])')].map(p=>[p.dataset.a,Math.hypot(parseFloat(p.style.left)-x,(parseFloat(p.style.top)-y)*ratio)]).sort((a,b)=>a[1]-b[1]).slice(0,3).map(v=>v[0]);
    window.yardClicks.push({raw,normalized:[x,y],nearest});
  },true);
  window.addEventListener('click',e=>{
    if(!e.target.matches('.zone')||e.target.classList.contains('od-run-zone'))return;
    const c=window.yardClicks.at(-1),el=document.querySelector('.od-ball'),z=e.target.getBoundingClientRect();
    c.actual=[...document.querySelectorAll('.pet[data-chasing]')].map(p=>p.dataset.a).sort();
    c.goal=c.normalized.map((n,i)=>(i?z.top:z.left)+n*(i?z.height:z.width)/100);
    c.samples=[];
    const collect=t=>{
      if(!el?.isConnected||c.samples.length>360)return;
      const r=el.getBoundingClientRect(),skin=el.querySelector('.od-ball-shell').getBoundingClientRect(),s=el.style;
      c.samples.push({t,xy:[parseFloat(s.left),parseFloat(s.top)],center:[r.left+r.width/2,r.top+r.height/2],
                      angle:parseFloat(s.getPropertyValue('--od-ball-spin')),lift:r.top-skin.top,motion:el.dataset.motion,
                      dogs:[...document.querySelectorAll('.pet[data-chasing]')].map(p=>[p.dataset.a,parseFloat(p.style.left),parseFloat(p.style.top)])});
      if(c.samples.filter(v=>v.motion==='resting').length<10)requestAnimationFrame(collect);
    };
    collect(performance.now());
  });
}"""

def run(base,out,width,height):
    checks,rec=[],{}
    def check(label,truth):
        assert truth,label
        checks.append(label)
    def tap(p,a): finger(p,p.locator('[data-a="'+a+'"]'))
    def scene(p,a): p.locator('#app[data-scene="'+a+'"]').wait_for()
    def state(p): return p.evaluate('(k)=>localStorage.getItem(k)',KEY)
    def snapshots(p,n=24): return p.evaluate(FRAMES,n)
    def dogs(f): return f['dogs']
    def no_error(p): return not p.errors and not p.http
    def shot(p,fn): p.screenshot(path=str(out/(fn+'.png')),timeout=90000)
    def page(ctx):
        p=ctx.new_page();p.set_default_timeout(45000);p.errors=[];p.http=[]
        p.on('pageerror',lambda e:p.errors.append(str(e)))
        p.on('requestfailed',lambda r:p.http.append(r.url))
        p.on('response',lambda r:p.http.append([r.status,r.url]) if r.status>=400 else None)
        return p
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
          args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
        ctx=b.new_context(viewport={'width':width,'height':height},is_mobile=True,has_touch=True,reduced_motion='no-preference')
        p=page(ctx);p.goto(base);scene(p,'welcome');tap(p,'adopt');scene(p,'home')
        url=p.url;owned=state(p)
        puppy=p.locator('.zone .pet[data-kind=vang]')
        initial=puppy.get_attribute('style')
        p.wait_for_timeout(550)
        puppy.locator('canvas.od-live-idle:visible').wait_for(timeout=15000)
        check('Actual first yard: earned Vàng idles in place; no adult running atlas',
              not puppy.get_attribute('data-atlas') and puppy.get_attribute('style')==initial
              and puppy.locator('.pup').get_attribute('data-actor-identity')=='vang-battle')
        p.evaluate(OBSERVE)
        field=p.locator('.zone');ball=p.locator('.od-ball')
        tap_point=field.evaluate(POINT,False)
        assert tap_point is not None
        p.touchscreen.tap(*tap_point)
        first=live_toss(p);rec['puppy']=first
        check('Actual empty-yard touch: one ball moves, hops, rolls and rests at the exact clamped tap with no puppy chase',
              ball.count()==1 and animated(first) and not p.locator('.pet[data-chasing]').count())
        shot(p,'puppy-ball')
        ball.wait_for(state='detached',timeout=8500)
        check('Ball despawns without a chaser; transient play never changes earned save',state(p)==owned)
        # Replace the exact original node while it is mid-roll, not after disposal.
        p.touchscreen.tap(*field.evaluate(POINT,False))
        p.evaluate("()=>{window.oldRoll=document.querySelector('.od-ball')}")
        tap(p,'ball')
        check('The Ném bóng control immediately replaces an active throw, without a second shadow or stale timer',
              ball.count()==1 and p.evaluate("()=>window.oldRoll&&!window.oldRoll.isConnected&&document.querySelector('.od-ball')!==window.oldRoll"))
        p.emulate_media(reduced_motion='reduce')
        p.wait_for_function("()=>document.querySelector('.od-ball')?.dataset.motion==='resting'")
        fixed=ball.get_attribute('style')
        p.wait_for_timeout(320)
        check('Turning reduced motion on during a roll parks the ball and releases every chaser',
              ball.get_attribute('style')==fixed and not p.locator('.pet[data-chasing]').count())
        p.touchscreen.tap(*field.evaluate(POINT,False))
        still=live_toss(p)
        check('Reduced-motion taps show a stable exact target, without bounce or rotation',
              still['inside_exact'] and all(r['motion']=='resting' and r['angle']==0 and r['lift']==0 for r in still['samples']))
        p.emulate_media(reduced_motion='no-preference')
        tap(p,'runDemo');scene(p,'yardRun')
        check('Live demo has exactly two world bodies, not the album',
             p.locator('.od-run-zone .pet').count()==2 and not p.locator('.od-motion-preview').count())
        controls=p.locator('.od-run-controls button')
        check('Touch controls >=44px and stay within the player screen',
             controls.evaluate_all('xs=>xs.every(e=>{const r=e.getBoundingClientRect();return r.height>=44&&r.width>=44&&r.left>=0&&r.right<=innerWidth&&r.bottom<=innerHeight})'))
        atlas=p.locator('.od-run-zone .pup').evaluate_all(r"""async els=>Promise.all(els.map(async e=>{
            const u=getComputedStyle(e).backgroundImage.match(/url\(["']?(.+?)["']?\)/)[1];
            const im=new Image();im.src=u;await im.decode();return [u,im.naturalWidth,im.naturalHeight];
          }))""")
        check('Both prototype-supper original art files decode as separate 1024×1024 four-way atlas',
              atlas[0][0].endswith('/na256.png') and atlas[1][0].endswith('/milo256.png')
              and [a[1:] for a in atlas]==[[1024,1024],[1024,1024]])
        bydir=[]
        for direction in range(4):
            tap(p,'runDir:'+str(direction))
            f=snapshots(p)
            dd=[(dogs(f[-1])[i]['x']-dogs(f[0])[i]['x'],dogs(f[-1])[i]['y']-dogs(f[0])[i]['y']) for i in range(2)]
            axis=0 if direction in [1,2] else 1
            sign=1 if direction in [0,2] else -1
            check('Both positions move in the commanded direction '+str(direction),all(sign*d[axis]>1 and abs(d[1-axis])<.03 for d in dd))
            check('Real CSS crop steps on the correct authored row '+str(direction),
                  all(d['dir']==direction and d['size']=='400% 400%' and abs(d['crop'][1]-100*direction/3)<.001
                      and abs(d['crop'][0]-100*d['f']/3)<.001 for r in f for d in dogs(r))
                  and all(len({dogs(r)[i]['f'] for r in f})>=2 for i in range(2)))
            bydir.append({'direction':direction,'delta':dd,'poses':[[dogs(r)[i]['f'] for r in f] for i in range(2)]})
            shot(p,'route-'+str(direction))
        rec['routes']=bydir
        p.keyboard.press('ArrowRight');f=snapshots(p,28)
        # World motion deliberately caps one stalled frame at 60ms. Measure
        # against consumed simulation time, not scheduler stalls on a shared host.
        full=(dogs(f[-1])[0]['x']-dogs(f[0])[0]['x'])/sum(min(60,b['t']-a['t']) for a,b in zip(f,f[1:]))
        check('Physical arrow-key input starts a right-facing run and updates both actors',full>0 and all(d['dir']==2 for d in dogs(f[-1])))
        tap(p,'runPace');p.keyboard.press('ArrowRight');f=snapshots(p,28)
        half=(dogs(f[-1])[0]['x']-dogs(f[0])[0]['x'])/sum(min(60,b['t']-a['t']) for a,b in zip(f,f[1:]))
        print('measured world pace (% per simulation second)',full*1000,half*1000,flush=True)
        check('Half-speed control changes world motion, not only the label',.37<half/full<.63 and p.locator('[data-a=runPace]').get_attribute('aria-pressed')=='true')
        rec['pace']={'full_percent_per_second':full*1000,'half_percent_per_second':half*1000,'ratio':half/full}
        tap(p,'runPause');f=snapshots(p,16)
        check('Pause fixes both world positions, frames and CSS crops',all(dogs(i)==dogs(f[0]) for i in f))
        tap(p,'runPause');f=snapshots(p,16)
        check('Resume moves both world actors again',dogs(f[0])!=dogs(f[-1]))
        p.emulate_media(reduced_motion='reduce');p.wait_for_function("""()=>document.querySelector('[data-a=runPace]').disabled""")
        f=snapshots(p,4);place=[(d['x'],d['y']) for d in dogs(f[0])]
        tap(p,'runDir:3');f=snapshots(p,12)
        check('Reduced motion disables speed/pause and allows nonmoving directional pose inspection',
             all([(d['x'],d['y']) for d in dogs(r)]==place and all(d['dir']==3 and d['f']==1 for d in dogs(r)) for r in f)
             and p.locator('[data-a=runPause]').is_disabled())
        tap(p,'motion');scene(p,'motions')
        check('Old isolated one-dog frame inspector remains separately reachable',p.locator('.od-motion-preview').count()==1)
        tap(p,'motionStep')
        check('Separate inspector retains one-frame controls in reduced motion',p.locator('.od-motion-preview').get_attribute('data-pose')=='1')
        tap(p,'home');scene(p,'home');tap(p,'runDemo');p.keyboard.press('Escape');scene(p,'home')
        check('Demo, keyboard exit and inspector do not touch earned save',state(p)==owned and p.locator('.zone .pet').count()==1)
        check('No JavaScript/HTTP errors on actual first-entry route',no_error(p))
        p.close()
        for key,count in [('one',1),('five',5),('home',6),('ten',10)]:
            q=page(ctx);q.goto(url+'?scene='+key);scene(q,'home')
            field=q.locator('.zone')
            check(str(count)+' bodies remain selectable as sandbox/yard cases',field.locator('.pet').count()==count)
            check(str(count)+' roster still matches exactly',fixture_roster(q,count,tap,scene))
            if count in (5,6,10):
                raw=q.evaluate('()=>{let k=Object.keys(localStorage).find(k=>k.includes("sandbox.'+key+'"));return localStorage.getItem(k)}')
                q.evaluate(OBSERVE)
                coords=field.evaluate(POINT,False)
                assert coords is not None
                print(f'{count} fixture tap {coords}',flush=True)
                q.touchscreen.tap(*coords);first=live_toss(q)
                check(str(count)+' body case selects the actual nearest three eligible atlas runners only',
                      animated(first) and len(first['nearest'])==3 and sorted(first['nearest'])==first['actual'] and
                      all(len({tuple(d[1:]) for f in first['samples'] for d in f['dogs'] if d[0]==i})>=3 for i in first['actual']))
                replacement=field.evaluate(POINT,True);assert replacement is not None
                q.mouse.click(*replacement);again=live_toss(q)
                check(str(count)+' repeat toss clamps to valid play area; previous ball/chase not duplicated',
                      animated(again) and again['raw']!=again['normalized'] and q.locator('.od-ball').count()==1
                      and sorted(again['nearest'])==again['actual'])
                if count==6:shot(q,'six-nearest-ball')
                rec['toss_'+str(count)]=[first,again]
                tap(q,'yardRoster');scene(q,'yardRoster')
                check(str(count)+' non-yard navigation cancels ball and leaves saved household intact',
                      not q.locator('.od-ball').count() and q.evaluate('()=>{let k=Object.keys(localStorage).find(k=>k.includes("sandbox.'+key+'"));return localStorage.getItem(k)}')==raw)
            check(str(count)+' fixture made no JS/HTTP errors',no_error(q))
            q.close()
        check('No sandbox visits alter the earned save',ctx.new_page().goto(url).ok)
        z=ctx.pages[-1];scene(z,'home');check('Earned household reopened unchanged',state(z)==owned)
        result={'browser':b.version,'viewport':[width,height],'result':'PASS','checks':checks,'traces':rec,
                'not_measured':['physical mobile input','GPU frame-rate','human animation quality','owner approval']}
        ctx.close();b.close()
    (out/'run-yard-touch.json').write_text(json.dumps(result,ensure_ascii=False,indent=2))
    print('PASS',len(checks),'real-browser checks:',out,rec['pace'])

def live_toss(p):
    try:
        p.wait_for_function("()=>window.yardClicks.at(-1)?.samples?.filter(x=>x.motion==='resting').length===10",timeout=17000)
    except Exception as e:
        raise AssertionError(('No completed real throw',p.evaluate('()=>window.lastYardInput'),p.evaluate('()=>window.yardClicks.at(-1)'))) from e
    trace=p.evaluate('()=>window.yardClicks.at(-1)')
    actual=trace['samples'][-1]
    trace['inside_exact']=(all(math.isclose(a,b,abs_tol=.0001) for a,b in zip(actual['xy'],trace['normalized'])) and
        all(math.isclose(a,b,abs_tol=.05) for a,b in zip(actual['center'],trace['goal'])))
    return trace

def animated(t):
    frames=t['samples']
    return (t['inside_exact'] and len({tuple(f['xy']) for f in frames})>=8 and max(f['lift'] for f in frames)>6
            and abs(frames[-1]['angle']-frames[0]['angle'])>40 and {'bouncing','rolling','resting'}<={f['motion'] for f in frames}
            and all(f['xy']==frames[-1]['xy'] and f['angle']==frames[-1]['angle'] and f['lift']==0
                    for f in frames if f['motion']=='resting'))

def fixture_roster(p,count,tap,scene):
    tap(p,'yardRoster');scene(p,'yardRoster')
    found=p.locator('.yard-row').count()==count
    tap(p,'home');scene(p,'home')
    return found

if __name__=='__main__':
    pp=argparse.ArgumentParser();pp.add_argument('--output',type=Path);pp.add_argument('--base');pp.add_argument('--width',type=int,default=360);pp.add_argument('--height',type=int,default=640);a=pp.parse_args()
    out=a.output or Path(tempfile.mkdtemp(prefix='overdogs-run-yard-'));out.mkdir(parents=True,exist_ok=True)
    if a.base:run(a.base,out,a.width,a.height)
    else:
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(ROOT))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:run(f'http://127.0.0.1:{srv.server_port}/',out,a.width,a.height)
            finally:srv.shutdown()
