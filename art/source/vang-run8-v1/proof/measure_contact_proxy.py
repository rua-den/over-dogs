"""Measure a screen-half silhouette proxy only; never infer anatomical paw identity."""
import json
from pathlib import Path
from statistics import median
from PIL import Image
here = Path(__file__).resolve().parent
native = json.loads(next(v[11:] for v in (here / "yard-stride-native.log").read_text().splitlines() if v.startswith("YARD_TRACE ")))["directions"]
out = {"method": "Fixed center regions [43,63) and [65,85) in each 128px cell, y >= 90. Center X of nonzero-alpha pixels in bottom 2px of each region; Y is lowest silhouette pixel. World-relative point = native displacement + (toeProxy - [64,119]) * native slot width/128. This is NOT measured contact or an identified anatomical paw. Screen-space occlusion can swap visible limbs.", "directions": {}}
for heading in ("s","n"):
    sheet = Image.open(here.parent / "atlas" / (heading+".png")).convert("RGBA")
    d = native[heading]
    poses = []
    for i, disp in enumerate(d["delta_before_frame"]):
        frame = sheet.crop((i*128,0,(i+1)*128,128)).getchannel("A")
        row = {}
        for label, lo, hi in (("left",43,63),("right",65,85)):
            pts = [(x,y) for y in range(90,128) for x in range(lo,hi) if frame.getpixel((x,y)) > 0]
            y = max(y for x,y in pts); x = median(x for x,py in pts if py >= y-1)
            world = [round(v +(pos - pivot) * d["cell_width"] / 128,3) for v,pos,pivot in zip(disp,[x,y],d["render_pivot"])]
            row[label]={"proxy_source_xy":[x,y],"proxy_world_xy":world}
        poses.append(row)
    out["directions"][heading] = poses
print(json.dumps(out,indent=1))
