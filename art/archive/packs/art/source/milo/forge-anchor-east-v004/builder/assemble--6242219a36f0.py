"""Assemble authored cells only. No pixel generation, alignment, retiming or enrollment."""
import argparse
from hashlib import sha256
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ATLAS_SHA = "22defb5a60603b496adc946fc3161bd1c66e47969f82485ac91534f8ba6ba47d"
ANCHORS = [
    "413348678972a3242b395f9beb50e0258178e1a5ea7e426bedc1f2191674aa52",
    "4b216cafe04d97f1a71a6293b47e4c0a9c9501c9af9c4e9cffd6078e30495a9a",
    "e245aeb3eaada6f754e506213506c84fd2585296e2e0d3c352cf2ae853446882",
    "cb5efe10b9d4bf278c8588620167f25ceae7e3d72e72ede292e1f014bf72851e",
]

def check(ok, message):
    if not ok: raise ValueError(message)

def digest(b): return sha256(b).hexdigest()

def visible(im):
    """Ignore transparent padding/offset, including RGB beneath zero alpha."""
    bb = im.getchannel("A").getbbox()
    check(bb, "empty cell")
    c = im.crop(bb)
    z = Image.new("RGBA", c.size)
    z.alpha_composite(c)
    return (z.size, digest(z.tobytes()))

def read_png(path, size):
    with Image.open(path) as im:
        check(im.format == "PNG" and im.size == size and getattr(im,"n_frames",1) == 1, "expected a single PNG of size "+str(size))
        return im.convert("RGBA")

def pinned(path):
    check(digest(path.read_bytes()) == ATLAS_SHA, "run.png does not match pinned v002")
    sheet = read_png(path,(1024,1024))
    cells = [sheet.crop((x,y,x+256,y+256)) for y in range(0,1024,256) for x in range(0,1024,256)]
    canon = cells[8:12]
    check([digest(im.tobytes()) for im in canon] == ANCHORS, "wrong pixels or E row")
    return canon, cells

def assemble(source, study):
    canon, originals = pinned(source)
    spec = json.loads(study.read_text(encoding="utf-8"))
    check(set(spec) == {"direction","intervals"} and spec["direction"] == "E", "expected only E/intervals")
    intervals = spec["intervals"]
    check(isinstance(intervals,dict) and not set(intervals)-set("0123"), "invalid interval key")
    seen = {visible(i) for im in originals for i in (im,ImageOps.mirror(im))}
    images, rows = [], []
    for idx, anchor in enumerate(canon):
        refs = intervals.get(str(idx),[])
        check(isinstance(refs,list) and len(refs)<=2, "0..2 inserts per interval")
        times = ([0],[0,50],[0,33,67])[len(refs)] + [100]
        seq = [(anchor, {"kind":"anchor","source":"assets/milo/v002/run.png"})]
        for ref in refs:
            check(isinstance(ref,dict) and set(ref)=={"file","authored_from","file_sha256"} and
                  all(isinstance(v,str) and v.strip() for v in ref.values()), "missing authored provenance or file hash")
            path = (study.parent / ref["file"]).resolve()
            check(path.is_relative_to(study.parent.resolve()), "input must be inside the study directory")
            check(path.is_file() and path.stat().st_size <= 4*1024*1024 and digest(path.read_bytes())==ref["file_sha256"], "missing or changed supplied file")
            im=read_png(path,(256,256))
            a=im.getchannel("A")
            bb=a.getbbox()
            check(bb is not None and a.getextrema() == (0,255), "missing artwork or transparent background")
            check(bb[0]>0 and bb[1]>0 and bb[2]<256 and bb[3]<256,"edge-touch; cannot certify complete silhouette")
            key = visible(im)
            check(key not in seen, "duplicate, translated copy or exact mirror (includes non-E source rows)")
            seen.update((key,visible(ImageOps.mirror(im))))
            seq.append((im, {"kind":"inbetween","source":path.name, "authored_from":ref["authored_from"],"file_sha256":ref["file_sha256"]}))
        for j,(im,meta) in enumerate(seq):
            n=len(images)
            rows.append(dict(meta,index=n,anchor_index=idx,start_ms=idx*100+times[j],duration_ms=times[j+1]-times[j],
                             pixel_sha256=digest(im.tobytes()),rect=[256*n,0,256,256]))
            images.append(im)
    return canon, images, {"schema":"milo-e-anchored-study-v1","direction":"E","cycle_ms":400,"pivot":[128,238],
            "runtime_enrolled":False,"art_verdict":"NOT_ASSESSED","anchor_atlas_sha256":ATLAS_SHA,"frames":rows}

