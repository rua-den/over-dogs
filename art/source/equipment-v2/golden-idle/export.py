#!/usr/bin/env python3
"""Fit only existing items to Golden v1's exact canonical Idle; no body repaint."""
import importlib.util, json, sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
# Shared physical item material and rendering primitives; no Milo geometry.
spec=importlib.util.spec_from_file_location("primitives",HERE.parent/"milo-idle/export.py")
pri=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pri)
art=pri.art
PATH="art/roster-v003/atlas/lab/golden-retriever.png"
BASE=art.PLAY/PATH
OUT=art.PLAY/"art/gear-golden-idle-v1"
IDLE_HASH="06dfacc48a8ee2beeb60be02534dc406aa7d4571750d6288e13cde563b131f10"
CAT=json.loads((art.PLAY/"battle/idle-catalog.json").read_text(encoding="utf-8"))
FIT=json.loads((HERE/"landmarks.json").read_text(encoding="utf-8"))
DIRS=("down","left","right","up")
S=256
PIVOT=(128,238)
MS=(1380,120)
LAYERS=("vest","paws","band","collar")

def canonical():
    clip=CAT["clips"]["golden-retriever"]
    assert clip["file"]==PATH and art.sha(BASE)==IDLE_HASH
    assert clip["cell"]==S and tuple(clip["pivot"])==PIVOT and tuple(clip["ms"])==MS
    im=Image.open(BASE).convert("RGBA")
    assert im.size==(2*S,4*S)
    return im

def feet(item,dog,face,f):
    x=Image.new("RGBA",(S,S))
    mat=art.source_item(item) if face in ("left","right") else None
    if face=="left":mat=ImageOps.mirror(mat)
    # The large Golden's long near limbs must show the boot, never duplicate a
    # boot on limbs hidden by hair/tail. Rear has exactly two visible feet.
    for idx,coords in enumerate(f["feet"]):
        if mat is None:
            y=pri.cardinal_boot(item,coords,face=="down")
        else:
            u,v,w,h=coords
            y=pri.side_fit(mat,[(u+1,v+1),(u+w-1,v),(u+w,v+h),(u,v+h)])
        if face!="up" and idx<2:y=ImageEnhance.Brightness(y).enhance(.67)
        x.alpha_composite(pri.constrained(y,dog,f,"paws"))
    return x

def round_collar(item,face,f):
    p=pri.Brush()
    contour,color,gleam,metal=pri.COLS[item]
    coords=[tuple(v) for v in f["neck"]]
    p.line(coords,contour,4.7)
    p.line([(x,y-.12) for x,y in coords],color,3.65)
    p.line([(x,y-.77) for x,y in coords],gleam,.90)
    if item=="reed-collar":
        for x,y in coords[1:-1]:
            p.line([(x-2,y+1.0),(x+1.7,y-.9)],gleam,.77)
    elif item=="tin-collar":
        for x,y in coords[1:-1]:
            p.ellipse((x-.7,y-.7,x+.7,y+.7),gleam)
    if face=="down":
        x,y=coords[2]
        p.line([(x,y+1),(x,y+4)],contour,1.65)
        if item=="red-collar":
            p.ellipse((x-4,y+3,x+4,y+11),contour)
            p.ellipse((x-2.8,y+4,x+2.8,y+10),metal)
            for dx,dy in ((-1.1,6),(1.1,6),(0,7.3),(0,8.4)):
                p.ellipse((x+dx-.44,y+dy-.44,x+dx+.44,y+dy+.44),color)
        elif item=="reed-collar":
            p.poly([(x-3,y+4),(x+2,y+2.5),(x+4,y+4),(x+4,y+8),(x,y+11),(x-3,y+8)],contour)
            p.poly([(x-2,y+5),(x+2,y+3.7),(x+3,y+6),(x+2,y+8),(x-1,y+9)],metal)
            p.line([(x-1.0,y+8),(x+2,y+5)],gleam,.7)
        else:
            p.poly([(x-3.5,y+4),(x+3.5,y+4),(x+4.5,y+7),(x+2.5,y+10),(x-2.5,y+10),(x-4.5,y+7)],contour)
            p.poly([(x-2.5,y+5),(x+2.5,y+5),(x+3.1,y+7),(x+1.7,y+9),(x-1.6,y+9),(x-3.0,y+7)],gleam)
            p.line([(x-1.25,y+7),(x+1.25,y+7)],color,.68)
    return p.finish()

