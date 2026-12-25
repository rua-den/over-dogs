"""Reproducibly compare approved Milo run frames with a proposed source atlas.
No generated interpolation, padding manipulations, or other pose changes here.
"""
from pathlib import Path
import hashlib
import json
from PIL import Image, ImageDraw
import numpy as np
R=Path(__file__).resolve().parents[2]
P=Path(__file__).resolve().parent
D=['down','left','right','up']
YARD=R/'prototypes/p0a5-03/milo256.png'
V002=R/'prototypes/p0a5-04/art/roster-v003/atlas/milo/run.png'
CAND=R/'prototypes/p0a5-04/art/run-v2/milo.png'
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def read_frames(p,n):
 with Image.open(p) as s:
  a=s.convert('RGBA');cell=a.width//n
  assert a.size==(n*cell,4*cell)
  return [[a.crop((x*cell,y*cell,(x+1)*cell,(y+1)*cell)) for x in range(n)] for y in range(4)]
def report(rows):
 ans={}
 for key,rr in zip(D,rows):
  views=[np.asarray(p.resize((48,48),Image.Resampling.BOX)).astype(np.int32) for p in rr]
  a=[v[:,:,3]>127 for v in views]
  deltas=[]; colors=[]
  for i,A in enumerate(a):
   j=(i+1)%len(a);B=a[j]; deltas.append(round(float((A^B).sum()/(A|B).sum()),4))
   colors.append(round(float(np.abs(views[i][:,:,:3][A&B]-views[j][:,:,:3][A&B]).mean()),3))
  ans[key]={'alphaArea':[int(x.sum()) for x in a],'alphaTransitionXorOverUnion':deltas,'overlapMeanRgbAbsDelta':colors,
            'worstDelta':max(deltas),'loopDelta':deltas[-1]}
 return ans
def display(path,candidate,stock,v002):
 boards=Image.new('RGB',(808,508),'#23312e'); dr=ImageDraw.Draw(boards)
 dr.text((12,12),'MILO | 48px board-cell size | original authored poses',fill='#f2d38b')
 for r,key in enumerate(D):
  a=42+r*112;dr.text((12,a),key,fill='#f6d18b')
  for start,r2,key2 in [(64,stock,'Home: 4'),(296,v002,'v002: 4'),(529,candidate,'Trial: 6')]:
   dr.text((start,a),key2,fill='#d8e6d8')
   for i,p in enumerate(r2[r]):
    img=p.resize((48,48),Image.Resampling.NEAREST)
    dx=start+((i%4 if start<529 else i%3)*51)
    dy=a+11+(0 if start<529 or i<3 else 48)
    boards.paste(img,(dx,dy),img)
 boards.save(path,optimize=True)
def animated(path,candidate,stock):
 # Each column advances at its own documented timing from a shared 400ms origin.
 mt=[60,70,65,60,75,70]; transitions=sorted({0,100,200,300,400,*np.cumsum(mt).tolist()})
 views=[]
 for now in transitions[:-1]:
  pose=int(np.searchsorted(np.cumsum(mt),now,side='right'))
  visual=Image.new('RGB',(640,212),'#23312e');draw=ImageDraw.Draw(visual)
  draw.text((12,12),'HOME 4 poses (left) vs MILO TRIAL 6 poses (right)',fill='#fae3a5')
  for r,key in enumerate(D):
   dx=32+r*153; draw.text((dx,38),key,fill='#e8e8ce')
   for slot,frames,idx in [(0,stock,now//100),(1,candidate,pose)]:
    im=frames[r][idx].resize((64,64),Image.Resampling.NEAREST); visual.paste(im,(dx+slot*67,63),im)
  draw.text((12,150),'One full loop: 400ms. No interpolated poses. 64px close-up.',fill='#a6c4b7')
  views.append(visual)
 views[0].save(path,save_all=True,append_images=views[1:],duration=np.diff(transitions).tolist(),loop=0,optimize=True,disposal=2)
def run():
 rows=read_frames(CAND,6);old=read_frames(YARD,4);ref=read_frames(V002,4)
 for d,rr in zip(D,rows):
  uniq={x.tobytes() for x in rr};assert len(uniq)==len(rr)
  for x in rr:
   a=np.asarray(x)[:,:,3];assert a.min()==0 and a.max()==255
   assert a[0].max()==a[-1].max()==a[:,0].max()==a[:,-1].max()==0,(d,x.getbbox())
 m={'description':'Silhouette and overlapping color-change diagnostics; not an animation quality or anatomy verdict. Measured on 48px boxes via area sampling; all cycles include last→first.','preferredSize':48,
    'yard':{'hash':sha(YARD),'rows':report(old)},'v002':{'hash':sha(V002),'rows':report(ref)},
    'trial':{'hash':sha(CAND),'rows':report(rows)}}
 (P/'compare.json').write_text(json.dumps(m,indent=2)+'\n')
 display(P/'comparison.png',rows,old,ref)
 animated(P/'comparison.gif',rows,old)
 print('48px old/higher-detail/trial silhouette delta worst; wrap:')
 for d in D:
  print(d,*[(m[x]['rows'][d]['worstDelta'],m[x]['rows'][d]['loopDelta']) for x in ['yard','v002','trial']])
if __name__=='__main__':run()
