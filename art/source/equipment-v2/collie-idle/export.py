"""Authored apparel only; the adult Border Collie always uses its original Idle."""
from pathlib import Path
import importlib.util,json,sys
import numpy as np
from PIL import Image,ImageEnhance,ImageOps
from scipy.ndimage import distance_transform_edt
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('primitives',HERE.parent/'milo-idle'/'export.py')
primitives=importlib.util.module_from_spec(spec);spec.loader.exec_module(primitives)
Brush,art=primitives.Brush,primitives.art
BASE=art.PLAY/'art/roster-v003/atlas/lab/border-collie.png'
OUT=art.PLAY/'art/gear-collie-idle-v1'
SHA='398a08583f18d559d253c5cf8f1e1cd7f6e35bc7133dd16cb45bfc6cb44e99d2'
S=256
DIRS=['down','left','right','up'];ORDER=['vest','paws','band','collar']
FITS=json.loads((HERE/'landmarks.json').read_text())
def warp(source,coords):
    # Resize a traced material on native 256 px supports, not an enlarged puppy sprite.
    source=np.asarray(source.convert('RGBa'))
    height,width=source.shape[:2]
    vertices=np.array([[0,0],[width-1,0],[width-1,height-1],[0,height-1]],float)
    quad=np.array(coords,float)*2;dy,dx=np.mgrid[:S,:S]
    test=np.dstack((dx+.5,dy+.5,np.ones((S,S))));res=np.zeros((S,S,4),dtype=np.uint8)
    for face in ((0,1,2),(0,2,3)):
        q=quad[list(face)];p=vertices[list(face)]
        mat=np.linalg.inv(np.vstack((q.T,np.ones(3))))
        weights=np.einsum('ij,...j->...i',mat,test)
        sel=(weights>=-1e-6).all(2)
        uv=weights[sel]@p
        s=np.clip(np.rint(uv[:,0]).astype(int),0,width-1)
        t=np.clip(np.rint(uv[:,1]).astype(int),0,height-1)
        res[sel]=source[t,s]
    return Image.fromarray(res,'RGBa').convert('RGBA')
def clip(image,dog,fit,slot,face):
    b=np.asarray(dog.getchannel('A'))>=48;rule=distance_transform_edt(~b)
    a=np.array(image);w=2.75 if slot=='paws' else 2.15
    a[:,:,3]=np.rint(a[:,:,3]*np.clip(w-rule,0,1))
    if face in ('left','right'):
        protection=fit['tail'] if slot=='vest' else fit['ruff'] if slot in ('band','collar') else None
    else:
        protection=fit.get('tail') if slot in ('vest','band','paws') else None
        if slot=='vest' and face=='down':protection=fit['ruff']
    if protection:
        p=Brush();p.poly(protection,'#ffffff')
        a[:,:,3]=np.rint(a[:,:,3]*(1-np.asarray(p.finish().getchannel('A'))/255))
    a[a[:,:,3]<20]=0
    return Image.fromarray(a)
def boot(item,dog,face,fit):
    layer=Image.new('RGBA',(S,S))
    for i,(x,y,w,h) in enumerate(fit['feet']):
        if face in ('left','right'):
            src=art.source_item(item)
            if face=='left':src=ImageOps.mirror(src)
            # Long Collie stance, foot pointed in current facing. Cuff narrows
            # disproportionately vs paw, wrapping the native pastern and paw cap.
            upper_l=x+2.0 if face=='right' else x+3.2
            upper_r=x+w-(3.3 if face=='right' else 2.0)
            one=warp(src,[(upper_l,y+1),(upper_r,y),(x+w,y+h),(x,y+h)])
        else:
            one=primitives.cardinal_boot(item,(x,y,w,h),face=='down')
        if len(fit['feet'])==4 and i<2:one=ImageEnhance.Brightness(one).enhance(.72)
        layer.alpha_composite(clip(one,dog,fit,'paws',face))
    return layer
