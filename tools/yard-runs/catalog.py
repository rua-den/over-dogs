"""Newly authored runtime Runs: accept explicit IDs & hashes only, not contents of a folder."""
import hashlib,json,struct
from pathlib import Path
RUN=Path('prototypes/p0a5-04/art/run-v2')
PUBLISHED=RUN/'published.json'
BROWSER=RUN/'yard-catalog.js'
DOGS=set('beagle siberian-husky pembroke-corgi cardigan phu-quoc chihuahua dalmatian samoyed poodle schnauzer'.split())
DIRS=['down','left','right','up']
def require(v,msg):
 if not v:raise ValueError(msg)
def compile_clips(root):
 approved=json.loads((root/PUBLISHED).read_text()); require(type(approved) is dict and approved.keys()<=DOGS,'unexpected runtime ID')
 clips={};sheets=[]
 for id,sha in sorted(approved.items()):
  sheet=RUN/(id+'.png'); meta=json.loads((root/RUN/(id+'.json')).read_text()); png=(root/sheet).read_bytes()
  require(hashlib.sha256(png).hexdigest()==sha==meta['asset']['sha256'] and sheet.name==meta['asset']['file'],'SHA or file mismatch: '+id)
  require((meta['version'],meta['id'],meta['action'],meta['loop'],meta['directions'])==(1,id,'run',True,DIRS),'wrong identity/action: '+id)
  cell=meta['cellPx'];n=meta['framesPerDirection'];frames=meta['frames'];pivot=frames[0]['pivot']
  require(cell in (128,256) and type(n) is int and 4<=n<=12 and len(frames)==4*n,'wrong pose count: '+id)
  require(png[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',png[16:24])==(n*cell,4*cell),'wrong sheet grid: '+id)
  require(isinstance(pivot,list) and len(pivot)==2 and all(type(x) is int and 0<=x<cell for x in pivot),'bad registration: '+id)
  rows=[]
  for r,d in enumerate(DIRS):
   row=[]
   for c in range(n):
    f=frames[r*n+c];require((f['direction'],f['index'],f['rect'],f['pivot'])==(d,c,[c*cell,r*cell,cell,cell],pivot),'wrong direction/crop/foot registration: '+id)
    require(type(f['ms']) is int and 10<=f['ms']<=600,'bad frame time: '+id)
    row.append(dict(rect=f['rect'],ms=f['ms']))
   rows.append(row)
  clips[id]=dict(file='art/run-v2/'+sheet.name,sheet=[n*cell,cell*4],cell=cell,pivot=pivot,directions=DIRS,rows=rows);sheets.append(sheet)
 return clips,sheets
def export(root):
 clips,files=compile_clips(root)
 return '/* Generated from hash-pinned authored Run metadata. */\nglobalThis.ODYardRunCatalog=Object.freeze('+json.dumps(clips,separators=(',',':'))+');\n',files
if __name__=='__main__':
 import sys
 root=Path(__file__).resolve().parents[2];text,_=export(root);dest=root/BROWSER
 if '--check' in sys.argv:
  if text!=dest.read_text():raise SystemExit('stale yard Run catalog')
 else:dest.write_text(text)
