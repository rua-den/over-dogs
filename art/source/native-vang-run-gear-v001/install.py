"""Copy immutable authored Vàng Run layers into Godot. No generation, scaling or frame reshuffle."""
import hashlib,io,json,shutil
from pathlib import Path
from PIL import Image,ImageChops,ImageDraw
import numpy as np
from scipy.ndimage import distance_transform_edt
here=Path(__file__).resolve().parent
root=here.parents[2]
web=root/'prototypes/p0a5-04/art'
g=root/'game/assets'
src=web/'gear-vang-run-v1'
target=g/'gear/vang-battle/run'
target.mkdir(exist_ok=True,parents=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
m=json.loads((src/'manifest.json').read_text())
body_path=g/'sprites/vang-battle_run.png'; clip_path=g/'sprites/vang-battle_run.json'
assert sha(body_path)==sha(web/'run-v2/vang-battle.png')==m['reference']['sha256']
assert sha(clip_path)==sha(web/'run-v2/vang-battle.json')==m['reference']['sha256FrameDefinitions']
meta=json.loads(clip_path.read_text()); dirs=['down','left','right','up']
assert m['directions']==meta['directions']==dirs and m['frames']==meta['frames'] and len(meta['frames'])==16
assert m['cell']==[128,128] and m['identity']=='vang-battle' and meta['framesPerDirection']==4 and m['origin']==[0,0]
assert set(m['items'])=={'red-collar','reed-collar','tin-collar','field-vest','cloth-band','blue-band','guard-band','soft-paws','leather-paws','runner-paws'}
dog=Image.open(body_path).convert('RGBA'); assert dog.size==(512,512)
checks=[]; layers={}
for item,v in m['items'].items():
 p=src/v['file']
 assert sha(p)==v['sha256']
 overlay=Image.open(p).convert('RGBA'); assert overlay.size==dog.size
 for row,face in enumerate(dirs):
  for i in range(4):
   f=meta['frames'][row*4+i];assert f['direction']==face and f['index']==i and f['pivot']==[64,119] and f['rect']==[i*128,row*128,128,128]
   x,y,w,h=f['rect']; b=dog.crop((x,y,x+w,y+h)); a=overlay.crop((x,y,x+w,y+h))
   aa=np.asarray(a.getchannel('A'))>=24;ba=np.asarray(b.getchannel('A'))>=48
   count=int(aa.sum());overspill=int((aa&(distance_transform_edt(~ba)>1.5)).sum());eyes=int(aa[:63].sum())
   changed=int((np.asarray(Image.alpha_composite(b,a))!=np.asarray(b)).any(2).sum())
   assert count>8 and changed>8 and not overspill and not eyes,(item,face,i)
   checks.append(dict(item=item,face=face,index=i,alpha=count,changed=changed,outside=overspill,eyeRegion=eyes))
 layers[item]={'slot':v['slot'],'source':'prototypes/p0a5-04/art/gear-vang-run-v1/'+v['file'],'file':v['file'],'sha256':v['sha256']}
 shutil.copyfile(p,target/v['file'])
 assert sha(target/v['file'])==sha(p)
assert not (target/'rain-coat.png').exists() and not (target/'leather-vest.png').exists()
receipt=dict(schema=1,art='vang-battle',action='run',scope='legacy-4-directions-only',sourceManifest='prototypes/p0a5-04/art/gear-vang-run-v1/manifest.json',sourceManifestSHA256=sha(src/'manifest.json'),bodyFile='res://assets/sprites/vang-battle_run.png',bodySHA256=sha(body_path),frameDefinitions='res://assets/sprites/vang-battle_run.json',frameDefinitionsSHA256=sha(clip_path),directions=dirs,cell=128,pivot=[64,119],origin=[0,0],frames=meta['frames'],paintOrder=m['paintOrder'],items=layers)
(target/'manifest.json').write_text(json.dumps(receipt,indent=2)+'\n')
(here/'pixel-checks.json').write_text(json.dumps({'body':sha(body_path),'checks':checks,'total':len(checks),'result':'PASS'},indent=2)+'\n')
print('PASS',len(checks),'overlay crop checks; 10 exact source atlas copies and exact position metadata')
