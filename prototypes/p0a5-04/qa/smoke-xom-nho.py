"""Touch QA for production entry, not a device or a production-art sign-off.
Usage: python qa/smoke-xom-nho.py /tmp/overdogs-evidence [--candidate-art] [--density]
Requires Playwright, Chromium (CHROME_BIN optional) and Pillow. Writes only to output folder.
"""
from pathlib import Path
import argparse, functools, http.server, json, os, threading, time, traceback
from playwright.sync_api import sync_playwright
from yard_touch import finger
from PIL import Image, ImageOps, ImageDraw

parser=argparse.ArgumentParser()
parser.add_argument('output',type=Path);parser.add_argument('--repo',type=Path,default=Path(__file__).resolve().parents[3]);parser.add_argument('--candidate-art',action='store_true');parser.add_argument('--density',action='store_true')
args=parser.parse_args(); out=args.output.resolve(); out.mkdir(parents=True,exist_ok=True)
repo=args.repo.resolve()
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=str(repo)))
threading.Thread(target=server.serve_forever,daemon=True).start()
url='http://127.0.0.1:%s/prototypes/p0a5-04/index.html'%server.server_port
stageids=['ngo-tre','san-phoi-giu-co','bo-muong','ben-nuoc','dau-lang']
cases=[]; shots=[]; errors=[]; checks=[]; current='setup'; started=time.monotonic()
def check(tag,value):
    if not value: raise AssertionError(tag)
    checks.append(tag)
def body(): return p.locator('body').inner_text()
def act(a): finger(p,p.locator(f'[data-a="{a}"]:visible'))
def b(a): finger(p,p.locator(f'[data-action="{a}"]:visible'))
def cp(a): act('campaign:'+a)
def s(): return p.evaluate('state')
def shot(name):
    p.screenshot(path=str(out/(name+'.png')),animations='disabled',timeout=50000); shots.append(name)
def wait(selector): p.locator(selector).first.wait_for(state='visible',timeout=45000)
def home(force=False):
    if force: p.reload()
    elif p.locator('#app[data-scene=home]').count(): return
    elif p.locator('[data-a="home"]:visible').count(): act('home')
    elif p.locator('[data-a="map"]:visible').count(): act('map');act('home')
    else: p.goto(url)
    wait('#app[data-scene=home]')
def team():
    if p.locator('#app[data-scene=campaignTeam]').count():return
    if not p.locator('[data-a="lineup"]:visible').count():home()
    act('lineup');wait('#app[data-scene=campaignTeam]')
def wardrobe(who):
    team();cp('care-'+who);cp('gear');wait('#app[data-scene=campaignGear]')
def diagnostics():
    return {'browser':browser_version,'environment':'Linux Chromium, emulated touch; no physical phone or human duration measured',
            'elapsed_s':round(time.monotonic()-started,2),'cases':cases,'checks':checks,'errors':errors,'screenshots':shots}
def write(): (out/'results.json').write_text(json.dumps(diagnostics(),ensure_ascii=False,indent=2)+'\n')
def new(w,h,reduce):
    ctx=browser.new_context(viewport={'width':w,'height':h},device_scale_factor=1,is_mobile=True,has_touch=True,reduced_motion='reduce' if reduce else 'no-preference')
    page=ctx.new_page();page.on('pageerror',lambda x:errors.append(str(x)))
    page.on('response',lambda r:errors.append(f'HTTP {r.status} {r.url}') if r.status>=400 else None)
    page.on('requestfailed',lambda r:errors.append(f'{r.failure} {r.url}') if r.failure not in ['net::ERR_ABORTED','NS_BINDING_ABORTED'] else None)
    page.set_default_timeout(30000);return ctx,page
def done(name):
    check(name+': no page errors or HTTP failures',not errors);cases.append(name);write()
