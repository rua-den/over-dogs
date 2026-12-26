#!/usr/bin/env python3
"""Rebuild Milo's registered wardrobe: separate material overlays, never new dog pixels."""
import importlib.util,json,sys
from pathlib import Path

import numpy as np
from PIL import Image,ImageDraw,ImageEnhance,ImageOps
from scipy.ndimage import distance_transform_edt

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location("fitted",HERE.parent/"export.py")
art=importlib.util.module_from_spec(spec)
spec.loader.exec_module(art)
BASE=art.PLAY/"art/roster-v003/atlas/milo/idle.png"
OUT=art.PLAY/"art/gear-milo-idle-v1"
IDLE_HASH="3cde1b5cee9eacb7e53a74ae522d117c52a6f1777fd43e4c23d478d69106934d"
S=256
DIRS=("down","left","right","up")
PAINT=("vest","paws","band","collar")
FITS=json.loads((HERE/"landmarks.json").read_text())
COLS={
    "red-collar":("#542720","#a64135","#dc7154","#e4b052"),
    "reed-collar":("#454229","#858242","#beb266","#d6bf70"),
    "tin-collar":("#34383b","#626d72","#c9d3d0","#d7a55a"),
}
BANDS={
    "cloth-band":("#69563d","#d4ba87","#f0d9aa","#657953"),
    "blue-band":("#2c4153","#4d738f","#83adbd","#e6ca8d"),
    "guard-band":("#523722","#926843","#be925a","#dcab60"),
}
BOOTS={
    "soft-paws":("#343829","#75794e","#a4a77d","#d8cfa9"),
    "leather-paws":("#3e2b21","#794d36","#a6724c","#d9ae6e"),
    "runner-paws":("#233e50","#476c81","#789fb4","#e1cba1"),
}
NEAR={
    "down":[False,True,True],
    "left":[False,False,True,True],
    "right":[False,False,True,True],
    "up":[True,True],
}

class Brush:
    """Paint facing-specific visible surfaces in proxy 128 coords, at native pixel scale."""
    def __init__(self,size=S):
        self.scale=size*2/128
        self.im=Image.new("RGBA",(size*2,size*2))
        self.d=ImageDraw.Draw(self.im)
        self.size=size
    def points(self,pts):
        return [(round(x*self.scale),round(y*self.scale)) for x,y in pts]
    def poly(self,pts,color):
        self.d.polygon(self.points(pts),fill=color)
    def line(self,pts,color,width):
        self.d.line(self.points(pts),fill=color,width=max(1,round(width*self.scale)),joint="curve")
    def ellipse(self,b,color):
        self.d.ellipse([round(x*self.scale) for x in b],fill=color)
    def finish(self):
        return self.im.resize((self.size,self.size),Image.Resampling.LANCZOS)

def mask(poly):
    out=Image.new("L",(S,S))
    if poly:
        ImageDraw.Draw(out).polygon([(round(x*2),round(y*2)) for x,y in poly],fill=255)
    return np.asarray(out)>0

def constrained(img,dog,fit,slot):
    p=np.array(img)
    body=np.asarray(dog.getchannel("A"))>=48
    d=distance_transform_edt(~body)
    allowed=np.clip((2.9 if slot=="paws" else 2.1)-d,0,1)
    blocked=mask(fit["protect"])
    if slot in ("vest","band"):
        blocked=blocked|mask(fit.get("tail"))
    p[:,:,3]=np.rint(p[:,:,3]*allowed)
    p[blocked]=0
    p[p[:,:,3]<24]=0
    return Image.fromarray(p)

def side_fit(src,quad):
    return art.warp(src,quad).resize((S,S),Image.Resampling.NEAREST)

