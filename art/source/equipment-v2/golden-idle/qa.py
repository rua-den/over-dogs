#!/usr/bin/env python3
"""Exact asset-side validation at native resolution and the 44px game viewport."""
import json

import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt

import export as e

KIT=("field-vest","runner-paws","blue-band","red-collar")
KIT_WARM=("field-vest","soft-paws","cloth-band","red-collar")
E=e.HERE/"evidence"
META=json.loads((e.OUT/"manifest.json").read_text())
BASE=e.canonical()
VANG=e.art.PLAY/"art/battle-idle-v1/vang-battle.png"
assert META["identity"]=="golden-retriever" and META["ownerId"]=="golden" and META["ownerRosterIndex"]==10
assert META["sourceSHA256"]==e.art.sha(e.BASE)!=e.art.sha(VANG)
assert META["cell"]==[256,256] and META["pivot"]==[128,238]
assert len(META["items"])==10 and META["frames"]==2 and META["directions"]==list(e.DIRS)
layers={k:Image.open(e.OUT/o["file"]).convert("RGBA") for k,o in META["items"].items()}
for key,v in META["items"].items():
    assert e.art.sha(e.OUT/v["file"])==v["sha256"] and layers[key].size==BASE.size

def crop(im,r,f):
    s=e.S
    return im.crop((s*f,s*r,s*(f+1),s*(r+1)))

def compose(base,r,f,items):
    x=base.copy()
    for id in items:x.alpha_composite(crop(layers[id],r,f))
    return x

def resize(x,size):
    return x.resize((size,size),Image.Resampling.NEAREST)

def delta(a,b,k=12):
    return (np.abs(np.asarray(a,dtype=np.int16)-np.asarray(b,dtype=np.int16)).max(axis=2)>k)

slots=((),)+tuple((k,) for k in layers)+(KIT,)
board=Image.new("RGB",(1140,1060),"#dddcc7")
caption=ImageDraw.Draw(board)
caption.text((13,6),"BAP / GOLDEN RETRIEVER - each existing piece, in all eight real Idle poses. 44px below.",fill="#243b33")
for i,slot in enumerate(slots):
    caption.text((13+i*92,27),"bare" if not slot else slot[0] if len(slot)==1 else "4-piece kit",fill="#243b33")
kit=Image.new("RGB",(800,402),"#293c35")
kdraw=ImageDraw.Draw(kit)
kdraw.text((12,8),"BAP / GOLDEN RETRIEVER - source Idle and full outfit, true pose; 44 game pixels below",fill="#f6dfbd")
report={}
for r,d in enumerate(e.DIRS):
    for f in range(2):
        frame=crop(BASE,r,f);fit=e.FIT[d][f]
        assert delta(frame,crop(BASE,r,1-f)).any(),(d,"wrong source, duplicate pose")
        dist=distance_transform_edt(~(np.asarray(frame.getchannel("A"))>=48))
        head=e.pri.mask(fit["protect"])
        tail=e.pri.mask(fit.get("tail"))
        actual={}
        n=r*2+f
        for i,slot in enumerate(slots):
            im=compose(frame,r,f,slot)
            change=delta(frame,im)
            assert not change[head].any(),(d,f,slot,"head altered")
            change44=int(np.count_nonzero(delta(resize(frame,44),resize(im,44),16)))
            if len(slot)==1:
                id=slot[0]
                alpha=np.asarray(crop(layers[id],r,f).getchannel("A"))
                assert int(np.count_nonzero(alpha>=32))>=30,(d,f,id,"layer blank")
                assert not np.logical_and(alpha>0,dist>=3).any(),(d,f,id,"geometry shifted off dog")
                if d=="up" and e.art.IDSLOT[id] in ("vest","band"):
                    assert not change[tail].any(),(d,f,id,"coat obscures tail")
                assert change44>=2,(d,f,id,"too faint")
                actual[id]={"changedNative":int(np.count_nonzero(change)),"changed44":change44,
                            "headProtectedPixels":int(np.count_nonzero(head)),"tailProtectedPixels":int(np.count_nonzero(tail))}
            elif slot:
                assert change44>=33 and np.count_nonzero(change)>925
                actual["kit"]={"changedNative":int(np.count_nonzero(change)),"changed44":change44}
            else:
                assert frame.tobytes()==im.tobytes()
            for px,y,y_extra in ((75,44,0),(44,44,75)):
                o=resize(im,px);board.paste(o,(13+i*92+(75-px)//2,y+n*126+y_extra),o)
        report[f"{d}:{f}"]=actual
        x=15+n*97
        kdraw.text((x,33),f"{d} / {f+1}",fill="#ead4ae")
        for j,wear in enumerate(((),KIT_WARM)):
            if wear:
                assert delta(compose(frame,r,f,wear),compose(crop(BASE,r,1-f),r,1-f,wear)).any(),(d,"blink lost")
            y=46+j*173
            im=compose(frame,r,f,wear);big=resize(im,94);small=resize(im,44)
            kit.paste(big,(x,y),big);kit.paste(small,(x+25,y+103),small)
            kdraw.text((x+14,y+147),"44px "+("worn" if wear else "bare"),fill="#ead4ae")
for id in ("field-vest","runner-paws"):
    assert crop(layers[id],3,0).tobytes()!=crop(layers[id],3,1).tobytes(),"specific moving tail/heel registration missing"
for id in layers:
    for r in range(4):
        assert crop(layers[id],r,0).tobytes()!=crop(layers[id],(r+1)%4,0).tobytes(),(id,r,"direction swapped")
E.mkdir(exist_ok=True)
kit.save(E/"before-after.webp",format="WEBP",lossless=True)
board.save(E/"all-items-8-frames.webp",format="WEBP",lossless=True)
out={"sourceSHA256":e.IDLE_HASH,"testBody":"golden-retriever","differentPuppySHA256":e.art.sha(VANG),
     "layersChecked":len(layers)*len(report),"fullOutfitsChecked":len(report),"nativeCell":256,"viewCell":44,
     "minChanged44":min(v[id]["changed44"] for v in report.values() for id in layers),"perFrame":report,
     "phaseNote":"Golden's 120ms blink can have the exact same clothing placement; the original facial pixels differ. Rear tail and heel fits differ when the pose moves."}
(E/"pixel-checks.json").write_text(json.dumps(out,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
print(out["layersChecked"],"fitted layers,",out["fullOutfitsChecked"],"full-kits,",out["minChanged44"],"min changed pixels at 44.")
