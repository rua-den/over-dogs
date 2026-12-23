"""Register transparent clothes to the exact shipped adult Border Collie Run sheet."""
from pathlib import Path
from PIL import Image,ImageOps
from scipy.ndimage import distance_transform_edt
import importlib.util,json,sys
import numpy as np
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
spec=importlib.util.spec_from_file_location('movement_brush',HERE.parent/'vang-run'/'export.py')
movement=importlib.util.module_from_spec(spec);spec.loader.exec_module(movement)
art=movement.art;colors=movement.idle
BASE=art.PLAY/'art/run/border-collie.webp';OUT=art.PLAY/'art/gear-collie-run-v1'
CAT=art.PLAY/'art/roster-v003/canonical-manifest.json'
SHA='fcf2b1a693dba3399c2fc3909f1b6902cf8a60d3c8625e8c820e4722cee550c2'
DIRS=['down','left','right','up'];ORDER=['vest','paws','band','collar'];S=128
FITS=json.loads((HERE/'landmarks.json').read_text())
def clip(im,dog,f,slot):
    a=np.array(im);dist=distance_transform_edt(~(np.asarray(dog.getchannel('A'))>=48))
    a[:,:,3]=np.rint(a[:,:,3]*np.clip((2.1 if slot=='paws' else 1.65)-dist,0,1))
    if slot!='paws':
        masks=[f['head']]+([f['tail']] if slot in ('band','vest') else [])+([f['ruff']] if slot=='vest' and 'ruff' in f else [])
        for points in masks:
            shield=colors.artist_surface(lambda br:br.p(points,'#ffffff')).getchannel('A')
            a[:,:,3]=np.rint(a[:,:,3]*(1-np.asarray(shield)/255))
    a[a[:,:,3]<16]=0
    return Image.fromarray(a)
def paint_patch(item,face,slot):
    # Draw material front/dorsal views without borrowing another dog or its fits.
    front=face=='down'
    def draw(p):
        if slot=='vest':
            a,m,l,d='#393d2c','#76835a','#a7ab7d','#d5b27d'
            if front:
                p.p([(19,39),(49,40),(62,53),(82,46),(104,36),(107,61),(96,80),(91,89),(76,88),(69,81),(51,82),(38,92),(24,87),(18,72)],a)
                p.p([(22,41),(48,43),(62,56),(82,49),(101,39),(103,61),(94,78),(88,85),(77,85),(70,77),(49,79),(38,89),(26,84),(21,71)],m)
                p.l([(23,44),(47,46),(62,59),(82,53),(102,42)],d,1.6)
                p.l([(29,54),(48,68),(61,59),(80,72),(98,59)],l,1.45)
                p.l([(22,68),(47,85),(52,67),(78,82),(94,70)],l,1.25)
            else:
                p.p([(25,35),(42,36),(65,44),(81,42),(96,33),(104,41),(105,66),(100,84),(89,95),(63,93),(41,97),(27,84),(19,67)],a)
                p.p([(28,37),(42,39),(65,47),(82,45),(95,36),(101,42),(102,66),(97,82),(87,92),(64,90),(42,94),(30,82),(22,67)],m)
                for a,b in [((29,43),(87,89)),((46,43),(98,77)),((29,56),(72,92)),((92,43),(42,88)),((92,57),(59,91)),((74,47),(33,78))]:p.l([a,b],l,1.55)
                p.l([(26,41),(42,40),(64,48),(83,46),(98,39)],d,2.1)
                p.l([(26,77),(41,90),(64,87),(83,90),(97,82)],d,1.5)
        elif slot=='collar':
            o,m,s,h=colors.COLS[item]
            xy=[(21,42),(38,45),(62,54),(88,52),(104,44)] if front else [(21,47),(40,49),(64,51),(86,50),(105,45)]
            p.l(xy,o,11);p.l(xy,m,8);p.l([(x,y-2.4) for x,y in xy],s,1.8)
            if item=='reed-collar':
                for x,y in xy[1:-1]:p.l([(x-3,y+2),(x+3,y-2)],s,2.0)
            elif item=='tin-collar':
                for x,y in xy[1:-1]:p.e((x-2,y-2,x+2,y+2),s)
            if front:
                p.l([(61,56),(58,65)],o,2.5)
                if item=='reed-collar':p.p([(58,62),(65,61),(64,69),(59,74),(54,70)],h);p.l([(57,68),(63,63)],m,1.1)
                elif item=='tin-collar':p.p([(54,64),(61,62),(64,65),(64,70),(58,73),(54,69)],s)
                else:p.e((52,64,63,74),o);p.e((53,65,62,73),h);p.e((55,67,59,71),m)
        else:
            o,m,s,h=colors.BANDS[item]
            if front:
                p.p([(21,40),(48,46),(67,51),(89,45),(106,37),(101,55),(88,68),(66,89),(58,91),(45,72),(33,55)],o)
                p.p([(24,43),(48,49),(67,55),(89,48),(102,41),(98,56),(84,68),(63,87),(58,87),(48,71),(36,56)],m)
                p.l([(37,51),(47,61),(60,82),(84,65),(96,54)],s,2.0)
                if item=='cloth-band':p.l([(51,67),(56,63),(61,70),(67,65)],h,2.4)
                elif item=='blue-band':p.l([(42,53),(65,73),(91,52)],h,2)
                else:p.p([(62,64),(68,61),(75,67),(69,74),(63,76),(60,71)],h)
            else:
                p.p([(20,37),(49,48),(65,50),(89,45),(106,39),(105,52),(76,59),(88,74),(79,82),(65,64),(52,79),(44,73),(57,59),(33,55),(20,50)],o)
                p.l([(23,43),(46,52),(66,55),(88,50),(101,43)],m,6)
                p.l([(67,57),(82,77)],s,4);p.l([(61,57),(49,72)],m,4)
                p.e((61,53,69,60),h)
    return art.tight(colors.artist_surface(draw))
