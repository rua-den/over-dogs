import numpy as np, sys,time
from PIL import Image
from pathlib import Path
from exact import place,install
sys.path.insert(0,'../forge-official/skills/generate2dsprite/scripts')
import forge_pixelgrid as pg
old=pg._place_ruler
original=np.asarray(Image.open('../od-forge/art/source/milo/v003-forge-pilot/ask-se/master.png').convert('RGBA'))
raw=np.asarray(Image.open('../od-forge/art/source/milo/v003-forge-pilot/attempt-02/generated.png').convert('RGB'),dtype=np.float32)
def compare(rgb,ruler,sizes,shifts,at):
 t=time.monotonic(); expected=old(rgb,ruler,sizes,shifts,at); t1=time.monotonic()
 got=place(rgb,ruler,sizes,shifts,at,equal_threshold=pg.EQUAL); t2=time.monotonic()
 assert got==expected,(expected,got)
 print('EXACT',expected,'original',round(t1-t,3),'adapter',round(t2-t1,3),flush=True)
# Actual high-color Milo patches from matching ruler/raw canvas (not synthetic recoloring).
for y,x in [(0,0),(20,30),(45,20),(60,40),(90,50)]:
 r=original[y:y+10,x:x+12]
 if not (r[...,3]>0).any(): continue
 # crop generated left image around patch to keep original allocation bounded
 at=(7+x,9+y)
 left,top=(at[0]-3)*8,(at[1]-3)*8
 img=raw[top:top+160,left:left+160]
 compare(img,r,[7.8,8.,8.2],np.arange(-6.,7.,2.),(3,3))
# Test clipping, ties, arbitrary float intermediate color values and shift order
rng=np.random.default_rng(695)
for idx in range(20):
 rgb=rng.integers(0,256,size=(43,47,3)).astype(np.float32)
 r=rng.integers(0,256,size=(6,7,4),dtype=np.uint8)
 r[...,3]=rng.choice([0,255],size=r.shape[:2])
 if idx%3==0: rgb[:]=90; r[:,:,:3]=90
 compare(rgb,r,[3.1,4.0,4.6],np.array([-4.,0,3]),(-1,0))
print('Validated original-vs-adapter exact tuples in all fixtures',flush=True)
t=time.monotonic(); install(pg); fit=pg.fit_lattice(raw,original,8.,(7,9));print('FULL REAL SE strict untouched fit:',fit,'seconds',round(time.monotonic()-t,3),flush=True)
