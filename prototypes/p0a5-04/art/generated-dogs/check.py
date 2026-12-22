"""Offline review-page validation. python check.py [--screenshots]"""
from pathlib import Path
import json,sys,shutil,os
import numpy as np
from PIL import Image
from playwright.sync_api import sync_playwright
from build import track,span,translation,DIRECTIONS,GEAR,ROSTER,blob_id
P=Path(__file__).resolve().parent
def main():
 m=json.loads((P/'manifest.json').read_text());proof={'status':'PASS','scope':'source, exported pixels and headless Chromium phone-size viewport; not a real handset or owner sign-off','mobile':{},'gear':{},'roster':{},'track':{},'browser':{}}
 for x in m['roster']:
  im=Image.open(P/x['file']);assert im.size==(128,128) and im.mode=='RGBA' and im.getchannel('A').getextrema()==(0,255);proof['roster'][x['id']]=x['age']
 assert len(proof['roster'])==6 and proof['roster']['vang']=='puppy'
 for it in m['gear']:
  im=Image.open(P/it['file']).convert('RGBA');bb=im.getchannel('A').getbbox()
  assert im.size==(128,128) and im.getpixel((0,0))[3]==0 and bb[0]>=4 and bb[1]>=4 and bb[2]<=124 and bb[3]<=124
  cov=float(np.mean(np.array(im.getchannel('A'))>=64));assert .18<cov<.81,(it['id'],cov)
  proof['gear'][it['id']]=dict(size=[128,128],ink=bb,opaqueCoverage=round(cov,3))
 assert set(proof['gear'])=={x[0] for x in GEAR}
 seen=set();mr=m['clips']['mark'];sheet=Image.open(P/mr['file']).convert('RGBA')
 for row,d in enumerate(DIRECTIONS):
  rows=[];allimgs=[]
  for col in range(4):
   fr=sheet.crop((256*col,256*row,256*(col+1),256*(row+1)));b=fr.tobytes();assert b not in seen;seen.add(b);rows.append(track(fr,row));allimgs.append(fr)
  spread=span(rows);assert np.max(spread)<=3.5,(d,spread)
  # Deliberately sliding a grounded frame by 8 px must trip the same anatomical gate.
  shifted=translation(allimgs[2],8 if allimgs[2].getbbox()[2]+8<=256 else -8);broken=rows.copy();broken[2]=track(shifted,row)
  assert np.max(span(broken))>3.5,(d,'missed slide')
  proof['track'][d]={'spanXY':spread,'injected8pxSlideRejected':True}
 assert len(seen)==16
 with sync_playwright() as pw:
  ex=os.getenv('CHROMIUM') or os.getenv('CHROME_BIN') or shutil.which('chromium') or shutil.which('google-chrome');browser=pw.chromium.launch(executable_path=ex,args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu']);pg=browser.new_page(viewport={'width':360,'height':740},device_scale_factor=1)
  errors=[];pg.on('pageerror',lambda e:errors.append(str(e)));pg.goto((P/'review.html').as_uri()+'?qa=1');pg.wait_for_function('window.odLookbookQA && [...document.images].every(i=>i.complete && i.naturalWidth>0)')
  for c in ['mark','idle']:
   for d in DIRECTIONS:
    pg.locator('#clips [data-key="'+c+'"]').click();pg.locator('#dirs [data-key="'+d+'"]').click()
    res=pg.evaluate('''({c,d})=>{const Q=window.odLookbookQA,n=Q.read().clipLength,obs=[],ev=[];let emit=e=>ev.push(e.detail);document.addEventListener('od:lookbook-frame-event',emit);for(let i=0;i<n;i++){obs.push(Q.read().index);document.querySelector('#step').click()}if(Q.read().index!==0||obs.some((v,i)=>v!==i)||ev.length)throw Error('manual successor / event');document.querySelector('#prev').click();if(Q.read().index!==n-1)throw Error('reverse');document.querySelector('#step').click();const ts=OverDogsLookbook.clips[c].durationMs;for(let i=0;i<n;i++){Q.advance(ts[i]-1);if(Q.read().index!==i)throw Error('early time');Q.advance(1);if(Q.read().index!==(i+1)%n)throw Error('late time')}document.removeEventListener('od:lookbook-frame-event',emit);if(ev.length!==(c==='mark'?1:0)||ev.some(v=>v.index!==2||v.dir!==d))throw Error('wrong event');return {visited:obs,event:ev.map(e=>e.event),durationMs:ts,backwardWrap:true,manualEvents:0}}''',{'c':c,'d':d})
    proof['browser'][c+':'+d]=res
  pg.locator('#clips [data-key="mark"]').click();pg.locator('#dirs [data-key="down"]').click();pg.locator('#pins').click();pg.locator('#pose').wait_for();assert pg.locator('.pin').count()==2
  pg.locator('#step').focus();pg.keyboard.press('ArrowRight');assert pg.locator('#pose').get_attribute('data-index')=='1';pg.keyboard.press('ArrowLeft');assert pg.locator('#pose').get_attribute('data-index')=='0'
  # Actual requestAnimationFrame, separate from deterministic index/time probes.
  pg.evaluate("document.addEventListener('od:lookbook-frame-event',()=>{window.__sawLiveEvent=true},{once:true})");pg.locator('#play').click();pg.wait_for_function("window.__sawLiveEvent===true",timeout=10000);pg.locator('#play').click();proof['browser']['realRAFEvent']=True
  old=pg.locator('#fits img').first.get_attribute('src');pg.locator('#fit').click();assert pg.locator('#fits img').first.get_attribute('src')!=old;pg.locator('#fit').click();assert pg.locator('#fits img').first.get_attribute('src')==old
  for w,h in [(320,568),(390,844),(900,720)]:
   pg.set_viewport_size({'width':w,'height':h});pg.evaluate('window.scrollTo(0,0)')
   dims=pg.evaluate("()=>({viewport:innerWidth,scrollWidth:document.documentElement.scrollWidth,pet:document.querySelectorAll('#roster img').length,gear:document.querySelectorAll('#inventory img').length,target:document.querySelector('#step').getBoundingClientRect().height,small:[document.querySelector('#mini32').clientWidth,document.querySelector('#mini48').clientWidth]})")
   assert dims['viewport']==dims['scrollWidth'] and dims['gear']==10 and dims['pet']==6 and dims['target']>=44 and dims['small']==[32,48]
   proof['mobile'][str(w)+'x'+str(h)]=dims
   if '--screenshots' in sys.argv and w==390:
    pg.screenshot(path=str(P/'qa/mobile-review.png'),full_page=True)
  assert not errors,errors;proof['browser']['pageErrors']=errors;proof['browser']['engine']=browser.version;browser.close()
 (P/'qa/validation.json').write_text(json.dumps(proof,indent=2,ensure_ascii=False)+'\n');print('PASS 6 identities / 10 gear / 16 mark poses / four anatomical slide controls / 8 manual+timed matrices / 3 viewport widths / 1 true RAF event')
if __name__=='__main__':main()
