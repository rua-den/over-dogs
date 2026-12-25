"""Build the catalog-order 48px source comparison from validated manifests only."""
import json
from pathlib import Path
from PIL import Image, ImageDraw
D=Path(__file__).resolve().parent.parent
catalog=json.loads((D/'catalog.json').read_text())
ids=[item[0] for item in catalog['new_art_queue']];dirs=catalog['direction_order'];assert len(ids)==20 and len(dirs)==8
w=650;h=65+len(ids)*54+24;out=Image.new('RGB',(w,h),'#293039');draw=ImageDraw.Draw(out)
draw.text((12,8),'OverDogs / 20 new bare Run sources at 48 pixels / original R1 pose 7',fill='white')
for k,d in enumerate(dirs):draw.text((177+k*58,37),d.upper(),fill='#e6e8ea')
for n,id in enumerate(ids):
 p=D/id;m=json.loads((p/'manifest.json').read_text());assert m['id']==id and m['technical_count']=={'unique128':96,'unique48':96,'headings':8}
 y=62+54*n;draw.rectangle((0,y,w-1,y+53),fill=('#37414b' if n%2==0 else '#424f59'));draw.text((12,y+20),str(n+1).zfill(2)+' '+id,fill='#ffffff')
 for k,d in enumerate(dirs):
  a=Image.open(p/'atlas'/(d+'.png')).convert('RGBA');assert a.size==(1536,128)
  f=a.crop((6*128,0,7*128,128)).resize((48,48),Image.Resampling.NEAREST);out.paste(f,(162+k*58,y+1),f)
draw.text((12,h-20),'Static samples only. Full 12-frame strips, source masters and open gait/gear gates: see index.',fill='#c8d0d5')
out.save(D/'checkpoints'/'twenty-run8-48.png',optimize=True)
