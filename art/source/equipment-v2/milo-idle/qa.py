#!/usr/bin/env python3
"""Check all eight real frames, their layer separation and visibility at shipped scale."""
import json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt

import export as e

E=e.HERE/"evidence"
KIT=("field-vest","runner-paws","blue-band","red-collar")
LAYERS=json.loads((e.OUT/"manifest.json").read_text())
BASE=Image.open(e.BASE).convert("RGBA")
CAT=json.loads((e.art.PLAY/"battle/idle-catalog.json").read_text())["clips"]["milo"]
assert LAYERS["identity"]=="milo" and LAYERS["sourceSHA256"]==e.art.sha(e.BASE)
assert [CAT["cell"]]*2==LAYERS["cell"] and CAT["pivot"]==LAYERS["pivot"]
assert len(LAYERS["items"])==10 and LAYERS["frames"]==2 and LAYERS["directions"]==list(e.DIRS)
G={k:Image.open(e.OUT/v["file"]).convert("RGBA") for k,v in LAYERS["items"].items()}
for key,v in LAYERS["items"].items():
    assert e.art.sha(e.OUT/v["file"])==v["sha256"] and G[key].size==BASE.size

def crop(im,r,f):
    s=e.S
    return im.crop((s*f,s*r,s*(f+1),s*(r+1)))

def compose(dog,wear,r,f):
    out=dog.copy()
    for item in wear:out.alpha_composite(crop(G[item],r,f))
    return out

def tiny(im,scale=1):
    i=im.resize((round(44*scale),round(44*scale)),Image.Resampling.NEAREST)
    out=Image.new("RGBA",(44,44));out.paste(i,((44-i.width)//2,44-i.height))
    return out

def diff(a,b,delta=12):
    return (np.abs(np.asarray(a,dtype=np.int16)-np.asarray(b,dtype=np.int16)).max(axis=2)>delta)

def size(im,px,scale=1):
    i=im.resize((round(px*scale),round(px*scale)),Image.Resampling.NEAREST)
    out=Image.new("RGBA",(px,px));out.paste(i,((px-i.width)//2,px-i.height))
    return out

options=((),)+tuple((k,) for k in e.art.ITEMS)+(KIT,)
report={}
E.mkdir(exist_ok=True)
overview=Image.new("RGB",(800,404),"#273b34")
t=ImageDraw.Draw(overview)
t.text((12,8),"MILO  /  canonical brindle Cardigan  /  8 Idle frames  /  before → fully dressed",fill="#eee9d3")
board=Image.new("RGB",(1140,1060),"#dedccc")
bd=ImageDraw.Draw(board)
bd.text((15,7),"MILO / each fitted item and 4-piece kit · original 8 poses · 44 game px under each",fill="#25362f")
for i,option in enumerate(options):
    bd.text((14+i*92,25)," +".join(option) if len(option)<2 and option else ("Bare" if not option else "Four-item kit"),fill="#25362f")
for r,face in enumerate(e.DIRS):
    scale=CAT.get("facingScale",{}).get(face,1)
    for f in range(2):
        d=crop(BASE,r,f);info={}
        fit=e.FITS[face][f];dog_alpha=np.asarray(d.getchannel("A"))>=48;dist=distance_transform_edt(~dog_alpha)
        protect=e.mask(fit["protect"])
        for idx,option in enumerate(options):
            im=compose(d,option,r,f)
            if option:
                has=diff(d,im)
                assert not has[protect].any(),(face,f,option,"head changed")
                if len(option)==1:
                    k=option[0];alpha=np.asarray(crop(G[k],r,f).getchannel("A"))
                    assert int(np.count_nonzero(alpha>=32))>=40,(face,f,k,"empty")
                    assert not np.logical_and(alpha>0,dist>=3).any(),(face,f,k,"floating")
                    if face=="up" and e.art.IDSLOT[k] in ("vest","band"):
                        assert not has[e.mask(fit["tail"])].any(),(face,f,k,"tail changed")
                    n44=int(diff(tiny(d,scale),tiny(im,scale),16).sum())
                    assert n44>=2,(face,f,k,"unreadable at 44")
                    info[k]={"pixelChanges256":int(has.sum()),"pixelChanges44":n44,"opaquePx":int((alpha>=180).sum()),"furPixelsWithinProtectUnchanged":int(protect.sum())}
                else:
                    assert np.count_nonzero(has)>360
                    info["kit"]={"pixelChanges256":int(has.sum()),"pixelChanges44":int(diff(tiny(d,scale),tiny(im,scale)).sum())}
            else:
                assert d.tobytes()==im.tobytes()
            x,y=15+idx*92,44+(r*2+f)*126
            big=size(im,75,scale);sm=tiny(im,scale)
            board.paste(big,(x,y),big)
            board.paste(sm,(x+17,y+74),sm)
        report[f"{face}:{f}"]=info
        x=15+(r*2+f)*97
        t.text((x,32),f"{face} / {f+1}",fill="#e6d7aa")
        for row,o in enumerate(((),KIT)):
            qq=compose(d,o,r,f); big=size(qq,94,scale);sm=tiny(qq,scale);y=46+row*173
            overview.paste(big,(x,y),big)
            overview.paste(sm,(x+25,y+103),sm)
            t.text((x+15,y+148),"44 px "+("kit" if o else "bare"),fill="#e6d7aa")
for face in e.DIRS:
    # Verify each facing actually has a distinct intended fitted outfit across its two poses.
    r=e.DIRS.index(face)
    assert sum(crop(G[k],r,0).tobytes()!=crop(G[k],r,1).tobytes() for k in G)>=3,face
    assert all(crop(G[k],r,0).tobytes()!=crop(G[k],(r+1)%4,0).tobytes() for k in G)
print(f"{len(report)*len(G)} / 80 fitted layers; 8 / 8 four-item kits; min item change at scaled 44px: {min(v[k]['pixelChanges44'] for v in report.values() for k in G)}")
overview.save(E/"before-after.webp",format="WEBP",lossless=True)
board.save(E/"all-items-8-frames.webp",format="WEBP",lossless=True)
(E/"pixel-checks.json").write_text(json.dumps({"baseSHA256":e.art.sha(e.BASE),"at44UsesDownScale":CAT["facingScale"]["down"],"countLayers":len(report)*len(G),"countKits":len(report),"perFrame":report},indent=2)+"\n",encoding="utf-8")
