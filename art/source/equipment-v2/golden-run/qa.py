#!/usr/bin/env python3
"""Test all 160 real-pose wearables, verify guarded areas, render PNG and WebP proof."""
import hashlib
import json

import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt

import export as e

E=e.HERE/"evidence"
meta=json.loads((e.OUT/"manifest.json").read_text(encoding="utf-8"))
stock=e.canonical()
assert meta["sourceSHA256"]==e.RUN_HASH and meta["identity"]=="golden-retriever" and meta["ownerId"]=="golden" and meta["ownerRosterIndex"]==10
assert meta["cell"]==[128,128] and meta["pivot"] is None and meta["reviewOnlyPivot"]==[64,119] and meta["frames"]==4
assert meta["timing"]["nativeCatalogMs"]==[84,77,84,77] and meta["timing"]["webPhaseUnit"]=="distance"
layers={id:Image.open(e.OUT/o["file"]).convert("RGBA") for id,o in meta["items"].items()}
assert len(layers)==10
assert all(e.art.sha(e.OUT/o["file"])==o["sha256"] and layers[id].size==stock.size for id,o in meta["items"].items())
kit1=("field-vest","soft-paws","cloth-band","red-collar")
kit2=("field-vest","runner-paws","blue-band","tin-collar")
options=((),)+tuple((id,) for id in layers)+(kit2,)

def tile(pic,direction,frame):
    s=e.S
    return pic.crop((frame*s,direction*s,(frame+1)*s,(direction+1)*s))

def compose(pic,r,f,items):
    out=pic.copy()
    for id in items:out.alpha_composite(tile(layers[id],r,f))
    return out

def changed(a,b,delta=12):
    one,two=(np.asarray(z,dtype=np.int16) for z in (a,b))
    return (np.abs(one-two).max(axis=2)>delta)

def scaled(pic,cell,front):
    w=round(cell*e.FRONT) if front else cell
    scaled=pic.resize((w,w),Image.Resampling.NEAREST)
    x=Image.new("RGBA",(cell,cell))
    p=np.array(e.REVIEW_PIVOT)/e.S
    x.paste(scaled,tuple(np.rint((cell-w)*p).astype(int)))
    return x

def place(canvas,pic,cell,x,y,front):
    a=scaled(pic,cell,front);canvas.paste(a,(x,y),a)

report={}
artProof=Image.new("RGB",(1050,863),"#283a34");d=ImageDraw.Draw(artProof)
d.text((10,7),"BAP / GOLDEN RUN / 16 unmodified poses, bare above and fully dressed below, at 44 px",fill="#f1e5cb")
board=Image.new("RGB",(1088,1682),"#dcdcc7");draw=ImageDraw.Draw(board)
draw.text((8,7),"BAP / GOLDEN 4-way run / each item and full outfit / true 44 px below each",fill="#293a35")
for i,items in enumerate(options):
    draw.text((7+i*90,24),"Bare" if not items else items[0] if len(items)==1 else "4-piece kit",fill="#293a35")
