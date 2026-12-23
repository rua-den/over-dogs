"""Verify frame sizes, item/pose identity, anatomical attachment and timed workprint."""
from pathlib import Path
from hashlib import sha256
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt,label
import numpy as np
import argparse,json
H=Path(__file__).resolve().parent
p=argparse.ArgumentParser();p.add_argument('out',type=Path);a=p.parse_args()
a.out.mkdir(exist_ok=True,parents=True)
ART=H.parents[3]/'prototypes/p0a5-04/art';G=ART/'gear-vang-run-v1'
meta=json.loads((G/'manifest.json').read_text());landmarks=json.loads((H/'landmarks.json').read_text())
def sha(path):return sha256(path.read_bytes()).hexdigest()
base=ART/'run-v2/vang-battle.png';clip=base.with_suffix('.json')
need=['down','left','right','up']
assert sha(base)==meta['reference']['sha256'] and sha(clip)==meta['reference']['sha256FrameDefinitions']
ref=json.loads(clip.read_text()); assert meta['frames']==ref['frames'] and meta['directions']==need
dog=Image.open(base).convert('RGBA')
assert dog.size==(512,512)
file={id:Image.open(G/p['file']).convert('RGBA') for id,p in meta['items'].items()};checks=[]
for id, item in file.items():
    assert item.size==dog.size
    assert sha(G/meta['items'][id]['file'])==meta['items'][id]['sha256']
    opaque=[]
    for f in meta['frames']:
        dir=f['direction'];frame=f['index'];x,y,w,h=f['rect']
        b=dog.crop((x,y,x+w,y+h));wear=item.crop((x,y,x+w,y+h)); A=np.asarray(wear.getchannel('A')); B=np.asarray(b.getchannel('A'))
        dist=distance_transform_edt(~(B>=48))
        supported=A>=24;assert supported.sum()>8,(id,dir,frame,supported.sum())
        # All cloth remains directly on the character, never attached to head, a background pixel,
        # or a toe from another frame. A thin boot welt may extend <=1.5 px outside existing fur.
        outside=int((supported&(dist>1.5)).sum());assert outside==0,(id,dir,frame,outside)
        eyes=int(supported[:63].sum());assert eyes==0,(id,dir,frame,eyes)
        composited=Image.alpha_composite(b,wear);dif=(np.asarray(composited)!=np.asarray(b)).any(2)
        occ=int(dif.sum());assert occ>8,(id,dir,frame,occ)
        temporal=sha256(wear.tobytes()).hexdigest();opaque.append(temporal)
        entry={'item':id,'direction':dir,'frame':frame,'changedDogCellPixels':occ,'outsideWeltPixels':outside,'eyeRegionPixels':eyes,'frameHash':temporal}
        if id.endswith('-paws'):
            feet=[];visible=0
            for ax,ay,tx,ty,cw,sw in landmarks[dir][frame]['paws']:
                # In the individual artwork trousers overlap/occlude two legs; measure accessory
                # interest within radius 5px of every authored contact, not a detached artifact.
                yy,xx=np.indices((128,128));near=(xx-tx)**2+(yy-ty)**2<=25
                count=int((near & supported).sum());feet.append(count)
                if count>=4:visible+=1
            assert visible>=2,(id,dir,frame,feet)
            entry['pawPixelsWithin5px']=feet
        checks.append(entry)
    assert len(set(opaque))==16,(id,'pose-nondistinct')
kits=[[],['field-vest','soft-paws','cloth-band','red-collar'],['field-vest','runner-paws','guard-band','tin-collar']]
sheets=[]
for items in kits:
    composed=dog.copy()
    for id in items:composed.alpha_composite(file[id])
    sheets.append(composed)
for row,heading in enumerate(need):
    board=Image.new('RGB',(540,333),'#ebe5ce');draw=ImageDraw.Draw(board)
    for r,atlas in enumerate(sheets):
        for frame in range(4):
            x,y=128*frame,128*row;c=atlas.crop((x,y+26,x+128,y+124));board.paste(c,(4+135*frame,12+108*r),c)
        draw.text((8,106+108*r),('Bare Run','Trail kit','Tin/Runner kit')[r],fill='#342218')
    draw.text((420,3),f'{heading} · 4 poses',fill='#342218')
    board.save(a.out/(heading+'-bare-equipped.webp'),lossless=True)
times=[f['ms'] for f in ref['frames'][:4]];frames=[]
for i in range(4):
    panel=Image.new('RGB',(390,292),'#e8dfc5');d=ImageDraw.Draw(panel)
    for row,heading in enumerate(need):
        for k,atlas in enumerate(sheets):
            c=atlas.crop((i*128,row*128+26,i*128+128,row*128+124));c=c.resize((91,70),Image.Resampling.NEAREST)
            panel.paste(c,(76+104*k,74*row),c)
        d.text((8,74*row+32),heading,fill='#342218')
    frames.append(panel)
frames[0].save(a.out/'run-cycle.webp',save_all=True,append_images=frames[1:],loop=0,duration=times,lossless=True)
read=Image.open(a.out/'run-cycle.webp');assert read.n_frames==4
for i,ms in enumerate(times):
    read.seek(i); read.load();assert read.info['duration']==ms
(a.out/'checks.json').write_text(json.dumps({'checks':checks,'exactTimedDirections':need,'previewFrameMs':times,'allOriginalFrames':16,'items':len(file)},indent=2)+'\n')
print(f'{len(checks)} fitted glyphs registered, no eye or floating-welt pixels; 4 directional loops at {times}')
