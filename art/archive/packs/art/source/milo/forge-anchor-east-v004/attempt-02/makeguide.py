from PIL import Image,ImageDraw
from pathlib import Path
D=Path(__file__).resolve().parent
ims=[Image.open(D.parent/f'canon{i}.png').convert('RGBA') for i in (0,1)]
def centered(a):
 b=Image.new('RGB',(384,384),(255,0,255));b.paste(a,(64,64),a);return b
im=centered(ims[0]);im=im.resize((768,768),Image.Resampling.NEAREST); im.save(D/'edit.png')
# Geometry targets shown as overlay on existing canon, not original/generated motion art
g=centered(ims[0]);d=ImageDraw.Draw(g)
for x,y,r,color in [(166,207,3,'yellow'),(204,213,3,'cyan'),(154,221,3,'lime'),(51,224,3,'white')]:
 x+=64;y+=64;d.ellipse((x-r,y-r,x+r,y+r),outline=color,width=1)
g.resize((768,768),Image.Resampling.NEAREST).save(D/'target.png')
centered(ims[1]).resize((768,768),Image.Resampling.NEAREST).save(D/'next.png')
