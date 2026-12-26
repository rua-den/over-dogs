from pathlib import Path
from PIL import Image
D=Path(__file__).resolve().parent
g=Image.new('RGB',(1024,1024),(255,0,255))
for i,k in enumerate([0,0,1,1]):
 im=Image.open(D/f'canon{k}.png').convert('RGBA').resize((384,384),Image.Resampling.NEAREST)
 g.paste(im,(i%2*512+64,i//2*512+64),im)
g.save(D/'guide.png')
