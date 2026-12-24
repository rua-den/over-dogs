"""Register the two Basenji W recovery poses and compare all three seam transitions."""
from pathlib import Path
import hashlib,json,sys,statistics
from PIL import Image
import numpy as np
R=Path(__file__).resolve().parent; H=R.parent
sys.path.insert(0,str(H.parent.parent/'vang-run8-v1'))
from pack import bbox_art
def dig(x):return hashlib.sha256(x).hexdigest()
def mask(im):return np.array(im.resize((48,48),Image.Resampling.NEAREST).getchannel('A'))>0
def curve(fs):
 m=[mask(v) for v in fs];return [round(100*(a^b).sum()/(a|b).sum(),1) for a,b in zip(m,m[1:]+m[:1])]
a=Image.open(H/'atlas/w.png').convert('RGBA'); raw=Image.open(R/'master.png').convert('RGBA'); w,h=raw.size; ref=H/'masters/w.png'
old=[a.crop((i*128,0,(i+1)*128,128)) for i in range(12)];new=[i.copy() for i in old]
crops=[];boxes=[]
for i in range(2):
 off=round(w*i/2);cell=raw.crop((off,0,round(w*(i+1)/2),h)); cr,bt,s=bbox_art(cell); assert s<.1 and min(bt[0],bt[1],cell.width-bt[2],h-bt[3])>2
 crops.append(cr);boxes.append([off+bt[0],bt[1],off+bt[2],bt[3]])
# Uniform source scale across both new poses based on the width of the previous + next old silhouette.
scale=statistics.median(old[k].getchannel('A').getbbox()[2]-old[k].getchannel('A').getbbox()[0] for k in (9,0))/statistics.median(cr.width for cr in crops)
for k,cr in enumerate(crops):
 wh=tuple(round(v*scale) for v in cr.size);out=Image.new('RGBA',(128,128));out.paste(cr.resize(wh,Image.Resampling.NEAREST),(64-wh[0]//2,116-wh[1]));new[10+k]=out
strip=a.copy()
for i in range(12):strip.paste(new[i],(128*i,0))
strip.save(R/'w.png',optimize=True)
board=Image.new('RGBA',(48*12,48*2))
for j,fs in enumerate([old,new]):
 for i,im in enumerate(fs):board.paste(im.resize((48,48),Image.Resampling.NEAREST),(48*i,48*j))
board.save(R/'before-after48.png',optimize=True)
def result(fs):return {'cyclic_silhouette48':curve(fs),'sha256_rgba128':[dig(x.tobytes()) for x in fs],'sha256_rgba48':[dig(x.resize((48,48),Image.Resampling.NEAREST).tobytes()) for x in fs]}
M={'source_commit':'d94b47ec0ac15cd9efe3760a0e200fc7d14715a7','heading':'w','patch_indices_1based':[11,12],'reference_sha256':dig(ref.read_bytes()),'raw_sha256':dig((R/'master.png').read_bytes()),'atlas_sha256':dig((R/'w.png').read_bytes()),'source_boxes':boxes,'uniform_scale':scale,'pivot':[64,116],'timings_ms':json.loads((H/'manifest.json').read_text())['timings_ms'],'old':result(old),'new':result(new)}
assert [i+1 for i in range(12) if M['old']['sha256_rgba128'][i]!=M['new']['sha256_rgba128'][i]]==[11,12]
assert len(set(M['new']['sha256_rgba128']))==12 and len(set(M['new']['sha256_rgba48']))==12
assert len(set(M['new']['sha256_rgba128']+[v['sha256_rgba128'] for d,rec in json.loads((H/'manifest.json').read_text())['directions'].items() if d!='w' for v in rec['frames']]))==96
(R/'qc.json').write_text(json.dumps(M,indent=2)+'\n')
print('W deltas 10→11,11→12,12→1 old',M['old']['cyclic_silhouette48'][9:],'new',M['new']['cyclic_silhouette48'][9:])
