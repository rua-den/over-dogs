#!/usr/bin/env python3
"""Pack genuine ImageGen artwork; no motion interpolation, flipping or altered per-frame scale."""
from pathlib import Path
import importlib.util,argparse,json,hashlib
from PIL import Image,ImageDraw
import numpy as np
from scipy.ndimage import label,binary_dilation
DIR=Path(__file__).resolve().parent; ROOT=DIR.parents[2]; D=('down','left','right','up');P=(64,119)
def dump(p,data):p.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def splits(h):
    n=len(h); out=[0]
    for k in (1,2,3):
        g=n*k/4; lo,hi=round(g-n*.08),round(g+n*.08);cand=np.flatnonzero(h[lo:hi]==h[lo:hi].min())+lo;out.append(int(min(cand,key=lambda x:abs(x-g))))
    return out+[n]
def clean(im):
    z=np.array(im);mask=z[:,:,3]>95;labs,n=label(mask,np.ones((3,3)));counts=np.bincount(labs.ravel());counts[0]=0
    biggest=int(counts.max());assert biggest>200,'empty pose';kept=binary_dilation(np.isin(labs,np.flatnonzero(counts>=biggest*.015)),iterations=2)
    a=np.where(kept & (z[:,:,3]>=55),z[:,:,3],0);z[:,:,3]=a;z[a==0]=0;im=Image.fromarray(z);return im.crop(im.getbbox())
def pack(id):
    folder=ROOT/'art/source'/(id+'-run-v1');run=ROOT/'prototypes/p0a5-04/art/run-v2';cfg=json.loads((folder/'recipe.json').read_text());sheet=folder/'master.webp';ref=ROOT/cfg['reference']
    assert sha(sheet)==cfg['sourceSha256'] and sha(ref)==cfg['referenceSha256']
    source=Image.open(sheet).convert('RGBA');idle=Image.open(ref).convert('RGBA');iw,ih=idle.width//2,idle.height//4
    alpha=np.asarray(source.getchannel('A'))>105;assert alpha.mean()<.76;ys=splits(alpha.sum(axis=1))
    a=Image.new('RGBA',(512,512));card=Image.new('RGB',(608,550),(53,73,65));draw=ImageDraw.Draw(card)
    draw.text((6,6),id+'  |  IDLE ref   /   reach  /  catch  /  gather  /  push   (44 px below)',fill='white')
    frames=[];stats={};digests=set();collect={};notes=('extended-air','forepaw-contact','tucked-air','hindpaw-push')
    for ri,d in enumerate(D):
        idlecell=idle.crop((0,ri*ih,iw,(ri+1)*ih)).resize((128,128),Image.Resampling.NEAREST)
        ib=idlecell.getchannel('A').point(lambda x:255 if x>105 else 0).getbbox(); w0=ib[2]-ib[0];h0=ib[3]-ib[1]
        xs=splits(alpha[ys[ri]:ys[ri+1]].sum(axis=0)); bb=cfg.get('cropBoxes',{}).get(d,[(xs[i],ys[ri],xs[i+1],ys[ri+1]) for i in range(4)])
        chunks=[clean(source.crop(b)) for b in bb]
        maxw=min(114,max(60,w0*1.38));maxh=h0*cfg.get('heightFit',{}).get(d,1)
        factor=min(maxw/max(x.width for x in chunks),maxh/max(x.height for x in chunks))
        placed=[]; measure=[];bounds=[];order=cfg.get('order',{}).get(d,[0,1,2,3]);lifts=cfg.get('liftPx',[3,0,5,0])
        for i,j in enumerate(order):
            x=chunks[j];w,h=(max(1,round(v*factor)) for v in x.size);q=np.array(x.resize((w,h),Image.Resampling.LANCZOS));q[:,:,3]=np.where(q[:,:,3]<56,0,np.where(q[:,:,3]>213,255,q[:,:,3]));q[q[:,:,3]==0]=0
            x=Image.fromarray(q);cx=cfg.get('centers',{}).get(d,[.5]*4)[i];tx=round(P[0]-w*cx);ty=P[1]-x.getbbox()[3]-lifts[i]
            assert min(tx,ty)>=2 and tx+w<=126,(d,i,tx,ty,w,h)
            c=Image.new('RGBA',(128,128));c.alpha_composite(x,(tx,ty));sig=hashlib.sha256(c.tobytes()).hexdigest();assert sig not in digests;digests.add(sig)
            assert c.getbbox()[3]==P[1]-lifts[i];bounds.append(c.getbbox());a.paste(c,(i*128,ri*128));placed.append(c);measure.append(np.array(c.resize((44,44),Image.Resampling.NEAREST)).astype('int16'))
            frames.append(dict(direction=d,index=i,rect=[i*128,ri*128,128,128],pivot=P,ms=(90,95,80,95)[i],event='foot-contact' if i in (1,3) else None,pose=notes[i]))
        dif=[int((abs(measure[i]-measure[(i+1)%4]).max(axis=2)>28).sum()) for i in range(4)];assert min(dif)>=15,(d,dif)
        stats[d]=dict(sourceBoxes=bb,frameBounds=bounds,pixelsChangedAt44=dif,poseScale=round(factor,7),groundClearance=lifts);collect[d]=placed
        draw.text((4,ri*130+64),d,fill=(245,230,187))
        for i,chip in enumerate([idlecell]+placed):
            for n,y in [(85,20),(44,100)]:
                im=chip.resize((n,n),Image.Resampling.NEAREST);card.paste(im,(37+i*111+(85-n)//2,ri*130+y),im)
    assert len(digests)==16
    assert not any(l.tobytes()==r.transpose(Image.Transpose.FLIP_LEFT_RIGHT).tobytes() for l in collect['left'] for r in collect['right'])
    png=run/(id+'.png');a.save(png,optimize=True);dump(run/(id+'.json'),dict(version=1,id=id,action='run',loop=True,directions=D,asset=dict(file=png.name,sha256=sha(png)),cellPx=128,framesPerDirection=4,frames=frames))
    dump(folder/'metrics.json',stats);card.save(folder/'review.png',optimize=True);print(id,sha(png),min(min(v['pixelsChangedAt44']) for v in stats.values()),'min changed pixels at 44')
if __name__=='__main__':
    import sys
    pack(sys.argv[1])