def cardinal_boot(item,foot,front):
    x,y,w,h=foot
    p=Brush()
    stroke,body,highlight,metal=BOOTS[item]
    def xy(coords):return [(x+u*w,y+v*h) for u,v in coords]
    p.poly(xy([(.22,.05),(.72,.03),(.86,.30),(.92,.59),(.99,.76),(.96,.93),(.68,1),(.18,.98),(.03,.83),(.08,.48)]),stroke)
    p.poly(xy([(.25,.14),(.70,.14),(.76,.36),(.84,.61),(.89,.76),(.82,.84),(.18,.85),(.13,.75),(.19,.49)]),body)
    p.line(xy([(.20,.23),(.44,.27),(.75,.20)]),highlight,.80)
    p.line(xy([(.10,.84),(.33,.91),(.68,.91),(.89,.84)]),highlight,.80)
    if front:
        if item=="runner-paws":
            p.line(xy([(.25,.39),(.68,.39)]),metal,1.3)
            p.line(xy([(.28,.55),(.67,.54)]),metal,1.1)
        elif item=="leather-paws":
            p.line(xy([(.21,.47),(.69,.42)]),metal,1.35)
            p.poly(xy([(.58,.31),(.78,.31),(.79,.53),(.58,.54)]),stroke)
            p.line(xy([(.64,.38),(.72,.38),(.73,.49)]),metal,.65)
        else:
            p.line(xy([(.21,.55),(.36,.43),(.50,.51),(.65,.39),(.76,.50)]),metal,.86)
        p.line(xy([(.19,.70),(.36,.63),(.64,.63),(.80,.68)]),highlight,.90)
    else:
        p.poly(xy([(.28,.37),(.65,.38),(.78,.73),(.20,.72)]),highlight)
        p.line(xy([(.43,.42),(.45,.70)]),stroke,.90)
    return p.finish()

def boot(item,dog,facing,fit):
    out=Image.new("RGBA",(S,S))
    mat=art.source_item(item) if facing in ("left","right") else None
    if facing=="left":mat=ImageOps.mirror(mat)
    for (x,y,w,h),near in zip(fit["feet"],NEAR[facing],strict=True):
        if mat is not None:
            one=side_fit(mat,[(x+1,y+1),(x+w-1,y),(x+w,y+h),(x,y+h)])
        else:one=cardinal_boot(item,(x,y,w,h),facing=="down")
        if not near:one=ImageEnhance.Brightness(one).enhance(.66)
        out.alpha_composite(constrained(one,dog,fit,"paws"))
    return out

def cardinal(item,slot,facing,fit):
    front=facing=="down"
    p=Brush()
    dx,dy=fit["offset"]
    def coords(xy):return [(x+dx,y+dy) for x,y in xy]
    def poly(xy,c):p.poly(coords(xy),c)
    def line(xy,c,w):p.line(coords(xy),c,w)
    def dot(x,y,r,c):p.ellipse((x-r+dx,y-r+dy,x+r+dx,y+r+dy),c)
    if slot=="collar":
        stroke,body,shine,metal=COLS[item]
        neck=[tuple(xy) for xy in fit["neck"]]
        # Collar is a ring seen edge-on in the rear. The pendant is front-only.
        p.line(neck,stroke,4.8)
        p.line([(x,y-.15) for x,y in neck],body,3.8)
        p.line([(x,y-.98) for x,y in neck],shine,.87)
        if item=="reed-collar":
            for x,y in neck[1:-1]:
                p.line([(x-1.6,y+1.5),(x+1.5,y-.95)],shine,.74)
        if item=="tin-collar":
            for x,y in neck[1:-1]:
                p.ellipse((x-.7,y-.68,x+.7,y+.68),shine)
        if front:
            x,y=neck[2]
            p.line([(x,y+1),(x+1,y+4)],stroke,1.55)
            if item=="reed-collar":
                p.poly([(x-2,y+4),(x+4,y+2),(x+4,y+7),(x+1,y+11),(x-3,y+8)],stroke)
                p.poly([(x-1,y+4),(x+3,y+4),(x+2,y+8),(x-1,y+9),(x-2,y+7)],metal)
                p.line([(x-1,y+8),(x+2,y+5)],body,.65)
            elif item=="tin-collar":
                p.poly([(x-3,y+3),(x+2,y+3),(x+5,y+6),(x+3,y+10),(x-1,y+10),(x-4,y+7)],stroke)
                p.poly([(x-2,y+4),(x+2,y+4),(x+4,y+6),(x+2,y+9),(x-1,y+9),(x-3,y+7)],shine)
                p.line([(x-1,y+6),(x+2,y+6)],body,.70)
            else:
                p.ellipse((x-4,y+3,x+5,y+12),stroke)
                p.ellipse((x-2.85,y+4,x+4,y+11),metal)
                for ox,oy in ((0,6),(2,6),(0,8.2),(1.5,9)):
                    p.ellipse((x+ox-.55,y+oy-.55,x+ox+.55,y+oy+.55),body)
    elif slot=="band":
        stroke,body,kind,dec=BANDS[item]
        if front:
            poly([(43,85),(49,87),(60,92),(72,87),(79,84),(76,93),(69,102),(62,108),(54,101),(47,95)],stroke)
            poly([(45,87),(53,90),(61,94),(75,87),(72,94),(66,103),(62,106),(54,99),(48,94)],body)
            line([(49,92),(55,98),(62,104),(70,95)],kind,.92)
            if item=="cloth-band":
                line([(58,99),(62,97),(65,101),(67,97)],dec,1.3)
            elif item=="blue-band":
                line([(51,94),(62,101),(70,94)],dec,1.1)
            else:
                poly([(62,96),(67,94),(68,99),(64,103),(60,100)],dec)
        else:
            poly([(40,63),(51,66),(62,69),(73,66),(83,62),(82,67),(69,71),(80,77),(76,83),(64,75),(55,83),(51,79),(58,72),(42,68)],stroke)
            line([(43,66),(62,71),(80,65)],body,3.0)
            line([(64,72),(76,79)],kind,1.95)
            line([(61,74),(55,79)],body,2.0)
            line([(62,70),(66,73)],dec,1.45)
    else:
        stroke,body,quilt,braid="#3d4731","#718058","#94a276","#d5b280"
        if front:
            poly([(38,86),(47,85),(52,88),(61,95),(72,90),(79,84),(85,83),(89,89),(85,99),(80,107),(75,109),(69,105),(51,105),(48,109),(43,107),(40,101),(37,91)],stroke)
            poly([(40,88),(48,88),(53,92),(61,98),(71,94),(82,86),(86,88),(84,97),(79,104),(75,107),(69,102),(51,102),(46,106),(43,103),(40,98)],body)
            line([(43,90),(51,91),(61,98),(73,93),(84,87)],braid,1.6)
            for xy in [[(44,94),(52,102)],[(51,94),(59,103)],[(73,95),(79,101)],[(76,91),(84,96)]]:
                line(xy,quilt,.82)
            line([(61,99),(61,105)],stroke,1.45)
            poly([(59,100),(64,100),(64,104),(59,104)],braid)
            line([(60,102),(63,102)],stroke,.80)
        else:
            poly([(40,72),(47,69),(62,72),(77,68),(85,73),(89,85),(87,94),(79,101),(69,103),(53,103),(43,97),(39,87)],stroke)
            poly([(42,73),(47,71),(62,75),(77,71),(83,74),(87,85),(85,92),(79,98),(69,101),(54,101),(45,96),(42,87)],body)
            for xy in [[(45,76),(60,89),(75,77)],[(43,87),(60,100),(83,84)],[(49,73),(43,80)],[(58,75),(43,89)],[(68,75),(46,96)],[(79,72),(55,101)],[(85,78),(65,101)]]:
                line(xy,quilt,.78)
            line([(43,76),(49,73),(62,76),(77,72),(84,76)],braid,1.50)
            line([(43,94),(52,99),(61,101),(74,101),(84,94)],braid,1.0)
    return p.finish()

