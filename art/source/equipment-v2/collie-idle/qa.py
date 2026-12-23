"""Read-shape QA for all registered photos and optional Chromium decoding of exact files.
This is an art-boundary harness. It makes no claim about production renderer wiring.
"""
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
from scipy.ndimage import distance_transform_edt
import argparse, functools, json, os, tempfile, threading
from http.server import SimpleHTTPRequestHandler,ThreadingHTTPServer
from export import art,FITS,BASE,OUT,DIRS,ORDER,S,SHA
p=argparse.ArgumentParser();p.add_argument('out',type=Path);p.add_argument('--chrome');opt=p.parse_args();opt.out.mkdir(parents=True,exist_ok=True)
base=Image.open(BASE).convert('RGBA')
manifest=json.loads((OUT/'manifest.json').read_text())
assert manifest['identity']=='border-collie' and manifest['saveOwner']=='collie' and manifest['actions']==['idle'] and manifest['sourceSHA256']==SHA==art.sha(BASE)
assert manifest['paintOrder']==ORDER and manifest['directions']==DIRS and manifest['frames']==2 and manifest['pivot']==[128,238]
assert len(manifest['items'])==10 and set(manifest['items'])==set(art.ITEMS)
textures={};records=[];BG='#e7e0ca';W,H=base.size
for item,v in manifest['items'].items():
    path=OUT/v['file']; assert art.sha(path)==v['sha256']
    im=Image.open(path).convert('RGBA'); assert im.size==base.size
    milo=Image.open(art.PLAY/'art/gear-milo-idle-v1'/path.name).convert('RGBA')
    textures[item]=im;slot=v['slot']
    for r,face in enumerate(DIRS):
        for n in (0,1):
            q=(n*S,r*S,(n+1)*S,(r+1)*S);dog=base.crop(q);wear=im.crop(q)
            b=np.asarray(dog.getchannel('A'))>=48;a=np.asarray(wear.getchannel('A'));mask=a>=20
            fitted=int(mask.sum())
            assert fitted>=32,(item,face,n,fitted)
            hit=(distance_transform_edt(~b)>2.45)&mask
            assert not hit.any(),(item,face,n,int(hit.sum()))
            eyes=int(mask[:{'down':114,'left':108,'right':108,'up':98}[face]].sum())
            assert eyes==0,(item,face,n,eyes)
            jaccard=mask & (np.asarray(milo.crop(q).getchannel('A'))>=20)
            overlap=float(jaccard.sum()/max(1,fitted))
            # Same garment product, mismatched breed/pose footprints must not
            # lure us into delivering an unretargeted set of Corgi attachments.
            assert overlap<.89,(item,face,n,overlap)
            d=np.asarray(Image.alpha_composite(dog,wear));raw=np.asarray(dog)
            diff=(d!=raw).any(2)
            diff64=(np.asarray(Image.fromarray(d).resize((44,44),Image.Resampling.BOX))!=np.asarray(dog.resize((44,44),Image.Resampling.BOX))).any(2)
            delta=int(diff.sum());tiny=int(diff64.sum())
            assert delta>=32 and tiny>=3,(item,face,n,delta,tiny)
            detail={'item':item,'direction':face,'frame':n,'coveredPixels':fitted,'changedPixels':delta,'changedPixelsAt44px':tiny,'beyondWeltPixels':int(hit.sum()),'eyeRegionPixels':eyes,'miloCoverageOverlap':round(overlap,4)}
            if slot=='paws':
                feet=[];yy,xx=np.indices((S,S))
                for x,y,w,h in FITS[face][n]['feet']:
                    foot=(xx>=2*x)&(xx<=2*(x+w))&(yy>=2*(y+h-4))&(yy<=2*(y+h+1))
                    num=int((mask&foot).sum());feet.append(num)
                # Contact pixels required at every visibly measured paw, not at
                # hypothetical rear toes hidden by the facing and tail.
                assert all(c>=8 for c in feet),(item,face,n,feet)
                detail['pixelsNearAnatomicalToe']=feet
            records.append(detail)
def layer(items,bg=None):
    out=Image.new('RGBA',(W,H),bg or (0,0,0,0));out.alpha_composite(base)
    for id in items:out.alpha_composite(textures[id])
    return out
kits={'bare':[],'trail':['field-vest','soft-paws','cloth-band','red-collar'],'runner':['field-vest','runner-paws','guard-band','tin-collar'],'no-boot':['field-vest','cloth-band','red-collar']}
sheets={k:layer(v) for k,v in kits.items()}
grid=Image.new('RGB',(624,580),BG);d=ImageDraw.Draw(grid)
for c,k in enumerate(('bare','trail','runner')):
    d.text((4+208*c,6),{'bare':'Mực original','trail':'Trail outfit','runner':'Tin & Runner outfit'}[k],fill='#33221b')
    for r,face in enumerate(DIRS):
        d.text((7+208*c,114+142*r),face,fill='#543829')
        for f in (0,1):
            dog=sheets[k].crop((256*f,256*r+46,256*(f+1),256*(r+1)))
            dog.thumbnail((104,103));grid.paste(dog,(208*c+104*f,22+142*r),dog)
