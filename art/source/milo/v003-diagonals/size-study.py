from PIL import Image,ImageDraw
from pathlib import Path
import numpy as np, json, sys, hashlib
p=Path(__file__).parent; d=sys.argv[1]; p2=p/('ask-'+d)
a=np.array(Image.open(p2/'generated.png').convert('RGB')); req=json.load(open(p2/'request.json')); m=np.array(Image.open(p2/'master.png').convert("RGBA")); mx,my=req['masterAt']; h,w=m.shape[:2]; on=m[...,3]>0; diff=np.zeros((h,w))
for dx in [2,4,6]:
 for dy in [2,4,6]:
  got=a[my*8+dy:my*8+dy+h*8:8,mx*8+dx:mx*8+dx+w*8:8].astype(float); diff=np.maximum(diff,np.abs(got-m[...,:3]).sum(2))
nom=float(np.mean(diff[on]<60))
r=a[:,768:]; x=r.astype(np.int16); bg=(x[:,:,2]>120)&(x[:,:,2]>2*np.maximum(x[:,:,0],x[:,:,1])+25)
alpha=(~bg).astype(np.uint8)*255
rgba=Image.fromarray(np.dstack([r,alpha])); bbox=rgba.getbbox(); c=rgba.crop(bbox); size=tuple(round(t/4) for t in c.size); c=c.resize(size,Image.Resampling.NEAREST); fixed=Image.new('RGBA',(256,256)); fixed.alpha_composite(c,(128-size[0]//2,238-size[1])); fixed.save(p2/'raw-diagnostic-fixed.png')
img=Image.new('RGB',(780,350),'#1c2324'); dr=ImageDraw.Draw(img); names=['front','back','west','east','new '+d]; sprites=[Image.open(p/(i+'-source.png')) for i in names[:-1]]+[fixed]
for j,(name,s) in enumerate(zip(names,sprites)):
 dr.text((15+j*150,10),name,fill='white')
 for i,n in enumerate([32,48,64,112]):
  c=s.resize((n,n),Image.Resampling.NEAREST)
  y=[30,75,140,220][i]; dr.rectangle((j*150+12,y,j*150+132,y+n+2),fill='#dec9aa' if i%2==0 else '#38484a')
  img.paste(c,(j*150+36,y),c)
img.save(p2/'size-study.png')
print(json.dumps({"nominal_master_match":nom,"raw_image_shape":list(a.shape),"raw_keyed_bbox":list(bbox),"diagnostic_pixels_size":size,"raw_sha256":hashlib.sha256((p2/'generated.png').read_bytes()).hexdigest(),"note":"Nominal fixed-grid equality diagnostic, not upstream strict readback. Raw keyed output not accepted palette/rig."},indent=2))
