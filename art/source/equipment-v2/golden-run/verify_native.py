#!/usr/bin/env python3
"""Native Godot 4: exact complete body + item atlas import, readback and loop."""
import json
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

import export as e

e.canonical()
m=json.loads((e.OUT/"manifest.json").read_text(encoding="utf-8"))
assert m["sourceSHA256"]==e.RUN_HASH and m["pivot"] is None and len(m["items"])==10
assert m["frames"]==4 and m["cell"]==[128,128] and m["timing"]["nativeCatalogMs"]==[84,77,84,77]
with tempfile.TemporaryDirectory(prefix="overdogs-golden-native-run-") as path:
    target=Path(path)
    shutil.copy(e.BASE,target/"body.webp")
    for id,item in m["items"].items():
        a=e.OUT/item["file"]
        assert e.art.sha(a)==item["sha256"],id
        shutil.copy(a,target/a.name)
    shutil.copy(e.OUT/"manifest.json",target/"manifest.json")
    shutil.copy(e.HERE/"verify_native.gd",target/"verify.gd")
    (target/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Over Dogs Bap Golden stock Run wardrobe"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    base=[os.environ.get("GODOT_BIN","godot"),"--headless","--path",str(target)]
    for args in (["--editor","--import"],["--fixed-fps","60","-s","res://verify.gd"]):
        show=subprocess.run(base+args,capture_output=True,text=True,timeout=90)
        raw=show.stdout+show.stderr
        assert show.returncode==0 and not any(s.startswith(("ERROR:","SCRIPT ERROR:")) for s in raw.splitlines()),raw
    data=next(s for s in show.stdout.splitlines() if s.startswith("{"))
    r=json.loads(data)
    assert r["compatible"] and not r["issues"] and r["nativeBodyAndLayerLoops"]==44 and r["nativeCrops"]==176 and r["nativeMs"]==[84,77,84,77],r
    r["sourceSHA256"]=e.RUN_HASH
    r["authoredPivot"]=None
    r["reviewOnlyPivot"]=[64,119]
    r["itemSHA256"]={k:v["sha256"] for k,v in m["items"].items()}
    (e.HERE/"evidence/godot.json").write_text(json.dumps(r,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    print(data)
