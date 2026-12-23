"""True frame-by-frame overlay registration; source puppy silhouette is never replaced."""
from pathlib import Path
import hashlib, importlib.util, json, math
from PIL import Image, ImageOps, ImageEnhance, ImageDraw, ImageFilter
import numpy as np
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('idle',HERE.parent/'vang-idle'/'export.py')
idle=importlib.util.module_from_spec(spec);spec.loader.exec_module(idle);art=idle.art;PLAY=art.PLAY
BASE=PLAY/'art/run-v2/vang-battle.png';CLIP=BASE.with_suffix('.json')
FIT=json.loads((HERE/'landmarks.json').read_text())
OUT=PLAY/'art/gear-vang-run-v1'
DIRS=['down','left','right','up']
SHA=hashlib.sha256
def quadwarp(source,quad):
    return art.warp(source,quad)
def rectcrop(im):
    return art.tight(im)
def cross_section(cfg,flip=False):
    ax,ay,tx,ty,cuff,sole=cfg
    n=max(1.,math.hypot(tx-ax,ty-ay));x,y=-(ty-ay)/n,(tx-ax)/n
    if x<0: x,y=-x,-y
    if flip:x,y=-x,-y
    return [(ax-x*cuff/2,ay-y*cuff/2),(ax+x*cuff/2,ay+y*cuff/2),(tx+x*sole/2,ty+y*sole/2),(tx-x*sole/2,ty-y*sole/2)]
def on_paw(item,face,cfg,far):
    # Front toe box, side cap and rear heel have distinct contours. Side
    # shape fills the toe of extended/crouched poses, not just the upper leg.
    side=face in ('left','right');front=face=='down';edge,mat,trim,mark=idle.BOOTS[item]
    def sock(p):
        if side:
            p.p([(47,43),(68,42),(74,50),(75,60),(81,70),(80,80),(71,87),(49,86),(42,80),(41,69),(44,58)],edge)
            p.p([(50,47),(67,46),(71,50),(71,62),(77,72),(75,78),(67,81),(51,81),(45,77),(45,65)],mat)
            p.p([(69,67),(76,71),(76,77),(69,81),(64,80),(64,72)],trim)
        else:
            p.p([(51,43),(71,42),(75,55),(80,72),(76,83),(67,88),(50,87),(43,77),(44,61)],edge)
            p.p([(53,47),(68,46),(70,57),(75,73),(67,80),(52,80),(48,75),(49,60)],mat)
        p.l([(50,49),(60,51),(69,49)],trim,2.6)
        if front or side:
            if item=='runner-paws':
                p.l([(51,56),(67,58)],mark,2.8);p.l([(50,62),(68,64)],mark,2.1)
            elif item=='leather-paws':
                p.l([(48,60),(70,57)],mark,2.7);p.p([(65,54),(72,54),(72,61),(65,61)],edge)
            else:p.l([(49,62),(55,57),(62,63),(67,59)],mark,2.15)
            p.l([(47,73),(60,70),(70,74)],trim,1.65)
        else:
            p.p([(55,57),(68,57),(71,72),(54,73),(52,66)],trim)
            p.l([(62,58),(61,73)],edge,1.8)
            if item=='runner-paws':p.l([(54,77),(68,77)],mark,2.)
        p.l([(46,80),(57,83),(68,83),(75,80)],trim,1.9)
    source=rectcrop(idle.artist_surface(sock))
    if face=='left':source=ImageOps.mirror(source)
    if far:source=ImageEnhance.Brightness(source).enhance(.68)
    ax,ay,tx,ty,cuff,sole=cfg
    return quadwarp(source,cross_section((ax,ay,tx+(tx-ax)*.16,ty+(ty-ay)*.16,cuff,sole*1.10)))
