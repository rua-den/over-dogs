#!/usr/bin/env python3
"""Rebuild 6 original battle-only idle strips from lossless, downsampled source masters.
Grid: 2 x 4, directions down/left/right/up. Explicit rects and pivots in manifest.
Runtime only needs PNGs; requires Pillow >=10, numpy, scipy for offline build/QA.
"""
from pathlib import Path
import argparse, hashlib, json
from PIL import Image
import numpy as np
from scipy import ndimage
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
OUT=ROOT/'prototypes/p0a5-04/art/battle-idle-v1'
DIRS=('down','left','right','up')
SIZE=128
PIVOT=(64,119)
SPECS={
 'rat': ('Chuột kho',84,70), 'beetle':('Bọ sừng',88,74), 'crow':('Quạ quấy rối',98,88),
 'bog-toad':('Cóc đầm',96,70), 'wisp':('Đốm lửa ma',85,88), 'root-guardian':('Hộ vệ đa cổ',118,108)
}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def alpha_clean(frame):
    pix=np.asarray(frame.convert('RGBA')).copy()
    mask=pix[:,:,3]>30
    lab,n=ndimage.label(mask)
    if not n:raise ValueError('empty extracted cell')
    sizes=np.bincount(lab.ravel());sizes[0]=0
    ok=np.flatnonzero(sizes>=max(8,sizes.max()*.012))
    retain=np.isin(lab,ok)
    # Keep 1 px around edge when it belongs to the intended character, no stray specks.
    allowed=ndimage.binary_dilation(retain,iterations=1)
    pix[:,:,3]=np.where(allowed & (pix[:,:,3]>14),pix[:,:,3],0)
    pix[pix[:,:,3]==0]=0
    a=Image.fromarray(pix); return a.crop(a.getbbox())
def cell_bounds(im):
    a=np.asarray(im.getchannel('A'))>48
    # Pick the cleanest separator near each expected edge; tolerate hand-drawn grid shifts.
    def split(hist,n):
        out=[0];length=len(hist)
        for k in range(1,n):
            center=round(length*k/n);span=round(length/n*.28)
            lo=center-span;hi=center+span+1
            region=hist[lo:hi];candidates=np.flatnonzero(region==region.min())+lo
            out.append(int(min(candidates,key=lambda x:abs(x-center))))
        return out+[length]
    return split(a.sum(axis=0),2),split(a.sum(axis=1),4)
def at_ground(im,w,h):
    # Nearest filtering preserves clusters; premultiplied LANCZOS on the master
    # then snap to a short alpha ramp for clean edges at 32-64px combat scale.
    im=im.resize((max(1,w),max(1,h)),Image.Resampling.LANCZOS)
    arr=np.asarray(im).copy();arr[:,:,3]=np.where(arr[:,:,3]<54,0,np.where(arr[:,:,3]>200,255,arr[:,:,3]))
    arr[arr[:,:,3]==0]=0
    return Image.fromarray(arr)
