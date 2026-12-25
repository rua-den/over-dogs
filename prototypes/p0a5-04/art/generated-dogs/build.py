"""Rebuild the prototype lookbook, indexed motion, accessory cutouts and QA.
Run from any directory: python build.py (Pillow, NumPy, SciPy).
No external network/photos. Source conversions, crop, registration and QA only.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
from scipy import ndimage
import numpy as np
import json,hashlib,shutil,math
P=Path(__file__).resolve().parent
SRC=P/'source'; PO=P/'pose'; QA=P/'qa'
for p in [PO,QA,P/'gear',P/'portraits']:p.mkdir(exist_ok=True)
DIRECTIONS=['down','left','right','up']
GEAR=[('red-collar','Vòng cổ đỏ','collar'),('reed-collar','Vòng cổ cói','collar'),('tin-collar','Vòng cổ thiếc','collar'),('cloth-band','Khăn cổ vải','band'),('blue-band','Khăn cổ xanh','band'),('guard-band','Khăn canh sân','band'),('soft-paws','Bọc chân mềm','paws'),('leather-paws','Bọc chân da','paws'),('runner-paws','Bọc chân chạy','paws'),('field-vest','Áo canh đồng','vest')]
ROSTER=[('vang','Vàng','Chó cỏ Việt','puppy','dogs.png'),('collie','Mực','Border Collie','adult','border-collie-v2.webp'),('milo','Milo','Cardigan Welsh Corgi','adult','milo-v2.webp'),('golden','Bắp','Golden Retriever','adult','golden-retriever-v1.webp'),('dachshund','Lạp Xưởng','Dachshund','adult','dachshund-v2.webp'),('pug','Bánh Bao','Pug','adult','pug-v2.webp')]
dumps=lambda path,x:path.write_text(json.dumps(x,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
sha=lambda b:hashlib.sha256(b).hexdigest()
def blob_id(p):
 b=p.read_bytes();return hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()
def pngweb(im,path): im.save(path,'WEBP',lossless=True,method=5,exact=True)
def bounded(im,n,pad):
 ar=im.convert('RGBA');bb=ar.getchannel('A').point(lambda x:255 if x>24 else 0).getbbox();assert bb
 ar=ar.crop(bb);ar.thumbnail((n-2*pad,n-2*pad),Image.Resampling.LANCZOS)
 out=Image.new('RGBA',(n,n));out.alpha_composite(ar,((n-ar.width)//2,(n-ar.height)//2));return out
def track(f,r):
 a=np.asarray(f.convert('RGBA'))[213:238];mask=np.all(a[:,:,:3]>150,axis=2)&(a[:,:,3]>190);lab,n=ndimage.label(mask);pool=[]
 for k,sl in enumerate(ndimage.find_objects(lab),1):
  ys,xs=np.where(lab[sl]==k);m=len(ys)
  if m>260: pool.append((xs.mean()+sl[1].start,ys.mean()+sl[0].start+213))
 expected=[[96,143],[101],[158],[110]][r];out=[]
 for x in expected:
  choices=[p for p in pool if abs(x-p[0])<22];assert choices,(r,x,pool)
  p=min(choices,key=lambda p:abs(p[0]-x));out.append([round(float(p[0]),3),round(float(p[1]),3)])
 return out
def translation(f,dx):
 bb=f.getchannel('A').getbbox();assert bb and bb[0]+dx>=0 and bb[2]+dx<=f.width
 out=Image.new('RGBA',f.size);out.alpha_composite(f,(dx,0));return out
def span(z):return np.round(np.ptp(np.asarray(z),axis=0),3).tolist()
def font(size,bold=False):
 for base in ['/usr/share/fonts/truetype/dejavu/DejaVuSans','/usr/share/fonts/truetype/liberation2/LiberationSans']:
  try:return ImageFont.truetype(base+('-Bold' if bold else '')+'.ttf',size)
  except OSError:pass
 return ImageFont.load_default()
def build():
 m={'version':1,'stage':'P0A.5-04 / P0-F11','status':'prototype technical candidate; not owner art approval','directions':DIRECTIONS,'gear':[],'roster':[],'clips':{},'staticTryOn':{}}
 gear=Image.open(SRC/'gear-sheet.png').convert('RGBA');w,h=gear.size;a=np.asarray(gear.getchannel('A'));assert a.min()==0 and a.max()==255
 # Adjust each row's mechanical grid to its transparent seams: never slice a boot or knot.
 def seam(hist,target,radius):
  lo=max(0,int(target-radius));hi=min(len(hist),int(target+radius)+1)
  return min(range(lo,hi),key=lambda x:(int(hist[x]),abs(x-target)))
 ycut=seam((a>24).sum(axis=1),h/2,h*.08)
 for row,(y0,y1) in enumerate([(0,ycut),(ycut,h)]):
  hist=(a[y0:y1]>24).sum(axis=0);xs=[0]+[seam(hist,w*k/5,w*.055) for k in range(1,5)]+[w]
  for col in range(5):
   i=row*5+col;slug,name,slot=GEAR[i];rect=(xs[col],y0,xs[col+1],y1)
   tile=gear.crop(rect);trim=tile.getchannel('A').point(lambda x:255 if x>24 else 0).getbbox()
   assert trim and trim[0]>0 and trim[2]<tile.width and trim[1]>0 and trim[3]<tile.height,(slug,rect,trim)
   img=bounded(tile,128,6);file='gear/'+slug+'.webp';pngweb(img,P/file)
   m['gear'].append(dict(id=slug,name=name,slot=slot,file=file,sourceRect=list(rect),px=128,usage='inventory icon'))
 # Portrait sources are already in the repo and unchanged; puppy is the actual yard tile, NOT the adult co-vang.
 for slug,name,breed,age,src in ROSTER:
  f=(P.parents[2]/'p0a5-03'/src) if slug=='vang' else (P.parent/'roster-v003'/src)
  im=Image.open(f).convert('RGBA');rect=[0,0,im.width//4,im.height//4] if slug=='vang' else [0,0,im.width,im.height]
  im=im.crop(rect).resize((128,128),Image.Resampling.LANCZOS);file='portraits/'+slug+'.webp';pngweb(im,P/file)
  m['roster'].append(dict(id=slug,name=name,breed=breed,age=age,file=file,px=128,source=f.relative_to(P.parents[2]).as_posix(),sourceRect=rect,sourceSHA256=sha(f.read_bytes()),usage='static identity; no gait inferred'))
 # Two honest front-layer try-ons from the generated collar: isolated foreband and pendant only, no cutout of a dog.
 rc=Image.open(P/'gear/red-collar.webp').convert('RGBA');b=rc.getchannel('A').point(lambda x:255 if x>42 else 0).getbbox()
 strip=rc.crop((b[0]+3,round(b[1]+(b[3]-b[1])*.45),b[2]-3,b[3]));pngweb(strip,PO/'red-collar-front.webp')
 # Normalize on *untrimmed 128-square portrait*; accessory forward edge slopes along the chest.
 for id,center,extent,angle in [('milo',(85,88),(24,12),-19),('collie',(91,56),(27,14),-21)]:
  face=Image.open(P/'portraits'/f'{id}.webp').convert('RGBA');band=strip.resize(extent,Image.Resampling.LANCZOS).rotate(angle,Image.Resampling.BICUBIC,expand=True)
  face.alpha_composite(band,(center[0]-band.width//2,center[1]-band.height//2));file=f'pose/{id}-red-collar-fit.webp';pngweb(face,P/file)
  m['staticTryOn'][id]={'item':'red-collar','file':file,'center':center,'size':extent,'rotationCCW':angle,'pose':'static portrait only; no inferred moving socket'}
 # Original four-direction Milo sprites are explicitly published generated art (not the personal dog reference).
 clipdefs={'mark':('d874700ce745a23856b0526013a901874b6620c7',[130,150,310,190],['stand','shift','leg_lift','settle'],2),
 'idle':('e22de6f7f1918e7036e9d4e2671f9ec8bc46f04a','420 420'.split(),['attentive','relaxed'],None)}
 reg=[[0,-1,0,0],[0,-1,-6,-5],[0,6,7,9],[0,0,0,0]]
 support=['front R and L (view-left then view-right)','near forepaw (dog left flank visible)','near forepaw (dog right flank visible)','left hind paw (right hind lifts)']
 results={};buffers={}
 for action,(oid,ms,terms,event) in clipdefs.items():
  f=SRC/f'milo-{action}-original.png';assert blob_id(f)==oid;im=Image.open(f).convert('RGBA');cols=len(ms);ms=list(map(int,ms));assert im.size==(256*cols,1024)
  out=Image.new('RGBA',im.size);meta=[];buffers[action]=[]
  for r,d in enumerate(DIRECTIONS):
   bef=[];aft=[];hashes=[]
   for i in range(cols):
    box=[i*256,r*256,(i+1)*256,(r+1)*256];s=im.crop(box);dx=reg[r][i] if action=='mark' else 0
    v=translation(s,dx);out.alpha_composite(v,(i*256,r*256));hashes.append(sha(v.tobytes()))
    row={'index':i,'direction':d,'pose':terms[i],'rect':[box[0],box[1],256,256],'pivot':[128,238],'ms':ms[i],'event':'visual_leg_lift' if i==event else None,'registrationX':dx}
    if action=='mark':
     bef.append(track(s,r));land=track(v,r);aft.append(land);row['plantedPaws']=land
    meta.append(row);buffers[action].append(v)
   assert len(set(hashes))==cols,(action,d,'duplicate frames')
   if action=='mark':
    old,new=span(bef),span(aft);assert np.max(new)<=3.5,(d,new)
    results[d]={'anatomy':support[r],'landmarksXY':aft,'sourceSpanXY':old,'exportSpanXY':new,'at32px':np.round(np.array(new)/8,3).tolist(),'at48px':np.round(np.array(new)*48/256,3).tolist()}
  name='pose/milo-'+action+'.webp';pngweb(out,P/name)
  assert np.array_equal(np.asarray(Image.open(P/name).convert('RGBA'))[:,:,3],np.asarray(out)[:,:,3])
  m['clips'][action]={'file':name,'cell':256,'columns':cols,'rows':4,'directions':DIRECTIONS,'durationMs':ms,'loopInReview':True,'frames':meta,'sha256':sha((P/name).read_bytes()),'upstreamGitBlob':oid,'source':'source/'+f.name}
 dumps(QA/'paw-registration.json',results);dumps(P/'manifest.json',m)
 (P/'manifest.js').write_text('/* Generated by build.py; offline/local-file review mirror. */\nwindow.OverDogsLookbook='+json.dumps(m,ensure_ascii=False,separators=(',',':'))+';\n',encoding='utf8')
 # Real target-size contact sheet; deliberately separate technical tracks from static portraits.
 canvas=Image.new('RGB',(840,640),'#f4eacb');dr=ImageDraw.Draw(canvas)
 dr.rounded_rectangle((14,14,826,626),radius=22,fill='#faf2dc',outline='#d3c69e',width=2)
 dr.text((34,30),'XÓM NHỎ  /  SỔ MẪU',font=font(23,True),fill='#294b3a')
 dr.text((35,65),'6 chân dung gốc · 10 món trong túi · Milo nhìn từ 4 hướng',font=font(15),fill='#536548')
 def art(path,xy,size):
  im=Image.open(path).convert('RGBA').resize((size,size),Image.Resampling.LANCZOS);canvas.paste(im,xy,im)
 for i,d in enumerate(m['roster']):
  x=34+i*130;art(P/d['file'],(x,97),90);dr.text((x,191),d['name'],font=font(14,True),fill='#344736')
 for i,d in enumerate(m['gear']):
  x=39+(i%5)*151;y=241+(i//5)*69;art(P/d['file'],(x,y),40);dr.text((x,y+40),d['name'],font=font(12,True),fill='#35483a')
 dr.line((35,398,805,398),fill='#d8ccaa',width=1);dr.text((35,410),'Đánh dấu  /  4 nhịp riêng ở đúng cỡ sân 48 px',font=font(15,True),fill='#36513c')
 for r,d in enumerate(['Xuống','Trái','Phải','Lên']):
  x=35+196*r;dr.text((x,445),d,font=font(13,True),fill='#40573c')
  for j in range(4):
   t=buffers['mark'][r*4+j].resize((48,48),Image.Resampling.NEAREST);canvas.paste(t,(x+j*48,474),t)
 dr.text((35,548),'Trình soi cho phép dừng chính xác từng khung và đối chiếu chân trụ.',font=font(15),fill='#36513c')
 dr.text((35,581),'Bản thử kỹ thuật. Chưa nghiệm thu trên thiết bị thật hoặc duyệt sản xuất.',font=font(13),fill='#6c6755')
 canvas.save(QA/'contact-sheet.webp','WEBP',quality=89,method=5)
 print(json.dumps({'roster':len(m['roster']),'gear':len(m['gear']),'views':len(results),'uniqueMarkFrames':len(set(sha(x.tobytes()) for x in buffers['mark'])),'maxSpanNative':max(np.max(x['exportSpanXY']) for x in results.values())},default=float))
if __name__=='__main__':build()
