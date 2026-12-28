from pathlib import Path
from PIL import Image
import numpy as np, hashlib,json,argparse
parser=argparse.ArgumentParser(description='Deterministic source-only Cua San Ho atlas normalization (Pillow 13.0.0, NumPy). No generated or altered poses.')
parser.add_argument('raw',type=Path);parser.add_argument('output',type=Path); args=parser.parse_args();raw=args.raw;output=args.output
assert not output.exists(), 'Choose a new output path'
output.parent.mkdir(parents=True,exist_ok=True)
def digest(data):return hashlib.sha256(data).hexdigest()
assert digest(raw.read_bytes())=='b4732575fb1e5add59815aaca4976049bf5423277da03cdb8f4a7c29c7c8755c'
im=Image.open(raw); assert im.mode=='RGBA' and im.size==(887,1774)
source=np.array(im); aspect_scale=.285; atlas=Image.new('RGBA',(256,512)); info=[]
def bbox(arr,cut):
 ys,xs=np.where(arr>=cut);return [int(xs.min()),int(ys.min()),int(xs.max()+1),int(ys.max()+1)]
for i,d in enumerate(('down','left','right','up')):
 cells=[]; boxes=[]
 for j in range(2):
  a=source[round(i*1774/4):round((i+1)*1774/4),round(j*887/2):round((j+1)*887/2)].copy();a[a[:,:,3]<16]=0;cells.append(a);boxes.append(bbox(a[:,:,3],32))
 # Fixed within each pose pair. Align pair-relative unscaled local x and lowest planted boundary, not individual contours.
 px=sum((b[0]+b[2])/2 for b in boxes)/2; py=max(b[3] for b in boxes); half=64/aspect_scale; floor=119/aspect_scale
 for j,a in enumerate(cells):
  p=512;padded=Image.new('RGBA',(a.shape[1]+p*2,a.shape[0]+p*2));padded.paste(Image.fromarray(a),(p,p));sourcebox=(p+px-half,p+py-floor,p+px+half,p+py+(128-119)/aspect_scale)
  cel=padded.convert('RGBa').resize((128,128),Image.Resampling.LANCZOS,box=sourcebox).convert('RGBA');out=np.array(cel);out[out[:,:,3]<8]=0;cel=Image.fromarray(out);atlas.paste(cel,(128*j,i*128));b=bbox(out[:,:,3],32);allb=bbox(out[:,:,3],1);assert all(5<=x<=123 for x in allb);assert b[3]-1 in (118,119);assert (65 if i in (1,2) else 85)<=b[2]-b[0]<=(85 if i in (1,2) else 100);assert 40<=b[3]-b[1]<=62;assert not np.any(out[:,:,:3][out[:,:,3]==0]);info.append(dict(direction=d,frame=j,ms=(480,420)[j],source_cell_bbox_a32=boxes[j],source_pair_registration=[px,py],out_bbox_a32=b,out_bbox_a1=allb,sha256_rgba=digest(out.tobytes())))
assert len({r['sha256_rgba'] for r in info})==8
atlas.save(output,compress_level=9); metadata=dict(source_git='ebf6a80f166e9f9cab749d05142ac5633bb92f9a',source_path='art/source/foes/cua-san-ho-2026-12-28/imagegen-raw.png',source_hash=digest(raw.read_bytes()),scale=aspect_scale,dimensions=[256,512],pivot=[64,119],bbox_convention='half open',algorithm='uniform alpha<16 input; pair-shared x midpoint and ground, premultiplied RGBA LANCZOS in square float sample box; uniform post-alpha<8 clears kernel noise; no flips, paint, per-pose scaling or synth',frames=info,sha256_png=digest(output.read_bytes()))
(output.with_suffix('.fit.json')).write_text(json.dumps(metadata,indent=2)+'\n');print(metadata['sha256_png']);print([(r['direction'],r['frame'],r['out_bbox_a32'],r['out_bbox_a1']) for r in info]);
