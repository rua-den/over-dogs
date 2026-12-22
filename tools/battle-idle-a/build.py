"""Rebuild game atlases and position QA from isolated editable ImageGen-authored poses.
Run from anywhere with Python, Pillow, NumPy, SciPy; no network or generative service.
"""
from pathlib import Path
import json, hashlib, math
from PIL import Image, ImageDraw
import numpy as np
from scipy.ndimage import label,find_objects
P=Path(__file__).resolve().parent
ROOT=P.parents[1]
EXPORT=ROOT/'prototypes/p0a5-04/art/battle-idle-v1'
M=json.loads((P/'sources.json').read_text())
ROWS=M['rows']
# Pure registration compensates the low-swinging white tail corrupting automated
# weight-centre detection. Each pose is independently drawn, never a shifted still.
CORR={'cardigan':[(3,0),(8,0),(-4,0),(0,2)]}
# x of the same anatomical paw, chosen after leg/silhouette assessment in both poses.
PAWS={'vang-battle':[52,48,78,50],'beagle':[53,50,77,53],
      'cardigan':[50,46,81,48],'chihuahua':[56,54,74,52],
      'dalmatian':[61,37,89,62],'samoyed':[56,39,87,50]}
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def track(im,id,d):
 a=np.asarray(im.convert('RGBA'))[:,:,3]>127
 lo=113;hi=120;mid=PAWS[id][d];radius=10
 if id=='samoyed' and d==0:radius=6 # left near forepaw amid white touching toe silhouettes
 if id=='cardigan' and d==3:lo,hi,mid,radius=109,115,48,5 # keep tail below hind paw out
 a[:lo,:]=False;a[hi:,:]=False;a[:,:mid-radius]=False;a[:,mid+radius+1:]=False
 L,n=label(a);cs=[]
 for k,b in enumerate(find_objects(L),1):
  y,x=np.where(L[b]==k)
  if len(x)>6:cs.append((len(x),float(x.mean()+b[1].start),float(y.mean()+b[0].start)))
 if not cs:raise RuntimeError((id,d))
 _,x,y=max(cs);return [round(x,3),round(y,3)]
def run():
 EXPORT.mkdir(parents=True,exist_ok=True)
 report={'testScope':'automated exported sheet validation; no human/device approval','cell':[128,128],'pivot':[64,119],'units':'pixels in 128px cell','maxPawDriftAt48px':0,'assets':{}}
 preview=Image.new('RGB',(6*136+20,400),'#20312f');dr=ImageDraw.Draw(preview)
 dr.text((10,8),'OVER DOGS  |  4-direction idle  |  two authored poses',fill='#f8e3b0')
 order=['vang-battle','beagle','cardigan','chihuahua','dalmatian','samoyed']
 for i,id in enumerate(order):
  example=Image.open(P/'frames'/id/'down-rest.png')
  out=Image.new('P',(256,512),0);out.putpalette(example.getpalette())
  a={'sourceReference':M['assets'][id]['reference'],'referenceSha256':digest(ROOT/M['assets'][id]['reference']),'rows':{}}
  dx=10+i*136;dr.text((dx,28),id,fill='white')
  for d,row in enumerate(ROWS):
   xy=[];fs=[];rr=[]
   for c,phase in enumerate(['rest','release']):
    f=P/'frames'/id/(row+'-'+phase+'.png');im=Image.open(f);assert im.getpalette()==example.getpalette()
    shift=CORR.get(id,[(0,0)]*4)[d] if c else (0,0)
    frame=Image.new('P',(128,128),0);frame.putpalette(im.getpalette());frame.info['transparency']=0;frame.paste(im,shift)
    ol=np.asarray(im.convert('RGBA'))[:,:,3];al=np.asarray(frame.convert('RGBA'))[:,:,3];assert np.count_nonzero(ol)==np.count_nonzero(al)
    assert al[0].max()==0 and al[-1].max()==0 and al[:,0].max()==0 and al[:,-1].max()==0
    out.paste(frame,(c*128,d*128));xy.append(track(frame,id,d));fs.append(np.asarray(frame.convert('RGBA')).copy())
    small=frame.convert('RGBA').resize((64,64),Image.Resampling.NEAREST);preview.paste(small,(dx+c*66,48+d*84),small)
    rr.append({'frame':phase,'sourceSha256':digest(f),'rect':[c*128,d*128,128,128],'durationMs':([640,420] if d==3 else [1180,150])[c],'supportXY':xy[-1],'footRegistration':list(shift)})
   diff=int(np.count_nonzero(np.any(fs[0]!=fs[1],axis=-1)));assert diff>50
   drift=round(math.dist(xy[0],xy[1]),3);assert drift*48/128<1.0,(id,row,drift)
   report['maxPawDriftAt48px']=max(report['maxPawDriftAt48px'],round(drift*48/128,3))
   a['rows'][row]={'frames':rr,'registeredSupport':'viewer-left visible paw (down/up), near forepaw (left/right)','maxDrift':drift,'differentPixels':diff,'loop':True,'events':[]}
   dr.text((dx,114+d*84),['front','left','right','rear'][d],fill='#b9cdc2')
  target=EXPORT/(id+'.png');out.save(target,optimize=True,transparency=0);a['atlas']=str(target.relative_to(ROOT));a['sha256']=digest(target);report['assets'][id]=a
 (P/'export-qa.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
 preview.save(P/'six-roster-preview.png',optimize=True)
 print('PASS: 6 sheets, 48 authored frames, 24 distinct pairs, support drift at 48px <=',report['maxPawDriftAt48px'])
 return report
if __name__=='__main__':run()
