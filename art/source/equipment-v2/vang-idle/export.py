"""Register wearable art to the eight existing Vàng juvenile idle poses. No dog pixels redrawn."""
from pathlib import Path
import importlib.util, json, hashlib
from functools import lru_cache
from PIL import Image,ImageDraw,ImageOps,ImageEnhance
import numpy as np
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('fit', HERE.parent/'export.py'); art=importlib.util.module_from_spec(spec);spec.loader.exec_module(art)
PLAY=art.PLAY
SHEET=PLAY/'art/battle-idle-v1/vang-battle.png'
OUT=PLAY/'art/gear-vang-idle-v1'
DIRS=['down','left','right','up']
# Far feet first; (x,y,width,height), y is the sole in the source's untrimmed frame.
FEET={
 'down':[(41,115,11,9),(78,115,10,9),(48,118,14,12),(67,118,14,12)],
 'left':[(68,114,13,11),(35,116,11,12),(81,118,15,13),(43,118,16,14)],
 'right':[(46,114,12,11),(81,116,10,12),(29,118,16,13),(68,118,16,14)],
 'up':[(54,114,8,9),(67,114,8,9),(42,118,16,13),(71,118,15,13)]}
# Shoulder to waist; fur/muzzle masks on the side, rear curly tail occluded independently per pose.
QUADS={
 'left':{'vest':[(34,82),(84,76),(87,104),(39,103)],'band':[(32,81),(60,77),(59,87),(33,98)],'collar':[(32,81),(60,76),(61,82),(34,93)]},
 'right':{'vest':[(42,76),(93,82),(88,102),(39,103)],'band':[(65,77),(94,81),(92,98),(63,87)],'collar':[(65,76),(94,81),(89,92),(64,82)]}}
COLS={'red-collar':['#6b2823','#b94a37','#e68c68','#e4b252'],'reed-collar':['#555329','#8b8744','#c7b767','#d0b86e'],'tin-collar':['#414346','#727b7d','#ced6c9','#ce9a48']}
BANDS={'cloth-band':['#706046','#d8c19a','#f0ddb1','#677c50'],'blue-band':['#364755','#536f82','#9eb7bd','#ddcb9d'],'guard-band':['#5b4332','#916f48','#c7a166','#dfba71']}
BOOTS={'soft-paws':['#3d3e2c','#79774f','#b0a979','#d3c0a1'],'leather-paws':['#422e27','#7f503a','#ab7551','#dfb779'],'runner-paws':['#2c4658','#446983','#7b9ca9','#d6cba6']}
def artist_surface(draw_method):
    im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
    class Brush:
        def p(self,xy,color):d.polygon([(round(x*4),round(y*4)) for x,y in xy],fill=color)
        def l(self,xy,color,w=1):d.line([(round(x*4),round(y*4)) for x,y in xy],fill=color,width=max(1,round(w*4)),joint='curve')
        def e(self,xy,color):d.ellipse([round(v*4) for v in xy],fill=color)
    draw_method(Brush());return im.resize((128,128),Image.Resampling.LANCZOS)
def trim(layer,dog,exclude=None):
    layer=art.surface(layer,dog,'band')
    if exclude:
        mask=artist_surface(lambda p:p.p(exclude,'#ffffff')).getchannel('A')
        a=np.array(layer);a[:,:,3]=np.rint(a[:,:,3]*(1-np.asarray(mask)/255));a[a[:,:,3]<10]=0;return Image.fromarray(a)
    return layer
