"""Rebuild browser and Godot assets from the two retained original ImageGen masters (Pillow)."""
from pathlib import Path
import json, hashlib
from PIL import Image
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
PLAY=ROOT/'prototypes/p0a5-04'
ART=PLAY/'art'
def run():
    master=Image.open(HERE/'kiln-master.png')
    ground=master.convert('RGB').resize((640,640),Image.Resampling.LANCZOS)
    plate=ART/'generated-yard/san-lo-gom.webp'
    ground.save(plate,quality=88,method=6)
    master=Image.open(HERE/'crab-master.png').convert('RGB')
    w,h=master.size
    frames=[]
    for row in range(4):
        poses=[]
        for col in range(2):
            part=master.crop((round(col*w/2),round(row*h/4),round((col+1)*w/2),round((row+1)*h/4))).convert('RGBA')
            # Deliberately hard alpha for the nearest-filter game sprite, no magenta fringe.
            data=[(0,0,0,0) if r>g+35 and b>g+32 and b>r*.60 else (r,g,b,255) for r,g,b,a in part.getdata()]
            part.putdata(data)
            bb=part.getchannel('A').getbbox()
            if not bb:raise ValueError('empty pose')
            cut=part.crop(bb)
            # Stable rim rather than moving claw controls horizontal alignment.
            hi=cut.crop((0,0,cut.width,max(8,cut.height//9))).getchannel('A').getbbox()
            anchor=(hi[0]+hi[2])/2
            poses.append((cut,anchor))
        dx=max(max(x[1],x[0].width-x[1]) for x in poses)
        s=min(55/dx,100/max(x[0].height for x in poses))
        top=119-int(max(x[0].height for x in poses)*s)
        pair=[]
        for cut,anchor in poses:
            cut=cut.resize((round(cut.width*s),round(cut.height*s)),Image.Resampling.NEAREST)
            frame=Image.new('RGBA',(128,128))
            frame.paste(cut,(round(64-anchor*s),top))
            pair.append(frame)
        frames.append(pair)
    atlas=Image.new('RGBA',(256,512))
    for j,pair in enumerate(frames):
        for i,frame in enumerate(pair):atlas.paste(frame,(128*i,128*j))
    sheet=ART/'battle-idle-v1/kiln-crab.png';atlas.save(sheet,optimize=True)
    still=ART/'generated-yard/kiln-crab.webp';frames[2][0].save(still,lossless=True,method=6)
    print(' '.join(f'{f.name}={hashlib.sha256(f.read_bytes()).hexdigest()}' for f in (plate,sheet,still)))
if __name__=='__main__':run()