def run(raw=None, preview=None, selected=None):
    OUT.mkdir(parents=True,exist_ok=True); prov=HERE/'provenance.json'
    provenance=json.loads(prov.read_text()) if prov.exists() else {}
    specs={}
    for id,(name,maxw,maxh) in SPECS.items():
        if selected and id not in selected:continue
        master=HERE/(id+'.webp')
        if raw:
            src=raw/(id+'.png')
            orig=Image.open(src).convert('RGBA')
            orig.thumbnail((640,1024),Image.Resampling.LANCZOS)
            orig.save(master,format='WEBP',lossless=True,exact=True,method=4)
            provenance[id]={'sourceSha256':sha(src),'master':master.name,'masterSha256':sha(master)}
        im=Image.open(master).convert('RGBA')
        X,Y=cell_bounds(im)
        frames=[]; changes=[]; poses=[]
        for row,d in enumerate(DIRS):
            pair=[alpha_clean(im.crop((X[c],Y[row],X[c+1],Y[row+1]))) for c in range(2)]
            poses.append(pair)
        # Character-wide scale in source pixels prevents narrow front/back from
        # becoming giant; each direction shares a bounding size across the pair.
        r=min(maxw/max(p.width for pair in poses for p in pair), maxh/max(p.height for pair in poses for p in pair))
        sheet=Image.new('RGBA',(SIZE*2,SIZE*4),(0,0,0,0))
        for row,d in enumerate(DIRS):
            pair=poses[row]; w=round(sum(p.width for p in pair)*.5*r); h=round(sum(p.height for p in pair)*.5*r)
            for i,img in enumerate(pair):
                cell=Image.new('RGBA',(SIZE,SIZE))
                spr=at_ground(img,w,h)
                cell.alpha_composite(spr,(PIVOT[0]-w//2,PIVOT[1]+1-h))
                sheet.paste(cell,(i*SIZE,row*SIZE))
                frames.append({'direction':d,'index':i,'rect':[i*SIZE,row*SIZE,SIZE,SIZE],'pivot':list(PIVOT),'ms':[480,420][i],'event':None,'pose':['alert','breathe'][i]})
            c1=np.asarray(sheet.crop((0,row*SIZE,SIZE,(row+1)*SIZE))); c2=np.asarray(sheet.crop((SIZE,row*SIZE,2*SIZE,(row+1)*SIZE)))
            # Lock real supports, not only the pivot. The non-grounded flame keeps its full variant.
            # Choose a low error horizontal seam below the character centre; all visible toes,
            # wing tips resting on ground, and the original ground alpha below that seam remain
            # exactly identical, avoiding pixel-width shimmer when the cell is displayed at 48px.
            lock=None
            if id!='wisp':
                delta=abs(c1.astype('int16')-c2.astype('int16')).max(axis=2)
                lo,hi=PIVOT[1]-int(h*.38),PIVOT[1]-int(h*.18)
                lock=min(range(lo,hi+1),key=lambda t:int(delta[t-1:t+2,:].sum()))
                result=c2.copy()
                result[lock:]=c1[lock:]
                # Direct equality around silhouette; interior band uses an antialiased seam only.
                for yi in (lock-2,lock-1):
                    weight=(yi-lock+3)/3.
                    full=(c1[yi,:,3]>210)&(c2[yi,:,3]>210)
                    result[yi,full,:3]=np.rint(c2[yi,full,:3]*(1-weight)+c1[yi,full,:3]*weight).astype('uint8')
                c2=result
                sheet.paste(Image.fromarray(c2),(SIZE,row*SIZE))
                assert np.array_equal(c1[lock:],c2[lock:])
            changed=((abs(c1.astype('int16')-c2.astype('int16')).max(axis=2)>24)).sum()
            if changed<20:raise ValueError(f'{id}:{d}: poses do not differ')
            small=[]
            for c in (0,1):
                chip=sheet.crop((c*SIZE,row*SIZE,(c+1)*SIZE,(row+1)*SIZE)).resize((48,48),Image.Resampling.NEAREST);small.append(np.asarray(chip))
            tiny=((abs(small[0].astype('int16')-small[1].astype('int16')).max(axis=2)>24)).sum()
            if tiny<3:raise ValueError(f'{id}:{d} unreadable at 48px')
            changes.append({'direction':d,'changedSourcePixels':int(changed),'changedAt48px':int(tiny),'supportLockY':lock})
        out=OUT/(id+'.png');sheet.save(out,optimize=True)
        specs[id]={'label':name,'type':'enemy','sheet':out.name,'sha256':sha(out),'sizePx':[256,512],'cellPx':128,'directions':DIRS,'pivot':PIVOT,'loop':True,'filter':'nearest','frames':frames,'changes':changes}
    if raw:prov.write_text(json.dumps(provenance,indent=2,ensure_ascii=False)+'\n')
    if selected:return specs
    (HERE/'manifest.json').write_text(json.dumps({'version':1,'source': 'Independent original built-in ImageGen outputs; retained lossless working masters. No dog art used.', 'sprites':specs},ensure_ascii=False,indent=2)+'\n')
    if preview:
        from PIL import ImageDraw
        board=Image.new('RGB',(6*180,4*98+42),(35,46,43));draw=ImageDraw.Draw(board)
        for col,(id,(name,*_)) in enumerate(SPECS.items()):
            im=Image.open(OUT/(id+'.png'))
            for row,d in enumerate(DIRS):
                for i in range(2):
                    chip=im.crop((128*i,128*row,128*(i+1),128*(row+1))).resize((83,83),Image.Resampling.NEAREST)
                    board.paste(chip,(col*180+5+i*83,row*98+24),chip)
            draw.text((col*180+5,3),id,fill='white')
        board.save(preview)
    return specs
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('--raw-dir',type=Path);ap.add_argument('--preview',type=Path);ap.add_argument('--only',nargs='+',choices=tuple(SPECS))
    a=ap.parse_args();data=run(a.raw_dir,a.preview,a.only);print('PASS',len(data),'sheets,',sum(len(x['frames']) for x in data.values()),'frames')
