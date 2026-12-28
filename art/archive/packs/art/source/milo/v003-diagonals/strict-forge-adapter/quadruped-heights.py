import sys
sys.path.insert(0,'../forge-official/skills/generate2dsprite/scripts')
import forge_pixelgrid as pg
import pixel_look as pl
from PIL import Image
import numpy as np, json
from pathlib import Path
read=lambda f:np.asarray(Image.open(f).convert('RGBA'))
master=read('../diag-pilot/ask-sw/master.png')
r=pl._reach(master)
print("Shared front-column reach",r)
def analyze(label,a):
 box=Image.fromarray(a).getbbox()
 feet=pg.boots(a)
 human=pl.body_height(a,feet,r)
 return dict(direction=label,size=list(a.shape[:2][::-1]),gross_height=box[3]-box[1],gross_width=box[2]-box[0],feet=[float(v) for v in feet],body_column_height=human,reach=r)
rows=[]
for d,filename in [('S','front'),('E','east'),('N','back'),('W','west')]:
 ruler=Image.open('../diag-pilot/'+filename+'-ruler.png').convert('RGBA'); rows.append(analyze(d,np.asarray(ruler.crop(ruler.getbbox()))))
for d in ('se','ne','sw','nw'):
 f=Path('readback-'+d+'/milo-'+d+'.png')
 if f.is_file(): rows.append(analyze(d.upper(),read(f)))
print(json.dumps(rows,indent=2));Path('quadruped-heights.json').write_text(json.dumps(rows,indent=2)+'\n')
