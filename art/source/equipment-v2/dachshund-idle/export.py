"""Bake ten real item sheets onto the unchanged, short adult Dachshund cutout."""
from pathlib import Path
from PIL import Image,ImageOps,ImageEnhance
from scipy.ndimage import distance_transform_edt
import importlib.util,json,sys
import numpy as np
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('brush_primitives',HERE.parent/'milo-idle'/'export.py')
bank=importlib.util.module_from_spec(spec);spec.loader.exec_module(bank);art=bank.art
BASE=art.PLAY/'art/battle-idle-v1/dachshund.png'
OUT=art.PLAY/'art/gear-dachshund-idle-v1'
SHA='21ade0712201a8738ff1f466d573c14c95d80b4f14c22558b45fc898805dd5be'
DIRS=['down','left','right','up'];ORDER=['vest','paws','band','collar'];S=128
FITS=json.loads((HERE/'landmarks.json').read_text())
def new():return bank.Brush(S)
def clip(im,dog,fit,slot):
    a=np.array(im);d=distance_transform_edt(~(np.asarray(dog.getchannel('A'))>=48))
    a[:,:,3]=np.rint(a[:,:,3]*np.clip((2.0 if slot=='paws' else 1.55)-d,0,1))
    occ=new()
    if slot!='paws':
        occ.poly(fit['ear'],'#fff')
        if 'tail' in fit:occ.poly(fit['tail'],'#fff')
    a[:,:,3]=np.rint(a[:,:,3]*(1-np.asarray(occ.finish().getchannel('A'))/255))
    a[a[:,:,3]<16]=0
    return Image.fromarray(a)
def boot(item,dog,face,f):
    kit=Image.new('RGBA',(S,S))
    for i,(x,y,w,h) in enumerate(f['feet']):
        if face in ('left','right'):
            source=art.source_item(item)
            if face=='left':source=ImageOps.mirror(source)
            # Low pastern; round toebox and snug narrowed cuff.
            cuffx=x+(1.7 if face=='right' else 2.7)
            one=art.warp(source,[(cuffx,y),(x+w-2.1,y+.3),(x+w,y+h),(x,y+h)])
            if i<2:one=ImageEnhance.Brightness(one).enhance(.68)
        else:
            one=bank.cardinal_boot(item,(x,y,w,h),face=='down').resize((S,S),Image.Resampling.LANCZOS)
        kit.alpha_composite(clip(one,dog,f,'paws'))
    return kit
