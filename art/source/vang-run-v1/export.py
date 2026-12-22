#!/usr/bin/env python3
"""Deterministic draft packer for Vàng juvenile art. No temporal synthesis."""
import argparse,hashlib,json
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
from scipy.ndimage import label,binary_dilation

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
DIRS=('down','left','right','up')
SIZE=128
PIVOT=(64,119)
OUT=ROOT/'prototypes/p0a5-04/art/run-v2'
SRCID='vang-battle'
# Canonical 128px Idle includes y31-118 in all four facings, width ≈52px fronts/backs,
# width ≈88px profiles. Maxima permit extended paws without changing head size.
BUDGET={'down':(81,89),'left':(111,89),'right':(111,89),'up':(81,89)}
REFERENCE_COMMIT='96e602712fa921050628a1995422856ca11f1c15'
REFS={
 'idle': ['prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png','60ad067222fd527abb522c2d67f03cead0e6239c2dd93cc1542c6a34daed203d'],
 'starter': ['prototypes/p0a5-04/battle/assets/dog-vang.png','0a006c4c249ddbc5bc601ebd5baa9e2f7afa8ca75ef6c1b3c5919093cb72ed52'],
}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def pixelsha(img):
    return hashlib.sha256(img.convert('RGBA').tobytes()).hexdigest()
def write_json(path,value):path.write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n')
def crop_clean(im):
    rgba=np.asarray(im.convert('RGBA')).copy()
    mask=rgba[:,:,3]>50
    lab,n=label(mask)
    if not n:raise ValueError('empty pose cell')
    sizes=np.bincount(lab.ravel());sizes[0]=0
    groups=np.flatnonzero(sizes>=max(12,.012*sizes.max()))
    keep=binary_dilation(np.isin(lab,groups),iterations=1)
    rgba[:,:,3]=np.where(keep & (rgba[:,:,3]>=23),rgba[:,:,3],0)
    rgba[rgba[:,:,3]==0]=0
    im=Image.fromarray(rgba);return im.crop(im.getbbox())