def contact(names,path):
    width=224;height=210;cols=min(4,len(names));lines=(len(names)+cols-1)//cols
    if not cols:return
    board=Image.new('RGB',(cols*width,lines*height),'#142e2b');draw=ImageDraw.Draw(board)
    for i,name in enumerate(names):
        image=Image.open(out/(name+'.png')).convert('RGB'); image.thumbnail((width-6,height-27))
        x=i%cols*width;y=i//cols*height
        board.paste(image,(x+(width-image.width)//2,y+2))
        draw.text((x+4,y+height-19),name.replace('-',' '),fill='#f4e6bd')
    board.save(out/path,quality=87)
with sync_playwright() as pl:
  browser=pl.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--num-raster-threads=1'])
  browser_version=browser.version
  try:
    current='fresh genuine first-time path';ctx,p=new(390,844,False)
    entry=url.split('/prototypes/')[0]+'/' if (repo/'index.html').exists() else url
    p.goto(entry);wait('#nickname');check('production entry reached',p.url.split('?')[0]==url)
    check('fresh names Vang, not Na or Milo',p.locator('#nickname').input_value()=='Vàng');shot('01-welcome')
    p.locator('#nickname').fill('Vàng nhỏ');act('adopt');check('adopt one puppy, one rice',s()['owned']==[0] and s()['rice']==1)
    shot('02-home-one');act('feed:0');check('first bowl consumed',s()['rice']==0 and s()['food']['0']==70)
    act('map');act('stage');act('battle');wait('.od-b-board');check('tutorial ten units; not ten owned',p.locator('[data-unit]').count()==10 and s()['owned']==[0]);shot('03-deploy')
    b('start');b('speed4');p.wait_for_timeout(500);b('pause');t=p.locator('.od-b-clock').inner_text();p.wait_for_timeout(300)
    check('pause freezes ATB',p.locator('.od-b-clock').inner_text()==t);b('pause');wait('[data-a="claim"]')
    check('tutorial prize is pending, not yet deposited',s()['award'] and s()['rice']==0);shot('04-first-prize')
    act('claim');p.reload();check('reward persists exactly once',s()['rice']==3 and s()['firstBattleClaimed'] and not s()['award'] and not p.locator('[data-a="claim"]').count())
    team()
    for pet in ['collie','milo','golden','dachshund']:cp('recruit-'+pet)
    check('four recruits, five owned and five deployed',len(s()['owned'])==len(s()['campaign']['team'])==5)
    if args.candidate_art:
        portraits=p.locator('.od-c-roster-art'); check('six species-correct portraits',portraits.count()==6 and portraits.evaluate_all('(a)=>Promise.all(a.map(x=>x.decode())).then(()=>a.every(x=>x.naturalWidth>0))'));shot('05a-roster')
    done(current)
    for i in range(5):
        current='campaign stage '+str(i+1)
        home();act('map');cp('trail');cp('stage-'+str(i));cp('fight');wait('.od-mvp-battle[data-mode=setup]')
        stage=p.locator('.od-mvp-battle').get_attribute('data-stage')
        check(current+' is next stage',stage==stageids[i] and len(s()['campaign']['cleared'])==i)
        p.wait_for_function('Array.from(document.querySelectorAll(".od-b-dog")).every(x=>x.complete&&x.naturalWidth>0)')
        check(current+' 5x6 usable board',p.locator('.od-b-tile').count()==30 and p.locator('[data-action=cell22]').bounding_box()['width']>=44)
        if args.candidate_art and stage in ['ngo-tre','bo-muong','ben-nuoc','dau-lang']:
            bg=p.locator('.od-b-scene').evaluate('e=>getComputedStyle(e).backgroundImage')
            check(current+' selects mapped art',stage+'.webp' in bg and 'generated-yard' in bg)
            p.evaluate('(path)=>{const i=new Image();i.src=path;return i.decode().then(()=>i.naturalWidth)}','art/generated-yard/'+stage+'.webp')
        shot(f'stage-{i+1}-'+stage)
        b('start');b('speed4');wait('[data-a="campaign:claim"]')
        check(current+' holds reward until claim',s()['campaign']['pendingStage']['id']==stage)
        cp('claim');post=s();check(current+' claim+reload do not duplicate',len(post['campaign']['cleared'])==i+1 and not post['campaign']['pendingStage']);home(force=True)
        check(current+' retained wallet',s()['rice']==post['rice'] and s()['coins']==post['coins'])
        if i==0:
            team();cp('recruit-pug');check('six owned vs five deployed',len(s()['yard'])==6 and len(s()['campaign']['team'])==5)
        gear={0:('vang','red-collar'),1:('golden','cloth-band'),2:('milo','soft-paws'),3:('vang','guard-band')}
        if i in gear:
            dog,piece=gear[i];wardrobe(dog)
            if i==0:
                if args.candidate_art:
                    icons=p.locator('img.od-c-gear-art');check('ten visible gear artwork slots',icons.count()==10)
                    check('all ten gear cutouts decode',icons.evaluate_all('(a)=>Promise.all(a.map(x=>x.decode())).then(()=>a.every(x=>x.naturalWidth>0))'))
                shot('05-equipment')
            cp('equip-'+piece);check(current+' earned item equip',s()['campaign']['gear'][piece]==dog)
        if 0<i<4:
            for dog in s()['campaign']['team']:
                team();cp('care-'+dog)
                if i==3 and p.locator('[data-a="campaign:meal"]').is_enabled():cp('meal')
                if p.locator('[data-a="campaign:train"]').is_enabled():cp('train')
        done(current)
    home();check('real save persists all five victories and six dogs',len(s()['campaign']['cleared'])==5 and len(s()['yard'])==6)
    shot('06-earned-six');ctx.close()
    current='loss retry at 320x568';ctx,p=new(320,568,True);p.goto(url+'?scene=loss-battle');act('battle');b('start');b('speed4');wait('[data-a="retry"]')
    check('losing tutorial never offers prize',not p.locator('[data-a="claim"]').count());act('retry');wait('.od-b-board');b('reset');b('back');act('home')
    check('retry returns safely',s()['rice']==6);done(current);ctx.close()
    current='return ledger'
    ctx,p=new(320,568,True);p.goto(url+'?scene=return');wait('[data-a="collectAway"]');wallet=s()['rice'];act('hideAway');act('showAway');act('collectAway');p.reload()
    check('away receipt adds three once',s()['rice']==wallet+3 and s()['away']['claimed'] and not p.locator('[data-a="collectAway"]').count());done(current);ctx.close()
    if args.density:
        for n,key in [(1,'one'),(5,'five'),(10,'ten')]:
            current=f'{n} visible dogs at 320x568';ctx,p=new(320,568,True);p.goto(url+'?scene='+key);wait('.zone .pet')
            check(current,p.locator('.zone .pet').count()==n)
            check(current+' zero horizontal overflow',p.evaluate('document.documentElement.scrollWidth<=innerWidth'))
            shot(f'density-{n}');act('kennel')
            check(current+' list accessible',p.locator('#search').is_visible());done(current);ctx.close()
    contact([x for x in shots if x.startswith(('01','02','03','05','06','stage-'))], 'playable-contact.jpg')
    print(json.dumps(diagnostics(),ensure_ascii=False));write()
  except Exception as ex:
    errors.append(current+': '+str(ex)); print(traceback.format_exc());print(body()[:5000] if 'p' in locals() else '')
    if 'p' in locals():
        try:shot('failure')
        except Exception:pass
    write();raise
  finally: browser.close();server.shutdown()