def paint(item,dog,facing,fit):
    slot=art.IDSLOT[item]
    if slot=="paws":return boot(item,dog,facing,fit)
    if facing in ("left","right"):
        src=art.source_item(item)
        if facing=="left":src=ImageOps.mirror(src)
        layer=side_fit(src,fit[slot])
    else:
        layer=cardinal(item,slot,facing,fit)
    return constrained(layer,dog,fit,slot)

def export():
    assert art.sha(BASE)==IDLE_HASH,"unexpected identity art SHA"
    im=Image.open(BASE).convert("RGBA")
    assert im.size==(512,1024)
    OUT.mkdir(parents=True,exist_ok=True)
    meta={
        "identity":"milo","age":"adult","actions":["idle"],"directions":list(DIRS),
        "frames":2,"cell":[S,S],"pivot":[128,238],"attachmentOrigin":[0,0],
        "sourceSHA256":IDLE_HASH,"paintOrder":list(PAINT), "items":{},
        "notes":"Milo v002 bound only, two native 420 ms poses. Not generic blue-merle Cardigan or Run.",
    }
    for item in art.ITEMS:
        sheet=Image.new("RGBA",im.size)
        for row,face in enumerate(DIRS):
            for frame in range(2):
                x,y=frame*S,row*S
                cell=im.crop((x,y,x+S,y+S))
                render=paint(item,cell,face,FITS[face][frame])
                assert render.getbbox(),(item,face,frame)
                sheet.paste(render,(x,y))
        file=OUT/(item+".png")
        sheet.save(file,optimize=True)
        meta["items"][item]={"file":file.name,"slot":art.IDSLOT[item],"sha256":art.sha(file)}
    (OUT/"manifest.json").write_text(json.dumps(meta,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")

if __name__=="__main__":
    export()
