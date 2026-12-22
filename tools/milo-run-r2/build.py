"""Package one gallery review atlas from four independently authored raster source rows.
No synthesized, mirrored or duplicated frames; no runtime animation logic.
"""
from pathlib import Path
from PIL import Image
P=Path(__file__).resolve().parent
build=Image.new('P',(768,512),0)
for r in range(4):
 with Image.open(P/f'frame-row-{r}.png') as p:
  assert p.mode=='P' and p.size==(768,128) and p.info.get('transparency')==0
  if r==0: palette=p.getpalette();build.putpalette(palette)
  assert palette==p.getpalette()
  build.paste(p,(0,r*128))
target=P.parents[1]/'prototypes/p0a5-04/art/run-v2/milo.png'
target.parent.mkdir(parents=True,exist_ok=True)
build.save(target,optimize=True,transparency=0)
