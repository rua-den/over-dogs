"""Register transparent clothes to the exact shipped adult Dachshund Run sheet."""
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
spec=importlib.util.spec_from_file_location('same_trade_goods',HERE.parent/'dachshund-idle'/'export.py')
dress=importlib.util.module_from_spec(spec);spec.loader.exec_module(dress)
BASE=art.PLAY/'art/run/dachshund.webp';OUT=art.PLAY/'art/gear-dachshund-run-v1'
CAT=art.PLAY/'art/roster-v003/canonical-manifest.json'
SHA='aa662fffd260510a08066ba47c64310fe4267dc16cf550f49c9192c7f75057c2'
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
    # The same physical garment, from its actual Dachshund front/rear art.
    # Register the fold to per-pose moving regions below; no static pose pixels reused.
    neck=[(48,79),(55,81),(64,83),(73,81),(81,79)] if face=='up' else [(48,92),(55,94),(64,96),(73,94),(81,92)]
    return art.tight(dress.cardinal(item,slot,face,{'neckCurve':neck}))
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
    cfg=json.loads(CAT.read_text());actor=next(x for x in cfg['roster'] if x['id']=='dachshund')
    rel=BASE.resolve()
    match=[c for c in actor['clips'] if c['action']=='run' and (CAT.parent/c['asset']['file']).resolve()==rel]
    assert len(match)==1
    c=match[0];assert SHA==art.sha(BASE)==c['asset']['sha256'] and c['directions']==DIRS and c['framesPerDirection']==4 and c['cellPx']==S and c['loop']
    for k,f in enumerate(c['frames']):
        assert f['direction']==DIRS[k//4] and f['index']==k%4 and f['rect']==[k%4*S,k//4*S,S,S] and f['ms']==[95,95,105,105][k%4] and f['pivot'] is None
    return c
def export():
    c=reference();b=Image.open(BASE).convert('RGBA');assert b.size==(512,512) and FITS['saveOwner']=='dachshund' and FITS['classicIndex']==13
    OUT.mkdir(parents=True,exist_ok=True)
    m={'version':1,'identity':'dachshund','saveOwner':'dachshund','age':'adult','action':'run','loop':True,'directions':DIRS,'cell':[S,S],'attachmentOrigin':[0,0],'pivot':None,'frameMs':[95,95,105,105],
       'paintOrder':ORDER,'reference':{'src':'../run/dachshund.webp','sha256':SHA,'scope':c['scope'],'upstream':c['asset']['source']},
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
