#!/usr/bin/env python3
"""Pack the actual ImageGen masters into editable OpenRaster frame layers; no procedural drawing."""
from pathlib import Path
from PIL import Image
from scipy import ndimage
import numpy as np, io,json,zipfile,hashlib,sys,xml.etree.ElementTree as E
ROOT=Path(__file__).resolve().parents[2]; SRC=ROOT/'art/source/milo/v002'; OUT=ROOT/'assets/milo/v002'
DIRS=['down','left','right','up']; SPECS={'idle':[420,420],'walk':[145,145,145,145],'run':[100,100,100,100],'bite':[110,80,95,155],'mark':[130,150,310,190]}
STAGES={'idle':['attentive','relaxed'],'walk':['step_a','pass_a','step_b','pass_b'],'run':['reach_a','gather_a','reach_b','gather_b'],'bite':['brace','open','contact','recover'],'mark':['stand','shift','leg_lift','settle']}
def png(im):
 b=io.BytesIO();im.save(b,format='PNG',compress_level=7);return b.getvalue()
def writezip(z,path,b):
 x=zipfile.ZipInfo(path,(2026,1,1,0,0,0));x.compress_type=zipfile.ZIP_STORED;z.writestr(x,b)
def import_master(a,path):
 im=Image.open(path).convert('RGBA'); ar=np.array(im); nc=len(SPECS[a]); h,w=ar.shape[:2]
 lab,n=ndimage.label(ar[:,:,3]>=118,structure=np.ones((3,3),int)); boxes=ndimage.find_objects(lab)
 candidates=[]
 for k,sl in enumerate(boxes,1):
  sy,sx=sl; bw=sx.stop-sx.start;bh=sy.stop-sy.start
  if bw<w/nc*.20 or bh<h/4*.2:continue
  cm=lab[sl]==k; area=cm.sum()
  if area<w*h/(4*nc)*.05:continue
  candidates.append((k,(sx.start,sy.start,sx.stop,sy.stop)))
 if len(candidates)!=4*nc:raise ValueError(f'{a}: {len(candidates)} components vs {4*nc} expected: {candidates}')
 candidates.sort(key=lambda p:(p[1][1]+p[1][3])/2)
 frames=[];sheet=Image.new('RGBA',(256*nc,1024)); layers=[]
 for row,direction in enumerate(DIRS):
  rowc=sorted(candidates[row*nc:(row+1)*nc],key=lambda b:b[1][0])
  dims=[(bb[2]-bb[0],bb[3]-bb[1]) for _,bb in rowc]
  side=row in (1,2)
  targetw=232 if a=='run' else 221
  targeth=(207 if a=='bite' else 217)
  scale=min(targetw/max(u[0] for u in dims),targeth/max(u[1] for u in dims))
  for col,(k,bb) in enumerate(rowc):
   x,y,x2,y2=bb
   sub=ar[y:y2,x:x2].copy();mask=(lab[y:y2,x:x2]==k)
   sub[:,:,3]=mask.astype(np.uint8)*255
   sub[~mask,:3]=0
   patch=Image.fromarray(sub).resize((max(1,round((x2-x)*scale)),max(1,round((y2-y)*scale))),Image.Resampling.NEAREST)
   alpha=np.asarray(patch)[:,:,3]; ah,aw=alpha.shape
   foot_pixels=np.nonzero(alpha[max(0,ah-max(5,round(ah*.055))):,:])[1]
   foot=float(np.median(foot_pixels)) if len(foot_pixels) else aw*.5
   # Stationary front/rear poses register on grounded paws, not a swinging tail.
   if a in ('idle','mark') and row in (0,3): xoff=int(round(128-foot))
   elif a=='idle' and side:xoff=int(round(128-foot))
   else:xoff=int(round(128-aw/2))
   xoff=max(4,min(252-aw,xoff)); yoff=238-ah
   # Measured anatomical registration on v002: align the same planted paw(s), not the silhouette centre.
   if a=='mark' and row in (0,3):
    xoff+=({0:[0,-1,-17,0],3:[0,-11,-18,-1]})[row][col]
   if a=='bite' and side:
    # Grounded fore- and hind-paw landmarks in native cell coordinates. Preserve the original
    # authored muzzle and rump outside the support interval; register only the intervening span.
    paws={1:[(96.9,207.9),(106.3,213.9),(113.4,211.5),(95.8,194.5)],
          2:[(55.3,153.9),(53.9,144.5),(59.8,143.3),(63.6,142.4)]}[row]
    sa,sb=paws[col];ta,tb=paws[0];margin=3 if row==1 else -4;ta+=margin;tb+=margin
    grid=np.arange(256,dtype=float); inv=np.where(grid<ta,grid-ta+sa,np.where(grid>tb,grid-tb+sb,sa+(grid-ta)*(sb-sa)/(tb-ta)))
    px=Image.new('RGBA',(256,256));px.alpha_composite(patch,(xoff,yoff));arr=np.asarray(px)
    ss=np.rint(inv).astype(int);valid=(ss>=0)&(ss<256);reg=np.zeros_like(arr);reg[:,valid,:]=arr[:,ss[valid],:]
    px=Image.fromarray(reg);cb=px.getchannel('A').getbbox(); xoff,yoff=cb[:2];patch=px.crop(cb);aw,ah=patch.size
   anchor=[128,238]; neck=[int(round(xoff+aw*([.48,.30,.70,.50][row]))), int(round(yoff+ah*([.56,.58,.58,.35][row])))]
   gx=col*256+xoff;gy=row*256+yoff
   sheet.alpha_composite(patch,(gx,gy));name=f'{direction}_{col:02d}';layers.append((name,gx,gy,patch))
   frames.append(dict(direction=direction,index=col,rect=[col*256,row*256,256,256],source_rect=list(bb),ink_rect=[xoff,yoff,aw,ah],pivot=anchor,neck_hint=neck,ms=SPECS[a][col],pose=STAGES[a][col],event=({'bite':'visual_bite_contact','mark':'visual_leg_lift'}.get(a) if col==2 else None)))
 out=SRC/(a+'.ora');r=E.Element('image',{'w':str(sheet.width),'h':'1024','name':'OverDogs Milo v002 '+a,'version':'0.0.3'});stack=E.SubElement(r,'stack')
 with zipfile.ZipFile(out,'w') as z:
  writezip(z,'mimetype',b'image/openraster')
  for name,gx,gy,patch in reversed(layers):
   loc='data/'+name+'.png';writezip(z,loc,png(patch));E.SubElement(stack,'layer',{'name':name,'src':loc,'x':str(gx),'y':str(gy),'opacity':'1.0','visibility':'visible','composite-op':'svg:src-over'})
  writezip(z,'stack.xml',E.tostring(r,encoding='UTF-8',xml_declaration=True));writezip(z,'mergedimage.png',png(sheet));thumb=sheet.copy();thumb.thumbnail((256,256));writezip(z,'Thumbnails/thumbnail.png',png(thumb))
 return dict(action=a,columns=nc,rows=4,directions=DIRS,source=f'art/source/milo/v002/{a}.ora',atlas=f'assets/milo/v002/{a}.png',master_sha256=hashlib.sha256(path.read_bytes()).hexdigest(),master_size=list(im.size),pivot_semantics='shared ground origin, pixel-space',neck_hint_semantics='design estimate, not a tested equipment socket',loop=(a not in ['bite','mark']),frames=frames)