def checksheet(atlas, manifest):
    check((manifest.get("schema"),manifest.get("direction"),manifest.get("pivot"),manifest.get("cycle_ms"),manifest.get("anchor_atlas_sha256"),manifest.get("runtime_enrolled")) == ("milo-e-anchored-study-v1","E",[128,238],400,ATLAS_SHA,False),"study contract changed")
    rows=manifest["frames"]
    for i in range(4):
        interval=[r for r in rows if r["anchor_index"]==i]
        offsets=[r["start_ms"]-100*i for r in interval]
        check(offsets in ([0],[0,50],[0,33,67]) and [r["kind"] for r in interval]==["anchor"]+["inbetween"]*(len(interval)-1), "bad timeline assignment or noncanonical interval offsets")
    check(atlas.size==(256*len(rows),256), "atlas size")
    t=0; anchors=[]
    for k,row in enumerate(rows):
        x=k*256
        check(type(row["anchor_index"]) is int and 0<=row["anchor_index"]<=3,"invalid anchor interval")
        check(row["index"]==k and row["rect"]==[x,0,256,256] and row["start_ms"]==t and row["duration_ms"]>0,"timeline or rect corrupt")
        d=digest(atlas.crop((x,0,x+256,256)).tobytes())
        check(d==row["pixel_sha256"],"changed frame")
        if row["kind"]=="anchor": anchors.append((t,d))
        t+=row["duration_ms"]
    check(t==400 and anchors==list(zip(range(0,400,100),ANCHORS)),"anchor identity or time changed")

def ab(canon, images, rows, speed_divisor, out):
    # GIF stores centiseconds. Round absolute boundaries, never truncate each interval.
    def quant(t): return 10*((t*speed_divisor+5)//10)
    boards=[];dur=[]
    for im,r in zip(images,rows):
        tile=Image.new("RGB",(360,223),(32,39,49))
        d=ImageDraw.Draw(tile)
        for col,(sprite,label) in enumerate(((canon[r["anchor_index"]],"v002 canon"),(im,"anchor study"))):
            for size,x,y in ((128,25,24),(32,30,157),(48,85,154)):
                cell=sprite.resize((size,size),Image.Resampling.NEAREST)
                tile.paste(cell,(col*180+x,y),cell)
            d.text((col*180+14,6),label,fill="white")
        d.text((8,207),"SOURCE PREVIEW - NOT GAME CAPTURE",fill="white")
        boards.append(tile)
        t=r["start_ms"];dur.append(quant(t+r["duration_ms"])-quant(t))
    boards[0].save(out, save_all=True,append_images=boards[1:],duration=dur,loop=0,optimize=False,disposal=2,
                   comment=b"Offline nearest preview, NOT game capture. 128/32/48px cells.")
    with Image.open(out) as gif:
        total=0
        for n in range(gif.n_frames):
            gif.seek(n); total+=gif.info["duration"]
        check(total==400*speed_divisor,"preview loop duration")

def run(source,study,out):
    canon,images,m=assemble(source,study)
    # Never overwrite an earlier evidence directory.
    out.mkdir(parents=True,exist_ok=False)
    atlas=Image.new("RGBA",(256*len(images),256))
    for r,im in zip(m["frames"],images): atlas.paste(im,(r["rect"][0],0))
    path=out/"atlas.png"
    atlas.save(path)
    checksheet(read_png(path,atlas.size),m)
    (out/"manifest.json").write_text(json.dumps(m,indent=2)+"\n",encoding="utf-8")
    for speed in (1,4): ab(canon,images,m["frames"],speed,out/f"ab-{speed}x-duration.gif")
    return m

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    for key in ("source","study","out"): p.add_argument(key,type=Path)
    a=p.parse_args(); m=run(a.source,a.study,a.out)
    print(f"PASS assembly: {len(m['frames'])} real input frames / 400 ms; art NOT_ASSESSED; not enrolled.")
