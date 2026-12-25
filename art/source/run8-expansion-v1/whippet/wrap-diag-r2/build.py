"""Register separately painted NE and SE poses 11–12; paired before/after evidence."""
from pathlib import Path
import hashlib,json,statistics,sys
from PIL import Image
import numpy as np
R=Path(__file__).resolve().parent;H=R.parent
sys.path.insert(0,str(H.parent.parent/'vang-run8-v1'))
from pack import bbox_art
def h(data):return hashlib.sha256(data).hexdigest()
def small(im):return im.resize((48,48),Image.Resampling.NEAREST)
def describe(fs):
 m=[np.asarray(small(f).getchannel('A'))>0 for f in fs];curve=[round(float(100*(a^b).sum()/(a|b).sum()),1) for a,b in zip(m,m[1:]+m[:1])]
 return {'mask48':curve,'sha256_rgba128':[h(f.tobytes()) for f in fs],'sha256_rgba48':[h(small(f).tobytes()) for f in fs]}
m=json.loads((H/'manifest.json').read_text());report={'source_commit':'3ec6aed5c423904de72f368718b9717f983a752c','frozen_1based':[1,2,3,4,5,6,7,8,9,10],'pivot':m['pivot'],'timings_ms':m['timings_ms'],'directions':{}};board=Image.new('RGBA',(576,192))
for j,d in enumerate(['ne','se']):
 atlas=Image.open(H/'atlas'/(d+'.png')).convert('RGBA');raw=Image.open(R/(d+'-master.png')).convert('RGBA');w,hg=raw.size
 old=[atlas.crop((128*i,0,128*(i+1),128)) for i in range(12)]; new=old.copy();cc=[];boxes=[]
 for k in range(2):
  x=round(w*k/2);cell=raw.crop((x,0,round(w*(k+1)/2),hg));crop,bb,stray=bbox_art(cell);assert stray<.1 and min(bb[0],bb[1],cell.width-bb[2],cell.height-bb[3])>2
  cc.append(crop);boxes.append([x+bb[0],bb[1],x+bb[2],bb[3]])
 # One isotropic scale for both poses, referencing their two fixed temporal neighbours.
 dims=[f.getchannel('A').getbbox() for f in (old[9],old[0])]
 scale=statistics.median(b[3]-b[1] for b in dims)/statistics.median(c.height for c in cc)
 for k,c in enumerate(cc):
  wh=tuple(round(v*scale) for v in c.size);x=64-wh[0]//2;y=116-wh[1];assert min(x,y,128-x-wh[0],128-y-wh[1])>0
  out=Image.new('RGBA',(128,128));out.paste(c.resize(wh,Image.Resampling.NEAREST),(x,y));new[k+10]=out
 strip=atlas.copy()
 for k,f in enumerate(new):strip.paste(f,(128*k,0))
 strip.save(R/(d+'.png'),optimize=True);before=describe(old);after=describe(new)
 assert [i+1 for i in range(12) if before['sha256_rgba128'][i]!=after['sha256_rgba128'][i]]==[11,12]
 assert len(set(after['sha256_rgba128']))==12 and len(set(after['sha256_rgba48']))==12
 for k,seq in enumerate((old,new)):
  for i,im in enumerate(seq):board.paste(small(im),(48*i,48*(2*j+k)))
 report['directions'][d]={'reference_sha256':h((H/'masters'/(d+'.png')).read_bytes()),'raw_sha256':h((R/(d+'-master.png')).read_bytes()),'atlas_sha256':h((R/(d+'.png')).read_bytes()),'source_boxes':boxes,'uniform_scale':scale,'old':before,'new':after}
 print(d,'10→11,11→12,12→1',before['mask48'][9:],'→',after['mask48'][9:])
board.save(R/'before-after48.png',optimize=True);(R/'qc.json').write_text(json.dumps(report,indent=2)+'\n')