grid.save(opt.out/'Muc-idle-bare-and-equipped.webp',lossless=True)
a=Image.new('RGB',(264,256),BG)
for r in range(4):
    for c,k in enumerate(('bare','trail','runner')):
        chip=sheets[k].crop((0,256*r,256,256*(r+1))).resize((58,58),Image.Resampling.NEAREST)
        a.paste(chip,(88*c+14,64*r),chip)
a.save(opt.out/'Muc-58px-scale.webp',lossless=True)
anim=[]
for f in (0,1):
    im=Image.new('RGB',(512,432),BG)
    for c,k in enumerate(('bare','trail','runner')):
        for r in range(4):
            dog=sheets[k].crop((256*f,256*r+46,256*(f+1),256*(r+1)));dog.thumbnail((152,105))
            im.paste(dog,(168*c+5,108*r),dog)
    anim.append(im)
anim[0].save(opt.out/'Muc-idle-blink.webp',append_images=anim[1:],save_all=True,loop=0,lossless=True,duration=manifest['frameMs'])
animated=Image.open(opt.out/'Muc-idle-blink.webp');assert animated.n_frames==2
for n,ms in enumerate(manifest['frameMs']):
    animated.seek(n);animated.load();assert animated.info['duration']==ms
browser=[]
if opt.chrome:
    from playwright.sync_api import sync_playwright
    with tempfile.TemporaryDirectory(prefix='od-collie-reference-') as d:
        golden=Path(d)
        combos={**kits,**{k:[k] for k in textures}}
        for key,items in combos.items():layer(items,BG).save(golden/(key+'.png'))
        class Serve(SimpleHTTPRequestHandler):
            def log_message(self,*args):pass
            def translate_path(self,path):
                if path.startswith('/reference/') and Path(path).name in {k+'.png' for k in combos}:
                    return str(golden/Path(path).name)
                return super().translate_path(path)
        with ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Serve,directory=str(art.PLAY))) as srv:
            threading.Thread(target=srv.serve_forever,daemon=True).start()
            try:
                with sync_playwright() as pw:
                    b=pw.chromium.launch(executable_path=opt.chrome,args=['--no-sandbox','--disable-dev-shm-usage'])
                    v=b.new_page();v.goto('http://127.0.0.1:'+str(srv.server_port)+'/art/gear-collie-idle-v1/manifest.json')
                    browser=v.evaluate("""async ({cases,rd,root})=>{
                      const source='/art/roster-v003/atlas/lab/border-collie.png';
                      const get=async f=>{let i=new Image();i.src=f;await i.decode();return i};
                      const dog=await get(source);const proof=[];
                      const target=()=>{const c=document.createElement('canvas');c.width=c.height=256;return c.getContext('2d',{willReadFrequently:true});};
                      const draw=target(), oracle=target();
                      for(const [id,files] of Object.entries(cases)){
                        const golden=await get('/reference/'+id+'.png');
                        const dressed=await Promise.all(files.map(x=>get('/art/gear-collie-idle-v1/'+x+'.png').catch(()=>null)));
                        const on=[dog,...dressed.filter(Boolean)];
                        for(let r=0;r<4;r++)for(let f=0;f<2;f++){
                          const cut=[f*256,r*256,256,256,0,0,256,256];
                          draw.fillStyle=root;draw.fillRect(0,0,256,256);
                          for(const sheet of on)draw.drawImage(sheet,...cut);
                          oracle.drawImage(golden,...cut);
                          const q=draw.getImageData(0,0,256,256).data,z=oracle.getImageData(0,0,256,256).data;
                          let max=0,err=0;for(let n=0;n<q.length;n++){const e=Math.abs(q[n]-z[n]);err+=e;max=Math.max(max,e);}
                          if(max>4||err/q.length>.1)throw Error(id+' '+r+' '+f+' '+max+' '+err/q.length);
                          proof.push({case:id,facing:rd[r],frame:f,maxChannelDifference:max,meanChannelDifference:err/q.length,decodedLayers:dressed.filter(Boolean).length});
                        }
                      }
                      return proof;
                    }""",{'cases':{**combos,'no-boot':['field-vest','__intentionally_missing','cloth-band','red-collar']},'rd':DIRS,'root':BG})
                    b.close()
            finally:srv.shutdown()
assert len(records)==80
if opt.chrome:assert len(browser)==112 and all(r['decodedLayers']==3 for r in browser if r['case']=='no-boot')
(opt.out/'checks.json').write_text(json.dumps({'native':records,'browserAssetHarness':browser,'frameMs':manifest['frameMs']},indent=2)+'\n')
print(f'{len(records)} native fitted frames, {len(browser)} independent Chromium decode/composite cases; source unchanged.')