def export():
 man=json.loads((SRC/'manifest.json').read_text())
 for clip in man['clips']:
  with zipfile.ZipFile(ROOT/clip['source']) as z:
   root=E.fromstring(z.read('stack.xml'));dst=Image.new('RGBA',(int(root.get('w')),int(root.get('h'))))
   for layer in reversed(root.findall('stack/layer')):
    assert layer.get('visibility')=='visible'
    p=Image.open(io.BytesIO(z.read(layer.get('src')))).convert('RGBA');dst.alpha_composite(p,(int(layer.get('x')),int(layer.get('y'))))
   assert dst.tobytes()==Image.open(io.BytesIO(z.read('mergedimage.png'))).convert('RGBA').tobytes()
  (ROOT/clip['atlas']).write_bytes(png(dst))
 (ROOT/'prototypes/p0a5-03/milo256.png').write_bytes((OUT/'run.png').read_bytes())
 (ROOT/'prototypes/p0a5-03/milo-idle256.png').write_bytes((OUT/'idle.png').read_bytes())
if __name__=='__main__':
 import argparse
 ap=argparse.ArgumentParser();ap.add_argument('--masters',type=Path,help='Optional: import a private directory with the five approved-to-process generated source sheets. Original owner reference is NEVER required or stored.');a=ap.parse_args()
 if a.masters:
  SRC.mkdir(parents=True,exist_ok=True);OUT.mkdir(parents=True,exist_ok=True)
  clips=[import_master(k,a.masters/(k+'.png')) for k in SPECS]
  (SRC/'manifest.json').write_text(json.dumps({'id':'od-dog-milo','version':'v002','species':'Cardigan Welsh Corgi','runtime_cell_px':256,'render_order':['scene/contact shadow (separate)','body','optional equipment overlay (not provided)'],'clips':clips},ensure_ascii=False,indent=2)+'\n')
 export()

