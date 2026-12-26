"""Pin imagegen's original 384x384 canvas. Key and clean the background only.
No horizontal symmetry, warping, or painted-by-code pixels. Alpha from Forge.
"""
from PIL import Image
from pathlib import Path
import hashlib,numpy as np,json,sys
from scipy.ndimage import binary_erosion
D=Path(__file__).resolve().parent
sys.path.insert(0,str(D.parent))
from forge import remove_bg_magenta
r=Image.open(D/'raw.png').convert('RGBA'); assert r.width==r.height
k=remove_bg_magenta(r); s=r.width/384.; b=(64*s,64*s,320*s,320*s)
im=k.transform((256,256),Image.Transform.EXTENT,b,Image.Resampling.NEAREST);a=np.array(im.convert('RGBA'))
R,G,B,A=a.astype(int).transpose(2,0,1)
edge=(A>0)&~binary_erosion(A>0,iterations=2);pink=edge&(R-G>18)&(B-G>16)
a[pink,0]=np.minimum(a[pink,0],G[pink]+8);a[pink,2]=np.minimum(a[pink,2],G[pink]+4)
a[A==0]=0; im=Image.fromarray(a);im.save(D/'mid50.png')
F=[Image.open(D.parent/'canon0.png').convert('RGBA'),im,Image.open(D.parent/'canon1.png').convert('RGBA')]
out=Image.new('RGB',(3*256,256),(87,108,104))
for i,f in enumerate(F):out.paste(f,(i*256,0),f)
out.save(D/'board.png')
def mask(f,n):return np.array(f.resize((n,n),Image.Resampling.NEAREST))[...,3]>=96
def diff(a,b):return int((a!=b).sum())
metrics={}
for n in [32,48,64,256]:
 a,b,c=[mask(f,n) for f in F];metrics[n]={'t0_t50':diff(a,b),'t50_t100':diff(b,c),'t0_t100':diff(a,c)}
print('raw',hashlib.sha256((D/'raw.png').read_bytes()).hexdigest(),'cell',hashlib.sha256((D/'mid50.png').read_bytes()).hexdigest(),'bbox',[x.getbbox() for x in F], 'edge cleanup',int(pink.sum()),metrics)
(D/'metrics.json').write_text(json.dumps(metrics,indent=2)+'\n')
