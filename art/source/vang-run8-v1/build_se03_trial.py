"""Extract only two actually redrawn poses into an isolated SE trial; do not replace runtime."""
import json
from pathlib import Path
from PIL import Image
from pack import bbox_art, LIFT
from compare_gait import frozen_atlas, FREEZE
import subprocess
R=Path(__file__).resolve().parent
frozen=json.loads(subprocess.check_output(['git','-C',str(R),'show',FREEZE+':art/source/vang-run8-v1/manifest.json']))
scale=frozen['directions']['se']['pixel_scale']
src=Image.open(R/'masters'/'se03.png').convert('RGBA'); w,h=src.size
out=frozen_atlas('se')
for i in (10,11):
    col=i%4; row=i//4
    box=(round(col*w/4),round(row*h/3),round((col+1)*w/4),round((row+1)*h/3))
    crop,_,_=bbox_art(src.crop(box))
    size=tuple(max(1,round(v*scale)) for v in crop.size)
    sampled=crop.resize(size,Image.Resampling.NEAREST)
    pose=Image.new('RGBA',(128,128));pose.paste(sampled,(64-size[0]//2,119-size[1]-LIFT[i]))
    out.paste(pose,(i*128,0))
out.save(R/'proof'/'se03-trial-atlas.png',optimize=True)
