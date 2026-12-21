#!/usr/bin/env python3
"""Track anatomical sock centres at native resolution; equivalent translation in the actual 32/48px board scales is reported separately."""
from pathlib import Path
from PIL import Image
import numpy as np
from scipy import ndimage
import io,json,subprocess
R=Path(__file__).resolve().parents[2];G='67a85c75323c857ece29c2cb9dffb69495e04933';P=R/'docs/qa/milo-v002/support-registration.json'
def sheet(a,old):
 rel='assets/milo/v002/'+a+'.png'
 if old:return np.asarray(Image.open(io.BytesIO(subprocess.check_output(['git','-C',str(R),'show',G+':'+rel]))))
 return np.asarray(Image.open(R/rel))
def points(ar,min_mass):
 v=(np.all(ar[217:237,:,:3]>140,axis=2)&(ar[217:237,:,3]>192)).sum(0);o=[]
 for (s,) in ndimage.find_objects(ndimage.label(v>0)[0]):
  w=v[s].sum()
  if w>=min_mass:o.append((float(np.average(np.arange(s.start,s.stop),weights=v[s])),int(w)))
 return o
def track(action,r,old):
 a=sheet(action,old);out=[];nose=[]
 for i in range(4):
  ar=a[r*256:r*256+256,i*256:i*256+256]
  if action=='mark':
   p=points(ar,220);out.append([round(p[j][0],2) for j in (range(2) if r==0 else range(1))]);continue
  p=points(ar,170);left,right=sorted(sorted(p,key=lambda e:e[1],reverse=True)[:2]);out.append([round(left[0],2),round(right[0],2)])
  ys,xs=np.nonzero(ar[:,:,3]>0);nose.append(int(xs.min() if r==1 else xs.max()))
 q=np.array(out);span=np.ptp(q,axis=0);result={'paw_centres_x':out,'span_native':list(np.round(span,2)),'span_at_32px':list(np.round(span/8,3)),'span_at_48px':list(np.round(span*48/256,3))}
 if nose:result.update({'outer_muzzle_edge_x':nose,'contact_forward_delta':int((nose[0]-nose[2])*(1 if r==1 else -1))})
 return result
reports={}
for action,rows in [('mark',[(0,'front'),(3,'rear')]),('bite',[(1,'left'),(2,'right')])]:
 for r,d in rows:
  old=track(action,r,True);new=track(action,r,False)
  if max(new['span_native'])>3.5:raise AssertionError((action,d,new))
  if action=='bite' and new['contact_forward_delta']<9:raise AssertionError((action,d,new))
  reports[action+'_'+d]={'before':old,'after':new}
P.write_text(json.dumps(reports,indent=2)+'\n')
for k,v in reports.items():print(k, v['before']['span_native'],'=>',v['after']['span_native'],v['after'].get('contact_forward_delta',''))

