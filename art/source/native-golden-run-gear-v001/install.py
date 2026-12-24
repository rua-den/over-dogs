"""Reuse exact legacy Golden Run layers; no new or regenerated art."""
import json
import hashlib
import shutil
from pathlib import Path
from PIL import Image, ImageDraw
import numpy as np
from scipy.ndimage import distance_transform_edt

here = Path(__file__).resolve().parent
root = here.parents[2]
game = root/"game"
web = root/"prototypes/p0a5-04"
src = web/"art/gear-golden-run-v1"
dest = game/"assets/gear/golden-retriever/run"
author = root/"art/source/equipment-v2/golden-run"
dirs = ["down","left","right","up"]
order = ["vest","paws","band","collar"]
body_ms = [95]*4
pivot = [64,114]

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def json_at(path):
    return json.loads(path.read_text())

legacy = json_at(src/"manifest.json")
body = game/"assets/sprites/golden-retriever_run.webp"
roster = json_at(web/"art/roster-v003/canonical-manifest.json")
catalog = next(c for d in roster["roster"] if d["id"]=="golden-retriever" for c in d["clips"] if c["id"]=="yard-run")
assert legacy["identity"]=="golden-retriever" and legacy["ownerId"]=="golden" and legacy["ownerRosterIndex"]==10
assert sha(body)==sha(root/legacy["reference"]["file"])==legacy["reference"]["sha256"]==catalog["asset"]["sha256"]==legacy["sourceSHA256"]
assert legacy["directions"]==catalog["directions"]==dirs and legacy["frames"]==catalog["framesPerDirection"]==4
assert legacy["cell"]==[128,128] and catalog["cellPx"]==128 and legacy["attachmentOrigin"]==[0,0] and legacy["paintOrder"]==order
assert legacy["pivot"] is None and legacy["reviewOnlyPivot"]==[64,119]
assert len(catalog["frames"])==16
old_ms=legacy["timing"]["nativeCatalogMs"]
assert old_ms==[84,77,84,77]
assert all(f["rect"]==[i%4*128,i//4*128,128,128] and f["pivot"] is None and f["ms"]==old_ms[i%4] for i,f in enumerate(catalog["frames"]))
# The native renderer's code and test are independent of the authoring preview.
# Fail closed on a changed implementation, especially scale or origin.
files={"sprite_db.gd":game/"ui/sprite_db.gd","dog_view.gd":game/"ui/screens/dog_view.gd"}
expected={"sprite_db.gd":"df281d35d0fcdf8343e61223e94d58020d79cfd61884fb3ea3c795a104ef61d2","dog_view.gd":"d5fd6e1e646ee8184eeebb9be0b2009bee741d13eda78dd4cb3602bab3daa0dc"}
assert {k:sha(v) for k,v in files.items()}==expected, "Native renderer changed; re-review time/origin before importing"
assert set(legacy["items"])=={"red-collar","reed-collar","tin-collar","field-vest","cloth-band","blue-band","guard-band","soft-paws","leather-paws","runner-paws"}
gear_catalog={d["id"]:d["slot"] for d in json_at(game/"data/gear.json")["items"]}
assert next(d for d in json_at(game/"data/dogs.json")["dogs"] if d["id"]=="bap")["art"]=="golden-retriever"

stock=Image.open(body).convert("RGBA")
assert stock.size==(512,512)
landmarks=json_at(author/"landmarks.json")
checks=[]
layers={}
receipt={}
for item, spec in legacy["items"].items():
    path=src/spec["file"]
    assert sha(path)==spec["sha256"] and gear_catalog[item]==spec["slot"]
    layers[item]=Image.open(path).convert("RGBA")
    assert layers[item].size==stock.size
    receipt[item]={"file":spec["file"],"slot":spec["slot"],"source":str(path.relative_to(root)),"sha256":spec["sha256"]}

def protect(fit):
    mask=Image.new("L",(128,128))
    d=ImageDraw.Draw(mask)
    for key in ("protect","tail"):
        coords=fit[key]
        if coords: d.polygon([tuple(x) for x in coords],fill=255)
    return np.asarray(mask)>0

def at(image,row,col):
    return image.crop((col*128,row*128,(col+1)*128,(row+1)*128))

# Compose actual authored source at true native slot widths; no retouching.
kit=["field-vest","runner-paws","blue-band","tin-collar"]
variants=([],*([k] for k in layers),kit)
board=Image.new("RGB",(100*4*2+36,224*4+24),"#263e39")
draw=ImageDraw.Draw(board)
draw.text((8,6),"Bap / original native 100px slot, pivot 64,114 / bare then 4-layer kit",fill="#f2f1da")
small=Image.new("RGB",(64*len(variants)+6,68*16+30),"#263e39")
dd=ImageDraw.Draw(small)
for i,v in enumerate(variants):
    dd.text((3+i*64,8),("bare" if not v else "kit" if len(v)>1 else v[0].split("-")[0]),fill="#f2f1da")

def target(pic, side):
    # Native target: (side/2,side*.96) - pivot*(side/128), shared by overlays.
    scaled=pic.resize((side,side),Image.Resampling.NEAREST)
    output=Image.new("RGBA",(side,side))
    x=round(side/2-pivot[0]*side/128)
    y=round(side*.96-pivot[1]*side/128)
    output.alpha_composite(scaled,(x,y))
    return output

for row,face in enumerate(dirs):
    for col in range(4):
        base=at(stock,row,col)
        b=np.asarray(base)
        dist=distance_transform_edt(~(b[:,:,3]>=48))
        fit=landmarks[face][col]
        mask=protect(fit)
        for j,variant in enumerate(variants):
            comp=base.copy()
            for item in variant:
                layer=at(layers[item],row,col)
                if len(variant)==1:
                    a=np.asarray(layer)[:,:,3]
                    assert not (dist>=2)[a>0].any(),(face,col,item,"floating art")
                    assert int((a>32).sum())>25 and a.max()>220
                comp.alpha_composite(layer)
            difference=np.abs(np.asarray(comp,dtype=np.int16)-b.astype(np.int16)).max(axis=2)>12
            assert not difference[mask].any(),(face,col,variant,"protected region changed")
            actual=target(comp,44)
            baseline=target(base,44)
            changed=int((np.abs(np.asarray(actual,dtype=np.int16)-np.asarray(baseline,dtype=np.int16)).max(axis=2)>16).sum())
            if len(variant)==1:
                assert int(difference.sum())>8 and changed>=2,(face,col,variant)
                checks.append({"item":variant[0],"direction":face,"index":col,"nativeChanged":int(difference.sum()),"visibleChanged44":changed,"floating":0,"protectedChanged":0})
            dst=target(comp,44)
            small.paste(dst,(9+j*64,31+(row*4+col)*68),dst)
            if not variant or variant==kit:
                dst=target(comp,100)
                x=8+col*206+(100 if variant else 0)
                y=24+row*224
                draw.text((8+col*206, y+100),f"{face}:{col+1}",fill="#f2f1da")
                board.paste(dst,(x,y),dst)
assert len(checks)==160
dest.mkdir(parents=True,exist_ok=True)
for item, spec in receipt.items():
    target_path=dest/spec["file"]
    shutil.copyfile(root/spec["source"],target_path)
    assert sha(target_path)==spec["sha256"]
meta=dict(schema=1,art="golden-retriever",action="run",scope="legacy-4-directions-only",sourceManifest=str((src/"manifest.json").relative_to(root)),sourceManifestSHA256=sha(src/"manifest.json"),bodyFile="res://assets/sprites/golden-retriever_run.webp",bodySHA256=sha(body),nativeRendererSHA256=expected,legacyReviewPivot=legacy["reviewOnlyPivot"],legacyCatalogMs=old_ms,clock="native body only; no extra timer",directions=dirs,cell=128,pivot=pivot,origin=[0,0],frames=[dict(direction=f,index=i,rect=[i*128,r*128,128,128],pivot=pivot,ms=body_ms[i]) for r,f in enumerate(dirs) for i in range(4)],paintOrder=order,items=receipt)
(dest/"manifest.json").write_text(json.dumps(meta,indent=2)+"\n")
(here/"pixel-checks.json").write_text(json.dumps({"total":len(checks),"checks":checks,"minChanged44":min(x["visibleChanged44"] for x in checks),"bodySHA256":sha(body),"result":"PASS"},indent=2)+"\n")
board.save(here/"native-slot-review.png")
small.save(here/"44px-all-items.png")
print("PASS 160 exact original 128px crops; 10 copied transparent atlas files; no new art; native shared registration 64,114 / 95ms×4")
