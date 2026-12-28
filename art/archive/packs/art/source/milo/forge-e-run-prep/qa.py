"""Post-QC only, no synthetic art. Compare processed sprites to canonical refs."""
import hashlib, json
from pathlib import Path
from PIL import Image
import numpy as np
here=Path(__file__).resolve().parent
p=here/'processed'
old=[Image.open(here/'references'/f'milo-e-run-{i}.png').convert('RGBA') for i in range(4)]
imgs=[Image.open(p/f'milo-e-{i}.png').convert('RGBA') for i in range(1,13)]
assert all(im.size==(256,256) and im.getbbox() is not None for im in imgs)
def digest(im):return hashlib.sha256(im.tobytes()).hexdigest()
def masks(items,side):return [np.asarray(im.resize((side,side),Image.Resampling.LANCZOS))[:,:,3]>=128 for im in items]
def diff(a,b):
    return float(np.count_nonzero(a ^ b)/max(1,np.count_nonzero(a|b)))
def getlim(items):
    return [{"x":b[0],"y":b[1],"w":b[2]-b[0],"h":b[3]-b[1],"bottom":b[3]} for b in (im.getbbox() for im in items)]
def fingerprint(items,size):
    return len({digest(im.resize((size,size),Image.Resampling.LANCZOS)) for im in items})
dist={}
for size in (32,48,64,256):
    ms=masks(imgs,size)
    dist[size]={"exact_rgba_unique":fingerprint(imgs,size),
        "consecutive_alpha_jaccard_distance":[round(diff(a,b),4) for a,b in zip(ms,ms[1:]+ms[:1])]}
record={"status":"HOLD_VISUAL_REVIEW_REQUIRED",
        "raw_sha256":hashlib.sha256((here/'raw-sheet.png').read_bytes()).hexdigest(),
        "old_bounds":getlim(old),"new_bounds":getlim(imgs),"metrics":dist}
(here/'qc-metrics.json').write_text(json.dumps(record,indent=2))
print(json.dumps(record,indent=2))
assert all(v["exact_rgba_unique"]==12 for v in dist.values()),"HOLD: repeated frame at target scale"
for lim in getlim(imgs):
    assert 2<=lim["x"] and lim["x"]+lim["w"]<=254 and 2<=lim["y"] and lim["bottom"]<=254
    assert abs(lim["bottom"]-238)<=2,"HOLD: incompatible ground origin"
print("Structural checks passed. Inspect identity and all poses at 32/48/64 px, normal/slow loops, and seam before PASS.")
