#!/usr/bin/env python3
"""Pack genuine direction/pose artwork. Never synthesize or mirror a frame."""
import argparse,hashlib,json
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
from scipy import ndimage as nd

BASE=Path(__file__).resolve().parent
ROOT=BASE.parents[2]
ART=ROOT/'prototypes/p0a5-04/art'
DEST=ART/'run-v2'
DIRS=['down','left','right','up']
PHASE=['extended-air','forepaw-contact','gathered-air','hindpaw-push']
MS=[90,95,80,95]
LIFT=[3,0,5,0]
IDS=['beagle','siberian-husky','phu-quoc','dalmatian','samoyed']
PAD=128
PIV=(64,119)
CANON='f1cd96a1f4d4a723277a6d2313f3330ed56ae3b0'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def wr(p,v):p.write_text(json.dumps(v,indent=2,ensure_ascii=False)+'\n')
def bands(hist):
    n=len(hist); out=[0]
    for q in [1,2,3]:
        x=q*n/4; s=np.arange(round(x-n*.065),round(x+n*.065))
        val=hist[s]; cutoff=max(1,int(np.min(val)))
        fine=s[val<=cutoff]
        out.append(int(min(fine,key=lambda v:abs(x-v))))
    return out+[n]
def isolate(im):
    a=np.asarray(im).copy();alpha=a[:,:,3]
    mask=alpha>=205
    # Get the dog, not isolated fringe dots or marks near another cell.
    lab,n=nd.label(mask,structure=np.ones((3,3)))
    if not n:raise ValueError('no visible sprite')
    quant=np.bincount(lab.ravel());quant[0]=0
    k=np.argmax(quant); core=lab==k
    # Faint/antialiased fur is retained immediately against the body.
    keep=nd.binary_dilation(core,iterations=2)&(alpha>=65)
    a[:,:,3]=np.where(keep,alpha,0);a[a[:,:,3]==0]=0
    img=Image.fromarray(a); box=img.getbbox()
    if not box:raise ValueError('empty isolated sprite')
    return img.crop(box),box
