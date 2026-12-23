#!/usr/bin/env python3
"""Existing wardrobe items, re-fitted only on Bánh Bao's exact authored adult Pug Idle."""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image,ImageDraw,ImageEnhance,ImageOps
from scipy.ndimage import distance_transform_edt

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
# Use the existing public item material extraction and drawing brushes, not
# geometry, dog pixels, or capsule sizes from a different breed.
spec=importlib.util.spec_from_file_location("primitives",HERE.parent/"milo-idle/export.py")
pri=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pri)
art=pri.art
PATH="art/battle-idle-v1/pug.png"
BASE=art.PLAY/PATH
OUT=art.PLAY/"art/gear-pug-idle-v1"
IDLE_HASH="94b96989c775cc6f0e57f2f60e0dcaa786740b5c0060ea80abee1bc98939b43b"
DIRS=("down","left","right","up")
S=128
PIVOT=(64,119)
MS=(1060,160)
ORDER=("vest","paws","band","collar")
FITS=json.loads((HERE/"landmarks.json").read_text(encoding="utf-8"))

def canonical():
    cat=json.loads((art.PLAY/"battle/idle-catalog.json").read_text(encoding="utf-8"))
    clip=cat["clips"]["pug"]
    assert clip["file"]==PATH and art.sha(BASE)==IDLE_HASH
    assert clip["cell"]==S and tuple(clip["pivot"])==PIVOT and tuple(clip["ms"])==MS
    assert tuple(cat["directions"])==DIRS
    im=Image.open(BASE).convert("RGBA")
    assert im.size==(2*S,4*S)
    return im

def mask(points):
    im=Image.new("L",(S,S))
    if points:
        ImageDraw.Draw(im).polygon([tuple(q) for q in points],fill=255)
    return np.asarray(im)>0

def constrained(layer,dog,f,slot):
    arr=np.array(layer)
    body=np.asarray(dog.getchannel("A"))>=48
    d=distance_transform_edt(~body)
    visible=np.clip((1.85 if slot=="paws" else 1.55)-d,0,1)
    arr[:,:,3]=np.rint(arr[:,:,3]*visible)
    arr[mask(f["protect"])|mask(f.get("tail"))]=0
    arr[arr[:,:,3]<20]=0
    return Image.fromarray(arr)

def paws(item,dog,face,f):
    finished=Image.new("RGBA",(S,S))
    side=face in ("left","right")
    mat=art.source_item(item) if side else None
    if face=="left":mat=ImageOps.mirror(mat)
    for i,(x,y,w,h) in enumerate(f["feet"]):
        if side:
            fitted=art.warp(mat,[(x+1,y+1),(x+w-1,y),(x+w,y+h),(x,y+h)])
        else:
            fitted=pri.cardinal_boot(item,(x,y,w,h),face=="down").resize((S,S),Image.Resampling.LANCZOS)
        if face!="up" and i<2:fitted=ImageEnhance.Brightness(fitted).enhance(.67)
        finished.alpha_composite(constrained(fitted,dog,f,"paws"))
    return finished

def collar(item,face,fit):
    p=pri.Brush(S)
    edge,band,glint,metal=pri.COLS[item]
    line=[tuple(q) for q in fit["neck"]]
    # Short-necked Pug: a shallow ring under the jaw, never across black muzzle
    # or cheek folds. The charm belongs only in front of the dog.
    p.line(line,edge,4.6)
    p.line([(x,y-.1) for x,y in line],band,3.6)
    p.line([(x,y-.85) for x,y in line],glint,.9)
    if item=="tin-collar":
        for x,y in line[1:-1]:p.ellipse((x-.8,y-.72,x+.8,y+.72),glint)
    elif item=="reed-collar":
        for x,y in line[1:-1]:p.line([(x-1.65,y+1.28),(x+1.55,y-1.02)],glint,.8)
    if face=="down":
        x,y=line[2]
        p.line([(x,y+1),(x,y+4)],edge,1.6)
        if item=="red-collar":
            p.ellipse((x-3.8,y+3,x+3.8,y+10),edge)
            p.ellipse((x-2.5,y+4,x+2.5,y+8.7),metal)
            for u,v in ((-1,5.5),(1,5.5),(0,7)):
                p.ellipse((x+u-.43,y+v-.43,x+u+.43,y+v+.43),band)
        elif item=="reed-collar":
            p.poly([(x-2.5,y+3.5),(x+2,y+3),(x+3.8,y+5),(x+2.5,y+8),(x,y+10),(x-3,y+7)],edge)
            p.poly([(x-1.7,y+4.5),(x+2,y+4),(x+2.5,y+6),(x+.1,y+8.4),(x-1.9,y+7)],metal)
            p.line([(x-1.3,y+7),(x+1.6,y+5)],band,.64)
        else:
            p.poly([(x-3.7,y+4),(x+2.8,y+4),(x+4.3,y+7),(x+1.8,y+9.7),(x-1.8,y+9.7),(x-4.2,y+7)],edge)
            p.poly([(x-2.5,y+5),(x+2.2,y+5),(x+3.0,y+7),(x+1.1,y+8.8),(x-1.0,y+8.8),(x-2.8,y+7)],glint)
            p.line([(x-1.15,y+7),(x+1.15,y+7)],band,.68)
    return p.finish()

