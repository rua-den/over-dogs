"""Verify exact raw Godot X11 frame manifests and make labelled review crops, never runtime art."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops, ImageOps
import hashlib, json, re, sys
base,cand,out=map(Path,sys.argv[1:4]);out.mkdir(parents=True,exist_ok=True)
ART={"cua-san-ho":"res://assets/sprites/cua-san-ho_idle.png","cua-dong":"res://assets/sprites/cua-dong_idle.png","cua-da":"res://assets/sprites/kiln-crab_idle.png","cua-gom":"res://assets/sprites/kiln-crab_idle.png"}
STAGES=[67,68,69,70,71,72,73,74,75,55,30]
LOC=["vi-320x568","en-412x915"]
def rgb(p,n):return Image.open(p/n).convert("RGB")
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def data(p):return json.loads((p/"review.json").read_text())
def verify(p):
    r=data(p)
    assert r["native"] and r["failed"]==0 and len(r["frames"])==96 and len(r["routes"])==22, p
    for f in r["frames"]:
        assert f["driver"]=="X11" and sha(p/f["file"])==f["sha256"] and rgb(p,f["file"]).size==tuple(f["physical_px"]),f
    return {f["file"]:f for f in r["frames"]}
a,b=verify(base),verify(cand)
assert a.keys()==b.keys() and data(base)["routes"]==data(cand)["routes"]
delta={"unchanged_controls_identical_png":[],"unchanged_controls_different_png":[],"all_target_frames":0,"natural_actions":[],"native_frames_verified":192,"hazard_witnesses":[]}
for n,v in a.items():
    c=b[n]
    shared=["stage","phase","physical_px","canvas_offset","canvas_scale","logical_canvas"]
    for key in shared:
        assert v.get(key)==c.get(key),(n,key)
    if "stage" not in v:
        assert v["cells"]==c["cells"],n
        continue
    if v["stage"] in [30,55]:
        delta["unchanged_controls_"+("identical" if v["sha256"]==c["sha256"] else "different")+"_png"].append(n)
    else:delta["all_target_frames"]+=1
    if v["phase"]=="map":
        assert v["button"]==c["button"] and v["preview"]==c["preview"],n
        assert v["foes"].keys()==c["foes"].keys(),n
        for id,f in v["foes"].items():
            nv=c["foes"][id]
            if id=="cua-san-ho":
                assert f["path"]==ART["cua-da"] and nv["path"]==ART[id] and nv["crop"]!=f["crop"],n
                assert {k:x for k,x in f.items() if k not in ("path","crop")}=={k:x for k,x in nv.items() if k not in ("path","crop")},n
            else:assert f==nv,(n,id)
        continue
    for key in ["background","board","board_origin","cell_px","conceal","goal","posts","tick"]:
        assert v[key]==c[key],(n,key)
    assert len(v["tokens"])==len(c["tokens"]),n
    for x,y in zip(v["tokens"],c["tokens"]):
        if x["id"]=="cua-san-ho":
            assert y["id"]=="cua-san-ho" and x["art"]==ART["cua-da"] and y["art"]==ART["cua-san-ho"],n
            omit=("art","frame")
            assert {k:v for k,v in x.items() if k not in omit}=={k:v for k,v in y.items() if k not in omit},(n,x,y)
        else:assert x==y,(n,x,y)
    if v["phase"]=="natural-reef-crab-action":
        active=[{"id":t["id"],"cell":t["cell"],"action":t["action"],"motion":t["motion"],"facing":t["facing"]} for t in c["tokens"] if t["id"]=="cua-san-ho" and (t["action"] or t["motion"])]
        assert active,(n,c["tokens"])
        delta["natural_actions"].append({"file":n,"tick":v["tick"],"active":active})
    if v["phase"]=="natural-existing-hazard":
        key={69:"gust",72:"mirror_pending",75:"magnet"}[v["stage"]]
        vals=[{"id":t["id"],"value":t[key]} for t in c["tokens"] if t["team"] and t["hp"]>0 and (t[key]>=0 if key=="gust" else bool(t[key]))]
        assert vals,(n,key)
        delta["hazard_witnesses"].append({"file":n,"tick":v["tick"],"key":key,"shown":vals})
# Native rows exactly same except first target; compare real old alias control components.
for n in [k for k in a if k.startswith("component-")]:
    assert ImageChops.difference(rgb(base,n).crop((0,112,520,425)),rgb(cand,n).crop((0,112,520,425))).getbbox() is None,n
# Output genuine A/B screen pairs at exact source pixel scale. Labels outside pixels.
for loc in LOC:
    for stage in [67,69,72,75]:
        for phase in ["map","setup","fight","action","hazard"]:
            n=f"{loc}-m{stage}-{phase}.png"
            if n not in a:continue
            imgs=[rgb(p,n) for p in (base,cand)];w,h=imgs[0].size
            sheet=Image.new("RGB",(2*w+3,h+18), "#131c23");d=ImageDraw.Draw(sheet)
            for i,(im,label) in enumerate(zip(imgs,("LIVE024 BEFORE","CANDIDATE AFTER"))):
                x=i*(w+3);d.text((x+5,2),label,fill="#f5f1de");sheet.paste(im,(x,18))
            sheet.save(out/n)
# Report remains separate from visual verdict; no automated score can prove appeal.
(out/"audit.json").write_text(json.dumps(delta,indent=2)+"\n")
print(json.dumps(delta,indent=2))
