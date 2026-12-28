from PIL import Image,ImageDraw
from pathlib import Path
import json,hashlib
here=Path(__file__).resolve().parent
r=here.parent/'references'
frames=[Image.open(r/x).convert('RGBA') for x in ['milo-e-idle-0.png','milo-e-run-0.png','milo-e-run-1.png','milo-e-run-2.png','milo-e-run-3.png']]
atlas=Image.open(here.parent/'attempt-02/polish/Milo-E-Run12-edge-despill.png')
# Compare release/push/suspension, gather and contact. Existing reference first.
idx=[8,11,2,4,5]
canvas=Image.new('RGB',(5*256,620),'#f5e9d1');d=ImageDraw.Draw(canvas)
d.text((12,6),'GOAL / CANON FIRST — SAME 256 px CELLS; ONLY E RUN POSE REPAIR',fill='#17262c')
for i,f in enumerate(frames):
 x=i*256;canvas.paste(f,(x,36),f);d.line((x+4,36+238,x+252,36+238), fill='#487d77');d.text((x+8,24),['Canonical idle][','Canon stretch][','Canon contact][','Canon gather][','Canon standing-like gather]['][i].replace('][',''),fill='#17262c')
for i,k in enumerate(idx):
 x=(k%4)*256;y=(k//4)*256;f=atlas.crop((x,y,x+256,y+256))
 canvas.paste(f,(i*256,326),f);d.line((i*256+4,326+238,i*256+252,326+238),fill='#487d77')
 d.text((i*256+8,314),f'WIP frame {k+1} — NOT canon',fill='#17262c')
d.text((12,295),'Keep head/stripe/ears/short body from TOP. Do not retain WIP proportion/coat drifting.',fill='#17262c')
d.text((12,595),'Line is canonical foot-root y238. Reference comparison only; no new artwork or sprite generation.',fill='#17262c')
canvas.save(here/'goal-plate.png')
print([(f.getbbox()) for f in frames])
