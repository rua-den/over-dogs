#!/usr/bin/env python3
"""Verify shipped catalog media/frames and optional real browser gallery controls."""
import argparse, collections, csv, functools, json, os, shutil, tempfile, threading
from http.server import ThreadingHTTPServer, SimpleHTTPRequestHandler
from pathlib import Path
from PIL import Image
from vendor_catalog import P, ROOT, digest, oid

CLIPS = "clips"
DATA = json.loads((P/'canonical-manifest.json').read_text(encoding='utf-8'))
ELEMENTS = DATA['roster']+DATA['household']
FILES = {}

def local(a):
    f=(P/a['file']).resolve()
    f.relative_to(ROOT)  # Exact manifest paths must remain in checked-in prototype assets.
    if f not in FILES:
        b=f.read_bytes()
        assert len(b)==a['bytes'] and digest(b)==a['sha256'] and oid(b)==a['source']['gitBlob'], f
        im=Image.open(f).convert('RGBA')
        assert a['size']==list(im.size) and im.getchannel('A').getextrema()==(0,255)
        FILES[f]=im
    return f, FILES[f]

def disk():
    counts=collections.Counter()
    for d in ELEMENTS:
        if d['portrait']:
            _, portrait=local(d['portrait'])
            if d['id']=='vang-puppy':
                assert d['portrait']['rect']==[0,0,313,313] and d['age']=='puppy'
                assert not d[CLIPS] and DATA['roster'][1]['id']=='co-vang'
                assert d['portrait']['file']!=DATA['roster'][1]['portrait']['file']
            elif d in DATA['roster']:
                assert d['portrait']['approval']=='owner-confirmed static appearance only'
                counts['approvedPortraits']+=1
        for c in d[CLIPS]:
            n=c['framesPerDirection'];assert len(c['directions'])==4
            _, sheet=local(c['asset'])
            seen=[]
            for dname in DATA['directions']:
                group=[f for f in c['frames'] if f['direction']==dname]
                assert [f['index'] for f in group]==list(range(n))
                identity=[]
                for f in group:
                    x,y,w,h=f['rect']
                    assert w==h==c['cellPx'] and x+w<=sheet.width and y+h<=sheet.height
                    tile=sheet.crop((x,y,x+w,y+h))
                    assert tile.getchannel('A').getbbox()
                    identity.append(digest(tile.tobytes()))
                assert len(set(identity))==n,('duplicate pose in a direction',d['id'],c['id'],dname)
                seen.append(identity[0])
                counts['directions']+=1
            assert len(set(seen))==4,('duplicate direction frame',d['id'],c['id'])
            counts['clips']+=1
            counts['nativeFrames']+=len(c['frames'])
    assert counts['clips']==23 and counts['nativeFrames']==260 and counts['directions']==92
    with (P/'upstream-blobs.tsv').open(encoding='utf-8') as f:
        refs=list(csv.DictReader(f,delimiter='\t'))
    assert len(refs)==len(FILES)==40
    for ref in refs:
        dest=ROOT/ref['destination']
        assert dest in FILES,ref
        f=dest.read_bytes();assert digest(f)==ref['sha256'] and oid(f)==ref['git_blob_oid'] and len(f)==int(ref['bytes'])
    return {'fileDigests': len(FILES), **dict(counts), 'fourDirectionRoster':DATA['summary']['rosterWithFourDirections']}

class Quiet(SimpleHTTPRequestHandler):
    def log_message(self,*_):pass

