"""WIP candidate only. RGB edge despill, no morphology/geometry changes."""
from pathlib import Path
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt
import hashlib, json
import numpy as np
P=Path(__file__).resolve().parent
SRC=P.parent/'Milo-E-Run12-review-atlas.png'
DEST=P/'Milo-E-Run12-edge-despill.png'
old_atlas=Image.open(SRC).convert('RGBA')
A=np.array(old_atlas); B=A.copy()
def residue(a):
    r,g,b=[a[...,i].astype(np.int16) for i in range(3)]
    return (a[...,3]==255)&(r>g+30)&(b>g+30)
def chroma(a):
    r,g,b=[a[...,i].astype(np.int16) for i in range(3)]
    return (a[...,3]==255)&(r>g+20)&(b>g+20)&(b>=r-24)
stats=[]; mask=np.zeros(A.shape[:2],bool)
for i in range(12):
    x,y=(i%4)*256,(i//4)*256
    a=A[y:y+256,x:x+256]; b=B[y:y+256,x:x+256]
    opaque=a[...,3]==255; dist=distance_transform_edt(opaque)
    # At most three source pixels inwards, and only strong blue/red chroma.
    # Reference nearby dark non-key opaque outline colors; donor need not
    # be on the edge, but must be a locally dark non-magenta pixel.
    candidates=chroma(a)&(dist<=3)
    r,g,bl=[a[...,j].astype(np.int16) for j in range(3)]
    donors=opaque&~chroma(a)&(bl<=g+12)&(bl<=r+4)&(np.max(a[...,:3],axis=2)<=125)
    dd, inds=distance_transform_edt(~donors,return_indices=True)
    change=candidates & (dd<=5)
    d=a[inds[0],inds[1],:3].astype(float)
    # Preserve local dark value and use donor hue. A donor brighter than
    # the contamination candidate does not lighten it. Never darken non-targets.
    mx=d.max(2); target=a[...,:3].max(2).astype(float)
    s=np.minimum(1, target/np.maximum(mx,1))
    c=np.rint(d*s[...,None]).astype(np.uint8)
    b[change,:3]=c[change,:3]
    mask[y:y+256,x:x+256]=change
    stats.append(dict(frame=i+1,corrected=int(change.sum()),broadPurpleBefore=int(residue(a).sum()),broadPurpleAfter=int(residue(b).sum()),remainingEdgeKey=int((chroma(b)&(dist<=3)).sum()),opaque=int(opaque.sum())))
assert np.array_equal(A[...,3],B[...,3])
actual=(A[...,:3]!=B[...,:3]).any(2)
assert np.all(~actual|mask)
assert np.all(A[~mask]==B[~mask])
Image.fromarray(B,'RGBA').save(DEST)
new_atlas=Image.open(DEST).convert('RGBA')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
near=Image.Resampling.NEAREST
def sample(img,n):return np.array(img.resize((4*n,3*n),near))
sizes={}
for n in (32,48,64,256):
    a,b=sample(old_atlas,n),sample(new_atlas,n)
    sizes[str(n)]=dict(broadPurpleBefore=int(residue(a).sum()),broadPurpleAfter=int(residue(b).sum()),changed=int(((a[:,:,:3]!=b[:,:,:3]).any(2)).sum()),alphaIdentical=bool(np.array_equal(a[:,:,3],b[:,:,3])))
board=Image.new('RGB',(820,370),'#e8d3b7'); draw=ImageDraw.Draw(board)
off=4
for n in (32,48,64):
    for title,atlas,bg in [('BEFORE - light',old_atlas,'#f4d9ba'),('AFTER - dark',new_atlas,'#17262a'),('AFTER - light',new_atlas,'#f4d9ba'),('BEFORE - dark',old_atlas,'#17262a')]:
        # split into two columns (6 frames, first six; then last six) via row layout
        pass
# 2x2 boards for before/after and contrasting surfaces, all 12 cells horizontally.
width=12*64+6
board=Image.new('RGB',(width,4*(32+48+64+60)), '#222e34'); d=ImageDraw.Draw(board); off=0
for n in (32,48,64):
    for bg,label,atlas in [('#ecd3b6','BEFORE',old_atlas),('#ecd3b6','AFTER',new_atlas),('#23323b','BEFORE',old_atlas),('#23323b','AFTER',new_atlas)]:
        d.rectangle((0,off,width,off+13+n),fill=bg)
        d.text((3,off+1),f'{n}px {label} | '+('light' if bg=='#ecd3b6' else 'dark'),fill='black' if bg=='#ecd3b6' else 'white')
        for i in range(12):
            x,y=(i%4)*256,(i//4)*256; f=atlas.crop((x,y,x+256,y+256)).resize((n,n),near)
            board.paste(f,(3+i*n,off+13),f)
        off+=n+16
board=board.crop((0,0,width,off))
board.save(P/'Milo-E-Run12-despill-contact.png')
old=[Image.open(P/'../../../../od-forge/art/source/milo/forge-e-run-prep/references'/f'milo-e-run-{i}.png').convert('RGBA') for i in range(4)]
# True source timing, one canonical E run vs polished generated candidate. GIF
# centisecond quantization preserved at total 400ms.
out=[]
for i in range(12):
    p=Image.new('RGB',(350,240),'#26353e'); d=ImageDraw.Draw(p)
    d.text((8,7),'MILO | E RUN 400ms | old vs candidate',fill='white')
    d.text((8,24),'Canon 4 frames       Gen 12 frames + despill',fill='white')
    x,y=(i%4)*256,(i//4)*256
    for f,xx in [(old[i//3],8),(new_atlas.crop((x,y,x+256,y+256)),184)]:
        f=f.resize((150,150),near);p.paste(f,(xx,43),f)
    d.text((7,214),'Not in-game. Review only. No synthetic in-between.',fill='#ffd8ad')
    out.append(p)
out[0].save(P/'Milo-E-Run12-despill-1x.gif',save_all=True,append_images=out[1:],duration=[round((i+1)*40/12)*10-round(i*40/12)*10 for i in range(12)],loop=0,disposal=2)
receipt=dict(status='CANDIDATE_ONLY',inputSHA256=sha(SRC),outputSHA256=sha(DEST),alphaIdentical=True,allPixelsOutsideTargetIdentical=True,geometryAndTimingUnchanged=True,sourceOrder=[2,3,4,5,6,7,8,1,9,10,11,12],durationMs=[34,33,33]*4,rule='opaque edge distance <=3px, strong near-magenta chroma only; nearest dark neutral/warm opaque donor <=5px, hue from donor without brightening; no alpha edits; conservative detection screen not proof of perfect color',frames=stats,atNearestDisplayPx=sizes)
(P/'despill-receipt.json').write_text(json.dumps(receipt,indent=2))
print(json.dumps({k:v for k,v in receipt.items() if k!='frames'},indent=2))