def feet(dog,face,frame,item):
    out=Image.new('RGBA',(128,128));base=art.source_item(item);pal=BOOTS[item]
    for n,(x,y,w,h) in enumerate(FEET[face]):
        if face=='up' and frame and n==3:x-=1
        if face=='right' and frame and n==1:x-=1
        if face in ('left','right'):
            mat=ImageOps.mirror(base) if face=='left' else base
            one=art.warp(mat,[(x+1,y-h),(x+w-1,y-h),(x+w,y),(x,y)])
        else:
            # Front toe-box vs rear heel counter: not a side boot reflected into a front view.
            def wear(p):
                def xy(pairs):return [(x+u*w,y+v*h-h) for u,v in pairs]
                p.p(xy([(.19,.04),(.79,.04),(.86,.36),(.96,.71),(.9,.92),(.7,1),(.17,.97),(.05,.78),(.10,.47)]),pal[0])
                p.p(xy([(.24,.17),(.73,.12),(.76,.41),(.87,.7),(.82,.80),(.15,.82),(.18,.53)]),pal[1])
                p.l(xy([(.22,.19),(.46,.25),(.74,.18)]),pal[2],max(.7,w*.09))
                if face=='down':
                    if item=='runner-paws':
                        for v in (.38,.55):p.l(xy([(.27,v),(.65,v+.05)]),pal[3],1.0)
                    elif item=='leather-paws':
                        p.l(xy([(.22,.42),(.72,.38)]),pal[3],1.3);p.p(xy([(.61,.29),(.76,.29),(.76,.51),(.61,.52)]),pal[0])
                    else:p.l(xy([(.26,.49),(.4,.38),(.57,.5),(.68,.36)]),pal[3],.85)
                    p.l(xy([(.18,.77),(.37,.68),(.64,.68),(.83,.77)]),pal[2],.8)
                else:
                    p.p(xy([(.27,.38),(.64,.38),(.73,.72),(.18,.75)]),pal[2])
                    p.l(xy([(.44,.39),(.43,.72)]),pal[0],.8)
                p.l(xy([(.13,.86),(.4,.91),(.68,.90),(.86,.84)]),pal[2],.85)
            one=artist_surface(wear)
        if n<2:one=ImageEnhance.Brightness(one).enhance(.67)
        out.alpha_composite(art.surface(one,dog,'paws'))
    return out
def faced(face,frame,item):
    # The coat on the rear is a quilted back panel, never a front-facing clasp. The
    # rear tie only shows at the sides of the curled tail, exactly like a real kerchief.
    front=face=='down';slot=art.IDSLOT[item];ofs=frame if front else 0
    def paint(p):
        def xy(v):return [(x,y+ofs) for x,y in v]
        def poly(v,c):p.p(xy(v),c)
        def ln(v,c,w=1):p.l(xy(v),c,w)
        if slot=='vest':
            o,m,s,h='#484d36','#73815b','#9a9c6f','#d7b987'
            poly([(47,80),(54,82),(63,87),(73,82),(80,79),(83,91),(81,99),(76,100),(73,106),(58,106),(54,100),(48,98),(44,91)],o)
            poly([(49,82),(56,85),(64,90),(74,85),(79,82),(80,90),(76,97),(71,102),(58,102),(53,96),(47,92)],m)
            for a,b in [((50,87),(65,101)),((59,88),(74,99)),((70,87),(79,96)),((77,86),(59,102)),((64,88),(52,98))]:ln([a,b],s,.75)
            ln([(48,82),(54,85),(64,90),(73,86),(80,82)],h,1.6)
            if front:
                ln([(64,91),(64,103)],o,1.65);poly([(62,93),(66,92),(67,96),(62,97)],h);ln([(63,95),(66,94)],o,.7)
            else:ln([(50,99),(60,102),(71,102),(79,99)],h,1.2)
        elif slot=='band':
            o,m,s,h=BANDS[item]
            if front:
                poly([(48,80),(55,83),(63,85),(72,83),(80,80),(76,88),(65,101),(61,99),(51,88)],o)
                poly([(50,82),(64,87),(78,82),(73,89),(64,98),(56,91)],m);ln([(53,87),(63,96),(73,87)],s,1.2)
                if item=='cloth-band':ln([(59,91),(62,91),(64,93),(67,89)],h,1.25)
                elif item=='blue-band':ln([(54,86),(64,93),(73,86)],h,1)
                else:poly([(62,88),(66,87),(67,92),(64,95),(61,91)],h)
            else:
                poly([(47,77),(54,80),(66,83),(75,80),(81,77),(80,82),(69,86),(78,91),(75,94),(66,88),(58,94),(55,92),(60,85),(49,83)],o)
                ln([(50,80),(61,84),(67,85),(78,81)],m,2.6);ln([(68,85),(75,91)],s,1.8);ln([(62,85),(57,91)],m,1.6)
        else:
            o,m,s,h=COLS[item]
            edge=[(48,80),(54,84),(64,87),(74,83),(80,79)] if front else [(47,78),(55,80),(65,82),(75,80),(81,77)]
            ln(edge,o,4.4);ln(edge,m,3)
            ln([(x,y-.6) for x,y in edge],s,.75)
            if item=='tin-collar':
                for x,y in edge[1:-1]:p.e((x-.6,y-.7+ofs,x+.7,y+.8+ofs),s)
            if item=='reed-collar':
                for x,y in edge[1:-1]:ln([(x-2,y+1),(x,y-1)],s,.85)
            if front:
                ln([(64,87),(64,90)],o,1.25)
                if item=='reed-collar':poly([(64,88),(68,88),(67,93),(64,95),(62,92)],h);ln([(64,93),(66,89)],m,1)
                elif item=='tin-collar':poly([(63,89),(67,89),(68,92),(65,95),(62,93)],s)
                else:p.e((60,88+ofs,68,95+ofs),o);p.e((61,88+ofs,67,93.9+ofs),h);p.e((63,90+ofs,65,92+ofs),m)
    return artist_surface(paint)