def cardinal(item,slot,face,fit):
    p=Brush();dx,dy=fit['dx'],fit['dy'];front=face=='down'
    def cv(xy):return [(x+dx,y+dy) for x,y in xy]
    def poly(xy,c):p.poly(cv(xy),c)
    def line(xy,c,m=1):p.line(cv(xy),c,m)
    def dot(x,y,r,c):p.ellipse((x-r+dx,y-r+dy,x+r+dx,y+r+dy),c)
    if slot=='collar':
        needle,strap,shine,metal=primitives.COLS[item];g=fit['neck']
        line(g,needle,4.25);line(g,strap,3)
        line([(x,y-1) for x,y in g],shine,.82)
        if item=='reed-collar':
            for x,y in g:
                line([(x-1.7,y+1.3),(x+.9,y-.8)],shine,.9)
        elif item=='tin-collar':
            for x,y in g:dot(x,y,.88,shine)
        if front:
            x,y=g[2];line([(x,y),(x,y+5)],needle,1.4)
            if item=='reed-collar':
                poly([(x-1,y+4),(x+4,y+3),(x+3,y+8),(x,y+11),(x-3,y+8)],needle)
                poly([(x-1,y+5),(x+3,y+4.2),(x+1,y+9),(x-1,y+9)],metal)
            elif item=='tin-collar':
                poly([(x-3,y+3),(x+2.5,y+3),(x+4,y+6),(x+2,y+9),(x-2,y+9),(x-4,y+6)],shine)
                line([(x-2,y+6),(x+2,y+5)],strap)
            else:
                dot(x,y+7,4,needle);dot(x,y+7,3.2,metal)
                for u,v in ((-1,-.6),(1,-.6),(-.1,1.2)):dot(x+u,y+7+v,.6,strap)
    elif slot=='band':
        border,base,edge,metal=primitives.BANDS[item]
        if front:
            poly([(47,65),(54,68),(64,71),(73,69),(80,65),(77,76),(70,90),(64,94),(58,88),(52,80)],border)
            poly([(50,67),(57,71),(64,73),(72,71),(78,67),(75,76),(66,89),(64,91),(58,86),(52,77)],base)
            line([(52,74),(58,82),(64,89),(71,81),(76,73)],edge,.91)
            if item=='cloth-band':line([(59,81),(62,79),(65,83),(69,79)],metal,1.4)
            elif item=='blue-band':line([(52,70),(64,77),(75,71)],metal,1.2)
            else:poly([(61,78),(65,76),(69,79),(66,84),(63,85),(60,81)],metal)
        else:
            poly([(47,57),(55,62),(64,63),(72,61),(81,57),(80,63),(70,67),(78,75),(75,78),(65,70),(59,77),(55,74),(61,67),(48,63)],border)
            line([(48,59),(55,63),(64,65),(73,63),(80,60)],base,2.7)
            line([(67,67),(76,75)],edge,1.25);line([(63,67),(57,74)],base,1.4)
            dot(64,65,1.5,metal)
    else:
        linec,body,edge,braid='#373d2d','#73815b','#a9af84','#d6b584'
        if front:
            # The long chest ruff divides the coat's two front straps; wear
            # shoulders fitted either side rather than flattening the white bib.
            poly([(48,66),(54,67),(57,80),(54,92),(52,102),(46,99),(43,86),(44,75)],linec)
            poly([(80,65),(75,68),(72,81),(75,92),(77,101),(81,98),(84,87),(83,76)],linec)
            poly([(48,68),(52,69),(55,82),(51,99),(47,96),(45,85),(46,77)],body)
            poly([(80,68),(76,70),(74,83),(77,98),(81,96),(82,85),(81,76)],body)
            line([(48,70),(51,76),(53,83),(50,94)],braid,1.1)
            line([(80,70),(77,77),(76,83),(79,94)],braid,1.1)
            line([(46,82),(51,88)],edge,.8);line([(78,87),(82,82)],edge,.8)
        else:
            poly([(48,62),(54,65),(64,66),(74,65),(80,62),(83,73),(83,85),(80,94),(74,98),(69,99),(65,92),(60,99),(51,97),(46,93),(44,81),(44,71)],linec)
            poly([(48,65),(54,68),(64,69),(75,68),(79,65),(81,73),(81,84),(79,91),(73,95),(70,96),(65,89),(60,96),(52,94),(47,90),(46,81),(46,72)],body)
            for xs in ([(48,70),(62,84),(74,72)],[(46,79),(62,94),(78,78)],[(49,89),(62,76),(78,91)],[(48,79),(60,69),(80,85)]):line(xs,edge,1)
            line([(48,66),(54,68),(64,70),(75,68),(80,66)],braid,1.5)
            line([(48,90),(54,94),(59,96),(65,88),(70,95),(76,95),(80,91)],braid,1.1)
    return p.finish()
def fit(item,dog,face,f):
    slot=art.IDSLOT[item]
    if slot=='paws':return boot(item,dog,face,f)
    if face in ('left','right'):
        source=art.source_item(item)
        if face=='left':source=ImageOps.mirror(source)
        frame=warp(source,f['neck' if slot=='collar' else slot])
    else:frame=cardinal(item,slot,face,f)
    return clip(frame,dog,f,slot,face)
def export():
    cfg=json.loads((art.PLAY/'battle/idle-catalog.json').read_text())
    nc=cfg['clips']['border-collie']
    assert nc['file']=='art/roster-v003/atlas/lab/border-collie.png' and nc['cell']==S and nc['ms']==[1380,120] and nc['pivot']==[128,238]
    assert art.sha(BASE)==SHA
    dog=Image.open(BASE).convert('RGBA');assert dog.size==(2*S,4*S)
    OUT.mkdir(parents=True,exist_ok=True)
    meta={'version':1,'identity':'border-collie','saveOwner':'collie','age':'adult','actions':['idle'],'directions':DIRS,'frames':2,'cell':[S,S],'pivot':nc['pivot'],'frameMs':nc['ms'],'attachmentOrigin':[0,0],'registeredTo':'../roster-v003/atlas/lab/border-collie.png','sourceSHA256':SHA,'paintOrder':ORDER,'items':{}}
    for item in art.ITEMS:
        atlas=Image.new('RGBA',dog.size)
        for r,face in enumerate(DIRS):
            for k in range(2):
                x,y=k*S,r*S;out=fit(item,dog.crop((x,y,x+S,y+S)),face,FITS[face][k]);atlas.paste(out,(x,y))
        path=OUT/(item+'.png');atlas.save(path,optimize=True)
        meta['items'][item]={'file':path.name,'slot':art.IDSLOT[item],'sha256':art.sha(path)}
    (OUT/'manifest.json').write_text(json.dumps(meta,indent=2)+'\n')
if __name__=='__main__':export()
