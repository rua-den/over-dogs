"""B P0A.5 simulated touch using headless Chromium, not a real phone. Usage: python qa/test.py http://127.0.0.1:8275/b/"""
import json,sys,os
from pathlib import Path
from playwright.sync_api import sync_playwright
from xml.etree import ElementTree as ET
ROOT=Path(__file__).resolve().parents[1];BASE=sys.argv[1] if len(sys.argv)>1 else 'http://127.0.0.1:8275/b/'
OUT=Path(os.getenv('OVERDOGS_QA_DIR',str(ROOT/'qa'))); OUT.mkdir(parents=True,exist_ok=True)
out=[]
def ok(name,cond):
 if not cond: raise AssertionError(name)
 out.append(name)
with sync_playwright() as pl:
 b=pl.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),headless=True,args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu','--renderer-process-limit=2','--no-zygote'])
 for wi,he in [(360,640),(320,568),(390,844)]:
  c=b.new_context(viewport={'width':wi,'height':he},is_mobile=True,has_touch=True,device_scale_factor=1,reduced_motion='reduce')
  page=c.new_page(); errs=[];page.on('pageerror',lambda ex:errs.append(str(ex)))
  def goto(scene=None):page.goto(BASE+('index.html?scene='+scene if scene else 'index.html'));page.wait_for_selector('#app .shell')
  def click(a):page.locator('[data-a="'+a+'"]').first.tap()
  def st():return page.evaluate('state')
  def snap(name):page.screenshot(path=str(OUT/f'{wi}x{he}-{name}.png'),animations='disabled')
  def visible(label):
   rr=page.locator('#app').bounding_box()
   v=page.locator('[data-a]:visible').all();bad=[]
   for e in v:
    if e.locator('xpath=ancestor::*[contains(@class,"kenGrid")]').count():continue
    r=e.bounding_box()
    if r and (r['x']<rr['x']-1 or r['x']+r['width']>rr['x']+rr['width']+1 or r['y']<rr['y']-1 or r['y']+r['height']>rr['y']+rr['height']+1):bad.append(e.get_attribute('data-a'))
   ok(f'{wi} {label} controls in handset {bad}',not bad)
  goto();ok(f'{wi} opens with adoption',page.locator('#nickname').count()==1);snap('welcome') if wi==360 else None
  page.locator('#nickname').fill('Vàng Mơ');click('adopt');ok(f'{wi} 1 dog / 1 rice',len(st()['yard'])==1 and st()['rice']==1 and st()['name']=='Vàng Mơ');snap('first-yard') if wi==360 else None
  click('feed:0');ok(f'{wi} 1→0 rice +30 satiety',st()['rice']==0 and st()['food']['0']==70);page.reload();ok(f'{wi} no duplicate adoption',st()['rice']==0 and page.locator('.pet').count()==1)
  click('map');click('stage');ok(f'{wi} map staging button',page.locator('[data-a=battle]').count()==1);visible('stage')
  goto('home');ok(f'{wi} six sample residents separate from 15 owned fixtures',len(st()['yard'])==6 and len(st()['owned'])==15);snap('mature-yard') if wi==360 else None
  click('kennel');visible('kennel');ok(f'{wi} kennel 100 slots/5 columns',page.locator('.crate').count()==100 and len(page.locator('.kenGrid').evaluate('e=>getComputedStyle(e).gridTemplateColumns.split(" ")'))==5)
  page.locator('#search').fill('Milo');ok(f'{wi} one searched Milo',page.locator('button.crate').count()==1);click('pick:2');click('profile');ok(f'{wi} Milo named and bred independent of starter',page.get_by_role('heading',name='Milo').count()==1 and 'Cardigan' in page.locator('.book').inner_text());snap('milo-profile') if wi==360 else None
  before=st();click('feed:2');click('swap');after=st();ok(f'{wi} targeted food not Vàng',after['food']['2']==before['food']['2']+30 and after['food']['0']==before['food']['0'] and after['rice']==before['rice']-1);ok(f'{wi} kennel move affects displayed not ownership',2 not in after['yard'] and 2 in after['owned']);click('kennel');ok(f'{wi} keeps prior search',page.locator('#search').input_value()=='Milo');page.locator('#search').fill('');page.select_option('#filter','pen');ok(f'{wi} filter pen',page.locator('button.crate').count()==len(after['owned'])-len(after['yard']));snap('kennel') if wi==360 else None
  goto('return');initial=st()['rice'];click('hideAway');ok(f'{wi} defer away reward unchanged',st()['rice']==initial);click('showAway');snap('away') if wi==360 else None;click('collectAway');ok(f'{wi} collect exactly 3',st()['rice']==initial+3);page.reload();ok(f'{wi} return reload still collected once',st()['rice']==initial+3 and page.locator('[data-a=collectAway]').count()==0)
  goto('win');initial=st()['rice'];click('claim');page.reload();ok(f'{wi} battle prize once even after reload',st()['rice']==initial+3 and st()['firstBattleClaimed'] and not st()['award'])
  goto('loss');ok(f'{wi} retry and home after loss',page.locator('[data-a=retry]').count()==1);click('home');visible('after loss')
  for s,n in [('one',1),('five',5),('ten',10)]:
   goto(s);ok(f'{wi} selectable population {n}',page.locator('.zone .pet').count()==n);visible('yard '+s)
   if wi==360 and s=='ten':snap('ten')
  if wi==360:
   # QA opens the checked-in art; it must never regenerate or rewrite artwork.
   for sample in ['ui-glyphs-v001.svg','harvest-seal-v001.svg']:
    svg=ET.parse(ROOT/'art'/sample).getroot();ok('existing vector '+sample,svg.tag.endswith('svg'))
   page.evaluate("localStorage.setItem('overdogs.p0a5.home.v004','bad data')");goto();ok('bad save retry no overwrite',page.locator('[data-a=reload]').count()==1 and page.evaluate("localStorage.getItem('overdogs.p0a5.home.v004')")=='bad data');click('guest');click('adopt');ok('temporary guest does not overwrite damaged save',page.evaluate("localStorage.getItem('overdogs.p0a5.home.v004')")=='bad data')
  ok(f'{wi} zero uncaught page errors',not errs);c.close()
 b.close()
(OUT/'b-results.json').write_text(json.dumps({'engine':'Chromium headless with simulated touch; reduced motion; DPR 1','base':BASE,'pass':len(out),'results':out,'not_run':['physical phone reach/latency','mobile GPU performance','owner aesthetic sign-off']},ensure_ascii=False,indent=2))
print(len(out),'PASS')
