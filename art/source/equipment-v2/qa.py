"""Asset-level inspection: deterministic Godot/browser atlas correspondence and fit bounds.
Optional output directory receives uncropped before/after at real 44px + a 2x contact sheet.
"""
from pathlib import Path
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt,label
import numpy as np, json,sys
from hashlib import sha256
SRC=Path(__file__).resolve().parent
ROOT=SRC.parents[2]; ART=ROOT/'prototypes/p0a5-04/art'; FIT=ART/'gear-fit-v2'
m=json.loads((FIT/'manifest.json').read_text()); rows=[];pixels=[]
def check(test,v):
    if not v:raise AssertionError(test)
    rows.append(test)
by_slot={s:[n for n,it in m['items'].items() if it['slot']==s] for s in m['displayOrder']}
canvas=Image.new('RGB',(6*180,4*192),'#ede3c5');detail=Image.new('RGB',(6*58,4*64),'#ede3c5')
d=ImageDraw.Draw(canvas);sm=ImageDraw.Draw(detail)
for i,(id,dog) in enumerate(m['profiles'].items()):
    base=Image.open(ART/'generated-dogs/portraits'/(id+'.webp')).convert('RGBA')
    atlas=Image.open(FIT/dog['file']).convert('RGBA');dist=distance_transform_edt(np.array(base)[:,:,3]<48)
    check(id+' atlas SHA256',sha256((FIT/dog['file']).read_bytes()).hexdigest()==dog['sha256'])
    check(id+' exactly ten frame cells',atlas.size==(640,256))
    filtered={}
    for item,data in m['items'].items():
        x,y,w,h=data['rect'];im=atlas.crop((x,y,x+w,y+h)); a=np.array(im)[:,:,3]
        check(id+'/'+item+' visible transparent fit',np.count_nonzero(a>145)>=24 and np.count_nonzero(a==0)>15000-2500)
        check(id+'/'+item+' no opaque floating geometry >1px off dog',not np.any((a>150)&(dist>1)))
        filtered[item]=im
        near=np.array(im.resize((44,44),Image.Resampling.NEAREST))[:,:,3]>145
        check(id+'/'+item+' visible at original 44px',near.sum()>=2)
        pixels.append({'dog':id,'item':item,'opaquePixels128':int((a>145).sum()),'opaquePixels44':int(near.sum())})
    for key in ['collar','band','paws']:
        candidates=[np.array(filtered[z]) for z in by_slot[key]]
        for n,a in enumerate(candidates):
            for b in candidates[n+1:]:
                mask=(a[:,:,3]>160)^(b[:,:,3]>160)
                check(id+'/'+key+' variants use different silhouette',mask.sum()>=3)
    for j,title in enumerate(['Bare','Soft kit','Field kit','Night kit']):
        im=base.copy()
        if j:
            for key in m['displayOrder']:
                ids=by_slot[key];im.alpha_composite(filtered[ids[(j-1)%len(ids)]])
        fit=im.resize((178,178),Image.Resampling.NEAREST);canvas.paste(fit,(180*i,192*j),fit);d.text((i*180+8,192*j+173),id+' / '+title,fill='#213a2e')
        fit=im.resize((44,44),Image.Resampling.NEAREST);detail.paste(fit,(58*i+5,j*64),fit);sm.text((58*i,j*64+45),id[:6],fill='#213a2e')
if len(sys.argv)>1:
    dest=Path(sys.argv[1]);dest.mkdir(parents=True,exist_ok=True)
    canvas.save(dest/'all-six-kits.png');detail.save(dest/'all-six-44px.png')
    (dest/'asset-qa.json').write_text(json.dumps({'checks':len(rows),'pass':rows,'coverage':pixels},indent=2)+'\n')
print(f'{len(rows)} atlas checks; {len(pixels)} real static wearables, including transparent coverage at 44px.')
