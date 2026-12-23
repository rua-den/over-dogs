#!/usr/bin/env python3
"""Re-fit the ten authored shop items to the exact, live Bắp/Golden Run artwork."""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image,ImageDraw,ImageEnhance,ImageOps
from scipy.ndimage import distance_transform_edt

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location("materials",HERE.parent/"milo-idle/export.py")
pri=importlib.util.module_from_spec(spec)
spec.loader.exec_module(pri)
art=pri.art
S=128
DIRS=("down","left","right","up")
PIVOT=None
REVIEW_PIVOT=(64,119)
DIR="prototypes/p0a5-04/art/run/golden-retriever.webp"
BASE=art.ROOT/DIR
IDLE=art.PLAY/"art/roster-v003/atlas/lab/golden-retriever.png"
OUT=art.PLAY/"art/gear-golden-run-v1"
RUN_HASH="817b32fae2bf30ff210c697fc8a6bb49f73cc0727b9cf89aa21b6f3fb259c3d2"
REF_COMMIT="54fd39cb42e454d52a9af2a8877a3bea4fb221e5"
REF_BLOB="dff1fa3edbb5deeb353c89dfcc44d45ea2a9983f"
FRONT=1.0
ORDER=("vest","paws","band","collar")
MS=(84,77,84,77)
FITS=json.loads((HERE/"landmarks.json").read_text(encoding="utf-8"))

