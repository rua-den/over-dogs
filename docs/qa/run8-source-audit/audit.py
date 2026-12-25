#!/usr/bin/env python3
"""Audit authored Run8 source packs without mutating game, art, Git or a save.
Requires Python 3 + Pillow. Missing planned packs are reported, not counted.
Passing this check certifies bytes/clock receipts only, never gait, licence or live fit.
"""
from __future__ import annotations
import argparse, hashlib, json, re, sys
from pathlib import Path
from PIL import Image

ORDER = ("n","ne","e","se","s","sw","w","nw")
def digest(b): return hashlib.sha256(b).hexdigest()
def require(ok, reason):
    if not ok: raise ValueError(reason)
def load(p): return json.loads(p.read_text(encoding="utf8"))
def check_pack(root, breed, prior):
    p = root / breed
    root_abs=root.resolve()
    require(p.resolve().is_relative_to(root_abs) and all((p / name).resolve().is_relative_to(p.resolve()) for name in ("manifest.json","prompts.json","linux-native.log","masters","atlas")), "source path escapes pack")
    m = load(p/"manifest.json")
    require(m["id"] == breed and tuple(m["direction_order"]) == ORDER and set(m["directions"]) == set(ORDER), "identity/heading contract")
    require(m["cell"] == [128,128] and len(m["pivot"]) == 2 and all(isinstance(x,int) and 0 <= x < 128 for x in m["pivot"]), "cell/pivot")
    ms = m["timings_ms"]
    require(len(ms) == 12 and all(isinstance(x,int) and x>0 for x in ms) and sum(ms)==m["loop_ms"], "clock must cover 12 positive frames")
    require(set(load(p/"prompts.json")) == set(ORDER), "eight source prompt entries")
    receipt = (p/"linux-native.log").read_text(encoding="utf8")
    require("SCRIPT ERROR" not in receipt and "Parse Error" not in receipt and re.search(r"^PASS "+re.escape(breed)+r" 8/8 timed loops, 96/96 decoded distinct frames",receipt,re.M), "missing native 8x12 receipt")
    ids={"master":set(),"128px":set(),"48px":set()}
    for direction in ORDER:
        row=m["directions"][direction]
        require(row["master"] == f"masters/{direction}.png", f"{direction}: source path")
        src=p/row["master"]; out=p/"atlas"/f"{direction}.png"
        require(src.resolve().is_relative_to(p.resolve()) and out.resolve().is_relative_to(p.resolve()), f"{direction}: source escapes pack")
        source_hash=digest(src.read_bytes())
        require(source_hash==row["master_sha256"] and digest(out.read_bytes())==row["atlas_sha256"],f"{direction}: master or atlas SHA mismatch")
        require(source_hash not in ids["master"] and source_hash not in prior["master"],f"{direction}: exact master reused")
        ids["master"].add(source_hash)
        with Image.open(src) as im: sw,sh=im.size; require([sw,sh]==row["master_px"],f"{direction}: source size")
        with Image.open(out) as im: strip=im.convert("RGBA")
        require(strip.size==(1536,128) and len(row["frames"])==12,f"{direction}: strip/frame dimensions")
        boxes=set()
        for i,fr in enumerate(row["frames"]):
            box=tuple(fr["source_box"])
            require(fr["i"]==i and fr["ms"]==ms[i] and box not in boxes and len(box)==4 and 0<=box[0]<box[2]<=sw and 0<=box[1]<box[3]<=sh,f"{direction}:{i+1} source box/order/clock")
            boxes.add(box)
            cell=strip.crop((128*i,0,128*i+128,128))
            require(cell.getchannel("A").getbbox() is not None,f"{direction}:{i+1} empty alpha")
            for size,label in [(128,"128px"),(48,"48px")]:
                x=cell if size==128 else cell.resize((48,48),Image.Resampling.NEAREST)
                h=digest(x.tobytes())
                require(h==fr[f"sha256_rgba{size}"],f"{direction}:{i+1} decoded {size}px SHA mismatch")
                require(h not in ids[label] and h not in prior[label],f"{direction}:{i+1} duplicate pixels at {size}px")
                ids[label].add(h)
    require([len(ids[k]) for k in ("master","128px","48px")]==[8,96,96], "unique 8x12 source contract")
    for k in ids: prior[k].update(ids[k])

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source_root",type=Path,help="art/source/run8-expansion-v1 (or isolated copy)")
    ap.add_argument("--require-complete",type=int,default=0,help="Exit 1 unless at least N full source directories validate")
    args=ap.parse_args()
    if not 0<=args.require_complete<=20: ap.error("threshold must be 0..20")
    r=args.source_root;c=load(r/"catalog.json");ids=[row[0] for row in c["new_art_queue"]]
    require(len(ids)==len(set(ids))==20 and set(ids).isdisjoint(c["existing_ids"]) and all(re.fullmatch(r"[a-z][a-z0-9-]*",v) for v in ids),"20 distinct addition IDs excluding locks/legacy")
    require(tuple(c["direction_order"])==ORDER and c["frames_per_direction"]==12,"catalog contract")
    seen={k:set() for k in ("master","128px","48px")};n=bad=0
    for b in ids:
        if not (r/b/"manifest.json").is_file():
            raws=list((r/b/"masters").glob("*.png"));print(f"{'WIP' if raws else 'PLANNED'} {b}: {len(raws)}/8 raw sheets; no source-pack receipt")
            continue
        try: check_pack(r,b,seen)
        except (OSError,ValueError,TypeError,KeyError,IndexError) as e: print(f"INVALID {b}: {e}");bad+=1;continue
        n+=1;print(f"SOURCE {b}: 8 masters; 96/96 distinct at 128/48; recorded native loop")
    print(f"TOTAL {n}/20 source packs, {n*96}/1920 authored positions in validated packs, {bad} invalid. Gait/gear/gameplay/hardware not accepted here.")
    return int(bad>0 or n<args.require_complete)
if __name__=="__main__": sys.exit(main())