def layer_mask(dog,one,face,tail=None):
    one=art.surface(one,dog,'paws' if face=='paws' else 'collar')
    if tail:
        shield=idle.artist_surface(lambda p:p.p(tail,'#ffffff')).getchannel('A')
        pix=np.array(one);pix[:,:,3]=np.rint(pix[:,:,3]*(1-np.array(shield)/255));pix[pix[:,:,3]<12]=0
        one=Image.fromarray(pix)
    return one
def skin_safe(one,floor):
    a=np.array(one);a[:floor,:,3]=0;return Image.fromarray(a)
def fit(dog,face,frame,item):
    f=FIT[face][frame];slot=art.IDSLOT[item]
    if slot=='paws':
        wear=Image.new('RGBA',(128,128))
        for i,cfg in enumerate(f['paws']):
            one=layer_mask(dog,on_paw(item,face,cfg,i<2),'paws')
            wear.alpha_composite(one)
        return wear
    if face in ('right','left'):
        source=art.source_item(item)
        if face=='left':source=ImageOps.mirror(source)
        k='neck' if slot=='collar' else slot
        q=f[k];one=quadwarp(source,q)
        # Clip any traced garment front seam that touched the lip on the source Grid.
        collar=f['neck'];floor=min(v[1] for v in collar[0:2])-1
        return skin_safe(layer_mask(dog,one,face),floor)
    front=face=='down'
    # Completely different chest and back painter from side sheets. Front clasp lies
    # below the collar; tail masks away the visible back panel and never clips toes.
    shirt=f['shirt'];one=idle.faced(face,0,item)
    shape=rectcrop(one);x0,y0,x1,y1=one.getchannel('A').point(lambda n:255 if n>=24 else 0).getbbox()
    l=64+(x0-64)*shirt['width'];r=64+(x1-64)*shirt['width']
    t=shirt['neckY']+(1 if slot in ('vest','band') else -1);h=shirt['shirtHem'] if slot=='vest' else t+shape.height*(.80 if slot=='band' else .87)
    if face=='down' and slot=='vest' and frame in (2,3):h-=3 # forepaws sit forward of the wrap during recoil
    if face=='down' and frame==0:l-=1
    if face=='up':
        if frame==3:r+=2
        if slot=='band':
            # Folded kerchief tails sit outward over both shoulders; centre is
            # hidden by the puppy's very large curled tail in this gait.
            l-=5;r+=5;t+=2;h+=5
        elif slot=='collar':
            l-=2;r+=2
    layer=quadwarp(shape,[(l,t),(r,t),(r-.8,h),(l+.8,h)])
    return layer_mask(dog,layer,face,f.get('tail'))
def export():
    base=Image.open(BASE).convert('RGBA');definition=json.loads(CLIP.read_text())
    assert art.sha(BASE)==definition['asset']['sha256']
    OUT.mkdir(parents=True,exist_ok=True)
    meta={'version':1,'identity':'vang-battle','age':'juvenile','action':'run','loop':True,'origin':[0,0],'directions':DIRS,'cell':[128,128],'fpsInterpretation':'frame duration in source milliseconds','reference':{'src':'../run-v2/vang-battle.png','sha256':art.sha(BASE),'frameDefinitions':'../run-v2/vang-battle.json','sha256FrameDefinitions':art.sha(CLIP)},'paintOrder':['vest','paws','band','collar'],'frames':definition['frames'],'items':{}}
    for item in art.ITEMS:
        atlas=Image.new('RGBA',base.size)
        for row,face in enumerate(DIRS):
            for frame in range(4):
                x,y=128*frame,128*row;dog=base.crop((x,y,x+128,y+128))
                atlas.paste(fit(dog,face,frame,item),(x,y))
        p=OUT/(item+'.png');atlas.save(p,optimize=True)
        meta['items'][item]={'slot':art.IDSLOT[item],'file':p.name,'sha256':art.sha(p)}
    (OUT/'manifest.json').write_text(json.dumps(meta,indent=2)+'\n')
if __name__=='__main__':export()
