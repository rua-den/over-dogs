#!/usr/bin/env python3
"""Summarize genuine native 48px framebuffer pairs. Does not certify gait or clearance."""
import argparse, hashlib, statistics
from pathlib import Path
from PIL import Image
import numpy as np

def img(path):
    with Image.open(path) as im:
        assert im.size==(648,452)
        return np.asarray(im.convert('RGB'),dtype=np.int16)

def summarize(root):
    all_dark_hashes=[]; packs=0
    for folder in sorted(p for p in root.iterdir() if p.is_dir()):
        packs+=1
        dark,bdark,yard,byard=(img(folder/n) for n in ('masked-dark-48.png','blank-dark.png','masked-yard-48.png','blank-yard.png'))
        dw=np.abs(dark-bdark).max(axis=2); yw=np.abs(yard-byard).max(axis=2)
        dirs='se n sw ne w s e nw'.split(); jumps=[]; perc=[]; n=0; hseen=set()
        for r,d in enumerate(dirs):
            ms=[]
            for c in range(12):
                x,y=48+c*49,30+r*52; a=dw[y:y+48,x:x+48]; b=yw[y:y+48,x:x+48]; m=a>3
                assert (m.sum()>12 and (b>3).sum()>12),(folder.name,d,c,'not visible')
                n+=1; ms.append(m); digest=hashlib.sha256(dark[y:y+48,x:x+48].astype(np.uint8).tobytes()).hexdigest();hseen.add(digest);all_dark_hashes.append(digest)
                perc.append(100*(m & (b>=24)).sum()/m.sum())
            for i in range(12):
                a,b=ms[i],ms[(i+1)%12]; jumps.append((100*(a^b).sum()/(a|b).sum(),d,i+1,(i+1)%12+1))
        worst=max(jumps); wrap=max(j for j in jumps if j[2]==12)
        def fmt(z):return '%s%d→%d %.1f%%'%(z[1].upper(),z[2],z[3],z[0]);
        print(f'{folder.name} | {n} dark+yard | {len(hseen)} unique dark framebuffer crops | high-contrast-on-yard: min {min(perc):.1f}% median {statistics.median(perc):.1f}% | largest cyclic silhouette change {fmt(worst)}, largest wrap {fmt(wrap)} | yard sha256 {hashlib.sha256((folder/"masked-yard-48.png").read_bytes()).hexdigest()}')
    union=sorted(set(all_dark_hashes));count=len(all_dark_hashes)
    signature=hashlib.sha256(("\n".join(union)+"\n").encode()).hexdigest()
    print(f"TOTAL {packs} packs; {len(union)}/{count} distinct native 48px dark framebuffer crops; sorted-crop SHA256 {signature}")
if __name__=='__main__':
    ap=argparse.ArgumentParser();ap.add_argument('pixel_dir',type=Path);summarize(ap.parse_args().pixel_dir)
