#!/usr/bin/env python3
"""Open, blend and loop all eight exact Golden body/gear frames in native Godot."""
import json, os, shutil, subprocess, tempfile
from pathlib import Path

import export as e

e.canonical()
with tempfile.TemporaryDirectory(prefix="overdogs-golden-godot-") as root:
    target=Path(root)
    shutil.copy(e.BASE,target/"body.png")
    meta=json.loads((e.OUT/"manifest.json").read_text())
    for id,part in meta["items"].items():
        src=e.OUT/part["file"]
        assert e.art.sha(src)==part["sha256"],id
        shutil.copy(src,target/src.name)
    shutil.copy(e.HERE/"verify_native.gd",target/"verify.gd")
    (target/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Golden Idle Wardrobe QA"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
    cmd=[os.environ.get("GODOT_BIN","godot"),"--headless","--path",str(target)]
    subprocess.run(cmd+["--editor","--import"],check=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60)
    r=subprocess.run(cmd+["--fixed-fps","60","-s","res://verify.gd"],capture_output=True,text=True,check=True,timeout=60)
    combined=r.stdout+r.stderr
    assert not any(line.startswith(("ERROR:","SCRIPT ERROR:")) for line in combined.splitlines()),combined
    v=json.loads(next(line for line in r.stdout.splitlines() if line.startswith("{")))
    assert v["compatible"] and v["nativeBodyAndLayerLoops"]==44 and v["nativeCrops"]==88 and not v["issues"]
    assert v["exactCadenceFrames"]==[1380,120]
    v["sourceSHA256"]=e.IDLE_HASH
    (e.HERE/"evidence"/"godot.json").write_text(json.dumps(v,indent=2)+"\n",encoding="utf-8")
    print(json.dumps(v,ensure_ascii=False))
