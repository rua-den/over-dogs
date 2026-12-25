#!/usr/bin/env python3
"""Export the original leather vest master to immutable registered idle poses (no dog edits)."""
from pathlib import Path
import json, hashlib
from PIL import Image, ImageOps, ImageChops, ImageFilter, ImageDraw
H=Path(__file__).resolve().parent
ROOT=H.parents[2]; G=ROOT/'game/assets'
# The retained source contains image pixels only, never metadata or transport bytes.
lines=(H/'pixels.txt').read_text().splitlines()
palette=[tuple(bytes.fromhex(c))+(255,) for c in lines[1].split(': ')[1].split()]
w,h=map(int,lines[2].split()); pix=[]
for line in lines[3:]:
 row=[]
 for run in line.split():
  ink=(0,0,0,0) if run[0]=='.' else palette[ord(run[0])-65]
  row.extend([ink]*int(run[1:] or 1))
 assert len(row)==w
 pix.extend(row)
assert len(pix)==w*h
M=Image.new('RGBA',(w,h)); M.putdata(pix); M.save(H/'pixel-master.png',optimize=True)
ARTS=['vang-battle','milo']; DIR=['down','left','right','up']
SPLIT_X=M.width//2; SPLIT_Y=M.height//2
def cut(ix,iy):
 im=M.crop((ix*SPLIT_X,iy*SPLIT_Y,(ix+1)*SPLIT_X,(iy+1)*SPLIT_Y))
 a=im.getchannel('A'); a=a.point(lambda p:255 if p>=96 else 0)
 im.putalpha(a)
 return im.crop(a.getbbox())
icon,bib,side,back=cut(0,0),cut(1,0),cut(0,1),cut(1,1)
# Collar/leg holes are cut away on worn views: native near fur, not a rendered mannequin.
# The side view was generated with an alpha foreleg hole; preserve it intact.
from PIL import ImageDraw
def open_neck(im):
 w,h=im.size
 # Triangular neck aperture, measured on this generated front surface.
 m=Image.new("L",(w,h),255)
 ImageDraw.Draw(m).polygon([(round(w*x),round(h*y)) for x,y in
   [(.19,.055),(.81,.055),(.76,.15),(.65,.32),(.51,.43),(.37,.32),(.24,.16)]],fill=0)
 im.putalpha(ImageChops.multiply(im.getchannel('A'),m))
 return im
bib=open_neck(bib)

# On Milo's brindled fur, unadjusted russet/brown panels almost disappear at 44px.
# Enlarge only the existing ImageGen brass/stitch pixels, preserving their shapes and alpha;
# no new decorative geometry. Use the same warm-stitch treatment on both dog fits.
def lift_worn(im):
 rgba=im.copy(); small=Image.new('L',im.size)
 lit=[]
 for r,g,b,a in im.getdata():
  lit.append(230 if a and r>=143 and g>=90 and r>g*1.18 and g>b*1.18 else 0)
 small.putdata(lit); small=small.filter(ImageFilter.MaxFilter(5))
 # Guard all cutouts and the dark outer ink.
 small=ImageChops.multiply(small,im.getchannel('A'))
 accent=Image.new('RGBA',im.size,(246,189,112,255))
 rgba=Image.composite(accent,rgba,small)
 rgba.putalpha(im.getchannel('A'))
 return rgba
bib,side,back=map(lift_worn,(bib,side,back))
out=Image.new('RGBA',(128,128)); small=ImageOps.contain(icon,(113,113),method=Image.Resampling.LANCZOS)
out.alpha_composite(small,((128-small.width)//2,(128-small.height)//2))
out.save(G/'gear/icon/leather-vest.webp',lossless=True,exact=True,method=6)
cat=json.loads((G/'sprites/idle-catalog.json').read_text())
fits={}; thumbs=[]
for name in ARTS:
 dog=Image.open(G/'sprites'/f'{name}_idle.png').convert('RGBA')
 # The trusted native field vest establishes where dog fur, near ear, muzzle and tail occlude
 # a garment, not its appearance. No pixels of its color or material are used.
 prior=Image.open(G/'gear'/name/'field-vest.png').convert('RGBA')
 cell=dog.width//2; assert dog.size==prior.size==(cell*2,cell*4)
 coat=Image.new('RGBA',dog.size); fits[name]=dict(cell=cell,pivot=cat['clips'][name]['pivot'],poses={})
 for row,face in enumerate(DIR):
  for col in range(2):
   bx=(col*cell,row*cell,(col+1)*cell,(row+1)*cell)
   body=dog.crop(bx); prior_a=prior.crop(bx).getchannel('A').point(lambda x:255 if x>=96 else 0)
   x0,y0,x1,y1=prior_a.getbbox()
   native=cell/128
   # Individually measured sockets: fronts are under the muzzle, side jackets reach the ribs.
   # The low-set cardigan has less clearance below its belly than Vang.
   ex=max(1,round(native))
   x0-=ex; x1+=ex; y0-=round(native); y1+=round(native)
   mat=[bib,side,ImageOps.mirror(side),back][row]
   fit=mat.resize((x1-x0,y1-y0),Image.Resampling.LANCZOS)
   layer=Image.new('RGBA',(cell,cell)); layer.alpha_composite(fit,(x0,y0))
   guard=prior_a.filter(ImageFilter.MaxFilter(2*round(native*1.5)+1))
   a=ImageChops.multiply(ImageChops.multiply(layer.getchannel('A'),guard),body.getchannel('A'))
   layer.putalpha(a.point(lambda v:0 if v<12 else v))
   assert layer.getbbox() and not ImageChops.subtract(layer.getchannel('A'),body.getchannel('A')).getbbox()
   assert layer.getbbox()[1] > .45*cell and layer.getbbox()[3] < .92*cell
   coat.alpha_composite(layer,(col*cell,row*cell))
   fits[name]['poses'][f'{face}:{col}']={'projection':[x0,y0,x1,y1],'alpha_box':layer.getbbox()}
   thumbs.append((name,face,col,body,Image.alpha_composite(body,layer)))
 coat.save(G/'gear'/name/'leather-vest.png',optimize=True)
(H/'fittings.json').write_text(json.dumps(fits,indent=2)+'\n')
# Real texture composites for every native idle pose at 44px (yard) and 74px (profile).
# Source-pixel alignment only, not described as screenshots or device tests.
review=Image.new('RGB',(880,690),'#192d2b'); d=ImageDraw.Draw(review)
for index,(name,face,col,bef,aft) in enumerate(thumbs):
 rr=index//4; cc=index%4; x=cc*220; y=rr*164+22
 d.text((x+4,y),f'{name} {face} pose {col}',fill='#f5deb6')
 for xpos,val,size in [(x+8,bef,74),(x+89,aft,74),(x+167,aft,44)]:
  img=val.resize((size,size),Image.Resampling.NEAREST)
  review.paste(img,(xpos,y+22+(74-size)),img)
 d.text((x+6,y+110),'bare 74  | worn 74 | 44',fill='#b1cdb9')
review.save(H/'review.png',optimize=True)
