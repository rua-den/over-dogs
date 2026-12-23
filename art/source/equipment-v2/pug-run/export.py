#!/usr/bin/env python3
"""Author the ten existing accessory surfaces on Bánh Bao's 16 locked Run poses."""
import importlib.util
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageOps
from scipy.ndimage import distance_transform_edt

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent

def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

pug = load('pug_idle_materials', HERE.parent/'pug-idle/export.py')
movement = load('puppy_run_materials', HERE.parent/'vang-run/export.py')
art, brush = pug.art, pug.pri
PLAY = art.PLAY
BASE = PLAY/'art/run/pug.webp'
OUT = PLAY/'art/gear-pug-run-v1'
CAT = PLAY/'art/roster-v003/canonical-manifest.json'
BODY = '9ef14984cd24ec290f7f62dcd412aa9df63ad476851cd13d23a524f060f6c480'
DIRS = ['down','left','right','up']
PAINT = ['vest','paws','band','collar']
S = 128
BASELINE = '38d04be1a92a8a0a04f01fcae0f0b6d9fb6a7d18'
LANDMARKS = json.loads((HERE/'landmarks.json').read_text())
POINTS = LANDMARKS['directions']

def canonical():
    roster = json.loads(CAT.read_text())['roster']
    owner = next(x for x in roster if x['id'] == 'pug')
    clips = [x for x in owner['clips'] if x['action']=='run'
             and (CAT.parent/x['asset']['file']).resolve()==BASE.resolve()]
    assert len(clips)==1
    c=clips[0]
    assert c['directions']==DIRS and c['cellPx']==S and c['framesPerDirection']==4 and c['loop']
    assert c['asset']['sha256']==art.sha(BASE)==LANDMARKS['sourceSHA256']==BODY
    assert set(POINTS)==set(DIRS) and all(len(POINTS[d])==4 for d in DIRS)
    for n, f in enumerate(c['frames']):
        d, i = DIRS[n//4], n%4
        assert (f['direction'],f['index'],f['rect'],f['pivot'])==(d,i,[i*S,(n//4)*S,S,S],None)
        assert f['ms'] in (95,105)
    return c

def polygon_mask(pts):
    im=Image.new('L',(S,S))
    if pts: ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=255)
    return np.asarray(im)>0

def clip(img,dog,f,slot):
    a=np.array(img)
    body=np.asarray(dog.getchannel('A'))>=48
    distance=distance_transform_edt(~body)
    a[:,:,3]=np.round(a[:,:,3]*np.clip((1.80 if slot=='paws' else 1.48)-distance,0,1))
    if slot != 'paws':
        a[polygon_mask(f.get('head')),3]=0
        if slot in ('band','vest'):
            a[polygon_mask(f.get('tail')),3]=0
    a[a[:,:,3]<19]=0
    return Image.fromarray(a)

def dipped_chest(item,face,f,slot):
    # Material swatches of the approved Pug Idle artwork, fit to separate Run
    # landmarks and cut under this Run face and feet. No body pixels copied.
    if slot=='collar':
        return pug.collar(item,face,{'neck':f['neck']})
    src=art.tight(pug.band(item,face) if slot=='band' else pug.vest(face))
    return art.warp(src,f[slot])

def paint(item,dog,d,f):
    slot=art.IDSLOT[item]
    if slot=='paws':
        res=Image.new('RGBA',(S,S))
        # Far paws before near paws. Source coordinates trace ankle/toe direction.
        for paw in f['paws']:
            layer=movement.on_paw(item,d,paw[:6],far=paw[6]=='far')
            res.alpha_composite(clip(layer,dog,f,'paws'))
        return res
    if d in ('left','right'):
        mat=art.source_item(item)
        if d=='left':mat=ImageOps.mirror(mat)
        q=f[slot]
        layer=art.warp(mat,q)
    else:
        layer=dipped_chest(item,d,f,slot)
    return clip(layer,dog,f,slot)

def export():
    c=canonical(); base=Image.open(BASE).convert('RGBA')
    assert base.size==(512,512) and LANDMARKS['identity']=='pug' and LANDMARKS['ownerRosterIndex']==14
    cadence=[f['ms'] for f in c['frames'][:4]]
    assert all([f['ms'] for f in c['frames'][i*4:(i+1)*4]]==cadence for i in range(4))
    m={'version':1,'identity':'pug','saveOwner':'pug','ownerId':'pug','ownerRosterIndex':14,
       'age':'adult','action':'run','loop':True,'directions':DIRS,'cell':[S,S],
       'attachmentOrigin':[0,0],'pivot':None,'frameMs':cadence,'paintOrder':PAINT,
       'reference':{'src':'../run/pug.webp','sha256':BODY,'scope':c['scope'],'upstream':c['asset']['source']},
       'sourceSHA256':BODY,'frames':c['frames'],
       'auditedWebFrames':'Existing stock yard drives its Run crop by walked distance. Native milliseconds preserve the canonical source manifest; overlays use the exact pose index, no extra timer or pivot.', 'items':{}}
    OUT.mkdir(parents=True,exist_ok=True)
    for name in art.ITEMS:
        atlas=Image.new('RGBA',base.size)
        for row,d in enumerate(DIRS):
            for j,f in enumerate(POINTS[d]):
                pos=(j*S,row*S); r=(*pos,pos[0]+S,pos[1]+S)
                a=paint(name,base.crop(r),d,f)
                assert a.getbbox(), (name,d,j)
                atlas.paste(a,pos)
        output=OUT/(name+'.png')
        atlas.save(output,optimize=True)
        m['items'][name]={'slot':art.IDSLOT[name],'file':output.name,'sha256':art.sha(output)}
    (OUT/'manifest.json').write_text(json.dumps(m,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__':export()