def round_band(item,face):
    p=pri.Brush()
    dark,body,light,accent=pri.BANDS[item]
    if face=="down":
        p.poly([(46,72),(52,72),(64,77),(76,72),(81,69),(79,80),(73,88),(65,95),(58,91),(51,83)],dark)
        p.poly([(48,74),(54,75),(64,79),(74,74),(79,72),(76,81),(69,89),(65,93),(59,88),(53,82)],body)
        p.line([(51,77),(58,80),(65,85),(74,78)],light,1.0)
        p.line([(57,85),(65,91),(73,83)],light,.75)
        if item=="cloth-band":
            p.line([(60,86),(63,84),(66,88),(69,84)],accent,1.25)
        elif item=="blue-band":
            p.line([(53,80),(64,86),(75,79)],accent,.95)
        else:
            p.poly([(63,83),(68,82),(70,85),(65,90),(61,87)],accent)
    else:
        p.poly([(43,56),(53,59),(64,61),(75,59),(84,55),(85,60),(73,65),(80,71),(76,76),(66,69),(57,76),(51,72),(59,66),(47,62)],dark)
        p.line([(45,59),(56,62),(64,65),(75,62),(82,58)],body,2.45)
        p.line([(65,66),(76,72)],light,1.75)
        p.line([(62,67),(54,73)],body,1.6)
        p.line([(62,65),(66,68),(69,66)],accent,1.04)
    return p.finish()

def round_vest(face):
    p=pri.Brush()
    o,m,q,edge="#3d4731","#718058","#94a276","#d5b280"
    if face=="down":
        # Maned retriever: split chest panels with an open throat, not juvenile bib.
        p.poly([(43,73),(50,71),(54,74),(64,85),(75,73),(83,71),(87,83),(87,94),(81,103),(77,104),(72,100),(55,100),(51,104),(46,102),(41,94),(40,84)],o)
        p.poly([(44,75),(50,73),(55,77),(64,88),(73,80),(79,74),(83,74),(85,84),(85,92),(80,100),(77,101),(72,98),(55,98),(50,102),(45,98),(43,93),(42,84)],m)
        p.line([(44,76),(50,74),(54,78),(64,87),(75,78),(82,74)],edge,1.4)
        for ray in [[(44,82),(55,91)],[(44,90),(54,99)],[(51,78),(61,90)],[(81,80),(72,88)],[(84,88),(74,96)],[(78,79),(67,90)]]:
            p.line(ray,q,.86)
        p.line([(64,89),(64,99)],o,1.6)
        p.poly([(60,91),(68,91),(68,96),(60,96)],edge)
        p.line([(62,93),(66,93)],o,.85)
    else:
        p.poly([(43,69),(49,63),(64,66),(78,62),(84,66),(87,77),(87,90),(82,100),(71,104),(57,104),(46,100),(42,91),(41,80)],o)
        p.poly([(45,70),(49,65),(64,69),(77,65),(82,67),(85,78),(85,89),(80,98),(71,101),(57,101),(48,98),(44,90),(43,80)],m)
        for ray in [[(45,71),(60,84),(76,68)],[(43,81),(60,97),(83,76)],[(55,69),(44,78)],[(65,69),(44,87)],[(78,66),(48,98)],[(83,73),(59,102)],[(84,83),(70,101)]]:
            p.line(ray,q,.85)
        p.line([(44,72),(50,66),(64,69),(77,66),(83,70)],edge,1.45)
        p.line([(47,95),(54,100),(68,102),(78,100),(83,95)],edge,1.05)
    return p.finish()

def paint(item,dog,facing,f):
    slot=art.IDSLOT[item]
    if slot=="paws":return feet(item,dog,facing,f)
    if facing in ("left","right"):
        src=art.source_item(item)
        if facing=="left":src=ImageOps.mirror(src)
        layer=pri.side_fit(src,f[slot])
    elif slot=="collar":layer=round_collar(item,facing,f)
    elif slot=="band":layer=round_band(item,facing)
    else:layer=round_vest(facing)
    return pri.constrained(layer,dog,f,slot)

def export():
    original=canonical()
    OUT.mkdir(parents=True,exist_ok=True)
    meta={
        "identity":"golden-retriever","ownerId":"golden","ownerRosterIndex":10,
        "age":"adult","actions":["idle"],"directions":list(DIRS),"frames":2,
        "cell":[S,S],"pivot":list(PIVOT),"attachmentOrigin":[0,0],
        "sourceSHA256":IDLE_HASH,"paintOrder":list(LAYERS), "items":{},
        "notes":"Only Bắp via campaign roster owner golden; do not attach to generic Golden visuals, juvenile Vàng, or Run."
    }
    for item in art.ITEMS:
        image=Image.new("RGBA",original.size)
        for r,face in enumerate(DIRS):
            for f in range(2):
                x,y=f*S,r*S
                dog=original.crop((x,y,x+S,y+S))
                add=paint(item,dog,face,FIT[face][f])
                assert add.getbbox(),(item,face,f)
                image.paste(add,(x,y))
        target=OUT/(item+".png");image.save(target,optimize=True)
        meta["items"][item]={"file":target.name,"slot":art.IDSLOT[item],"sha256":art.sha(target)}
    (OUT/"manifest.json").write_text(json.dumps(meta,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")

if __name__=="__main__":
    export()
