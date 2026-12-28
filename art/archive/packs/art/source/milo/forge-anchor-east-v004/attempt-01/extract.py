"""Key raw input with pinned Forge; use one camera transform for all cells.
Keep authored canon head / torso pixels; new limb pixels are the model's actual drawing,
not a mirrored/stretched/interpolated pose. Source endpoint images never modified.
"""
from PIL import Image
import numpy as np, json,hashlib
from forge import remove_bg_magenta
from pathlib import Path
D=Path(__file__).resolve().parent
r=Image.open(D/'raw-full.png').convert('RGBA')
k=remove_bg_magenta(r)
S=r.width/1024
out=[]
for i in range(4):
 x,y=(i%2)*r.width/2,(i//2)*r.height/2
 # original guide = scaled 384 from 256 within 512 cell at (64,64)
 b=[x+64*S,y+64*S,x+448*S,y+448*S]
 p=k.transform((256,256),Image.Transform.EXTENT,b,Image.Resampling.NEAREST).convert('RGBA')
 a=np.array(p);a[a[:,:,3]==0]=0
 p=Image.fromarray(a);p.save(D/f'keyed-{i}.png')
 if i not in (1,2):continue
 c=np.array(Image.open(D/f'canon{int(i==2)}.png').convert('RGBA'))
 # Limit edit to lower limb region. Choose local joint boundaries;
 # no operation changes coordinates of any retained source pixel.
 Y,X=np.indices((256,256))
 region=((X<104)&(Y>=204))|((X>=104)&(Y>=196))
 final=np.where(region[...,None],a,c); final[final[:,:,3]==0]=0
 im=Image.fromarray(final);im.save(D/f'pose-{i}.png');out.append(im)
 print(i,p.getbbox(),im.getbbox(),'changed outside mask',np.any(final[~region]!=c[~region]) if not np.any(c[~region,3]==0) else np.any(final[~region & (c[:,:,3]>0)]!=c[~region & (c[:,:,3]>0)]))
# safe real image contact sheet, no newly drawn art.
all=[Image.open(D/'canon0.png')]+out+[Image.open(D/'canon1.png')]
sheet=Image.new('RGB',(1024,256),(80,102,101))
for i,im in enumerate(all):sheet.paste(im,(256*i,0),im)
sheet.save(D/'contact.png')
