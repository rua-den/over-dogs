from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import binary_erosion
D=Path(__file__).resolve().parent
frames=[Image.open(D/f'canon0.png')]
for i in (1,2):
 a=np.array(Image.open(D/f'keyed-{i}.png').convert('RGBA'))
 c=np.array(Image.open(D/f'canon{int(i==2)}.png').convert('RGBA'))
 Y,X=np.indices((256,256));mask=((X<104)&(Y>=204))|((X>=104)&(Y>=196))|((X>=162)&(Y>=179))
 R,G,B,A=a.astype(int).transpose(2,0,1)
 edge=(A>0)&~binary_erosion(A>0,iterations=2)
 purple=edge&(R-G>18)&(B-G>16)
 # Neutralize chroma spill in generated edge outline only; lock source alpha.
 a[purple,0]=np.minimum(a[purple,0],G[purple]+8)
 a[purple,2]=np.minimum(a[purple,2],G[purple]+4)
 final=np.where(mask[...,None],a,c)
 im=Image.fromarray(final); im.save(D/f'final-{i}.png')
 print(i,purple[mask].sum(), 'protected equal', np.array_equal(final[~mask],c[~mask]))
 frames.append(im)
frames.append(Image.open(D/'canon1.png'))
board=Image.new('RGB',(1024,256),(80,102,101))
for i,im in enumerate(frames):board.paste(im,(i*256,0),im)
board.save(D/'final-board.png')