def canonical():
    canonical=json.loads((art.PLAY/"art/roster-v003/canonical-manifest.json").read_text(encoding="utf-8"))
    golden=next(d for d in canonical["roster"] if d["id"]=="golden-retriever")
    classic=next(c for c in golden["clips"] if c["id"]=="yard-run")
    assert classic["asset"]["sha256"]==art.sha(BASE)==RUN_HASH
    assert classic["asset"]["source"]["commit"]==REF_COMMIT and classic["asset"]["source"]["gitBlob"]==REF_BLOB
    assert classic["cellPx"]==S and classic["framesPerDirection"]==4 and tuple(classic["directions"])==DIRS
    for i,f in enumerate(classic["frames"]):
        # All sixteen original stock rectangles, timing/pivot for standalone catalog playback.
        assert f["rect"]==[i%4*S,i//4*S,S,S] and f["pivot"] is PIVOT and f["ms"]==MS[i%4]
    im=Image.open(BASE).convert("RGBA")
    assert im.size==(4*S,4*S)
    return im

def mask(coords):
    m=Image.new("L",(S,S))
    if coords:ImageDraw.Draw(m).polygon([(round(x),round(y)) for x,y in coords],fill=255)
    return np.asarray(m)>0

def locked(dog,layer,head,tail,slot):
    a=np.array(layer)
    body=np.asarray(dog.getchannel("A"))>=48
    dist=distance_transform_edt(~body)
    a[:,:,3]=np.rint(a[:,:,3]*np.clip((1.86 if slot=="paws" else 1.60)-dist,0,1))
    a[head|tail]=0
    a[a[:,:,3]<24]=0
    return Image.fromarray(a)

def side_foot(material,rect,angle):
    x,y,w,h=rect
    # The toe box is inclined in the local paw bounding box; unlike a translated
    # identical stamp this changes the material projection, not the paw silhouette.
    amount=min(3.5,abs(angle)/10.0)
    slope=angle>=0
    corners=[(x+1,y+(0 if slope else amount)),(x+w-1,y+(amount if slope else 0)),
             (x+w,y+h-(0 if slope else amount/2)),(x,y+h-(amount/2 if slope else 0))]
    return art.warp(material,corners)

def pad(item,rect,angle):
    # In the original suspension phases the soles face the camera. These show a
    # shaped outsole, not a third duplicate boot or a front lace on the sole.
    x,y,w,h=rect
    m=pri.Brush(S)
    stroke,body,light,trim=pri.BOOTS[item]
    def warp(points):
        return [(x+u*w+((v-.5)*angle/10),y+v*h) for u,v in points]
    m.poly(warp([(.28,.02),(.62,.02),(.82,.14),(.91,.38),(.96,.62),(.87,.82),(.68,.95),(.32,.98),(.12,.85),(.04,.63),(.11,.32)]),stroke)
    m.poly(warp([(.32,.12),(.63,.11),(.77,.24),(.87,.48),(.86,.64),(.76,.82),(.64,.88),(.36,.88),(.18,.77),(.12,.60),(.19,.39)]),body)
    m.line(warp([(.24,.21),(.43,.15),(.65,.16),(.76,.25)]),light,.9)
    if item=="runner-paws":
        for y0 in (.39,.59,.78):
            m.line(warp([(.25,y0+.00),(.48,y0-.10),(.71,y0+.03)]),trim,1.15)
    elif item=="leather-paws":
        m.poly(warp([(.33,.39),(.58,.31),(.72,.41),(.75,.64),(.63,.78),(.36,.76),(.23,.60)]),light)
        m.line(warp([(.32,.6),(.49,.50),(.67,.6)]),stroke,1.1)
    else:
        for u,v in ((.33,.42),(.48,.36),(.64,.43),(.38,.66),(.57,.63)):
            px,py=warp([(u,v)])[0];m.ellipse((px-w*.08,py-h*.057,px+w*.08,py+h*.057),trim)
    return m.finish()

def paws(item,dog,face,fit,head,tail):
    out=Image.new("RGBA",(S,S))
    mat=art.source_item(item) if face in ("left","right") else None
    if face=="left":mat=ImageOps.mirror(mat)
    for p in fit["paws"]:
        mode=p["style"];rect=p["rect"];angle=p["tilt"]
        if mode=="side":
            img=side_foot(mat,rect,angle)
        elif mode=="pad":
            img=pad(item,rect,angle)
        else:
            img=pri.cardinal_boot(item,rect,mode=="front").resize((S,S),Image.Resampling.LANCZOS)
        if p["name"].endswith("-far"):
            img=ImageEnhance.Brightness(img).enhance(.67)
        out.alpha_composite(locked(dog,img,head,tail,"paws"))
    return out

def fabric(item,slot,torso,front):
    x,y,w,h=torso
    p=pri.Brush(S)
    def v(pairs):return [(x+(a-.5)*w,y+b*h) for a,b in pairs]
    def poly(points,c):p.poly(v(points),c)
    def line(points,c,j):p.line(v(points),c,j)
    if slot=="band":
        dark,m,o,j=pri.BANDS[item]
        if front:
            poly([(.08,0),(.24,.08),(.51,.23),(.77,.08),(.95,-.07),(.83,.26),(.63,.67),(.51,.80),(.34,.65),(.17,.33)],dark)
            poly([(.13,.04),(.26,.12),(.51,.28),(.75,.13),(.88,.03),(.79,.29),(.63,.58),(.51,.73),(.36,.58),(.22,.31)],m)
            line([(.21,.27),(.36,.53),(.51,.68),(.67,.50),(.8,.25)],o,.85)
            if item=="cloth-band":line([(.43,.49),(.49,.42),(.55,.53),(.61,.45)],j,1.2)
            elif item=="blue-band":line([(.28,.27),(.51,.47),(.72,.27)],j,1.05)
            else:poly([(.50,.40),(.61,.37),(.64,.49),(.55,.60),(.45,.50)],j)
        else:
            poly([(.04,-.04),(.25,.03),(.49,.08),(.76,.02),(.96,-.09),(.92,.11),(.68,.17),(.84,.33),(.78,.39),(.58,.25),(.37,.38),(.25,.34),(.36,.17),(.17,.14)],dark)
            line([(.12,.03),(.31,.10),(.53,.15),(.80,.08),(.89,.02)],m,2.3)
            line([(.57,.17),(.78,.33)],o,1.5)
            line([(.49,.18),(.34,.33)],m,1.43)
            line([(.50,.13),(.56,.18),(.61,.15)],j,1.05)
    else:
        a,b,c,d="#39442e","#73815c","#929e71","#cfb67f"
        if front:
            poly([(-.02,.05),(.12,.03),(.26,.12),(.51,.38),(.77,.11),(.96,.00),(1.01,.24),(.92,.56),(.81,.77),(.70,.82),(.62,.75),(.43,.75),(.31,.85),(.18,.80),(.06,.62),(-.02,.33)],a)
            poly([(.02,.10),(.13,.09),(.27,.17),(.51,.43),(.76,.17),(.94,.06),(.96,.25),(.88,.56),(.78,.72),(.70,.78),(.62,.70),(.43,.71),(.31,.79),(.21,.75),(.10,.60),(.02,.35)],b)
            line([(.01,.09),(.16,.10),(.28,.19),(.51,.40),(.78,.17),(.95,.08)],d,1.4)
            for seg in [[(.14,.16),(.33,.57)],[(.26,.27),(.47,.67)],[(.81,.29),(.69,.60)],[(.92,.21),(.77,.56)]]:
                line(seg,c,.87)
            line([(.51,.45),(.51,.75)],a,1.35)
            poly([(.45,.53),(.57,.52),(.57,.66),(.45,.66)],d)
            line([(.48,.59),(.54,.59)],a,.68)
        else:
            poly([(.05,.12),(.22,.03),(.50,.12),(.77,.02),(.94,.11),(1.0,.33),(.99,.62),(.88,.84),(.71,.91),(.26,.91),(.08,.82),(.01,.57),(-.01,.33)],a)
            poly([(.08,.15),(.22,.07),(.50,.17),(.76,.06),(.91,.15),(.96,.34),(.95,.61),(.85,.80),(.70,.87),(.28,.87),(.12,.80),(.05,.57),(.03,.34)],b)
            for seg in [[(.13,.21),(.47,.54),(.85,.19)],[(.09,.52),(.47,.87),(.92,.49)],[(.26,.15),(.07,.37)],[(.45,.20),(.08,.57)],[(.68,.11),(.15,.80)],[(.86,.18),(.40,.87)],[(.92,.34),(.59,.86)]]:
                line(seg,c,.8)
            line([(.07,.22),(.22,.10),(.50,.17),(.76,.08),(.92,.19)],d,1.48)
            line([(.09,.77),(.29,.86),(.53,.89),(.73,.85),(.90,.77)],d,1.05)
    return p.finish()

def paint(item,dog,face,fit):
    slot=art.IDSLOT[item]
    head,tail=mask(fit["protect"]),mask(fit["tail"])
    if slot=="paws":return paws(item,dog,face,fit,head,tail)
    if face in ("left","right"):
        m=art.source_item(item)
        if face=="left":m=ImageOps.mirror(m)
        layer=art.warp(m,fit[slot])
    elif slot=="collar":
        # An explicit moving neck curve per pose feeds the same actual item art
        # as the previously approved fitted Milo wardrobe.
        layer=pri.cardinal(item,slot,face,dict(fit,offset=[0,0])).resize((S,S),Image.Resampling.LANCZOS)
    else:
        layer=fabric(item,slot,fit["torso"],face=="down")
    return locked(dog,layer,head,tail,slot)

def export():
    stock=canonical()
    OUT.mkdir(parents=True,exist_ok=True)
    meta={"identity":"golden-retriever","ownerId":"golden","ownerRosterIndex":10,"action":"run","actions":["run"],
          "directions":list(DIRS),"cell":[S,S],"frames":4,"attachmentOrigin":[0,0],"pivot":PIVOT,"reviewOnlyPivot":list(REVIEW_PIVOT),
          "sourceSHA256":RUN_HASH,"reference":{"file":DIR,"sha256":RUN_HASH,"sourceCommit":REF_COMMIT,"gitBlob":REF_BLOB},
          "paintOrder":list(ORDER),"facingScale":{},
          "timing":{"nativeCatalogMs":list(MS),"webPhaseUnit":"distance","webPhasePerTravel":.43,
                    "web": "Keep the stock Yard Run body and sample its current frame/direction before drawing the transparent layers. No extra timer."},
          "items":{}}
    for item in art.ITEMS:
        sheet=Image.new("RGBA",stock.size)
        for row,d in enumerate(DIRS):
            for f,fit in enumerate(FITS[d]):
                x,y=f*S,row*S
                dog=stock.crop((x,y,x+S,y+S));layer=paint(item,dog,d,fit)
                assert layer.getbbox(),(item,d,f)
                sheet.paste(layer,(x,y))
        dest=OUT/(item+".png");sheet.save(dest,optimize=True)
        meta["items"][item]={"file":dest.name,"slot":art.IDSLOT[item],"sha256":art.sha(dest)}
    (OUT/"manifest.json").write_text(json.dumps(meta,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")

if __name__=="__main__":
    export()