def browser(proofdir):
    from playwright.sync_api import sync_playwright
    pagepath=P.relative_to(ROOT).as_posix()+'/gallery.html'
    with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Quiet,directory=ROOT)) as http:
        threading.Thread(target=http.serve_forever, daemon=True).start()
        url=f'http://127.0.0.1:{http.server_address[1]}/{pagepath}'
        with sync_playwright() as w:
            chrome=os.getenv('CHROMIUM') or os.getenv('CHROME_BIN') or shutil.which('chromium')
            b=w.chromium.launch(executable_path=chrome,args=['--no-sandbox','--disable-dev-shm-usage','--disable-gpu'])
            c=b.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True,reduced_motion='reduce')
            p=c.new_page();errors=[];bad=[]
            p.on('pageerror',lambda e:errors.append(str(e)))
            p.on('response',lambda r:bad.append([r.status,r.url]) if r.status>=400 else None)
            p.goto(url+'?scene=ten')
            p.wait_for_selector('#inspect[data-state=ready]')
            assert p.locator('#roster .dog').count()==16
            assert p.locator('#household button').count()==2
            assert p.locator('#yard-link').get_attribute('href')=='../../index.html?scene=ten'
            assert p.locator('#play').is_disabled()
            p.locator('[data-dog=co-vang]').tap()
            assert p.locator('#dog-heading').inner_text()=='Chó cỏ Việt'
            p.locator('#next').tap()
            assert p.locator('#inspect').get_attribute('data-index')=='1'
            p.locator('#prev').focus();p.keyboard.press('ArrowRight')
            assert p.locator('#inspect').get_attribute('data-index')=='0'
            p.locator('[data-dog=cardigan]').tap()
            assert p.locator('#dog-heading').inner_text()=='Cardigan blue-merle'
            assert p.locator('#next').is_disabled()
            assert p.get_by_text('một dáng tĩnh, không phát').count()==1
            # Exercise each real crop, exact manual wrap, image path/decode and pixel identity in Chromium.
            control=p.evaluate("""async () => {
              const A=window.OverDogsCanonicalArt, find=id=>document.getElementById(id), panel=find('inspect');
              const canvas=document.createElement('canvas');let frames=0,wraps=0,stills=0;
              const done=async()=> {for(let i=0;i<80&&panel.dataset.state==='loading';i++)await new Promise(r=>requestAnimationFrame(r));if(panel.dataset.state!=='ready')throw Error('atlas decode: '+panel.dataset.state)};
              const verifiedImage=new Map();
              for(const d of [...A.roster,...A.household]){
                document.querySelector('[data-dog="'+d.id+'"]').click();
                if(!d.clips.length){
                  if(!find('frame-panel').hidden||find('missing').hidden)throw Error('pretend animation '+d.id);
                  stills++;continue;
                }
                for(const c of d.clips){
                  const menu=find('clip');menu.value=c.id;menu.dispatchEvent(new Event('change'));
                  let img=verifiedImage.get(c.asset.file);
                  if(!img){img=new Image();img.src=A.assetHref(c.asset.file);await img.decode();verifiedImage.set(c.asset.file,img);}
                  const out=find('frame');
                  for(const dir of c.directions){
                    document.querySelector('[data-dir="'+dir+'"]').click();
                    for(let i=0;i<c.framesPerDirection;i++){
                      await done();
                      if(+panel.dataset.index!==i||panel.dataset.direction!==dir)throw Error('wrong pose '+d.id+' '+c.id+' '+dir+' '+i);
                      const g=c.frames.find(f=>f.index===i&&f.direction===dir),[x,y,w,h]=g.rect;
                      canvas.width=w;canvas.height=h;
                      const ctx=canvas.getContext('2d',{willReadFrequently:true});
                      ctx.drawImage(img,x,y,w,h,0,0,w,h);
                      const a=ctx.getImageData(0,0,w,h).data,b=out.getContext('2d').getImageData(0,0,w,h).data;
                      if(a.length!==b.length||!b.some((k,j)=>j%4===3&&k>150))throw Error('blank/wrong dimensions');
                      for(let j=0;j<a.length;j+=93)if(a[j]!==b[j])throw Error('wrong pixels '+d.id+' '+c.id+' '+dir+' '+i);
                      frames++;
                      if(c.framesPerDirection>1)find('next').click();
                    }
                    if(panel.dataset.index!=='0')throw Error('no modulo wrap');
                    wraps++;
                  }
                }
              }
              return {realBrowserFrameCrops:frames,frameWraps:wraps,portraitOnlyPanels:stills,decodedAtlases:verifiedImage.size};
            }""")
            assert control=={'realBrowserFrameCrops':260,'frameWraps':92,'portraitOnlyPanels':5,'decodedAtlases':23},control
            p.locator('[data-dog=milo]').tap()
            p.select_option('#clip','milo-bite')
            p.emulate_media(reduced_motion='no-preference')
            p.wait_for_function("!document.getElementById('play').disabled")
            p.locator('#play').tap()
            p.wait_for_function("document.getElementById('inspect').dataset.index==='3' && document.getElementById('play').textContent==='Phát clip'")
            p.locator('#prev').tap()
            assert 'điểm động tác' in p.locator('#pose').inner_text()
            p.locator('#light').tap();assert p.locator('#backdrop').evaluate("e=>e.classList.contains('dark')")
            p.locator('#inspect').screenshot(path=proofdir/'milo-bite-390.png')
            for width,height in [(320,568),(390,844),(900,720)]:
                p.set_viewport_size({'width':width,'height':height})
                assert p.evaluate('innerWidth===document.documentElement.scrollWidth')
                assert p.locator('#next').evaluate('e=>e.getBoundingClientRect().height>=44')
                assert p.locator('#mini').evaluate('e=>e.clientWidth===48')
            p.set_viewport_size({'width':390,'height':844})
            p.evaluate('window.scrollTo(0,0)')
            p.screenshot(path=proofdir/'roster-390.png',full_page=True,animations='disabled')
            p.goto(url+'?scene=https://example.com')
            assert p.locator('#yard-link').get_attribute('href')=='../../index.html'
            assert p.evaluate('localStorage.length===0')
            assert not errors and not bad,(errors,bad)
            v=b.version
            c.close();b.close()
        http.shutdown()
        return {**control,'engine':v,'noLocalSaveMutation':True,'reducedMotion':True,
                'emulatedTouchControls':True,'viewports':['320x568','390x844','900x720'],
                'oneShotPlaysAndStops':True,'noHttpOrJsErrors':True}

if __name__=='__main__':
    a=argparse.ArgumentParser();a.add_argument('--browser',action='store_true');a.add_argument('--proof-dir',type=Path)
    args=a.parse_args()
    result={'disk':disk()}
    if args.browser:
        out=args.proof_dir or Path(tempfile.mkdtemp(prefix='overdogs-roster-'))
        out.mkdir(parents=True,exist_ok=True)
        result['browser']=browser(out)
        (out/'validation.json').write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
        print(out)
    print(json.dumps(result,ensure_ascii=False))
