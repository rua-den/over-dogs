"""Source-matched Lạp Xưởng Run art proofs, including the actual 44px display area."""
from pathlib import Path
from hashlib import sha256
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt
import numpy as np
import argparse,json
from export import art,BASE,OUT,DIRS,S,SHA,FITS,ORDER,reference
p=argparse.ArgumentParser();p.add_argument('out',type=Path);a=p.parse_args();a.out.mkdir(parents=True,exist_ok=True)
base=Image.open(BASE).convert('RGBA')
meta=json.loads((OUT/'manifest.json').read_text())
assert meta['identity']=='dachshund' and meta['saveOwner']=='dachshund' and meta['action']=='run'
assert meta['frames']==reference()['frames'] and meta['pivot'] is None and meta['sourceSHA256']==SHA
assert meta['cell']==[S,S] and meta['attachmentOrigin']==[0,0] and meta['paintOrder']==ORDER and len(meta['items'])==10
BG='#eae3cb';records=[];images={};yy,xx=np.indices((S,S))
for id,v in meta['items'].items():
    f=OUT/v['file'];assert art.sha(f)==v['sha256'];bank=Image.open(f).convert('RGBA');assert bank.size==base.size
    images[id]=bank;unique=set()
    for r,face in enumerate(DIRS):
        for i,k in enumerate(FITS[face]):
            rect=(i*S,r*S,(i+1)*S,(r+1)*S);ib=base.crop(rect);overlay=bank.crop(rect)
            b=np.asarray(ib.getchannel('A'))>=48;a1=np.asarray(overlay.getchannel('A'))>=18
            b1=(a1&(distance_transform_edt(~b)>(2.0 if v['slot']=='paws' else 1.5))).sum()
            assert not b1 and not a1[:52].sum(),(id,face,i,b1)
            after=Image.alpha_composite(ib,overlay)
            score=int((np.asarray(ib)!=np.asarray(after)).any(2).sum())
            p44=int((np.asarray(ib.resize((44,44),Image.Resampling.BOX))!=np.asarray(after.resize((44,44),Image.Resampling.BOX))).any(2).sum())
            assert score>=25 and p44>=4,(id,face,i,score,p44)
            h=sha256(overlay.tobytes()).hexdigest();unique.add(h)
            notes={'item':id,'direction':face,'frame':i,'pixelChange':score,'deltaAt44px':p44,'beyondWelt':int(b1),'frameSHA256':h}
            if v['slot']=='paws':
                toe=[int((a1&((xx-tx)**2+(yy-ty)**2<=25)).sum()) for ax,ay,tx,ty,w0,w1,near in k['paws']]
                assert min(toe)>=6,(id,face,i,toe)
                notes['pixelsWithin5pxOfEachToe']=toe
            records.append(notes)
    assert len(unique)==16,(id,'copied/pasted registration')
kits={'Bare':[],'Trail':['field-vest','soft-paws','cloth-band','red-collar'],'Tin Runner':['field-vest','runner-paws','guard-band','tin-collar']}
sheets={}
for k,v in kits.items():
    o=base.copy()
    for id in v:o.alpha_composite(images[id])
    sheets[k]=o
def crop(sheet,r,f):
    return sheet.crop((f*S,r*S,(f+1)*S,(r+1)*S))
for sz in (44,104):
    for r,face in enumerate(DIRS):
        panel=Image.new('RGB',(4*sz+8,3*(sz+15)+2),BG);d=ImageDraw.Draw(panel)
        for o,(k,im) in enumerate(sheets.items()):
            for f in range(4):
                cell=crop(im,r,f).resize((sz,sz),Image.Resampling.NEAREST)
                panel.paste(cell,(4+f*sz,16+o*(sz+15)),cell)
            d.text((5,3+o*(sz+15)),k+' · '+face,fill='#3a2519')
        panel.save(a.out/(face+('-44px.webp' if sz==44 else '-compare.webp')),lossless=True)
chunks=[]
for f in range(4):
    frame=Image.new('RGB',(288,384),BG)
    for r in range(4):
        for j,im in enumerate(sheets.values()):
            cell=crop(im,r,f).resize((88,88),Image.Resampling.NEAREST)
            frame.paste(cell,(96*j+4,96*r+4),cell)
    chunks.append(frame)
chunks[0].save(a.out/'Lap-Xuong-run-cycle.webp',save_all=True,append_images=chunks[1:],loop=0,duration=[95,95,105,105],lossless=True)
proof=Image.open(a.out/'Lap-Xuong-run-cycle.webp');assert proof.n_frames==4
for f in range(4):proof.seek(f);proof.load();assert proof.info['duration']==[95,95,105,105][f]
assert len(records)==160
(a.out/'art-checks.json').write_text(json.dumps({'sourceSHA256':SHA,'observations':records,'reviewLoopMs':[95,95,105,105]},indent=2)+'\n')
print('160/160 fitted item/pose regions; exact original WebP and 44px visual crops. Native autoplay separately.')