def separator(hist):
    n=len(hist); a,b=round(n*.35),round(n*.65)+1; h=hist[a:b]; picks=np.flatnonzero(h==h.min())+a
    return int(min(picks,key=lambda x:abs(x-n//2)))
def split_master(im):
    a=np.asarray(im.getchannel('A'))>80
    w,h=im.size;x=separator(a.sum(axis=0)); y=separator(a.sum(axis=1))
    return [(0,0,x,y),(x,0,w,y),(0,y,x,h),(x,y,w,h)]
def place(im,scale,center,pivot,lift):
    w,h=[max(1,round(p*scale)) for p in im.size]
    im=im.resize((w,h),Image.Resampling.LANCZOS)
    q=np.asarray(im).copy()
    q[:,:,3]=np.where(q[:,:,3]<46,0,np.where(q[:,:,3]>210,255,q[:,:,3]))
    q[q[:,:,3]==0]=0
    im=Image.fromarray(q)
    y=pivot[1]-im.getbbox()[3]-lift
    x=round(pivot[0]-w*center)
    if x<2 or y<2 or x+w>SIZE-2 or y+h>SIZE-2:raise ValueError(f'frame leaves required margins: {(x,y,w,h)}')
    cell=Image.new('RGBA',(SIZE,SIZE),(0,0,0,0))
    cell.alpha_composite(im,(x,y))
    return cell
def load_directions():
    recipe=json.loads((HERE/'pose-order.json').read_text())
    if set(recipe)!=set(DIRS):raise ValueError('exact four directions required')
    return recipe
def build(raw=None,preview=None):
    recipe=load_directions()
    provpath=HERE/'provenance.json'; provenance=json.loads(provpath.read_text()) if provpath.exists() else {"referenceCommit":REFERENCE_COMMIT,"referenceFiles":REFS,"outputs":{}}
    provenance['referenceFiles']=REFS
    for p,h in REFS.values():assert sha(ROOT/p)==h,p
    n=4;atlas=Image.new('RGBA',(SIZE*n,SIZE*len(DIRS)))
    metadata=[]; checks={}
    OUT.mkdir(parents=True,exist_ok=True)
    for row,d in enumerate(DIRS):
        item=recipe[d]; master=HERE/(d+'.webp')
        if raw:
            orig=raw/item.get('originalFile',d+'.png')
            with Image.open(orig) as opened:
                im=opened.convert('RGBA')
            im.thumbnail((768,768),Image.Resampling.LANCZOS)
            im.save(master,format='WEBP',method=5,exact=True,lossless=True)
            provenance['outputs'][d]={'fullSizeOriginalSha256':sha(orig),'sourceBoardFile':orig.name,'retainedMaster':master.name,'retainedMasterSha256':sha(master)}
        im=Image.open(master).convert('RGBA')
        bounds=item.get('crops',split_master(im))
        samples=[crop_clean(im.crop(b)) for b in bounds]
        wmax,hmax=BUDGET[d]
        scale=min(wmax/max(p.width for p in samples),hmax/max(p.height for p in samples))*item.get('bodyFit',1.0)
        frames=[]
        seen=set()
        for j,entry in enumerate(item['poses']):
            original=entry['sourceQuadrant']
            s=samples[original]
            f=place(s,scale,entry.get('torsoCenter',.5),PIVOT,entry['liftPx'])
            code=pixelsha(f)
            assert code not in seen, (d,'repeated pose')
            seen.add(code)
            largest=f.getbbox()
            x,y=j*SIZE,row*SIZE
            assert largest[3]==PIVOT[1]-entry['liftPx'],(d, j, largest, entry)
            atlas.paste(f,(x,y))
            metadata.append({'direction':d,'index':j,'rect':[x,y,SIZE,SIZE],'pivot':list(PIVOT),'ms':entry['ms'],'event':entry['event'],'pose':entry['pose']})
            frames.append(f)
        assert len(frames)==n
        def diffs(size):
            a=[np.array(f.resize((size,size),Image.Resampling.NEAREST)).astype('int16') for f in frames]
            return [int((abs(a[j]-a[(j+1)%n]).max(axis=2)>24).sum()) for j in range(n)]
        native,tiny=diffs(SIZE),diffs(48)
        assert min(tiny)>=15,(d,'run transitions not evident at 48px',tiny)
        checks[d]={'sourceCropBounds':bounds,'poseHashes':[pixelsha(f) for f in frames],'changesAt48Px':tiny,'changesAt128Px':native,'frameBounds':[f.getbbox() for f in frames],'liftPx':[x['liftPx'] for x in item['poses']]}
    png=OUT/(SRCID+'.png');atlas.save(png,optimize=True)
    write_json(OUT/(SRCID+'.json'),{'version':1,'id':SRCID,'action':'run','loop':True,'directions':list(DIRS),'asset':{'file':png.name,'sha256':sha(png)},'cellPx':SIZE,'framesPerDirection':n,'frames':metadata})
    write_json(HERE/'metrics.json',checks)
    write_json(provpath,provenance)
    if preview:
        pal=(56,81,66); card=Image.new('RGB',(560,558),pal);draw=ImageDraw.Draw(card)
        idle=Image.open(ROOT/REFS['idle'][0]).convert('RGBA')
        for x,cap in enumerate(('Idle ref','Reach','Catch','Gather','Push')):
            draw.text((x*105+38,7),cap,fill=(255,254,236))
        for row,d in enumerate(DIRS):
            draw.text((2,row*132+50),d,fill=(255,254,236))
            for i in range(5):
                chip=(idle if i==0 else atlas).crop(((i-1 if i else 0)*SIZE,row*SIZE,(i if i else 1)*SIZE,(row+1)*SIZE))
                big=chip.resize((76,76),Image.Resampling.NEAREST)
                card.paste(big,(i*105+35,row*132+19),big)
                tiny=chip.resize((48,48),Image.Resampling.NEAREST)
                card.paste(tiny,(i*105+49,row*132+96),tiny)
        card.save(preview)
    return png
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--raw-dir',type=Path);p.add_argument('--preview',type=Path)
    a=p.parse_args();print(build(a.raw_dir,a.preview))
