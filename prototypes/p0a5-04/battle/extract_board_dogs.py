from pathlib import Path
from PIL import Image, ImageChops
import argparse
p=argparse.ArgumentParser()
p.add_argument('source', type=Path, help='baseline p0a5-03 directory from c4ef6c4')
p.add_argument('out', type=Path)
args=p.parse_args()
args.out.mkdir(parents=True, exist_ok=True)
pack=Image.open(args.source/'pack.png').convert('RGBA')
cells=[('vang',0,14,263),('golden',1,293,520),('pembroke',2,540,750),('husky',3,763,1008),('collie',4,1024,1249),('beagle',5,1264,1519)]
art=[(name,pack.crop((12,y0,254,y1))) for name,_,y0,y1 in cells]
milo=Image.open(args.source/'milo256.png').convert('RGBA')
art.append(('cardigan',milo.crop((0,512,256,768))))
for name,im in art:
    # Ignore faint outer Alpha from original generation. Pixel center and foot are normalized
    # to one 64px cell for this board only; do not change baseline atlas or palette.
    alpha=im.getchannel('A')
    strong=alpha.point(lambda a: 255 if a>=110 else 0)
    bbox=strong.getbbox()
    assert bbox, name
    im=im.crop(bbox)
    im.thumbnail((58,51), Image.Resampling.LANCZOS)
    out=Image.new('RGBA',(64,64))
    out.alpha_composite(im,((64-im.width)//2,59-im.height))
    assert out.getpixel((0,0))[-1]==0
    assert out.getchannel('A').getbbox()
    out.save(args.out/f'dog-{name}.png',optimize=True)