def cardinal(item,slot,face,f):
    p=new();front=face=='down';g=f['neckCurve']
    def poly(x,c):p.poly(x,c)
    def line(x,c,w=1):p.line(x,c,w)
    def dot(x,y,r,c):p.ellipse((x-r,y-r,x+r,y+r),c)
    if slot=='collar':
        edge,strap,lit,mark=bank.COLS[item]
        line(g,edge,3.8);line(g,strap,2.5);line([(x,y-1) for x,y in g],lit,.7)
        if item=='reed-collar':
            for x,y in g[1:-1]:line([(x-1.7,y+.7),(x+.8,y-1)],lit,.75)
        elif item=='tin-collar':
            for x,y in g[1:-1]:dot(x,y,.7,lit)
        if front:
            x,y=g[2];line([(x,y),(x,y+3.5)],edge,1.3)
            if item=='red-collar':dot(x,y+5,3.2,edge);dot(x,y+5,2.6,mark);dot(x,y+5.3,1.05,strap)
            elif item=='tin-collar':poly([(x-2.6,y+2.6),(x+2.6,y+2.8),(x+3,y+5),(x,y+8),(x-2.8,y+6)],lit)
            else:
                poly([(x-1.6,y+3),(x+4,y+2),(x+3,y+6.5),(x,y+8),(x-2,y+6)],mark)
                line([(x-.8,y+6),(x+2.5,y+3.5)],strap,.7)
    elif slot=='band':
        edge,cloth,light,dec=bank.BANDS[item]
        if front:
            poly([(47,93),(56,96),(64,97),(74,95),(81,92),(78,98),(72,104),(64,110),(57,107),(51,101)],edge)
            poly([(50,95),(56,97),(64,99),(76,95),(73,101),(64,108),(57,105),(53,101)],cloth)
            line([(54,100),(59,104),(64,107),(72,101)],light,.9)
            if item=='cloth-band':line([(59,102),(63,101),(65,104),(68,100)],dec,1.2)
            elif item=='blue-band':line([(54,98),(63,103),(73,98)],dec,.9)
            else:poly([(60,101),(65,99),(68,101),(65,105),(62,105)],dec)
        else:
            poly([(47,82),(55,84),(63,85),(72,84),(81,81),(78,87),(69,89),(75,94),(72,97),(64,91),(57,96),(53,93),(59,89),(50,87)],edge)
            line([(48,84),(55,86),(63,88),(72,87),(79,84)],cloth,2.3)
            line([(68,89),(73,94)],light,1.5);line([(61,89),(55,94)],cloth,1.7);dot(65,88,1.25,dec)
    else:
        o,m,l,b='#424733','#77815b','#a2aa7f','#d7b783'
        if front:
            # Compact chest straps don't extend over the low forepaw cuff.
            poly([(47,94),(53,94),(56,100),(57,105),(54,109),(49,107),(47,101)],o)
            poly([(80,94),(75,94),(72,100),(72,105),(74,109),(79,107),(81,100)],o)
            poly([(49,95),(52,95),(54,101),(55,105),(52,107),(50,105),(49,101)],m)
            poly([(79,95),(76,95),(74,101),(74,105),(76,107),(78,105),(79,101)],m)
            line([(49,95),(52,98),(53,104)],b,1.1);line([(78,95),(76,99),(76,104)],b,1.1)
        else:
            poly([(49,83),(55,85),(64,85),(72,85),(79,83),(81,91),(80,99),(76,104),(69,107),(64,102),(60,107),(52,104),(48,98),(47,91)],o)
            poly([(51,86),(56,87),(64,88),(73,88),(78,86),(79,91),(78,98),(75,102),(69,104),(64,99),(59,104),(53,102),(50,98),(49,91)],m)
            for a in ([(50,89),(65,102),(77,90)],[(49,95),(60,86),(76,99)],[(53,99),(66,87),(78,96)]):line(a,l,.8)
            line([(49,87),(56,89),(63,90),(73,89),(79,86)],b,1.4)
            line([(50,98),(54,102),(59,104),(64,99),(69,104),(75,102),(78,98)],b,1.12)
    return p.finish()
def outfit(item,base,face,f):
    slot=art.IDSLOT[item]
    if slot=='paws':return boot(item,base,face,f)
    if face in ('left','right'):
        k='neck' if slot=='collar' else slot
        source=art.source_item(item)
        if face=='left':source=ImageOps.mirror(source)
        surface=art.warp(source,f[k])
    else:surface=cardinal(item,slot,face,f)
    return clip(surface,base,f,slot)
def export():
    cfg=json.loads((art.PLAY/'battle/idle-catalog.json').read_text());c=cfg['clips']['dachshund']
    assert c=={'file':'art/battle-idle-v1/dachshund.png','cell':S,'pivot':[64,119],'ms':[1060,160]}
    assert cfg['directions']==DIRS and art.sha(BASE)==SHA
    dog=Image.open(BASE).convert('RGBA');assert dog.size==(256,512)
    assert FITS['saveOwner']=='dachshund' and FITS['classicIndex']==13
    OUT.mkdir(parents=True,exist_ok=True)
    m={'version':1,'identity':'dachshund','saveOwner':'dachshund','age':'adult','actions':['idle'],'directions':DIRS,'frames':2,'cell':[S,S],'pivot':c['pivot'],'frameMs':c['ms'],'attachmentOrigin':[0,0],'registeredTo':'../battle-idle-v1/dachshund.png','sourceSHA256':SHA,'paintOrder':ORDER,'items':{}}
    for g in art.ITEMS:
        sheet=Image.new('RGBA',dog.size)
        for r,face in enumerate(DIRS):
            for n,f in enumerate(FITS[face]):
                q=(n*S,r*S,(n+1)*S,(r+1)*S);sheet.paste(outfit(g,dog.crop(q),face,f),q[:2])
        p=OUT/(g+'.png');sheet.save(p,optimize=True)
        m['items'][g]={'file':p.name,'slot':art.IDSLOT[g],'sha256':art.sha(p)}
    (OUT/'manifest.json').write_text(json.dumps(m,indent=2)+'\n')
if __name__=='__main__':export()
