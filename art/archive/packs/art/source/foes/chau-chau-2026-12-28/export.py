#!/usr/bin/env python3
"""Reproduce Châu chấu four real facings × two authored source Idle poses.
No image generation, no mirrored/rotated frame, no pixel copy between poses.
Input raw unchanged; one shared uniform scale and per-facing common projected foot-contact anchor.
Requires Pillow and numpy; actual source alpha preserved by premultiplied filter.
"""
import argparse, hashlib, json
from pathlib import Path
from PIL import Image
import numpy as np

DIRECTIONS=("down","left","right","up")
X=(0,444,887)
Y=(0,444,887,1330,1774)
# Same anatomically inspected local projected foot-contact anchor for both poses per row.
FOOT=((221.5,392.0),(214.0,357.0),(225.0,349.0),(222.0,361.0))
PIVOT=(64,119)
PAD=444
SCALED=148
SCALE=SCALED/PAD
CELL=128
MASTER_SHA256="86a6922777f64552f32878d17353b99ec20167041f3ff8ce15fb3475ce87ab2d"

def sha(b): return hashlib.sha256(b).hexdigest()

def derive(src,out,report):
    raw=src.read_bytes()
    assert sha(raw)==MASTER_SHA256
    im=Image.open(src)
    assert im.mode=="RGBA" and im.size==(887,1774)
    sheet=Image.new("RGBA",(256,512),(0,0,0,0))
    frames=[];source_digests=set();native_digests=set();pairs=[]
    for row,direction in enumerate(DIRECTIONS):
        support=FOOT[row]
        offset=(PIVOT[0]-round(support[0]*SCALE),PIVOT[1]-round(support[1]*SCALE))
        chips=[]
        for i in range(2):
            crop=(X[i],Y[row],X[i+1],Y[row+1])
            pose=im.crop(crop)
            pix=np.asarray(pose).copy()
            pix[pix[:,:,3]==0]=0
            assert np.count_nonzero(pix[:,:,3]>=32)>0
            source_digests.add(sha(pix.tobytes()))
            pad=Image.new("RGBA",(PAD,PAD),(0,0,0,0))
            pad.paste(Image.fromarray(pix),(0,0))
            scaled=pad.convert("RGBa").resize((SCALED,SCALED),Image.Resampling.LANCZOS).convert("RGBA")
            ar=np.asarray(scaled).copy(); ar[ar[:,:,3]==0]=0
            # Never clip intended visible anatomy. Out-of-target area may only
            # have fully transparent or tiny alpha ghosts (<11).
            yy,xx=np.indices(ar.shape[:2]); outside=(xx+offset[0]<0)|(xx+offset[0]>=CELL)|(yy+offset[1]<0)|(yy+offset[1]>=CELL)
            assert not np.any(ar[:,:,3][outside]>=11), (direction,i,"visible clipped")
            cell=Image.new("RGBA",(CELL,CELL),(0,0,0,0))
            cell.paste(Image.fromarray(ar),offset)
            ab=np.asarray(cell).copy();ab[ab[:,:,3]==0]=0
            yy,xx=np.where(ab[:,:,3]>=32)
            bounds=[int(xx.min()),int(yy.min()),int(xx.max()+1),int(yy.max()+1)]
            assert bounds[0]>4 and bounds[1]>4 and bounds[2]<=122 and bounds[3]<=124
            cell=Image.fromarray(ab)
            native_digests.add(sha(ab.tobytes()))
            sheet.paste(cell,(i*CELL,row*CELL))
            chips.append(ab)
            frames.append({"direction":direction,"index":i,"raw_crop":list(crop),"source_support_xy":list(support),"shared_scale":SCALE,"paste_offset":list(offset),"native_alpha32_bbox":bounds,"rect":[i*CELL,row*CELL,CELL,CELL],"pivot":[*PIVOT],"ms":[480,420][i],"pose":["alert","subtle antenna/head/abdomen adjustment"][i],"event":None,"sha256_native_rgba":sha(ab.tobytes())})
        diff=np.max(np.abs(chips[0].astype(np.int16)-chips[1].astype(np.int16)),axis=2)
        reduced=[np.asarray(Image.fromarray(c).resize((48,48),Image.Resampling.NEAREST)) for c in chips]
        small=np.max(np.abs(reduced[0].astype(np.int16)-reduced[1].astype(np.int16)),axis=2)
        dc=int(np.count_nonzero(diff>24)); ds=int(np.count_nonzero(small>24));assert dc>=20 and ds>=3,(direction,dc,ds)
        pairs.append({"direction":direction,"changed_pixels_native_rgba_over24":dc,"changed_pixels_nearest48_over24":ds,"same_support_and_scale":True})
    assert len(source_digests)==8 and len(native_digests)==8
    native=np.asarray(sheet)
    for i in range(2):
        left=native[CELL:2*CELL,i*CELL:(i+1)*CELL]
        right=native[2*CELL:3*CELL,i*CELL:(i+1)*CELL]
        assert not np.array_equal(left[:,::-1],right),"mirrored authored pose"
    sheet.save(out,optimize=True)
    summary={"source":{"filename":src.name,"sha256":sha(raw),"dimensions":[887,1774],"mode":"RGBA"},"native":{"filename":out.name,"sha256":sha(out.read_bytes()),"dimensions":[256,512],"cell":CELL,"pivot":[*PIVOT],"directions":DIRECTIONS,"ms":[480,420],"filter":"nearest","bytes":out.stat().st_size},"operation":"Each real original measured cell padded transparent to444 square; one common 148/444=1/3 uniform premultiplied LANCZOS resample, same per-facing anatomical projected foot-contact anchor→64,119 integer offset both poses; zero RGB where alpha=0; no alpha clamp, no repaint, no synthetic pose/copy/mirror/rotation. Original source unchanged; actual native preview still pending.","frames":frames,"pair_diagnostics":pairs,"source_unique_poses":len(source_digests),"native_unique_poses":len(native_digests),"left_right_pairs_exact_mirror":False,"visual_approval":"PENDING_ACTUAL_NATIVE_BOARD_MAP_PREVIEW"}
    report.write_text(json.dumps(summary,indent=2)+"\n")
    print(json.dumps({"native_sha256":summary["native"]["sha256"],"bytes":summary["native"]["bytes"],"pairs":pairs,"bounds":[f["native_alpha32_bbox"] for f in frames]},indent=2))
if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("source",type=Path);p.add_argument("output",type=Path);p.add_argument("report",type=Path);args=p.parse_args();derive(args.source,args.output,args.report)