others=[]
for r,facing in enumerate(e.DIRS):
    front=facing=="down";hashes=set()
    for f,fit in enumerate(e.FITS[facing]):
        pixel=tile(stock,r,f);rgb=np.array(pixel);head=e.mask(fit["protect"]);tail=e.mask(fit["tail"])
        dist=distance_transform_edt(~(np.asarray(pixel.getchannel("A"))>=48))
        sig=hashlib.sha256(pixel.tobytes()).hexdigest();assert sig not in hashes;hashes.add(sig)
        results={}
        for i,items in enumerate(options):
            result=compose(pixel,r,f,items)
            d0=changed(pixel,result);tiny=changed(scaled(pixel,44,front),scaled(result,44,front),16)
            assert not d0[head|tail].any(),(facing,f,items,"protected pixels changed")
            if len(items)==1:
                id=items[0]
                alpha=np.asarray(tile(layers[id],r,f).getchannel("A"));sameFit=int(tiny.sum())
                assert not (dist>=2)[alpha>0].any(),(facing,f,id,"floating layer")
                assert alpha.max()>220 and np.count_nonzero(alpha>32)>25 and sameFit>=2,(facing,f,id,sameFit)
                data={"pixelChanges44":sameFit,"nativeChanged":int(d0.sum()),"opaque":int((alpha>=180).sum())}
                if meta["items"][id]["slot"]=="paws":
                    pawChanges={}
                    for a in fit["paws"]:
                        x,y,w,h=a["rect"]
                        notHidden=d0[y:y+h,x:x+w]
                        crop=rgb[y:y+h,x:x+w].astype('int16')
                        bright=((crop[:,:,0]>=100)&(crop[:,:,1]>=55)&(crop[:,:,2]>=22)&(crop[:,:,0]-crop[:,:,2]<150)&(crop[:,:,3]>90))
                        visible=int(np.count_nonzero(notHidden & bright))
                        assert visible>=12,(facing,f,id,a["name"],"does not follow source paw",visible)
                        pawChanges[a["name"]]=visible
                    data["coveredNativePawCuePixels"]=pawChanges
                results[id]=data
            elif items:
                assert int(tiny.sum())>=35 and int(d0.sum())>=260,(facing,f,"empty layered kit")
                results["kit"]={"pixelChanges44":int(tiny.sum()),"nativeChanged":int(d0.sum())}
            else:
                assert result.tobytes()==pixel.tobytes()
            yy=47+(r*4+f)*99;xx=8+i*90
            place(board,result,56,xx+12,yy,front)
            place(board,result,44,xx+18,yy+52,front)
            if not i:draw.text((xx,yy+45),f"{facing}:{f}",fill="#293a35")
        report[f"{facing}:{f}"]=results
        px=116+f*226;py=25+r*203
        d.text((px,py-3),f"{facing} / {f+1}",fill="#d5cbab")
        for k,chosen in enumerate(((),kit1)):
            result=compose(pixel,r,f,chosen)
            place(artProof,result,93,px,py+14+k*93,front)
            place(artProof,result,44,px+112,py+47+k*93,front)
    assert len(hashes)==4
E.mkdir(exist_ok=True)
board.save(E/"all-items-16-frames.webp",format="WEBP",lossless=True)
artProof.save(E/"run-grid.webp",format="WEBP",lossless=True)
anim=[]
for f in range(4):
    pic=Image.new("RGB",(710,335),"#283a34");v=ImageDraw.Draw(pic)
    v.text((20,12),"BAP / GOLDEN RUN / catalog preview 84 - 77 - 84 - 77 ms",fill="#f1e5cb")
    for r,direction in enumerate(e.DIRS):
        x=34+r*170;front=direction=="down"
        v.text((x+18,43),direction,fill="#ead2aa")
        original=tile(stock,r,f)
        for j,items in enumerate(((),kit2)):
            worn=compose(original,r,f,items);y=60+j*125
            place(pic,worn,94,x,y,front);place(pic,worn,44,x+87,y+76,front)
            v.text((x+89,y+64),"44 px",fill="#dacfb6")
    anim.append(pic)
anim[0].save(E/"run-comparison-loop.webp",format="WEBP",save_all=True,append_images=anim[1:],duration=list(e.MS),loop=0,lossless=True)
assert Image.open(E/"run-comparison-loop.webp").n_frames==4
out={"sourceSHA256":e.RUN_HASH,"body":"Bap exact stock Golden Run, bare body also shared by Gao","layersChecked":10*len(report),
     "kitsChecked":len(report),"frontScale":e.FRONT,"viewCell":44,"nativeCell":128,"originalPoseCount":16,
     "minChanged44":min(v[id]["pixelChanges44"] for v in report.values() for id in layers),"perPose":report}
(E/"pixel-checks.json").write_text(json.dumps(out,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
print({k:v for k,v in out.items() if k!="perPose"})