def export():
    im=Image.open(SHEET).convert('RGBA');OUT.mkdir(parents=True,exist_ok=True)
    meta={'identity':'vang-battle','age':'juvenile','actions':['idle'],'directions':DIRS,'frames':2,'cell':[128,128],'pivot':[64,119],'attachmentOrigin':[0,0],'sourceSHA256':art.sha(SHEET),'paintOrder':['vest','paws','band','collar'],'items':{},'notes':'Rendered only on the original juvenile Idle sheet. Rear curly tail and fur occlude dorsal clothing, and the rear view has no collar pendant.'}
    contact=Image.new('RGB',(512,512),'#dddec7')
    for item in art.ITEMS:
        out=Image.new('RGBA',im.size);slot=art.IDSLOT[item]
        for r,face in enumerate(DIRS):
            for f in range(2):
                dog=im.crop((128*f,128*r,128*(f+1),128*(r+1)));exclude=None
                if slot=='paws':one=feet(dog,face,f,item)
                elif face in ('left','right'):
                    src=art.source_item(item);quad=[(x,y+(1 if f and i<2 and slot!='vest' else 0)) for i,(x,y) in enumerate(QUADS[face][slot])]
                    if face=='left':src=ImageOps.mirror(src)
                    one=art.warp(src,quad)
                    if face=='right':exclude=[(64,66),(93,66),(96,72),(93,79+f),(85,81+f),(77,79),(70,77),(64,75)]
                    else:exclude=[(60,66),(31,66),(28,72),(31,79+f),(41,81+f),(49,79),(55,77),(60,75)]
                else:
                    one=faced(face,f,item)
                    if face=='up':
                        exclude=([(50,71),(56,66),(65,63),(73,67),(76,74),(76,82),(72,89),(66,92),(57,92),(51,89),(47,83),(47,77)] if not f else [(51,71),(59,65),(69,64),(78,67),(85,71),(88,77),(88,82),(84,87),(75,91),(66,93),(58,91),(52,87),(49,81)])
                if slot!='paws':one=trim(one,dog,exclude)
                out.paste(one,(128*f,128*r))
        path=OUT/(item+'.png');out.save(path,optimize=True)
        meta['items'][item]={'file':path.name,'slot':slot,'sha256':art.sha(path)}
    (OUT/'manifest.json').write_text(json.dumps(meta,indent=2)+'\n')
if __name__=='__main__':export()
