#!/usr/bin/env python3
"""Pack existing ImageGen art; never draw poses, flip directions, or invent animation."""
import argparse, hashlib, json, statistics
from pathlib import Path
from PIL import Image
import numpy as np
from scipy import ndimage

ROOT=Path(__file__).resolve().parent
BASE='046638d9c94c955a07004aab248fcaf8ee830859'
REFERENCE='game/assets/sprites/vang-battle_run.png'
DIRECTIONS=['s','sw','w','nw','n','ne','e','se']
PIVOT=[64,119]
LIFT=[3,1,0,0,1,4,5,3,0,0,3,6]
def digest(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def write(p,obj): p.write_text(json.dumps(obj,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def bbox_art(im):
    a=np.array(im.getchannel("A")); mask=a>=112; cc,n=ndimage.label(mask,structure=np.ones((3,3)))
    if not n: raise ValueError('empty sprite slot')
    counts=np.bincount(cc.ravel()); counts[0]=0; order=np.argsort(counts)[::-1]; peak=counts[order[0]]
    if peak < 100: raise ValueError('no distinct foreground')
    keep=np.isin(cc,[i for i in order if counts[i]>=max(15,peak*.0015)])
    # Preserve components like detached tag if they are part of this painted pose;
    # flag a second large component and original edge contacts instead of cropping it silently.
    y,x=np.where(keep); bounds=int(x.min()),int(y.min()),int(x.max()+1),int(y.max()+1)
    im=im.copy(); im.putalpha(Image.fromarray(np.uint8(keep)*255))
    return im.crop(bounds),bounds,round(counts[order[1]]/peak,3) if len(order)>2 else 0
def atlas(direction):
    state=json.loads((ROOT/'review-state.json').read_text()).get(direction,{'master':direction+'.png','decision':'UNREVIEWED','note':''})
    master=ROOT/'masters'/state['master']; im=Image.open(master).convert('RGBA'); w,h=im.size
    cells=[]
    for i in range(12):
        x=i%4;y=i//4; box=(round(x*w/4),round(y*h/3),round((x+1)*w/4),round((y+1)*h/3))
        crop,bounds,secondary=bbox_art(im.crop(box)); touched=[k for k,v in enumerate((bounds[0],bounds[1],box[2]-box[0]-bounds[2],box[3]-box[1]-bounds[3])) if v<2]
        cells.append((crop,bounds,secondary,touched))
    # One sampling scale per facing, never per-frame stretching. Wide diagonal and side
    # poses follow the old 99 px ceiling; median head-to-toe distance stays near v1.
    scale=min(84/statistics.median(c[0].height for c in cells),103/max(c[0].width for c in cells),97/max(c[0].height for c in cells))
    out=Image.new('RGBA',(128*12,128)); frames=[]; mini=Image.new('RGBA',(48*4,48*3))
    for i,(crop,bounds,secondary,touched) in enumerate(cells):
        sz=tuple(max(1,round(v*scale)) for v in crop.size); thumb=crop.resize(sz,Image.Resampling.NEAREST)
        left=64-sz[0]//2; top=119-sz[1]-LIFT[i]; frame=Image.new('RGBA',(128,128));frame.paste(thumb,(left,top));out.paste(frame,(128*i,0))
        icon=frame.resize((48,48),Image.Resampling.NEAREST);mini.paste(icon,((i%4)*48,(i//4)*48))
        frames.append({'index':i,'source_slot':i,'source_local_bounds':bounds,'secondary_ratio':secondary,'near_cell_edges':touched,
          'alpha_bounds':frame.getchannel('A').getbbox(),'sha256_rgba':hashlib.sha256(frame.tobytes()).hexdigest(),
          'actual48_sha256_rgba':hashlib.sha256(icon.tobytes()).hexdigest(),'duration_ms':30,'lift_px':LIFT[i]})
    if len({f['sha256_rgba'] for f in frames})!=12: raise ValueError('identical decoded poses '+direction)
    dst=ROOT/'atlas'/f'{direction}.png';out.save(dst,optimize=True);mini.save(ROOT/'proof'/f'{direction}-actual48.png',optimize=True)
    return {'art_decision':state['decision'],'review_note':state['note'],'source':'masters/'+master.name,'source_sha256':digest(master),'source_px':[w,h],'atlas':'atlas/'+dst.name,
       'atlas_sha256':digest(dst),'pixel_scale':round(scale,6),'frame_px':[128,128],'pivot':PIVOT,'loop_ms':360,'frames':frames}
def resource(ds):
    s=[f'[gd_resource type="SpriteFrames" load_steps={1+13*len(ds)} format=3]','']
    for d in ds:s.append(f'[ext_resource type="Texture2D" path="res://atlas/{d}.png" id="A_{d}"]')
    s.append('')
    for d in ds:
        for i in range(12):s+= [f'[sub_resource type="AtlasTexture" id="{d}_{i}"]',f'atlas = ExtResource("A_{d}")',f'region = Rect2({128*i}, 0, 128, 128)','']
    block=[]
    for d in ds:
        fs=', '.join('{"duration": 1.0, "texture": SubResource("%s_%d")}'%(d,i) for i in range(12))
        block.append('{"frames": ['+fs+'], "loop": true, "name": &"run_'+d+'", "speed": 33.3333333333333}')
    (ROOT/'sample.tres').write_text('\n'.join(s+['[resource]','animations = ['+',\n'.join(block)+']','']))
def main():
    ap=argparse.ArgumentParser(); ap.add_argument('directions',nargs='+',choices=DIRECTIONS); args=ap.parse_args(); ds=[d for d in DIRECTIONS if d in args.directions]
    for folder in ('atlas','proof'): (ROOT/folder).mkdir(exist_ok=True)
    ref=ROOT.parents[2]/REFERENCE
    result={'id':'vang-juvenile-run8-v1','status':'PRIVATE_CANDIDATE_NOT_RUNTIME','base':BASE,'identity_ref':REFERENCE,
       'identity_ref_sha256':digest(ref),'source_method':'independent transparent ImageGen painted direction boards; threshold/registration/nearest export only','format':'row-major masters 4x3; single-row horizontal atlas; 12 authored cells; 360ms loop','facing_order':ds,'directions':{d:atlas(d) for d in ds}}
    write(ROOT/'manifest.json',result); (ROOT/'gallery-data.js').write_text('window.VANG_REVIEW='+json.dumps(result,ensure_ascii=False)+';\n',encoding='utf-8');resource(ds)
if __name__=='__main__': main()