def export(ident,raw=None):
    src=BASE/ident; src.mkdir(exist_ok=True)
    master=src/'master.webp'; receipt=src/'source.json'
    rel=('roster-v003/atlas/lab/' if ident=='siberian-husky' else 'battle-idle-v1/')+ident+'.png'
    ref=ART/rel
    if raw is not None:
        full=Image.open(raw).convert('RGBA')
        full.thumbnail((960,960),Image.Resampling.LANCZOS)
        full.save(master,format='WEBP',lossless=True,exact=True,method=5)
        wr(receipt,{'tool':'ChatGPT ImageGen','identity':ident,'referenceCommit':CANON,'reference':str(ref.relative_to(ROOT)),'referenceSHA256':sha(ref),'generatorOutputSHA256':sha(raw),'retainedSourceSHA256':sha(master),'retainedSource':'master.webp','retainedTransform':'Max 960 px per side, aspect preserved, RGBA lossless WebP','approved':False})
    provenance=json.loads(receipt.read_text())
    assert sha(ref)==provenance['referenceSHA256'] and sha(master)==provenance['retainedSourceSHA256']
    im=Image.open(master).convert('RGBA')
    idle=Image.open(ref).convert('RGBA'); idlecell=idle.height//4
    solid=np.asarray(im.getchannel('A'))>205
    ys=bands(solid.sum(axis=1))
    frames=[]; qa={}; ids=set(); atlas=Image.new('RGBA',(512,512))
    board=Image.new('RGB',(600,498),(42,59,53)); dr=ImageDraw.Draw(board)
    for j,s in enumerate(['Locked idle','Run 1: reach','2: catch','3: gather','4: push']):dr.text((32+j*113,8),s,fill='white')
    for row,d in enumerate(DIRS):
        xs=bands(solid[ys[row]:ys[row+1]].sum(axis=0))
        refpose=idle.crop((0,row*idlecell,idlecell,(row+1)*idlecell)).resize((PAD,PAD),Image.Resampling.LANCZOS)
        refbox=refpose.getchannel('A').point(lambda a:255 if a>110 else 0).getbbox()
        refwidth=refbox[2]-refbox[0];refheight=refbox[3]-refbox[1]
        # Same scale throughout each direction; sprites can extend feet/ears in a stride.
        raws=[];boxes=[]
        for j in range(4):
            cell=im.crop((xs[j],ys[row],xs[j+1],ys[row+1]))
            sub,box=isolate(cell);raws.append(sub);boxes.append([box[0]+xs[j],box[1]+ys[row],box[2]+xs[j],box[3]+ys[row]])
        width=min(119,refwidth*(1.15 if row in (1,2) else 1.35))
        height=min(106,refheight*(1.10 if row in (1,2) else 1.02))
        scale=min(width/max(s.width for s in raws),height/max(s.height for s in raws))
        cells=[]; bounds=[]
        for j,sub in enumerate(raws):
            w,h=[max(1,round(v*scale)) for v in sub.size]
            resized=sub.resize((w,h),Image.Resampling.LANCZOS)
            arr=np.asarray(resized).copy();arr[:,:,3]=np.where(arr[:,:,3]<52,0,np.where(arr[:,:,3]>205,255,arr[:,:,3]));arr[arr[:,:,3]==0]=0
            resized=Image.fromarray(arr); mark=resized.getbbox();left=round(PIV[0]-(mark[0]+mark[2])/2);top=PIV[1]-LIFT[j]-mark[3]
            cell=Image.new('RGBA',(PAD,PAD));cell.alpha_composite(resized,(left,top))
            b=cell.getbbox(); assert b[0]>=2 and b[2]<=126 and b[1]>=2 and b[3]==PIV[1]-LIFT[j],(ident,d,j,b)
            key=hashlib.sha256(cell.tobytes()).hexdigest();assert key not in ids;ids.add(key);cells.append(cell);bounds.append(b)
            p=(128*j,128*row);atlas.paste(cell,p);frames.append({'direction':d,'index':j,'rect':[p[0],p[1],128,128],'pivot':list(PIV),'ms':MS[j],'event':'foot-contact' if j in (1,3) else None,'pose':PHASE[j]})
        def delta(a,b):
            aa,bb=[np.asarray(x.resize((44,44),Image.Resampling.NEAREST)).astype(np.int16) for x in (a,b)]
            return int((abs(aa-bb).max(axis=2)>24).sum())
        diff=[delta(cells[j],cells[(j+1)%4]) for j in range(4)]
        assert min(diff)>16,(ident,d,diff)
        qa[d]={'sourceBounds':boxes,'runBounds':bounds,'idleBounds':refbox,'changedPixelsAt44':diff}
        dr.text((2,row*119+53),d,fill=(193,218,200))
        for j,cell in enumerate([refpose]+cells):
            for s,dy in ((69,27),(44,89)):
                thumb=cell.resize((s,s),Image.Resampling.NEAREST)
                board.paste(thumb,(30+j*113+(69-s)//2,dy+row*119),thumb)
    DEST.mkdir(parents=True,exist_ok=True);newpng=DEST/(ident+'.png');atlas.save(newpng,optimize=True)
    wr(DEST/(ident+'.json'),{'version':1,'id':ident,'action':'run','loop':True,'directions':DIRS,'asset':{'file':newpng.name,'sha256':sha(newpng)},'cellPx':128,'framesPerDirection':4,'frames':frames})
    wr(src/'qa.json',{'source':sha(master),'atlas':sha(newpng),'directions':qa,'uniquePoses':len(ids),'loopMs':sum(MS),'groundPivot':list(PIV),'sourceReusesIdle':False,'mirrorReconstruction':False})
    board.save(src/'compare.png',optimize=True)
    print(ident,len(ids),{d:v['changedPixelsAt44'] for d,v in qa.items()})
if __name__=='__main__':
    ap=argparse.ArgumentParser(__doc__);ap.add_argument('ident',choices=IDS);ap.add_argument('--raw',type=Path);args=ap.parse_args();export(args.ident,args.raw)
