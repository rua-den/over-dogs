"""Over Dogs · rebuild equipment without image-generation services, photos or a running game.
Pillow + NumPy + SciPy. Individual fittings, original colour and identity stay in the six
public portrait files: each transparent atlas is an accessory, never a different dog.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageOps,ImageEnhance
import numpy as np, json, hashlib
from scipy.ndimage import distance_transform_edt
from functools import lru_cache
ROOT=Path(__file__).resolve().parents[3]
SRC=Path(__file__).resolve().parent
PLAY=ROOT/'prototypes/p0a5-04'
ART=PLAY/'art/generated-dogs'
OUT=PLAY/'art/gear-fit-v2'
FITS=json.loads((SRC/'fittings.json').read_text());FITS.pop('_coordinateSystem')
ITEMS=['red-collar','reed-collar','tin-collar','cloth-band','blue-band','guard-band','soft-paws','leather-paws','runner-paws','field-vest']
IDSLOT=dict(zip(ITEMS,['collar']*3+['band']*3+['paws']*3+['vest']))
POSTURE='profile/right/standing'
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def tight(im):
    box=im.getchannel('A').point(lambda a:255 if a>=24 else 0).getbbox()
    if not box:raise ValueError('empty visual')
    return im.crop(box)
@lru_cache(maxsize=1)
def master():
    return Image.open(SRC/'fitted-master.png').convert('RGBA')
def remove_back(im,kind):
    a=np.array(im);h,w=a.shape[:2]; yy,xx=np.indices((h,w));u=xx/(w-1);v=yy/(h-1)
    if kind=='collar': mask=v<.25+.18*(1-(u*2-1)**2)
    elif kind=='band': mask=(u>.32)&(v<.24+.19*(1-((u-.66)/.36)**2))
    elif kind=='paws': mask=(u>.11)&(u<.75)&(v<.09*(1-((u-.42)/.35)**2))
    elif kind=='vest':
        # Open the armhole down into the hem: the near shoulder and front leg
        # should pass through the coat, not appear through a painted-on ring.
        mask=(u>.50)&(u<.91)&(v>(.69+.32*((u-.70)/.21)**2))
        mask|=(u>.64)&(v<.2)&(a[:,:,0]<85)&(a[:,:,1]<72)
    else:mask=np.zeros_like(v,dtype=bool)
    a[mask,3]=0
    return tight(Image.fromarray(a))
@lru_cache(maxsize=10)
def source_item(item):
    cuts={'field-vest':(0,600),'cloth-band':(600,1110),'soft-paws':(1110,1512),'red-collar':(1512,2172)}
    if item in cuts:
        x0,x1=cuts[item];im=tight(master().crop((x0,0,x1,724)))
        return remove_back(im,IDSLOT[item])
    im=tight(Image.open(ART/'gear'/(item+'.webp')).convert('RGBA'))
    w,h=im.size
    if item in ('reed-collar','tin-collar','red-collar'):
        a=np.array(im);yy,xx=np.indices((h,w))
        # Back half of ring is behind the dog; preserve the front braid/metal studs and dangling leaf.
        profile={'tin-collar':(.3,.25),'reed-collar':(.30,.22),'red-collar':(.28,.22)}[item]
        cutoff=h*(profile[0]+profile[1]*(1-(xx/(w-1)*2-1)**2))
        a[:,:,3]=np.where(yy>=cutoff,a[:,:,3],0)
        return tight(Image.fromarray(a))
    if IDSLOT[item]=='band':return remove_back(ImageOps.mirror(im),'band')
    if IDSLOT[item]=='paws':
        # Left boot of the inventory pair, mirrored to face the selected dog's right.
        # Trace the seam so no fragment of the adjacent shoe follows it.
        a=np.array(im);yy,xx=np.indices((h,w))
        seam=np.interp(yy,[0,h*.33,h*.65,h-1],[w*.52,w*.47,w*.45,w*.40])
        a[:,:,3]=np.where(xx<=seam,a[:,:,3],0)
        return tight(ImageOps.mirror(Image.fromarray(a)))
    return im
def warp(im,quad):
    # Two triangles share the same diagonal. Sample premultiplied RGBA to avoid
    # transparent fringes. Oversample 2x and return to the public portrait grid.
    ww,hh=im.size;q=np.array(quad,float)*2
    v=np.array([[0,0],[ww-1,0],[ww-1,hh-1],[0,hh-1]],float)
    yy,xx=np.mgrid[:256,:256];pts=np.stack((xx+.5,yy+.5),axis=-1)
    source=np.asarray(im.convert('RGBa'));result=np.zeros((256,256,4),dtype=np.uint8)
    for face in ((0,1,2),(0,2,3)):
        t=q[list(face)];s=v[list(face)]; inv=np.linalg.inv(np.vstack((t.T,np.ones(3))))
        weights=np.einsum('ij,...j->...i',inv,np.dstack((pts,np.ones((256,256)))))
        valid=(weights>=-1e-6).all(2)
        uv=weights[valid]@s;u=np.clip(np.rint(uv[:,0]).astype(int),0,ww-1);v0=np.clip(np.rint(uv[:,1]).astype(int),0,hh-1)
        result[valid]=source[v0,u]
    return Image.fromarray(result,'RGBa').convert('RGBA').resize((128,128),Image.Resampling.LANCZOS)
def surface(im,dog,slot):
    # Keep materials hugging skin/fur; one-pixel welt is intentional, not a floating rectangle.
    a=np.array(im);body=np.asarray(dog.getchannel('A'))>=48
    d=distance_transform_edt(~body);fa=np.clip((2.0 if slot=='paws' else 1.50)-d,0,1)
    a[:,:,3]=np.rint(a[:,:,3]*fa);a[a[:,:,3]<12]=0
    return Image.fromarray(a)
def fit(id,item,source):
    f=FITS[id];dog=Image.open(ART/'portraits'/(id+'.webp')).convert('RGBA');slot=IDSLOT[item]
    if slot!='paws':
        fx=surface(warp(source,f[slot]),dog,slot)
        # The near ear and under-muzzle tuft occlude clothing; cut, don't repaint identity.
        shield=Image.new('L',(128,128));ImageDraw.Draw(shield).polygon([tuple(q) for q in f['furInFront']],fill=255)
        a=np.array(fx);a[:,:,3]=np.rint(a[:,:,3]*(1-np.asarray(shield.filter(ImageFilter.GaussianBlur(.35)))/255));a[a[:,:,3]<10]=0
        return Image.fromarray(a)
    out=Image.new('RGBA',(128,128))
    for n,(x,y,w,h) in enumerate(f['feet']):
        mat=source if n>=2 else ImageEnhance.Brightness(source).enhance(.68)
        # Cuffs are narrow; front sole follows the complete paw.
        quad=[(x+1,y-h),(x+w-1,y-h+1),(x+w,y),(x,y)]
        fx=surface(warp(mat,quad),dog,'paws');out.alpha_composite(fx)
    return out
def export():
    OUT.mkdir(parents=True,exist_ok=True)
    meta={'version':2,'sourceCanvas':[128,128],'origin':[0,0],'displayOrder':['vest','paws','band','collar'],'state':POSTURE,'animated':False,'filter':'nearest','items':{},'profiles':{}}
    for i,item in enumerate(ITEMS):
        src=source_item(item);icon=ART/'gear'/(item+'.webp')
        meta['items'][item]={'slot':IDSLOT[item],'index':i,'icon':'../generated-dogs/gear/'+icon.name,'iconSha256':sha(icon),'rect':[(i%5)*128,(i//5)*128,128,128]}
    for id,f in FITS.items():
        dog=ART/'portraits'/(id+'.webp');sheet=Image.new('RGBA',(640,256))
        for i,item in enumerate(ITEMS):
            fx=fit(id,item,source_item(item));assert fx.getchannel('A').getbbox()
            sheet.paste(fx,((i%5)*128,(i//5)*128))
        p=OUT/(id+'.png');sheet.save(p,optimize=True)
        meta['profiles'][id]={'file':p.name,'sha256':sha(p),'registeredTo':'../generated-dogs/portraits/'+dog.name,'portraitSha256':sha(dog),'layerOrigin':[0,0],'bodyRegistration':f}
    (OUT/'manifest.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
if __name__=='__main__':export()
