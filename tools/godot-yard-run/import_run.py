#!/usr/bin/env python3
"""Export the actual yard Run atlases as native Godot 4 SpriteFrames, with source-byte checks."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import runpy
import shutil
import subprocess

DIRECTIONS = ["down", "left", "right", "up"]
STOCK = {
    "na": "../p0a5-03/na256.png", "milo": "../p0a5-03/milo256.png",
    **{name: f"art/run/{name}.webp" for name in
       ("co-vang", "golden-retriever", "border-collie", "dachshund", "pug")},
}


def require(condition, text):
    if not condition:
        raise ValueError(text)


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def prepare_clip(proto, ident, clip, source, digest, scope):
    require(re.fullmatch(r"[a-z0-9-]{1,40}", ident), f"Invalid actor ID: {ident}")
    require(source.is_relative_to(proto.parent) and source.is_file(), f"Missing approved source for {ident}")
    require(hashlib.sha256(source.read_bytes()).hexdigest() == digest, f"Source bytes changed: {ident}")
    size, count = clip["cellPx"], clip["framesPerDirection"]
    require(size in (128, 256) and type(count) is int and 4 <= count <= 12, f"Unexpected atlas size: {ident}")
    require(clip["action"] == "run" and clip["loop"] is True and clip["directions"] == DIRECTIONS,
            f"Unexpected action/directions: {ident}")
    by = {(f["direction"], f["index"]): f for f in clip["frames"]}
    require(len(by) == len(clip["frames"]) == count * 4, f"Nonunique or incomplete pose grid: {ident}")
    frames = []
    for row, direction in enumerate(DIRECTIONS):
        for index in range(count):
            item = by.get((direction,index))
            bounds = [index*size,row*size,size,size]
            require(item is not None and item["rect"] == bounds, f"Wrong crop: {ident} {direction} {index}")
            pivot, milliseconds = item["pivot"], item["ms"]
            require(type(milliseconds) is int and 10 <= milliseconds <= 600, f"Invalid duration: {ident}")
            require(pivot is None and scope == "stock" or
                    isinstance(pivot,list) and len(pivot)==2 and all(type(x) is int and 0 <= x < size for x in pivot),
                    f"Missing/outside pivot: {ident}")
            frames.append(dict(item))
    scale = clip.get("facingScale",{})
    require(isinstance(scale,dict) and scale.keys() <= set(DIRECTIONS) and
            all(type(v) in (int,float) and 0.5 <= v <= 1.5 for v in scale.values()),
            f"Invalid facing scale: {ident}")
    return {
        "id":ident, "scope":scope, "kind":"run", "source":str(source.relative_to(proto.parent)),
        "sha256":digest, "cellPx":size, "framesPerDirection":count, "frames":frames,
        "viewScale":scale, "resource":"res://atlases/"+ident+source.suffix,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination",type=Path,help="empty output directory outside the source repository")
    parser.add_argument("--repository",type=Path,default=Path(__file__).resolve().parents[2])
    parser.add_argument("--review",action="append",default=[],choices=["milo","vang-battle"],
                        help="explicitly preview an authored candidate; does not promote it to the web game")
    parser.add_argument("--godot",default="godot")
    args=parser.parse_args()
    repo=args.repository.resolve()
    out=args.destination.resolve()
    require(not out.is_relative_to(repo) and (not out.exists() or out.is_dir() and not any(out.iterdir())),
            "Use a new/empty output directory outside the source repository")
    proto=repo/"prototypes/p0a5-04"
    roster=proto/"art/roster-v003"
    canonical=read(roster/"canonical-manifest.json")
    sources={}
    entries={}
    for ident, rel in STOCK.items():
        source=(proto/rel).resolve()
        options=[c for dog in canonical["roster"]+canonical["household"] if dog["id"]==ident
                 for c in dog["clips"] if c["action"]=="run" and (roster/c["asset"]["file"]).resolve()==source]
        require(len(options)==1,f"Expected exactly one stock yard Run with canonical data: {ident}")
        clip=options[0]
        entries[ident]=prepare_clip(proto,ident,clip,source,clip["asset"]["sha256"],"stock")
        sources[ident]=source
    base=proto/"art/run-v2"
    # This marker is shipped only with the explicit Vàng-in-yard release.
    # Merely adding a candidate PNG/JSON must not promote it to the stock set.
    live_authored={"vang-battle"} if (base/"vang-battle.js").is_file() else set()
    catalog=runpy.run_path(str(repo/"tools/yard-runs/catalog.py"))
    approved,_=catalog["compile_clips"](repo)
    live_authored.update(approved)
    for ident in sorted(live_authored|set(args.review)):
        clip=read(base/(ident+".json"))
        require(clip["version"]==1 and clip["id"]==ident and clip["asset"]["file"]==ident+".png",
                f"Unexpected authored Run manifest: {ident}")
        source=(base/clip["asset"]["file"]).resolve()
        scope="stock-authored" if ident in live_authored else "review"
        entries[ident]=prepare_clip(proto,ident,clip,source,clip["asset"]["sha256"],scope)
        sources[ident]=source
    (out/"atlases").mkdir(parents=True)
    (out/"sprites").mkdir()
    for ident,source in sources.items():
        shutil.copyfile(source, out/"atlases"/(ident+source.suffix))
    (out/"run_manifest.json").write_text(json.dumps({
        "schema":1,"directions":DIRECTIONS,"entries":list(entries.values()),
        "previewOnly":"A null canonical pivot has a preview-only bottom-center fallback, never a measured contact."
    },ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    (out/"project.godot").write_text(
        'config_version=5\n[application]\nconfig/name="Over Dogs Yard Run Atlas Preview"\n'
        'run/main_scene="res://preview.tscn"\n[display]\nwindow/size/viewport_width=680\n'
        f'window/size/viewport_height={max(490,len(entries)*52+52)}\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
        'environment/defaults/default_clear_color=Color(0.085, 0.20, 0.15, 1)\n',encoding="utf-8")
    (out/"preview.tscn").write_text('[gd_scene format=3]\n\n[node name="Imports" type="Node2D"]\n',encoding="utf-8")
    shutil.copyfile(Path(__file__).with_name("verify_run.gd"),out/"verify_run.gd")
    for steps,log in [
        (["--editor","--import"],"import.log"),
        (["--fixed-fps","60","-s","res://verify_run.gd"],"verify.log"),
        (["--quit-after","90"],"preview.log"),
    ]:
        result=subprocess.run([args.godot,"--headless","--path",str(out),*steps],capture_output=True,text=True,timeout=120)
        output=result.stdout+result.stderr
        (out/log).write_text(output,encoding="utf-8")
        if result.returncode or re.search(r"(?:^|\n)(?:ERROR|SCRIPT ERROR):",output):
            raise SystemExit(output or f"Godot failed in {log}")
    print((out/"run-verdict.json").read_text(encoding="utf-8"),end="")


if __name__=="__main__":
    main()