def fit(item,dog,face,fit):
    slot=art.IDSLOT[item]
    if slot=='paws':
        result=Image.new('RGBA',(S,S))
        for cfg in fit['paws']:
            part=movement.on_paw(item,face,cfg[:6],far=not cfg[6])
            result.alpha_composite(clip(part,dog,fit,slot))
        return result
    k='neck' if slot=='collar' else slot
    if face in ('left','right'):
        src=art.source_item(item)
        if face=='left':src=ImageOps.mirror(src)
    else:src=paint_patch(item,face,slot)
    return clip(art.warp(src,fit[k]),dog,fit,slot)
def reference():
    cfg=json.loads(CAT.read_text());actor=next(x for x in cfg['roster'] if x['id']=='border-collie')
    rel=BASE.resolve()
    match=[c for c in actor['clips'] if c['action']=='run' and (CAT.parent/c['asset']['file']).resolve()==rel]
    assert len(match)==1
    c=match[0];assert SHA==art.sha(BASE)==c['asset']['sha256'] and c['directions']==DIRS and c['framesPerDirection']==4 and c['cellPx']==S and c['loop']
    for k,f in enumerate(c['frames']):
        assert f['direction']==DIRS[k//4] and f['index']==k%4 and f['rect']==[k%4*S,k//4*S,S,S] and f['ms']==100 and f['pivot'] is None
    return c
def export():
    c=reference();b=Image.open(BASE).convert('RGBA');assert b.size==(512,512) and FITS['saveOwner']=='collie' and FITS['classicIndex']==5
    OUT.mkdir(parents=True,exist_ok=True)
    m={'version':1,'identity':'border-collie','saveOwner':'collie','age':'adult','action':'run','loop':True,'directions':DIRS,'cell':[S,S],'attachmentOrigin':[0,0],'pivot':None,'frameMs':[100,100,100,100],
       'paintOrder':ORDER,'reference':{'src':'../run/border-collie.webp','sha256':SHA,'scope':c['scope'],'upstream':c['asset']['source']},
       'sourceSHA256':SHA,'frames':c['frames'],'auditedWebFrames':'Existing stock motion uses physical distance phase, not the native preview millisecond reference. Wear must sample the existing exact cell (no timer/scale changes).','items':{}}
    for id in art.ITEMS:
        atlas=Image.new('RGBA',b.size)
        for r,face in enumerate(DIRS):
            for n,f in enumerate(FITS[face]):
                q=(n*S,r*S,(n+1)*S,(r+1)*S);atlas.paste(fit(id,b.crop(q),face,f),q[:2])
        dest=OUT/(id+'.png');atlas.save(dest,optimize=True)
        m['items'][id]={'slot':art.IDSLOT[id],'file':dest.name,'sha256':art.sha(dest)}
    (OUT/'manifest.json').write_text(json.dumps(m,indent=2)+'\n')
if __name__=='__main__':export()
