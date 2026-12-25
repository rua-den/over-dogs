#!/usr/bin/env python3
"""Geometry, clean-alpha, native sprite previews and deterministic export checks. Does not claim owner art approval."""
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw
import json,hashlib,subprocess,sys
ROOT=Path(__file__).resolve().parents[2]; M=ROOT/'art/source/milo/v002/manifest.json'; OUT=ROOT/'docs/qa/milo-v002'; m=json.loads(M.read_text()); cell=256
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def font(n):
 try:return ImageFont.truetype('DejaVuSans.ttf',n)
 except:return ImageFont.load_default()
def frame(img,i,d,k):return img.crop((i*256,d*256,(i+1)*256,(d+1)*256)).resize((k,k),Image.Resampling.NEAREST)
outputs=[ROOT/c['atlas'] for c in m['clips']];hashes=[digest(p) for p in outputs]
subprocess.run([sys.executable,str(ROOT/'tools/art/export_milo.py')],check=True)
assert [digest(p) for p in outputs]==hashes
for trial,p in [('run','milo256.png'),('idle','milo-idle256.png')]:assert digest(ROOT/'prototypes/p0a5-03'/p)==digest(ROOT/f'assets/milo/v002/{trial}.png')
ims=[];total=0;checks={}; cps=m['clips']
for clip,p in zip(cps,outputs):
 im=Image.open(p).convert('RGBA');ims.append(im);n=clip['columns']
 assert im.size==(n*256,1024);assert len(clip['frames'])==n*4
 assert len(clip['frames'])==len({(f['direction'],f['index']) for f in clip['frames']})
 allhash=set();bounds=[]
 for f in clip['frames']:
  d=clip['directions'].index(f['direction']);i=f['index'];x,y,w,h=f['rect'];assert (x,y,w,h)==(i*256,d*256,256,256)
  pix=im.crop((x,y,x+256,y+256));a=pix.getchannel('A');box=a.getbbox();assert box and box[1]>=4 and box[0]>=4 and box[2]<=252 and box[3]==238
  assert len(a.getcolors())==2 and {k for _,k in a.getcolors()}=={0,255}
  assert f['pivot']==[128,238];assert 0<f['ms']<1000;allhash.add(hashlib.sha256(pix.tobytes()).digest());total+=1;bounds.append(box)
 assert len(allhash)==len(clip['frames'])
 checks[clip['action']]={'frame_count':len(allhash),'all_unique_rgba':True,'bottom_contact_y':238,'bounds_left_min':min(x[0] for x in bounds),'bounds_right_max_exclusive':max(x[2]for x in bounds),'atlas_sha256':digest(p)}
assert total==72
# Five visual strips (all four headings) at actual 32/48 and native camera.
actions=['ĐỨNG','ĐI','CHẠY','CẮN','ĐÁNH DẤU'];dirs=['Xuống','Trái','Phải','Lên'];bg=(19,42,43);card=(33,64,63)
def scene(t=None):
 w,h=750,602;img=Image.new('RGB',(w,h),bg);dr=ImageDraw.Draw(img);dr.text((20,12),'MILO  /  CARDIGAN VỆN',font=font(25),fill='#fff0cd');dr.text((20,48),'5 động tác · 4 hướng · 72 khung gốc',font=font(16),fill='#c6dccb')
 for j,cap in enumerate(actions):dr.text((102+126*j,87),cap,font=font(15),fill='#ffdd78')
 for d,cap in enumerate(dirs):
  dr.text((12,143+103*d),cap,font=font(14),fill='#d5e5da')
  for j,(clip,atlas) in enumerate(zip(cps,ims)):
   times=[f['ms'] for f in clip['frames'][:clip['columns']]];k=([0,0,0,1,2][j] if t is None else next(i for i in range(len(times)) if (t%sum(times))<sum(times[:i+1])))
   xx,yy=80+126*j,111+103*d;dr.rounded_rectangle([xx,yy,xx+117,yy+96],6,fill=card if d%2==0 else (222,210,179));z=frame(atlas,k,d,103);img.paste(z,(xx+7,yy-3),z)
 dr.text((18,540),'Cỡ dùng thật',font=font(15),fill='#ffdd78')
 for j,k in enumerate((32,48)):
  x=145+j*190;dr.text((x,548),str(k)+' px',font=font(13),fill='white');z=frame(ims[0],0,1,k);img.paste(z,(x+55,529 if k==48 else 539),z)
 return img
scene().save(OUT/'milo-contact.png',optimize=True)
# 30 unique time samples across all five independent clip timers.
fr=[scene(i*80) for i in range(30)]
fr[0].save(OUT/'milo-motion.gif',save_all=True,append_images=fr[1:],duration=80,loop=0,optimize=True)
(OUT/'validation.json').write_text(json.dumps({'frames_checked':total,'all_rgba_unique_within_actions':True,'all_native_extents_pass':True,'transparent_binary_edges':True,'reopen_5_openraster_and_export_again':True,'pixel_and_byte_identical_regeneration':True,'runtime_aliases_identical':True,'actions':checks},indent=2)+'\n')
print(json.dumps(checks))

