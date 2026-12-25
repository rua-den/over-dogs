"""Verify anatomy and actual small-scale silhouette coverage, without an invented dog."""
from pathlib import Path
from PIL import Image,ImageDraw
import argparse,json,hashlib
import numpy as np
from scipy.ndimage import distance_transform_edt
from export import FITS,BASE,OUT,DIRS,S,SHA,art
p=argparse.ArgumentParser();p.add_argument('out',type=Path);opt=p.parse_args()
opt.out.mkdir(exist_ok=True,parents=True)
base=Image.open(BASE).convert('RGBA')
m=json.loads((OUT/'manifest.json').read_text())
assert m['identity']==m['saveOwner']=='dachshund' and m['age']=='adult' and m['actions']==['idle'] and art.sha(BASE)==SHA==m['sourceSHA256']
assert m['cell']==[128,128] and m['pivot']==[64,119] and m['frameMs']==[1060,160]
assert m['directions']==DIRS and m['frames']==2 and m['paintOrder']==['vest','paws','band','collar']
assert set(m['items'])==set(art.ITEMS)
assert base.size==(256,512)
proof=[];overlays={};BG='#ebe3ce'
for id,e in m['items'].items():
    file=OUT/e['file'];assert art.sha(file)==e['sha256']
    layer=Image.open(file).convert('RGBA');assert layer.size==base.size
    puppy=Image.open(art.PLAY/'art/gear-vang-idle-v1'/file.name).convert('RGBA')
    overlays[id]=layer
    for r,dir in enumerate(DIRS):
        for i in range(2):
            q=(i*S,r*S,(i+1)*S,(r+1)*S)
            dog=base.crop(q);wear=layer.crop(q);fit=FITS[dir][i]
            al=np.asarray(wear.getchannel('A'));a=al>=16
            shape=np.asarray(dog.getchannel('A'))>=48
            outside=a&(distance_transform_edt(~shape)>1.55)
            minimum=78 if dir=='up' else 82
            eyes=a[:minimum].sum()
            assert not outside.any() and not eyes,(id,dir,i,int(outside.sum()),eyes)
            j=a&(np.asarray(puppy.crop(q).getchannel('A'))>=16)
            overlap=round(float(j.sum()/max(1,a.sum())),4)
            assert overlap<.85,(id,dir,i,overlap)
            specimen=Image.alpha_composite(dog,wear)
            d=np.asarray(specimen);b=np.asarray(dog);diff=(d!=b).any(2).sum()
            tiny=(np.asarray(specimen.resize((44,44),Image.Resampling.BOX))!=np.asarray(dog.resize((44,44),Image.Resampling.BOX))).any(2).sum()
            assert diff>=16 and tiny>=2,(id,dir,i,diff,tiny)
            stamps={'item':id,'facing':dir,'frame':i,'sourceCell':q,'uniquePx':int(diff),'changeAt44px':int(tiny),'detachedPixels':int(outside.sum()),'eyeRegionPx':int(eyes),'puppyMaskOverlap':overlap}
            if e['slot']=='paws':
                paws=[]
                for x,y,w,h in fit['feet']:
                    jaws=a[max(0,y+h-5):min(S,y+h+1),x:x+w]
                    paws.append(int(jaws.sum()))
                assert min(paws)>=4,(id,dir,i,paws)
                stamps['registeredToePixels']=paws
            proof.append(stamps)
kits={'Bare':[],'Trail':['field-vest','soft-paws','cloth-band','red-collar'],'Tin Runner':['field-vest','runner-paws','guard-band','tin-collar']}
all_frames={}
for k,v in kits.items():
    im=base.copy()
    for id in v:im.alpha_composite(overlays[id])
    all_frames[k]=im
def produce(size,filename):
    h=size+20;w=size*6+24;b=Image.new('RGB',(w,h*4+22),BG);d=ImageDraw.Draw(b)
    for j,(key,asset) in enumerate(all_frames.items()):
        d.text((size*2*j+12,5),key,fill='#352418')
        for r,dir in enumerate(DIRS):
            for i in range(2):
                chip=asset.crop((i*S,r*S,(i+1)*S,(r+1)*S)).resize((size,size),Image.Resampling.NEAREST)
                b.paste(chip,(size*(2*j+i)+8,19+h*r),chip)
            if j==0:d.text((8,22+h*r+size),dir,fill='#514031')
    b.save(opt.out/filename,lossless=True)
produce(92,'Lap-Xuong-Idle-before-after.webp');produce(44,'Lap-Xuong-44px.webp')
anim=[]
for i in (0,1):
    bb=Image.new('RGB',(330,450),BG)
    for c,(k,v) in enumerate(all_frames.items()):
        for r,dir in enumerate(DIRS):
            chip=v.crop((i*S,r*S,(i+1)*S,(r+1)*S)).resize((100,100),Image.Resampling.NEAREST)
            bb.paste(chip,(110*c+5,111*r),chip)
    anim.append(bb)
anim[0].save(opt.out/'Lap-Xuong-Idle-cycle.webp',save_all=True,append_images=anim[1:],duration=m['frameMs'],loop=0,lossless=True)
an=Image.open(opt.out/'Lap-Xuong-Idle-cycle.webp');assert an.n_frames==2
for i,ms in enumerate(m['frameMs']):
    an.seek(i);an.load();assert an.info['duration']==ms
assert len(proof)==80
(opt.out/'art-checks.json').write_text(json.dumps({'nativeFittedFrames':proof,'source':SHA,'durationMs':m['frameMs']},indent=2)+'\n')
print('80/80 exact-source, visually distinct, silhouette and foot clearance measurements.')
