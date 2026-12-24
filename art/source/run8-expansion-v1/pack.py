"""Pack real, individually generated masters. Original pixels only; no creation, motion interpolation, mirroring or synthetic art."""
import argparse,hashlib,json,statistics,sys
from pathlib import Path
from PIL import Image
from scipy import ndimage
import numpy as np
R=Path(__file__).resolve().parent
sys.path.insert(0,str(R.parent/'vang-run8-v1'))
from pack import bbox_art  # Vàng source alpha/component contract, NOT a body template
def h(x):return hashlib.sha256(x).hexdigest()
def emit(p,d):p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n')
def mask48(f):return np.array(f.getchannel('A'))>0
def main(folder, only=None):
 D=R/folder; C=json.loads((R/'catalog.json').read_text()); direction=C['direction_order']; assert folder in dict(C['new_art_queue']) and not folder in C['existing_ids']
 assert len(dict(C['new_art_queue']))==20 and not(set(dict(C['new_art_queue']))&set(C['existing_ids']))
 selected=direction if only is None else [only]
 assert all(d in direction for d in selected)
 (D/'atlas').mkdir(exist_ok=True)
 mini=Image.new('RGBA',(48*12,48*len(selected))); seen=set();small=set(); cells={}
 manifest={'id':folder,'scope':'Source candidate, not integrated','direction_order':direction,'timings_ms':[32,30,32,30,32,32,32,30,32,30,32,32], 'pivot':[64,116],'cell':[128,128],'atlas_rect_rule':'[128*i,0,128,128] i=0..11','origin':'Independent built-in ImageGen masters with exact prompts, identity from master E. Derived data: alpha cleanup, uniform scale per original sheet, pivot registration and nearest sampling only. No copied/mirrored/synthesized poses.','gear':'bare; no equipped layers fitted, no slot enabled','layers':['bare body'],'rights':'Source publication authorized for the project; commercial clearance not established','directions':{}}
 for row,d in enumerate(selected):
  path=D/'masters'/(d+'.png'); im=Image.open(path).convert('RGBA'); w,hh=im.size; crops=[]; boxes=[]
  # Some independently painted limbs cross a mathematical 1/4-width line
  # despite intact transparent space between neighbours. Find the real gutters;
  # never clip the limb or silently recover a sheet missing a major component.
  audit_overrides={}
  matte_cfg=D/'source-alpha.json'
  if matte_cfg.exists() and d in json.loads(matte_cfg.read_text()):
   recipe=json.loads(matte_cfg.read_text())[d]
   assert recipe['master_sha256']==h(path.read_bytes()) and 112<=recipe['floor']<=224
   aa=np.array(im.getchannel('A'));aa[aa<recipe['floor']]=0;im.putalpha(Image.fromarray(aa));audit_overrides['source_alpha']=recipe
  mask=np.asarray(im)[:,:,3]>=112; cc,num=ndimage.label(mask,structure=np.ones((3,3)))
  cleanup_info=None
  spec=D/'source-cleanups.json'
  if spec.exists() and d in json.loads(spec.read_text()):
   recipe=json.loads(spec.read_text())[d]
   assert recipe['method']=='keep_exact_twelve_disconnected_body_components' and recipe['master_sha256']==h(path.read_bytes())
   sz=np.bincount(cc.ravel()); sz[0]=0; rank=np.argsort(sz)[::-1]; assert len(rank)>=13 and sz[rank[11]]>=3000 and sz[rank[11]]>=25*max(1,sz[rank[12]])
   keep=np.isin(cc,rank[:12]); alpha=np.array(im.getchannel('A')); alpha[~keep]=0; im.putalpha(Image.fromarray(alpha));mask=alpha>=112
   cc,num=ndimage.label(mask,structure=np.ones((3,3)));assert num==12
   cleanup_info={'method':recipe['method'],'min_body_area':int(sz[rank[11]]),'largest_rejected_disconnected_area':int(sz[rank[12]]),'original_intact':True,'note':recipe['note']}
  bounds=[(sl[1].start,sl[0].start,sl[1].stop,sl[0].stop) for sl in ndimage.find_objects(cc) if sl and sl[1].stop-sl[1].start>w*.022 and sl[0].stop-sl[0].start>hh*.035 and np.sum(mask[sl])>350]
  ys=[round(y*hh/3) for y in range(4)]
  gutter_cfg=D/'source-gutters.json'
  if gutter_cfg.exists() and d in json.loads(gutter_cfg.read_text()):
   recipe=json.loads(gutter_cfg.read_text())[d];assert recipe['master_sha256']==h(path.read_bytes())
   groups=[[b for b in bounds if y*hh/3<(b[1]+b[3])*.5<(y+1)*hh/3] for y in range(3)]
   assert all(len(g)==4 for g in groups)
   gaps=[(max(b[3] for b in groups[i]),min(b[1] for b in groups[i+1])) for i in (0,1)]
   assert all(hi-lo>=4 for lo,hi in gaps)
   ys=[0]+[(lo+hi)//2 for lo,hi in gaps]+[hh];audit_overrides['true_horizontal_gutters']={'recipe':recipe,'open_intervals':gaps,'cuts':ys}
  rows=[]
  for y in range(3):
   group=sorted([b for b in bounds if y*hh/3<(b[1]+b[3])*.5<(y+1)*hh/3])
   assert len(group)==4,(d,'not exactly four subjects in row',y,len(group))
   xs=[0]+[(a[2]+b[0])//2 for a,b in zip(group,group[1:])]+[w]
   assert all(b[0]-a[2]>=4 for a,b in zip(group,group[1:])),(d,'neighbouring subjects collide',y)
   rows.extend([(xs[x],ys[y],xs[x+1],ys[y+1]) for x in range(4)])
  for i,box in enumerate(rows):
   crop,bounds,secondary=bbox_art(im.crop(box)); margins=(bounds[0],bounds[1],box[2]-box[0]-bounds[2],box[3]-box[1]-bounds[3])
   if min(margins)<2 or secondary>.18:raise ValueError(f'{folder}/{d} slot {i+1} needs visual inspection: margins {margins}, secondary {secondary}')
   crops.append(crop);boxes.append([bounds[0]+box[0],bounds[1]+box[1],bounds[2]+box[0],bounds[3]+box[1]])
  # One physical scale for all 12 poses of each independently authored master.
  # The length ceiling keeps extended limbs/tails in the cell without per-pose scaling.
  scale=min(84/statistics.median(c.height for c in crops),101/max(c.width for c in crops),100/max(c.height for c in crops))
  strip=Image.new('RGBA',(1536,128)); frames=[]; masks=[]
  for i,c in enumerate(crops):
   wh=tuple(max(1,round(v*scale)) for v in c.size); p=c.resize(wh,Image.Resampling.NEAREST)
   # Common ground registration; 0 lift bias. No additional manufactured pose variation.
   f=Image.new('RGBA',(128,128));f.paste(p,(64-wh[0]//2,116-wh[1]));strip.paste(f,(128*i,0)); v=f.resize((48,48),Image.Resampling.NEAREST);mini.paste(v,(i*48,row*48));masks.append(mask48(v))
   a,b=h(f.tobytes()),h(v.tobytes()); assert a not in seen and b not in small,(d,i,'duplicate');seen.add(a);small.add(b)
   frames.append({'i':i,'source_box':boxes[i],'alpha_bounds':f.getchannel('A').getbbox(),'sha256_rgba128':a,'sha256_rgba48':b,'ms':manifest['timings_ms'][i]})
  pathout=D/'atlas'/f'{d}.png';strip.save(pathout,optimize=True)
  ds=[round(100*(a^b).sum()/(a|b).sum(),1) for a,b in zip(masks,masks[1:]+masks[:1])]
  manifest['directions'][d]={'master':f'masters/{d}.png','master_sha256':h(path.read_bytes()),'master_px':[w,hh],'uniform_scale':round(scale,8),'atlas_sha256':h(pathout.read_bytes()),'frames':frames,'cyclic_silhouette_delta48_pct':ds}
  if cleanup_info: manifest['directions'][d]['alpha_cleanup']=cleanup_info
  manifest['directions'][d].update(audit_overrides)
 expected=12*len(selected)
 assert len(seen)==expected and len(small)==expected
 manifest['loop_ms']=sum(manifest['timings_ms']);manifest['technical_count']={'unique128':len(seen),'unique48':len(small),'headings':len(selected)}
 if only:
  manifest['scope']='INCOMPLETE single heading only. Does not count toward completed Run packs.'
  manifest['direction_order']=selected
 mini.save(D/('review48.png' if not only else only+'-only48.png'),optimize=True);emit(D/('manifest.json' if not only else only+'-only.json'),manifest)
 print(folder, len(selected),'directions,',expected,'unique at 128 and 48px; intact original source. Visual/gear acceptance separate.')
if __name__=='__main__':main(sys.argv[1],sys.argv[2] if len(sys.argv)>2 else None)