def band(item,face):
    p=pri.Brush(S)
    dark,cloth,edge,ornament=pri.BANDS[item]
    if face=="down":
        p.poly([(45,93),(52,93),(63,99),(75,94),(82,91),(80,99),(75,105),(64,111),(56,108),(49,103)],dark)
        p.poly([(47,94),(53,95),(63,101),(75,96),(80,94),(77,101),(70,106),(64,109),(56,105),(51,101)],cloth)
        p.line([(51,98),(57,102),(64,107),(72,102),(77,97)],edge,1)
        if item=="cloth-band":
            p.line([(60,103),(63,102),(65,105),(68,102)],ornament,1.15)
        elif item=="blue-band":
            p.line([(54,100),(63,104),(73,99)],ornament,1.2)
        else:
            p.poly([(62,101),(67,100),(69,104),(65,108),(61,106)],ornament)
    else:
        p.poly([(43,67),(53,70),(63,72),(74,70),(83,66),(83,71),(73,75),(78,81),(75,84),(66,77),(56,82),(52,79),(57,75),(48,73)],dark)
        p.line([(45,69),(54,72),(64,75),(76,72),(82,69)],cloth,2.6)
        p.line([(64,75),(74,80)],edge,1.55)
        p.line([(60,76),(55,80)],cloth,1.45)
        p.line([(62,74),(65,76),(68,74)],ornament,1.15)
    return p.finish()

def vest(face):
    p=pri.Brush(S);edge,b,q,trim="#3b492f","#728057","#96a476","#d7b682"
    if face=="down":
        # The curved shoulder pieces leave the low right/front legs unobstructed.
        p.poly([(43,94),(49,91),(56,93),(64,99),(74,94),(82,91),(85,99),(82,106),(78,108),(72,106),(54,107),(49,109),(45,107),(42,101)],edge)
        p.poly([(45,96),(49,93),(55,95),(64,101),(74,97),(81,93),(83,99),(81,104),(77,106),(71,103),(54,105),(48,107),(45,104)],b)
        p.line([(44,96),(50,94),(56,95),(64,101),(73,98),(81,94)],trim,1.45)
        for u in [[(46,99),(54,105)],[(50,96),(58,105)],[(71,101),(76,105)],[(75,98),(81,102)]]:
            p.line(u,q,.78)
        p.poly([(61,102),(67,102),(67,106),(61,106)],trim)
        p.line([(62,104),(66,104)],edge,.65)
    else:
        p.poly([(44,78),(49,72),(63,74),(76,71),(83,76),(86,88),(86,96),(80,103),(71,106),(57,106),(47,103),(42,96),(41,88)],edge)
        p.poly([(45,79),(50,74),(63,77),(76,74),(81,77),(84,88),(84,95),(79,101),(70,104),(57,104),(48,101),(43,95),(43,89)],b)
        for u in [[(46,79),(59,92),(78,77)],[(44,88),(61,102),(83,87)],[(53,77),(44,86)],[(62,77),(45,94)],[(76,75),(51,104)],[(81,80),(60,106)]]:
            p.line(u,q,.81)
        p.line([(45,78),(51,75),(63,78),(76,75),(81,78)],trim,1.25)
        p.line([(45,96),(52,101),(62,103),(73,103),(81,99)],trim,1)
    return p.finish()

def paint(item,dog,face,fit):
    slot=art.IDSLOT[item]
    if slot=="paws":return paws(item,dog,face,fit)
    if face in ("left","right"):
        m=art.source_item(item)
        if face=="left":m=ImageOps.mirror(m)
        layer=art.warp(m,fit[slot])
    elif slot=="collar":layer=collar(item,face,fit)
    elif slot=="band":layer=band(item,face)
    else:layer=vest(face)
    return constrained(layer,dog,fit,slot)

def export():
    im=canonical()
    OUT.mkdir(parents=True,exist_ok=True)
    meta={"identity":"pug","ownerId":"pug","ownerRosterIndex":14,"age":"adult",
          "actions":["idle"],"directions":list(DIRS),"frames":2,"cell":[S,S],
          "pivot":list(PIVOT),"attachmentOrigin":[0,0],"sourceSHA256":IDLE_HASH,
          "paintOrder":list(ORDER),"items":{},
          "notes":"Only Bánh Bao via campaign owner pug / Classic 14. Never borrow an independent breed, other pose, Run, or battle attack art."}
    for item in art.ITEMS:
        out=Image.new("RGBA",im.size)
        for row,face in enumerate(DIRS):
            for f in range(2):
                x,y=f*S,row*S;dog=im.crop((x,y,x+S,y+S))
                overlay=paint(item,dog,face,FITS[face][f])
                assert overlay.getbbox(),(item,face,f)
                out.paste(overlay,(x,y))
        path=OUT/(item+".png")
        out.save(path,optimize=True)
        meta["items"][item]={"file":path.name,"slot":art.IDSLOT[item],"sha256":art.sha(path)}
    (OUT/"manifest.json").write_text(json.dumps(meta,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if __name__=="__main__":
    export()
