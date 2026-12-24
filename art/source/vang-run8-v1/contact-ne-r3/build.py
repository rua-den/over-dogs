"""Compare an actual two-pose repaint to R2. Do not export over any game body."""
from pathlib import Path
import sys,json,statistics,importlib.util
from PIL import Image
R=Path(__file__).resolve().parent; B=R.parent; PRE=B/'contact-r2'
spec=importlib.util.spec_from_file_location('source_r2',PRE/'build.py');f=importlib.util.module_from_spec(spec);spec.loader.exec_module(f)
base=f.face(PRE/'atlas/ne.png');raw=f.face(R/'master.png');w,h=raw.size
old=[f.rect(base,i) for i in range(12)];new=old.copy();crops=[];boxes=[]
for k in range(2):
 a=round(k*w/2);b=round((k+1)*w/2);c,bbox,second=f.bbox_art(raw.crop((a,0,b,h)));assert min(bbox[0],bbox[1],b-a-bbox[2],h-bbox[3])>2 and second<.1;crops.append(c);boxes.append([a+bbox[0],bbox[1],a+bbox[2],bbox[3]])
neighbor=[old[i].getchannel('A').getbbox() for i in [6,9]]
scale=statistics.median(b[3]-b[1] for b in neighbor)/statistics.median(c.height for c in crops)
for i,c in zip([7,8],crops):
 wh=tuple(round(v*scale) for v in c.size);x=64-wh[0]//2;y=119-wh[1]-f.LIFT[i];assert min(x,y,128-x-wh[0],128-y-wh[1])>0
 im=Image.new('RGBA',(128,128));im.paste(c.resize(wh,Image.Resampling.NEAREST),(x,y));new[i]=im
at=base.copy();proof=Image.new('RGBA',(576,96))
for i,im in enumerate(new):
 at.paste(im,(i*128,0));proof.paste(f.actual(old[i]),(i*48,0));proof.paste(f.actual(im),(i*48,48))
at.save(R/'ne.png',optimize=True);proof.save(R/'before-after48.png',optimize=True)
changed=[i+1 for i in range(12) if new[i].tobytes()!=old[i].tobytes()];assert changed==[8,9]
atlas=[f.rect(f.face(a),i) for a in (PRE/'atlas').glob('*.png') if a.stem!='ne' for i in range(12)]+new
assert len({f.sha(v.tobytes()) for v in atlas})==96 and len({f.sha(f.actual(v).tobytes()) for v in atlas})==96
m={'baseline':'23dc3ca728c5f2c7c3e5cc24ecf98b12700d4b35','changed_1based':changed,'unchanged_r2_positions':94,'source_sha256':f.fd(R/'master.png'),'reference_sha256':f.fd(B/'masters/ne.png'),'source_boxes':boxes,'scale':scale,'pivot':[64,119],'clock_ms':[30]*12,'old_mask48':f.diffs(old),'new_mask48':f.diffs(new),'sha256_rgba128':[f.sha(x.tobytes()) for x in new],'sha256_rgba48':[f.sha(f.actual(x).tobytes()) for x in new],'atlas_sha256':f.fd(R/'ne.png'),'collar_centroid_oldnew':[[f.collar(old[i]),f.collar(new[i])] for i in (7,8)]}
(R/'qc.json').write_text(json.dumps(m,indent=2)+'\n');print('NE7→8,8→9,9→10',m['old_mask48'][6:9],'→',m['new_mask48'][6:9])
