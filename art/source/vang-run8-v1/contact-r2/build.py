"""Pack actual ImageGen patches into a private trial; render NO new poses."""
from pathlib import Path
import hashlib,json,sys,statistics
import numpy as np
from PIL import Image
R=Path(__file__).resolve().parent; BASE=R.parent; sys.path.insert(0,str(BASE))
from pack import bbox_art,LIFT
GIT="669436c7e135edbc3d7be685cc3f37c74bd89a72"
def sha(b):return hashlib.sha256(b).hexdigest()
def fd(p):return sha(p.read_bytes())
def rect(s,i):return s.crop((i*128,0,(i+1)*128,128))
def face(p):return Image.open(p).convert("RGBA")
def actual(p):return p.resize((48,48),Image.Resampling.NEAREST)
def diffs(c):
 m=[np.array(actual(v))[:,:,3]>0 for v in c]
 return [round(100*(a^b).sum()/(a|b).sum(),1) for a,b in zip(m,m[1:]+m[:1])]
def feet(c):
 a=np.asarray(c)[:,:,3]>0
 return [int(np.where(a[90:,lo:hi])[0].max()+90) for lo,hi in [(43,63),(65,85)]]
def collar(c):
 a=np.array(c); r,g,b=(a[:,:,k].astype(int) for k in range(3)); y,x=np.where((a[:,:,3]>0)&(r>110)&(g*2<r)&(b*2<r)&(np.indices(r.shape)[0]>58))
 return None if len(x)==0 else [round(float(x.mean()),1),round(float(y.mean()),1)]
def build():
 (R/'atlas').mkdir(exist_ok=True)
 targets={'s':[2,3],'n':[7,8],'nw':[10,11],'se':[10,11]}
 base=json.loads((BASE/'manifest.json').read_text())
 M={'origin_git':GIT,'status':'PRIVATE_GAIT_TRIAL','runtime_changed':False,'direction_order':base['facing_order'],'cell':[128,128],'pivot':[64,119],'timing_ms':[30]*12,'loop_ms':360,'source_skill':['od-dog-design','od-animation','od-asset-qa'],'authorship':'New S,N,NW: ImageGen source PNG as returned, 2 original poses each. SE: reuses predecessor trial; all other positions exactly frozen. Only alpha cleanup, crops, a single uniform registration scale for each source pair, ground-pivot placement and nearest atlas packing. No mirroring or interpolation.','publication_rights':'not established; internal review only','directions':{}}
 # Output is an isolated candidate. Never touch base atlases or production.
 proof=Image.new('RGBA',(12*48,16*48))
 seen=set(); seen48=set(); changed_count=0
 for j,d in enumerate(M['direction_order']):
  source=face(BASE/'atlas'/f'{d}.png'); result=source.copy()
  if d in ('s','n','nw'):
   raw=face(R/f'{d}.png'); w,h=raw.size
   cuts=[]; src_boxes=[]
   for i in range(2):
    box=(round(i*w/2),0,round((i+1)*w/2),h)
    cell,bounds,second=bbox_art(raw.crop(box))
    assert min(bounds[0],bounds[1],box[2]-box[0]-bounds[2],h-bounds[3])>1 and second<0.1
    cuts.append(cell);src_boxes.append([bounds[0]+box[0],bounds[1],bounds[2]+box[0],bounds[3]])
   # Keep actual scale uniform across this pair and preserve height/head size against two BOUNDARY poses. Uniform integer registration, not retouching.
   goal={'s':84,'n':87,'nw':90}[d]
   scale=goal/statistics.median(c.height for c in cuts)
   for k,src in zip(targets[d],cuts):
    wh=tuple(round(v*scale) for v in src.size); thumb=src.resize(wh,Image.Resampling.NEAREST); out=Image.new('RGBA',(128,128))
    x=64-wh[0]//2; y=119-wh[1]-LIFT[k]; assert x>=2 and y>=2
    out.paste(thumb,(x,y));result.paste(out,(k*128,0))
   extra={'raw_png':d+'.png','raw_sha256':fd(R/f'{d}.png'),'reference_png':'../masters/'+d+'.png','reference_sha256':fd(BASE/'masters'/f'{d}.png'),'raw_bounds':src_boxes,'uniform_scale':round(scale,8),'newly_authored':2}
  elif d=='se':
   result=face(BASE/'proof'/'se03-trial-atlas.png')
   extra={'raw_png':'../masters/se03.png','raw_sha256':fd(BASE/'masters'/'se03.png'),'existing_patch':'../build_se03_trial.py','newly_authored':0}
  else: extra={'newly_authored':0}
  old=[rect(source,i) for i in range(12)]; new=[rect(result,i) for i in range(12)]
  changed=[i for i in range(12) if old[i].tobytes()!=new[i].tobytes()]
  assert changed==targets.get(d,[]),(changed,d)
  changed_count+=len(changed)
  for i in range(12):
   f=new[i]; mini=actual(f)
   assert sha(f.tobytes()) not in seen and sha(mini.tobytes()) not in seen48
   seen.add(sha(f.tobytes()));seen48.add(sha(mini.tobytes()))
   for idx,v in enumerate([old[i],f]):proof.paste(actual(v),(i*48,(j*2+idx)*48))
  result.save(R/'atlas'/f'{d}.png',optimize=True)
  M['directions'][d]={**extra,'atlas_sha256':fd(R/'atlas'/f'{d}.png'),'baseline_atlas_sha256':fd(BASE/'atlas'/f'{d}.png'),'changed_frames_1based':[i+1 for i in changed],'old_cyclic_silhouette_delta48_pct':diffs(old),'new_cyclic_silhouette_delta48_pct':diffs(new),'fore_hind_contact_proxy_y_not_identity':{str(i+1):[feet(old[i]),feet(new[i])] for i in changed} if d in ('s','n') else {},'red_collar_proxy_old_new128':{str(i+1):[collar(old[i]),collar(new[i])] for i in changed}}
 assert len(seen)==96 and len(seen48)==96 and changed_count==8
 proof.save(R/'before-after-48.png',optimize=True)
 M['coverage']={'frames128_unique':len(seen),'frames48_unique':len(seen48),'fresh_drawn_positions':6,'reused_SE03_positions':2,'unchanged_positions':88}
 (R/'manifest.json').write_text(json.dumps(M,indent=2)+'\n')
 print('PASS '+str(M['coverage']))
 for d in ('s','n','nw','se'):
  a=M['directions'][d]; print(d,'changed',a['changed_frames_1based'],'old/new peaks',max(a['old_cyclic_silhouette_delta48_pct']),max(a['new_cyclic_silhouette_delta48_pct']),'11→12',a['old_cyclic_silhouette_delta48_pct'][10],a['new_cyclic_silhouette_delta48_pct'][10], '12→1',a['old_cyclic_silhouette_delta48_pct'][11],a['new_cyclic_silhouette_delta48_pct'][11], 'feet',a['fore_hind_contact_proxy_y_not_identity'])
if __name__=='__main__':build()
